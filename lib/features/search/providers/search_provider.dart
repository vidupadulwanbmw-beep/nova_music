import 'package:flutter/foundation.dart';
import 'package:nova_music/features/player/models/track.dart';
import 'package:nova_music/features/player/services/youtube_music_service.dart';

/// Handles search queries and results against [YoutubeMusicService].
class SearchProvider extends ChangeNotifier {
  SearchProvider({required YoutubeMusicService youtubeService})
      : _youtubeService = youtubeService;

  final YoutubeMusicService _youtubeService;

  String _query = '';
  bool _isLoading = false;
  String? _errorMessage;
  List<Track> _results = const <Track>[];

  String get query => _query;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Track> get results => _results;

  Future<void> search(String rawQuery) async {
    final trimmed = rawQuery.trim();
    _query = trimmed;
    _errorMessage = null;

    if (trimmed.isEmpty) {
      _results = const <Track>[];
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      _results = await _youtubeService.searchTracks(trimmed);
    } catch (error) {
      _results = const <Track>[];
      _errorMessage = 'Search failed: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _query = '';
    _results = const <Track>[];
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
