/// Shared layout, spacing, and storage constants for Nova Music.
abstract final class AppConstants {
  static const String appName = 'Nova Music';

  /// Hive box names for local playlists and cached track metadata.
  static const String playlistsBox = 'playlists_box';
  static const String metadataCacheBox = 'metadata_cache_box';

  /// GitHub repository used for release update checks.
  static const String githubOwner = 'vidupadulwanbmw-beep';
  static const String githubRepo = 'nova_music';

  /// Layout metrics.
  static const double pagePadding = 16;
  static const double cardRadius = 18;
  static const double miniPlayerHeight = 66;
  static const double miniPlayerHorizontalMargin = 12;
  static const double miniPlayerBottomGap = 8;
}
