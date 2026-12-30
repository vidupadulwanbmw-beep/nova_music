/// Immutable representation of a playable audio track.
class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    this.artworkUrl,
    this.streamSourceId,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final String? artworkUrl;

  /// External source ID (e.g., YouTube video ID) used for stream resolution.
  final String? streamSourceId;

  Track copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    Duration? duration,
    String? artworkUrl,
    String? streamSourceId,
  }) {
    return Track(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      duration: duration ?? this.duration,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      streamSourceId: streamSourceId ?? this.streamSourceId,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'durationMs': duration.inMilliseconds,
      'artworkUrl': artworkUrl,
      'streamSourceId': streamSourceId,
    };
  }

  factory Track.fromJson(Map<dynamic, dynamic> json) {
    return Track(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Unknown Title',
      artist: json['artist'] as String? ?? 'Unknown Artist',
      album: json['album'] as String? ?? 'Nova Music',
      duration: Duration(milliseconds: json['durationMs'] as int? ?? 0),
      artworkUrl: json['artworkUrl'] as String?,
      streamSourceId: json['streamSourceId'] as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is Track && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
