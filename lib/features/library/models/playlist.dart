import 'package:nova_music/features/player/models/track.dart';

/// User-created playlist persisted locally via Hive.
class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.tracks,
  });

  final String id;
  final String name;
  final List<Track> tracks;

  Playlist copyWith({
    String? id,
    String? name,
    List<Track>? tracks,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      tracks: tracks ?? this.tracks,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'tracks': tracks.map((t) => t.toJson()).toList(),
    };
  }

  factory Playlist.fromJson(Map<dynamic, dynamic> json) {
    final rawTracks = json['tracks'] as List<dynamic>? ?? const <dynamic>[];
    return Playlist(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Untitled Playlist',
      tracks: rawTracks
          .whereType<Map<dynamic, dynamic>>()
          .map(Track.fromJson)
          .toList(),
    );
  }
}
