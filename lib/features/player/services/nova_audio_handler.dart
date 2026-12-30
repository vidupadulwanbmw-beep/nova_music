import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:nova_music/features/player/youtube_audio_service.dart';

/// Background audio handler bridging `just_audio` and `audio_service`.
class NovaAudioHandler extends BaseAudioHandler with SeekHandler {
  NovaAudioHandler({AudioPlayer? player})
      : _player = player ?? AudioPlayer() {
    _playbackEventSubscription = _player.playbackEventStream.listen(
      _broadcastState,
    );
    _processingStateSubscription = _player.processingStateStream.listen(
      (state) {
        if (state == ProcessingState.completed) {
          onTrackCompleted?.call();
        }
      },
    );
  }

  final AudioPlayer _player;
  late final StreamSubscription<PlaybackEvent> _playbackEventSubscription;
  late final StreamSubscription<ProcessingState> _processingStateSubscription;

  VoidCallback? onSkipToNextRequested;
  VoidCallback? onSkipToPreviousRequested;
  VoidCallback? onTrackCompleted;

  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Duration get currentPosition => _player.position;
  Duration? get currentDuration => _player.duration;
  bool get isPlaying => _player.playing;

  /// Validates [uri] has a valid scheme and host before calling `setAudioSource`.
  static void assertValidStreamUri(Uri uri, {required String videoId}) {
    final raw = uri.toString().trim();
    if (raw.isEmpty || !uri.hasScheme || uri.host.isEmpty) {
      final exception = AudioStreamException(
        videoId: videoId,
        reason: 'Blocked invalid stream URI "$raw" (no scheme or host).',
      );
      debugPrint('[NovaAudioHandler] $exception');
      throw exception;
    }
  }

  /// Validates [rawUrl], loads it with [item] metadata, and starts playback.
  Future<void> playUrl(String rawUrl, MediaItem item) async {
    final uri = YoutubeAudioService.validateStreamUrl(
      rawUrl,
      videoId: item.id,
    );
    await playUri(uri, item);
  }

  /// Loads [uri] with [item] metadata after guarding against invalid URIs.
  Future<void> playUri(Uri uri, MediaItem item) async {
    assertValidStreamUri(uri, videoId: item.id);
    mediaItem.add(item);

    try {
      debugPrint(
        '[NovaAudioHandler] Setting audio source for videoId=${item.id} (host: ${uri.host}).',
      );
      await _player.setAudioSource(
        AudioSource.uri(uri, tag: item),
      );
      await _player.play();
    } catch (error) {
      debugPrint(
        '[NovaAudioHandler] Audio source/playback failed for videoId=${item.id} (host: ${uri.host}): $error',
      );
      rethrow;
    }
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> skipToNext() async {
    onSkipToNextRequested?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    onSkipToPreviousRequested?.call();
  }

  void _broadcastState(PlaybackEvent event) {
    final playing = _player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: <MediaControl>[
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const <MediaAction>{
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const <int>[0, 1, 2],
        processingState: switch (_player.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: event.currentIndex,
      ),
    );
  }

  Future<void> dispose() async {
    await _playbackEventSubscription.cancel();
    await _processingStateSubscription.cancel();
    await _player.dispose();
  }
}
