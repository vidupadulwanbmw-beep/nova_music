import 'package:nova_music/features/player/models/track.dart';
import 'package:nova_music/features/player/youtube_audio_service.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// Searches music tracks and delegates audio stream extraction to [YoutubeAudioService].
class YoutubeMusicService {
  YoutubeMusicService({
    YoutubeExplode? client,
    YoutubeAudioService? audioService,
  })  : _yt = client ?? YoutubeExplode(),
        _ownsClient = client == null,
        _audioService = audioService;

  final YoutubeExplode _yt;
  final bool _ownsClient;
  late final YoutubeAudioService _resolvedAudioService =
      _audioService ?? YoutubeAudioService(client: _yt);
  final YoutubeAudioService? _audioService;

  /// Searches YouTube for non-live tracks matching [query].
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

  /// Resolves a validated audio-only stream [Uri] for [videoId].
  Future<Uri> resolveAudioStreamUri(String videoId) {
    return _resolvedAudioService.resolveAudioStreamUri(videoId);
  }

  void dispose() {
    if (_audioService == null) {
      _resolvedAudioService.dispose();
    }
    if (_ownsClient) {
      _yt.close();
    }
  }
}
