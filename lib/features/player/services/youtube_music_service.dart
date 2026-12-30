import 'package:nova_music/features/player/models/track.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// Searches music tracks and resolves audio stream URLs via `youtube_explode_dart`.
class YoutubeMusicService {
  YoutubeMusicService({YoutubeExplode? client})
      : _yt = client ?? YoutubeExplode();

  final YoutubeExplode _yt;

  /// Searches YouTube for tracks matching [query].
  Future<List<Track>> searchTracks(String query, {int limit = 20}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const <Track>[];
    }

    final results = await _yt.search.search(trimmed);
    return results
        .where((video) => !video.isLive)
        .take(limit)
        .map(
          (video) => Track(
            id: video.id.value,
            title: video.title,
            artist: video.author,
            album: 'YouTube Music',
            duration: video.duration ?? Duration.zero,
            artworkUrl: video.thumbnails.highResUrl,
            streamSourceId: video.id.value,
          ),
        )
        .toList();
  }

  /// Resolves the highest-bitrate playable audio stream URL for [videoId].
  Future<Uri> resolveAudioStreamUri(String videoId) async {
    final manifest = await _yt.videos.streams.getManifest(videoId);
    if (manifest.audioOnly.isNotEmpty) {
      final bestAudio = manifest.audioOnly.withHighestBitrate();
      return bestAudio.url;
    }
    if (manifest.muxed.isNotEmpty) {
      return manifest.muxed.withHighestBitrate().url;
    }
    throw StateError('No playable audio stream found for $videoId.');
  }

  void dispose() {
    _yt.close();
  }
}
