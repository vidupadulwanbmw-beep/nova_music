import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:nova_music/features/library/providers/library_provider.dart';
import 'package:nova_music/features/player/models/track.dart';
import 'package:nova_music/features/player/services/nova_audio_handler.dart';
import 'package:nova_music/features/player/services/youtube_music_service.dart';
import 'package:nova_music/features/player/youtube_audio_service.dart';

enum PlaybackRepeatMode { off, all, one }

/// Coordinates playback state, stream resolution, queue management,
/// and background audio controls via [NovaAudioHandler].
class PlayerProvider extends ChangeNotifier {
  PlayerProvider({
    NovaAudioHandler? audioHandler,
    YoutubeAudioService? audioService,
    YoutubeMusicService? youtubeService,
    LibraryProvider? libraryProvider,
  })  : _audioHandler = audioHandler,
        _audioService = audioService,
        _youtubeService = youtubeService,
        _libraryProvider = libraryProvider,
        _queue = List<Track>.from(_demoTracks) {
    _bindAudioHandler();
  }

  static const List<Track> _demoTracks = <Track>[
    Track(
      id: 'nova-demo-1',
      title: 'Midnight Telemetry',
      artist: 'Kairo & The Echoes',
      album: 'AMOLED Horizons',
      duration: Duration(minutes: 3, seconds: 42),
    ),
    Track(
      id: 'nova-demo-2',
      title: 'Neon Rain on Glass',
      artist: 'Vespera',
      album: 'Static Bloom',
      duration: Duration(minutes: 4, seconds: 15),
    ),
    Track(
      id: 'nova-demo-3',
      title: 'Orbital Drift',
      artist: 'Solstice Signal',
      album: 'Deep Space FM',
      duration: Duration(minutes: 3, seconds: 28),
    ),
    Track(
      id: 'nova-demo-4',
      title: 'Ultraviolet Pulse',
      artist: 'Mira Vance',
      album: 'Night Drive',
      duration: Duration(minutes: 2, seconds: 56),
    ),
  ];

  final NovaAudioHandler? _audioHandler;
  final YoutubeAudioService? _audioService;
  final YoutubeMusicService? _youtubeService;
  LibraryProvider? _libraryProvider;

  final List<Track> _queue;
  int _currentIndex = 0;
  bool _isPlaying = false;
  bool _isLoading = false;
  bool _isShuffled = false;
  PlaybackRepeatMode _repeatMode = PlaybackRepeatMode.off;
  Duration _position = Duration.zero;
  Duration _knownDuration = Duration.zero;
  String? _errorMessage;

  Timer? _fallbackTicker;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<PlayerState>? _playerStateSub;
  final Random _random = Random();

  List<Track> get queue => List<Track>.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  Track? get currentTrack =>
      _queue.isEmpty || _currentIndex >= _queue.length
          ? null
          : _queue[_currentIndex];
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  bool get isShuffled => _isShuffled;
  PlaybackRepeatMode get repeatMode => _repeatMode;
  Duration get position => _position;
  Duration get duration =>
      _knownDuration > Duration.zero
          ? _knownDuration
          : (currentTrack?.duration ?? Duration.zero);
  String? get errorMessage => _errorMessage;

  double get progress {
    final totalMs = duration.inMilliseconds;
    if (totalMs <= 0) {
      return 0;
    }
    return (_position.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  void attachLibrary(LibraryProvider libraryProvider) {
    _libraryProvider = libraryProvider;
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> playQueue(List<Track> tracks, {int initialIndex = 0}) async {
    if (tracks.isEmpty) {
      return;
    }
    _queue
      ..clear()
      ..addAll(tracks);
    final safeIndex = initialIndex.clamp(0, _queue.length - 1);
    await playTrackAt(safeIndex);
  }

  Future<void> playSingleTrack(Track track) async {
    final existingIndex = _queue.indexWhere((t) => t.id == track.id);
    if (existingIndex >= 0) {
      await playTrackAt(existingIndex);
      return;
    }
    _queue.insert(0, track);
    await playTrackAt(0);
  }

  void addToQueue(Track track) {
    if (_queue.any((t) => t.id == track.id)) {
      return;
    }
    _queue.add(track);
    notifyListeners();
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length || _queue.length == 1) {
      return;
    }
    _queue.removeAt(index);
    if (index < _currentIndex) {
      _currentIndex -= 1;
    } else if (_currentIndex >= _queue.length) {
      _currentIndex = _queue.length - 1;
    }
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    final track = currentTrack;
    if (track == null) {
      return;
    }

    final handler = _audioHandler;
    if (handler == null) {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _startFallbackTicker();
      } else {
        _stopFallbackTicker();
      }
      notifyListeners();
      return;
    }

    if (_isPlaying) {
      await handler.pause();
    } else if (_knownDuration == Duration.zero &&
        _position == Duration.zero &&
        track.streamSourceId != null) {
      await playTrackAt(_currentIndex);
    } else if (track.streamSourceId == null) {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _startFallbackTicker();
      } else {
        _stopFallbackTicker();
      }
      notifyListeners();
    } else {
      await handler.play();
    }
  }

  Future<void> playTrackAt(int index) async {
    if (index < 0 || index >= _queue.length) {
      return;
    }

    _stopFallbackTicker();
    _currentIndex = index;
    _position = Duration.zero;
    _knownDuration = Duration.zero;
    _errorMessage = null;
    final track = _queue[index];
    _libraryProvider?.recordPlayed(track);

    final handler = _audioHandler;
    final sourceId = track.streamSourceId?.trim();
    final hasResolver = _audioService != null || _youtubeService != null;

    if (handler == null || !hasResolver || sourceId == null || sourceId.isEmpty) {
      _isPlaying = true;
      _startFallbackTicker();
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final streamUri = _audioService != null
          ? await _audioService.resolveAudioStreamUri(sourceId)
          : await _youtubeService!.resolveAudioStreamUri(sourceId);

      NovaAudioHandler.assertValidStreamUri(streamUri, videoId: sourceId);

      final artUri = track.artworkUrl != null
          ? Uri.tryParse(track.artworkUrl!.trim())
          : null;
      final validArtUri =
          (artUri != null && artUri.hasScheme && artUri.host.isNotEmpty)
              ? artUri
              : null;

      final mediaItem = MediaItem(
        id: sourceId,
        title: track.title,
        artist: track.artist,
        album: track.album,
        duration: track.duration > Duration.zero ? track.duration : null,
        artUri: validArtUri,
      );
      await handler.playUri(streamUri, mediaItem);
      _isPlaying = true;
    } on AudioStreamException catch (error) {
      _isPlaying = false;
      _errorMessage =
          'Audio stream failed for "${error.videoId}": ${error.reason}';
      debugPrint('[PlayerProvider] $_errorMessage');
    } catch (error) {
      _isPlaying = false;
      _errorMessage = 'Audio stream failed for "$sourceId": $error';
      debugPrint('[PlayerProvider] $_errorMessage');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> seekTo(Duration newPosition) async {
    final maxDuration = duration;
    final clamped = newPosition < Duration.zero
        ? Duration.zero
        : (maxDuration > Duration.zero && newPosition > maxDuration
            ? maxDuration
            : newPosition);

    _position = clamped;
    notifyListeners();

    if (_audioHandler != null && currentTrack?.streamSourceId != null) {
      await _audioHandler.seek(clamped);
    }
  }

  Future<void> nextTrack() async {
    if (_queue.isEmpty) {
      return;
    }
    final nextIndex = _isShuffled && _queue.length > 1
        ? _pickRandomOtherIndex()
        : (_currentIndex + 1) % _queue.length;
    await playTrackAt(nextIndex);
  }

  Future<void> previousTrack() async {
    if (_queue.isEmpty) {
      return;
    }
    if (_position > const Duration(seconds: 3)) {
      await seekTo(Duration.zero);
      return;
    }
    final prevIndex = (_currentIndex - 1 + _queue.length) % _queue.length;
    await playTrackAt(prevIndex);
  }

  void toggleShuffle() {
    _isShuffled = !_isShuffled;
    notifyListeners();
  }

  void cycleRepeatMode() {
    _repeatMode = switch (_repeatMode) {
      PlaybackRepeatMode.off => PlaybackRepeatMode.all,
      PlaybackRepeatMode.all => PlaybackRepeatMode.one,
      PlaybackRepeatMode.one => PlaybackRepeatMode.off,
    };
    notifyListeners();
  }

  int _pickRandomOtherIndex() {
    var candidate = _random.nextInt(_queue.length);
    while (candidate == _currentIndex && _queue.length > 1) {
      candidate = _random.nextInt(_queue.length);
    }
    return candidate;
  }

  void _bindAudioHandler() {
    final handler = _audioHandler;
    if (handler == null) {
      return;
    }

    handler.onSkipToNextRequested = () => unawaited(nextTrack());
    handler.onSkipToPreviousRequested = () => unawaited(previousTrack());
    handler.onTrackCompleted = () => unawaited(_handleTrackCompleted());

    _positionSub = handler.positionStream.listen((pos) {
      _position = pos;
      notifyListeners();
    });

    _durationSub = handler.durationStream.listen((dur) {
      if (dur != null && dur > Duration.zero) {
        _knownDuration = dur;
        notifyListeners();
      }
    });

    _playerStateSub = handler.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      _isLoading = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      notifyListeners();
    });
  }

  Future<void> _handleTrackCompleted() async {
    if (_repeatMode == PlaybackRepeatMode.one) {
      await seekTo(Duration.zero);
      await _audioHandler?.play();
      return;
    }
    if (_repeatMode == PlaybackRepeatMode.all || _currentIndex < _queue.length - 1) {
      await nextTrack();
    } else {
      _isPlaying = false;
      _position = Duration.zero;
      notifyListeners();
    }
  }

  void _startFallbackTicker() {
    _fallbackTicker?.cancel();
    _fallbackTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final track = currentTrack;
      if (track == null) {
        _stopFallbackTicker();
        return;
      }
      final nextPosition = _position + const Duration(seconds: 1);
      if (track.duration > Duration.zero && nextPosition >= track.duration) {
        unawaited(nextTrack());
      } else {
        _position = nextPosition;
        notifyListeners();
      }
    });
  }

  void _stopFallbackTicker() {
    _fallbackTicker?.cancel();
    _fallbackTicker = null;
  }

  @override
  void dispose() {
    _stopFallbackTicker();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _playerStateSub?.cancel();
    super.dispose();
  }
}
