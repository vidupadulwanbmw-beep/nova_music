import 'package:flutter/foundation.dart';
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

/// Resolves and validates fresh audio-only stream URIs via `youtube_explode_dart`.
class YoutubeAudioService {
  YoutubeAudioService({YoutubeExplode? client})
      : _yt = client ?? YoutubeExplode(),
        _ownsClient = client == null;

  final YoutubeExplode _yt;
  final bool _ownsClient;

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

    try {
      // Try default client first, then fall back to explicit mobile/VR clients
      // if audio-only streams are missing or blocked.
      StreamManifest manifest = await _yt.videos.streams.getManifest(cleanId);
      var uri = _pickValidAudioOnlyUri(manifest, cleanId);

      if (uri == null) {
        debugPrint(
          '[YoutubeAudioService] Default manifest had no valid audio-only stream for $cleanId; retrying with iOS/AndroidVR clients.',
        );
        manifest = await _yt.videos.streams.getManifest(
          cleanId,
          ytClients: <YoutubeApiClient>[
            YoutubeApiClient.ios,
            YoutubeApiClient.androidVr,
          ],
        );
        uri = _pickValidAudioOnlyUri(manifest, cleanId);
      }

      if (uri == null) {
        throw AudioStreamException(
          videoId: cleanId,
          reason:
              'Audio-only streams are empty or blocked (no stream had a valid host URI).',
        );
      }

      debugPrint(
        '[YoutubeAudioService] Resolved audio stream for $cleanId (host: ${uri.host}).',
      );
      return uri;
    } on AudioStreamException catch (error) {
      debugPrint('[YoutubeAudioService] Extraction failed: $error');
      rethrow;
    } catch (error) {
      final exception = AudioStreamException(
        videoId: cleanId,
        reason: 'Failed to extract audio stream: $error',
        cause: error,
      );
      debugPrint('[YoutubeAudioService] Extraction failed: $exception');
      throw exception;
    }
  }

  Uri? _pickValidAudioOnlyUri(StreamManifest manifest, String videoId) {
    final audioStreams = manifest.audioOnly.toList();
    if (audioStreams.isEmpty) {
      return null;
    }

    // Prefer MP4/M4A (AAC) audio-only streams first for native iOS AVPlayer
    // compatibility, sorted from highest bitrate to lowest.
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

  void dispose() {
    if (_ownsClient) {
      _yt.close();
    }
  }
}
