import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/player/providers/player_provider.dart';
import 'package:nova_music/features/player/screens/now_playing_screen.dart';
import 'package:nova_music/widgets/glass_card.dart';
import 'package:nova_music/widgets/track_artwork.dart';
import 'package:provider/provider.dart';

/// Persistent mini player docked above the bottom navigation bar.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, player, _) {
        final track = player.currentTrack;
        if (track == null) {
          return const SizedBox.shrink();
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.miniPlayerHorizontalMargin,
            0,
            AppConstants.miniPlayerHorizontalMargin,
            AppConstants.miniPlayerBottomGap,
          ),
          child: GlassCard(
            onTap: () => NowPlayingScreen.show(context),
            padding: EdgeInsets.zero,
            borderRadius: 16,
            backgroundColor: const Color(0xCC12121C),
            borderColor: AppColors.glassBorder,
            child: SizedBox(
              height: AppConstants.miniPlayerHeight,
              child: Column(
                children: <Widget>[
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: <Widget>[
                          TrackArtwork(
                            imageUrl: track.artworkUrl,
                            size: 44,
                            borderRadius: 10,
                            iconSize: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  track.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          if (player.isLoading)
                            const Padding(
                              padding: EdgeInsets.all(10),
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: AppColors.accentGlow,
                                ),
                              ),
                            )
                          else
                            IconButton(
                              onPressed: player.togglePlayPause,
                              tooltip: player.isPlaying ? 'Pause' : 'Play',
                              icon: Icon(
                                player.isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: AppColors.textPrimary,
                                size: 28,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  LinearProgressIndicator(
                    value: player.isLoading ? null : player.progress,
                    minHeight: 2.5,
                    backgroundColor: AppColors.divider,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
