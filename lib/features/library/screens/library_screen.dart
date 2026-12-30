import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/library/models/playlist.dart';
import 'package:nova_music/features/library/providers/library_provider.dart';
import 'package:nova_music/features/player/models/track.dart';
import 'package:nova_music/features/player/providers/player_provider.dart';
import 'package:nova_music/features/settings/screens/settings_screen.dart';
import 'package:nova_music/widgets/glass_card.dart';
import 'package:nova_music/widgets/track_tile.dart';
import 'package:provider/provider.dart';

/// Library screen backed by [LibraryProvider] and Hive persistence.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.all(AppConstants.pagePadding),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Your Library',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              IconButton(
                onPressed: () => _showCreatePlaylistDialog(context),
                tooltip: 'Create playlist',
                icon: const Icon(Icons.add_rounded, size: 28),
              ),
              IconButton(
                onPressed: () => SettingsScreen.open(context),
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _LibraryTile(
            title: 'Liked Songs',
            subtitle: '${library.likedTracks.length} saved tracks',
            icon: Icons.favorite_rounded,
            accent: AppColors.accent,
            onTap: () => _openTracksSheet(
              context,
              title: 'Liked Songs',
              tracks: library.likedTracks,
            ),
          ),
          const SizedBox(height: 12),
          _LibraryTile(
            title: 'Recently Played',
            subtitle: '${library.recentlyPlayed.length} recent tracks',
            icon: Icons.history_rounded,
            accent: AppColors.accentGlow,
            onTap: () => _openTracksSheet(
              context,
              title: 'Recently Played',
              tracks: library.recentlyPlayed,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Local Playlists',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (library.playlists.isEmpty)
            GlassCard(
              onTap: () => _showCreatePlaylistDialog(context),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.queue_music_rounded,
                    color: AppColors.accentGlow,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tap + to create your first local playlist.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            )
          else
            ...library.playlists.map(
              (playlist) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _LibraryTile(
                  title: playlist.name,
                  subtitle: '${playlist.tracks.length} tracks',
                  icon: Icons.queue_music_rounded,
                  accent: AppColors.accent,
                  onTap: () => _openPlaylistSheet(context, playlist),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _showCreatePlaylistDialog(BuildContext context) async {
    final controller = TextEditingController();
    final createdName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          title: const Text('New Playlist'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Playlist name'),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text),
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (createdName != null && context.mounted) {
      context.read<LibraryProvider>().createPlaylist(createdName);
    }
  }

  void _openTracksSheet(
    BuildContext context, {
    required String title,
    required List<Track> tracks,
  }) {
    final player = context.read<PlayerProvider>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.65,
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          title,
                          style: Theme.of(sheetContext).textTheme.titleLarge,
                        ),
                      ),
                      if (tracks.isNotEmpty)
                        TextButton.icon(
                          onPressed: () {
                            player.playQueue(tracks);
                            Navigator.of(sheetContext).pop();
                          },
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Play all'),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: tracks.isEmpty
                      ? Center(
                          child: Text(
                            'No tracks here yet.',
                            style: Theme.of(sheetContext).textTheme.bodyMedium,
                          ),
                        )
                      : ListView.builder(
                          itemCount: tracks.length,
                          itemBuilder: (_, index) {
                            final track = tracks[index];
                            return TrackTile(
                              track: track,
                              isActive: player.currentTrack?.id == track.id,
                              onTap: () {
                                player.playQueue(tracks, initialIndex: index);
                                Navigator.of(sheetContext).pop();
                              },
                            );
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

  void _openPlaylistSheet(BuildContext context, Playlist playlist) {
    final player = context.read<PlayerProvider>();
    final library = context.read<LibraryProvider>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      isScrollControlled: true,
      builder: (sheetContext) {
        final current = sheetContext
            .watch<LibraryProvider>()
            .playlists
            .firstWhere((p) => p.id == playlist.id, orElse: () => playlist);
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * 0.65,
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          current.name,
                          style: Theme.of(sheetContext).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          library.deletePlaylist(current.id);
                          Navigator.of(sheetContext).pop();
                        },
                        tooltip: 'Delete playlist',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: current.tracks.isEmpty
                      ? Center(
                          child: Text(
                            'Add tracks from Now Playing to build this playlist.',
                            textAlign: TextAlign.center,
                            style: Theme.of(sheetContext).textTheme.bodyMedium,
                          ),
                        )
                      : ListView.builder(
                          itemCount: current.tracks.length,
                          itemBuilder: (_, index) {
                            final track = current.tracks[index];
                            return TrackTile(
                              track: track,
                              isActive: player.currentTrack?.id == track.id,
                              onTap: () {
                                player.playQueue(
                                  current.tracks,
                                  initialIndex: index,
                                );
                                Navigator.of(sheetContext).pop();
                              },
                              trailing: IconButton(
                                onPressed: () => library.removeTrackFromPlaylist(
                                  current.id,
                                  track.id,
                                ),
                                icon: const Icon(
                                  Icons.remove_circle_outline_rounded,
                                  size: 20,
                                ),
                              ),
                            );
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

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0x1FFFFFFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Icon(icon, color: accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
