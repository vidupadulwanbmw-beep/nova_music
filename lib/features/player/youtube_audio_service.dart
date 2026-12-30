import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// Exception thrown when a YouTube audio stream cannot be extracted or validated.
class AudioStreamException implements Exception {
  const AudioStreamException({
    required this.videoId,
    required this.reason,
    this.cause,
  });

  final String videoId;
  final String reason;
  final Object? cause;

  @override
  String toString() => '[$videoId] $reason';
}

typedef ManifestUriResolver = Future<Uri?> Function(String videoId);

/// Resolves and validates fresh audio-only stream URIs via `youtube_explode_dart`
/// with a resilient InnerTube player fallback for iOS/Android playback.
class YoutubeAudioService {
  YoutubeAudioService({
    YoutubeExplode? client,
    http.Client? httpClient,
    @visibleForTesting ManifestUriResolver? manifestResolver,
  })  : _yt = client ?? YoutubeExplode(),
        _ownsClient = client == null,
        _http = httpClient ?? http.Client(),
        _ownsHttp = httpClient == null,
        _manifestResolver = manifestResolver;

  final YoutubeExplode _yt;
  final bool _ownsClient;
  final http.Client _http;
  final bool _ownsHttp;
  final ManifestUriResolver? _manifestResolver;

  /// Validates that [rawUrl] parses into a non-empty HTTP(S) URI with a host.
  static Uri validateStreamUrl(String rawUrl, {required String videoId}) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      throw AudioStreamException(
        videoId: videoId,
        reason: 'Extracted stream URL was empty.',
      );
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw AudioStreamException(
        videoId: videoId,
        reason:
            'Extracted stream URL is invalid or missing a host ("$trimmed").',
      );
    }

    return uri;
  }

  /// Resolves a fresh playable audio-only stream [Uri] for [videoId].
  Future<Uri> resolveAudioStreamUri(String videoId) async {
    final cleanId = videoId.trim();
    if (cleanId.isEmpty) {
      throw const AudioStreamException(
        videoId: '<empty>',
        reason: 'Cannot resolve audio stream for an empty videoId.',
      );
    }

    Object? primaryError;

    // 1. Try youtube_explode_dart manifest extraction first.
    try {
      final uri = _manifestResolver != null
          ? await _manifestResolver(cleanId)
          : _pickValidAudioOnlyUri(
              await _yt.videos.streams.getManifest(cleanId),
            );
      if (uri != null) {
        debugPrint(
          '[YoutubeAudioService] Resolved via StreamManifest for $cleanId (host: ${uri.host}).',
        );
        return uri;
      }
    } catch (error) {
      primaryError = error;
      debugPrint(
        '[YoutubeAudioService] StreamManifest failed for $cleanId: $error. Falling back to direct InnerTube audio extraction.',
      );
    }

    // 2. Fallback: query InnerTube directly and probe audio-only streams via
    //    HTTP GET Range (since googlevideo.com often rejects HEAD with 403 and
    //    StreamClient.getManifest checks streams.first which may be video-only
    //    or have an empty URL).
    try {
      final fallbackUri = await _resolveViaInnerTubeFallback(cleanId);
      if (fallbackUri != null) {
        debugPrint(
          '[YoutubeAudioService] Resolved via InnerTube fallback for $cleanId (host: ${fallbackUri.host}).',
        );
        return fallbackUri;
      }
    } on AudioStreamException catch (error) {
      debugPrint('[YoutubeAudioService] Extraction failed: $error');
      rethrow;
    } catch (error) {
      primaryError ??= error;
    }

    final exception = AudioStreamException(
      videoId: cleanId,
      reason: primaryError != null
          ? 'Audio-only streams unavailable ($primaryError).'
          : 'Audio-only streams are empty or blocked.',
      cause: primaryError,
    );
    debugPrint('[YoutubeAudioService] Extraction failed: $exception');
    throw exception;
  }

  Uri? _pickValidAudioOnlyUri(StreamManifest manifest) {
    final audioStreams = manifest.audioOnly.toList();
    if (audioStreams.isEmpty) {
      return null;
    }

    // Prefer MP4/M4A (AAC) audio-only streams first for native iOS AVPlayer.
    final sorted = audioStreams.sortByBitrate();
    final mp4First = <AudioOnlyStreamInfo>[
      ...sorted.where((s) => s.container.name.toLowerCase() == 'mp4'),
      ...sorted.where((s) => s.container.name.toLowerCase() != 'mp4'),
    ];

    for (final stream in mp4First) {
      final rawUrl = stream.url.toString().trim();
      final parsed = Uri.tryParse(rawUrl);
      if (parsed != null && parsed.hasScheme && parsed.host.isNotEmpty) {
        return parsed;
      }
    }

    return null;
  }

  Future<Uri?> _resolveViaInnerTubeFallback(String videoId) async {
    final clients = <YoutubeApiClient>[
      YoutubeApiClient.ios,
      YoutubeApiClient.androidSdkless,
      YoutubeApiClient.android,
    ];

    String? lastPlayabilityReason;

    for (final client in clients) {
      final clientContext = client.payload['context'] as Map<String, dynamic>?;
      final clientInfo = clientContext?['client'] as Map<String, dynamic>?;
      final userAgent = clientInfo?['userAgent'] as String?;

      final payload = Map<String, dynamic>.from(client.payload)
        ..['videoId'] = videoId;

      final response = await _http
          .post(
            Uri.parse(client.apiUrl),
            headers: <String, String>{
              'Content-Type': 'application/json',
              if (userAgent != null) 'User-Agent': userAgent,
              ...client.headers.map((k, v) => MapEntry(k, v.toString())),
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        continue;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        continue;
      }

      final playability = decoded['playabilityStatus'] as Map<String, dynamic>?;
      final status = playability?['status'] as String?;
      if (status != null && status != 'OK') {
        lastPlayabilityReason = playability?['reason'] as String? ?? status;
        continue;
      }

      final streamingData = decoded['streamingData'] as Map<String, dynamic>?;
      if (streamingData == null) {
        continue;
      }

      final rawFormats = <Map<String, dynamic>>[
        ...((streamingData['adaptiveFormats'] as List?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>(),
        ...((streamingData['formats'] as List?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>(),
      ];

      // Filter to audio-only streams with direct URLs and sort MP4/AAC first,
      // then highest bitrate.
      final audioCandidates = rawFormats.where((format) {
        final mime = (format['mimeType'] as String? ?? '').toLowerCase();
        final url = (format['url'] as String? ?? '').trim();
        return mime.startsWith('audio/') && url.isNotEmpty;
      }).toList()
        ..sort((a, b) {
          final aIsMp4 = (a['mimeType'] as String? ?? '')
              .toLowerCase()
              .contains('audio/mp4');
          final bIsMp4 = (b['mimeType'] as String? ?? '')
              .toLowerCase()
              .contains('audio/mp4');
          if (aIsMp4 != bIsMp4) {
            return aIsMp4 ? -1 : 1;
          }
          final aBitrate = (a['bitrate'] as num?)?.toInt() ?? 0;
          final bBitrate = (b['bitrate'] as num?)?.toInt() ?? 0;
          return bBitrate.compareTo(aBitrate);
        });

      for (final format in audioCandidates) {
        final rawUrl = (format['url'] as String? ?? '').trim();
        final parsed = Uri.tryParse(rawUrl);
        if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
          continue;
        }

        if (await _isStreamReachable(parsed)) {
          return parsed;
        }
      }

      // If no direct audio-only URL passed (e.g., HLS-only stream), check HLS.
      final hlsRaw = (streamingData['hlsManifestUrl'] as String? ?? '').trim();
      if (hlsRaw.isNotEmpty) {
        final hlsUri = Uri.tryParse(hlsRaw);
        if (hlsUri != null && hlsUri.hasScheme && hlsUri.host.isNotEmpty) {
          return hlsUri;
        }
      }
    }

    if (lastPlayabilityReason != null) {
      throw AudioStreamException(
        videoId: videoId,
        reason: 'Stream blocked or unplayable ($lastPlayabilityReason).',
      );
    }

    return null;
  }

  Future<bool> _isStreamReachable(Uri uri) async {
    try {
      final request = http.Request('GET', uri)
        ..headers['Range'] = 'bytes=0-1023';
      final response =
          await _http.send(request).timeout(const Duration(seconds: 8));
      await response.stream.drain<void>();
      return response.statusCode == 200 || response.statusCode == 206;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    if (_ownsClient) {
      _yt.close();
    }
    if (_ownsHttp) {
      _http.close();
    }
  }
}
