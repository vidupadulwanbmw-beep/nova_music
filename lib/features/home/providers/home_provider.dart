import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nova_music/features/player/models/track.dart';
import 'package:nova_music/features/player/services/youtube_music_service.dart';

/// Loads curated discovery tracks for the Home screen.
class HomeProvider extends ChangeNotifier {
  HomeProvider({
    required YoutubeMusicService youtubeService,
    bool autoLoad = true,
  }) : _youtubeService = youtubeService {
    if (autoLoad) {
      unawaited(loadMix('chill synthwave music'));
    }
  }

  final YoutubeMusicService _youtubeService;

  String _activeCategory = 'Late Night Synth';
  bool _isLoading = false;
  String? _errorMessage;
  List<Track> _tracks = const <Track>[];

  String get activeCategory => _activeCategory;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Track> get tracks => _tracks;

  Future<void> selectCategory(String label, String searchQuery) async {
    _activeCategory = label;
    await loadMix(searchQuery);
  }

  Future<void> loadMix(String query) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _tracks = await _youtubeService.searchTracks(query, limit: 15);
    } catch (error) {
      _errorMessage = 'Unable to load tracks right now. Check your connection.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
