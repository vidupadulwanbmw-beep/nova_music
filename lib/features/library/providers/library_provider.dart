import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/library/models/playlist.dart';
import 'package:nova_music/features/player/models/track.dart';

/// Manages liked tracks, recently played history, and local Hive playlists.
class LibraryProvider extends ChangeNotifier {
  LibraryProvider() {
    _loadFromHive();
  }

  static const String _likedKey = 'liked_tracks';
  static const String _recentKey = 'recently_played';
  static const String _playlistsKey = 'user_playlists';
  static const int _maxRecentTracks = 25;

  final List<Track> _likedTracks = <Track>[];
  final List<Track> _recentlyPlayed = <Track>[];
  final List<Playlist> _playlists = <Playlist>[];

  List<Track> get likedTracks => List<Track>.unmodifiable(_likedTracks);
  List<Track> get recentlyPlayed => List<Track>.unmodifiable(_recentlyPlayed);
  List<Playlist> get playlists => List<Playlist>.unmodifiable(_playlists);

  bool isLiked(String trackId) => _likedTracks.any((t) => t.id == trackId);

  void toggleLike(Track track) {
    final existingIndex = _likedTracks.indexWhere((t) => t.id == track.id);
    if (existingIndex >= 0) {
      _likedTracks.removeAt(existingIndex);
    } else {
      _likedTracks.insert(0, track);
    }
    _saveTracks(_likedKey, _likedTracks);
    notifyListeners();
  }

  void recordPlayed(Track track) {
    _recentlyPlayed.removeWhere((t) => t.id == track.id);
    _recentlyPlayed.insert(0, track);
    if (_recentlyPlayed.length > _maxRecentTracks) {
      _recentlyPlayed.removeRange(_maxRecentTracks, _recentlyPlayed.length);
    }
    _saveTracks(_recentKey, _recentlyPlayed);
    notifyListeners();
  }

  Playlist createPlaylist(String name) {
    final trimmed = name.trim();
    final playlist = Playlist(
      id: 'pl-${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed.isEmpty ? 'My Playlist' : trimmed,
      tracks: const <Track>[],
    );
    _playlists.insert(0, playlist);
    _savePlaylists();
    notifyListeners();
    return playlist;
  }

  void deletePlaylist(String playlistId) {
    _playlists.removeWhere((p) => p.id == playlistId);
    _savePlaylists();
    notifyListeners();
  }

  void addTrackToPlaylist(String playlistId, Track track) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index < 0) {
      return;
    }
    final playlist = _playlists[index];
    if (playlist.tracks.any((t) => t.id == track.id)) {
      return;
    }
    _playlists[index] = playlist.copyWith(
      tracks: <Track>[...playlist.tracks, track],
    );
    _savePlaylists();
    notifyListeners();
  }

  void removeTrackFromPlaylist(String playlistId, String trackId) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index < 0) {
      return;
    }
    final playlist = _playlists[index];
    _playlists[index] = playlist.copyWith(
      tracks: playlist.tracks.where((t) => t.id != trackId).toList(),
    );
    _savePlaylists();
    notifyListeners();
  }

  void _loadFromHive() {
    if (!Hive.isBoxOpen(AppConstants.playlistsBox)) {
      return;
    }
    final box = Hive.box<dynamic>(AppConstants.playlistsBox);

    final rawLiked = box.get(_likedKey);
    if (rawLiked is List) {
      _likedTracks
        ..clear()
        ..addAll(
          rawLiked.whereType<Map<dynamic, dynamic>>().map(Track.fromJson),
        );
    }

    final rawRecent = box.get(_recentKey);
    if (rawRecent is List) {
      _recentlyPlayed
        ..clear()
        ..addAll(
          rawRecent.whereType<Map<dynamic, dynamic>>().map(Track.fromJson),
        );
    }

    final rawPlaylists = box.get(_playlistsKey);
    if (rawPlaylists is List) {
      _playlists
        ..clear()
        ..addAll(
          rawPlaylists
              .whereType<Map<dynamic, dynamic>>()
              .map(Playlist.fromJson),
        );
    }
  }

  void _saveTracks(String key, List<Track> tracks) {
    if (!Hive.isBoxOpen(AppConstants.playlistsBox)) {
      return;
    }
    Hive.box<dynamic>(AppConstants.playlistsBox)
        .put(key, tracks.map((t) => t.toJson()).toList());
  }

  void _savePlaylists() {
    if (!Hive.isBoxOpen(AppConstants.playlistsBox)) {
      return;
    }
    Hive.box<dynamic>(AppConstants.playlistsBox)
        .put(_playlistsKey, _playlists.map((p) => p.toJson()).toList());
  }
}
