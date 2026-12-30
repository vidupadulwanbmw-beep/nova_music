import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/home/providers/home_provider.dart';
import 'package:nova_music/features/player/providers/player_provider.dart';
import 'package:nova_music/features/settings/screens/settings_screen.dart';
import 'package:nova_music/widgets/glass_card.dart';
import 'package:nova_music/widgets/track_tile.dart';
import 'package:provider/provider.dart';

/// Home screen with mood quick picks and live playable discovery tracks.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const List<_QuickPickItem> _quickPicks = <_QuickPickItem>[
    _QuickPickItem(
      title: 'Late Night Synth',
      query: 'chill synthwave music',
      icon: Icons.nights_stay_rounded,
    ),
    _QuickPickItem(
      title: 'Focus Flow',
      query: 'lofi hip hop study beats',
      icon: Icons.bolt_rounded,
    ),
    _QuickPickItem(
      title: 'AMOLED Chill',
      query: 'ambient electronic chill music',
      icon: Icons.waves_rounded,
    ),
    _QuickPickItem(
      title: 'Trending Hits',
      query: 'top trending music official audio',
      icon: Icons.local_fire_department_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final home = context.watch<HomeProvider>();
    final player = context.watch<PlayerProvider>();
    final tracks = home.tracks.isNotEmpty ? home.tracks : player.queue;

    return RefreshIndicator(
      color: AppColors.accentGlow,
      backgroundColor: AppColors.surfaceElevated,
      onRefresh: () {
        final selected = _quickPicks.firstWhere(
          (p) => p.title == home.activeCategory,
          orElse: () => _quickPicks.first,
        );
        return home.loadMix(selected.query);
      },
      child: CustomScrollView(
        slivers: <Widget>[
          SliverAppBar(
            floating: true,
            title: const Row(
              children: <Widget>[
                Icon(Icons.auto_awesome_rounded, color: AppColors.accentGlow),
                SizedBox(width: 10),
                Text(AppConstants.appName),
              ],
            ),
            actions: <Widget>[
              IconButton(
                onPressed: () {
                  final selected = _quickPicks.firstWhere(
                    (p) => p.title == home.activeCategory,
                    orElse: () => _quickPicks.first,
                  );
                  home.loadMix(selected.query);
                },
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh_rounded),
              ),
              IconButton(
                onPressed: () => SettingsScreen.open(context),
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(AppConstants.pagePadding),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                Text(
                  'Quick Picks',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _quickPicks.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.7,
                  ),
                  itemBuilder: (context, index) {
                    final item = _quickPicks[index];
                    final isSelected = home.activeCategory == item.title;
                    return GlassCard(
                      onTap: () => home.selectCategory(item.title, item.query),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      borderRadius: 14,
                      borderColor: isSelected
                          ? AppColors.glassAccentBorder
                          : AppColors.glassBorder,
                      child: Row(
                        children: <Widget>[
                          Icon(
                            item.icon,
                            color: isSelected
                                ? AppColors.accentGlow
                                : AppColors.accent,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      home.tracks.isNotEmpty
                          ? home.activeCategory
                          : 'Featured Queue',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (home.isLoading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accentGlow,
                        ),
                      ),
                  ],
                ),
                if (home.errorMessage != null) ...<Widget>[
                  const SizedBox(height: 10),
                  GlassCard(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      home.errorMessage!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                GlassCard(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: List<Widget>.generate(tracks.length, (i) {
                      final track = tracks[i];
                      final isActive = player.currentTrack?.id == track.id;
                      return TrackTile(
                        track: track,
                        isActive: isActive,
                        onTap: () => player.playQueue(tracks, initialIndex: i),
                      );
                    }),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickPickItem {
  const _QuickPickItem({
    required this.title,
    required this.query,
    required this.icon,
  });

  final String title;
  final String query;
  final IconData icon;
}
