import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/core/utils/duration_formatter.dart';
import 'package:nova_music/features/library/providers/library_provider.dart';
import 'package:nova_music/features/lyrics/widgets/lyrics_placeholder_view.dart';
import 'package:nova_music/features/player/models/track.dart';
import 'package:nova_music/features/player/providers/player_provider.dart';
import 'package:nova_music/features/player/widgets/queue_placeholder_view.dart';
import 'package:nova_music/widgets/glass_card.dart';
import 'package:nova_music/widgets/track_artwork.dart';
import 'package:provider/provider.dart';

/// Full-screen modal player featuring artwork, seekbar, transport controls,
/// and tabs for Lyrics and Queue.
class NowPlayingScreen extends StatelessWidget {
  const NowPlayingScreen({super.key});

  /// Opens [NowPlayingScreen] as a full-screen AMOLED modal sheet.
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: false,
      backgroundColor: Colors.transparent,
      builder: (_) => const NowPlayingScreen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.amoledBlack,
          gradient: RadialGradient(
            center: Alignment(0, -0.55),
            radius: 1.15,
            colors: <Color>[
              Color(0x388B5CF6),
              Color(0x1422D3EE),
              AppColors.amoledBlack,
            ],
            stops: <double>[0.0, 0.38, 1.0],
          ),
        ),
        child: SafeArea(
          child: Consumer2<PlayerProvider, LibraryProvider>(
            builder: (context, player, library, _) {
              final track = player.currentTrack;
              if (track == null) {
                return const Center(child: Text('No track selected'));
              }

              return Column(
                children: <Widget>[
                  _NowPlayingHeader(albumTitle: track.album, track: track),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: GlassCard(
                      padding: EdgeInsets.all(4),
                      borderRadius: 14,
                      child: TabBar(
                        dividerColor: Colors.transparent,
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicator: BoxDecoration(
                          color: AppColors.glassFillElevated,
                          borderRadius: BorderRadius.all(Radius.circular(10)),
                        ),
                        labelColor: AppColors.textPrimary,
                        unselectedLabelColor: AppColors.textSecondary,
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        tabs: <Tab>[
                          Tab(text: 'Playing'),
                          Tab(text: 'Lyrics'),
                          Tab(text: 'Queue'),
                        ],
                      ),
                    ),
                  ),
                  if (player.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 4,
                      ),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        borderColor: AppColors.error,
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              Icons.error_outline_rounded,
                              color: AppColors.error,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                player.errorMessage!,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: player.clearError,
                              iconSize: 18,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Expanded(
                    child: TabBarView(
                      children: <Widget>[
                        _ArtworkTab(
                          track: track,
                          isLiked: library.isLiked(track.id),
                          onToggleLike: () => library.toggleLike(track),
                        ),
                        LyricsPlaceholderView(
                          trackTitle: track.title,
                          artistName: track.artist,
                        ),
                        const QueuePlaceholderView(),
                      ],
                    ),
                  ),
                  _PlaybackControls(player: player),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NowPlayingHeader extends StatelessWidget {
  const _NowPlayingHeader({required this.albumTitle, required this.track});

  final String albumTitle;
  final Track track;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: <Widget>[
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.glassBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Close player',
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
              ),
              Expanded(
                child: Column(
                  children: <Widget>[
                    const Text(
                      'NOW PLAYING',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      albumTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _showAddToPlaylistSheet(context, track),
                tooltip: 'Add to playlist',
                icon: const Icon(Icons.playlist_add_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddToPlaylistSheet(BuildContext context, Track track) {
    final library = context.read<LibraryProvider>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      builder: (sheetContext) {
        final playlists = sheetContext.watch<LibraryProvider>().playlists;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Add to Playlist',
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (playlists.isEmpty)
                  ListTile(
                    leading: const Icon(
                      Icons.add_circle_outline_rounded,
                      color: AppColors.accentGlow,
                    ),
                    title: const Text('Create "Favorites Mix"'),
                    onTap: () {
                      final created = library.createPlaylist('Favorites Mix');
                      library.addTrackToPlaylist(created.id, track);
                      Navigator.of(sheetContext).pop();
                    },
                  )
                else
                  ...playlists.map(
                    (pl) => ListTile(
                      leading: const Icon(
                        Icons.queue_music_rounded,
                        color: AppColors.accent,
                      ),
                      title: Text(pl.name),
                      subtitle: Text('${pl.tracks.length} tracks'),
                      onTap: () {
                        library.addTrackToPlaylist(pl.id, track);
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ArtworkTab extends StatelessWidget {
  const _ArtworkTab({
    required this.track,
    required this.isLiked,
    required this.onToggleLike,
  });

  final Track track;
  final bool isLiked;
  final VoidCallback onToggleLike;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxArtworkSide = math.min(
          constraints.maxWidth - 56,
          constraints.maxHeight - 104,
        );
        final artworkSize = maxArtworkSide.clamp(80.0, 320.0);

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x4D8B5CF6),
                        blurRadius: 36,
                        spreadRadius: -6,
                        offset: Offset(0, 14),
                      ),
                    ],
                  ),
                  child: TrackArtwork(
                    imageUrl: track.artworkUrl,
                    size: artworkSize,
                    borderRadius: 24,
                    iconSize: artworkSize * 0.28,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: onToggleLike,
                      tooltip: isLiked ? 'Unlike' : 'Favorite',
                      icon: Icon(
                        isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isLiked
                            ? AppColors.accent
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PlaybackControls extends StatelessWidget {
  const _PlaybackControls({required this.player});

  final PlayerProvider player;

  @override
  Widget build(BuildContext context) {
    final totalMs = player.duration.inMilliseconds;
    final sliderMax = totalMs > 0 ? totalMs.toDouble() : 1.0;
    final sliderValue =
        player.position.inMilliseconds.toDouble().clamp(0.0, sliderMax);

    final repeatIcon = switch (player.repeatMode) {
      PlaybackRepeatMode.one => Icons.repeat_one_rounded,
      PlaybackRepeatMode.all || PlaybackRepeatMode.off => Icons.repeat_rounded,
    };
    final repeatActive = player.repeatMode != PlaybackRepeatMode.off;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Slider(
            value: sliderValue,
            max: sliderMax,
            onChanged: (value) {
              player.seekTo(Duration(milliseconds: value.round()));
            },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  DurationFormatter.format(player.position),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                Text(
                  DurationFormatter.format(player.duration),
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: <Widget>[
              IconButton(
                onPressed: player.toggleShuffle,
                tooltip: 'Shuffle',
                icon: Icon(
                  Icons.shuffle_rounded,
                  color: player.isShuffled
                      ? AppColors.accentGlow
                      : AppColors.textSecondary,
                ),
              ),
              IconButton(
                onPressed: player.previousTrack,
                tooltip: 'Previous track',
                iconSize: 36,
                icon: const Icon(Icons.skip_previous_rounded),
              ),
              DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.accentGradient,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Color(0x558B5CF6),
                      blurRadius: 20,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: player.isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(18),
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: AppColors.amoledBlack,
                          ),
                        ),
                      )
                    : IconButton(
                        onPressed: player.togglePlayPause,
                        tooltip: player.isPlaying ? 'Pause' : 'Play',
                        iconSize: 36,
                        padding: const EdgeInsets.all(14),
                        color: AppColors.amoledBlack,
                        icon: Icon(
                          player.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      ),
              ),
              IconButton(
                onPressed: player.nextTrack,
                tooltip: 'Next track',
                iconSize: 36,
                icon: const Icon(Icons.skip_next_rounded),
              ),
              IconButton(
                onPressed: player.cycleRepeatMode,
                tooltip: 'Repeat',
                icon: Icon(
                  repeatIcon,
                  color: repeatActive
                      ? AppColors.accentGlow
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
