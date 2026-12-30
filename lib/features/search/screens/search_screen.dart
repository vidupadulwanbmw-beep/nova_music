import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/player/providers/player_provider.dart';
import 'package:nova_music/features/search/providers/search_provider.dart';
import 'package:nova_music/widgets/glass_card.dart';
import 'package:nova_music/widgets/track_tile.dart';
import 'package:provider/provider.dart';

/// Search screen wired to [SearchProvider] for YouTube music lookup.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();

  static const List<String> _genres = <String>[
    'Synthwave',
    'Lo-Fi Beats',
    'Electronic',
    'Ambient',
    'Indie Pop',
    'Hip-Hop',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _runSearch(String query) {
    _controller.text = query;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    context.read<SearchProvider>().search(query);
  }

  @override
  Widget build(BuildContext context) {
    final search = context.watch<SearchProvider>();
    final player = context.watch<PlayerProvider>();

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.pagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Search',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 14),
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              borderRadius: 14,
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) => search.search(value),
                onChanged: (_) => setState(() {}),
                style: Theme.of(context).textTheme.bodyLarge,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  icon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.textSecondary,
                  ),
                  hintText: 'Songs, artists, or albums',
                  hintStyle: Theme.of(context).textTheme.bodyMedium,
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _controller.clear();
                            search.clear();
                            setState(() {});
                          },
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              search.query.isEmpty
                  ? 'Browse Moods & Genres'
                  : 'Results for "${search.query}"',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _buildBody(context, search, player),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SearchProvider search,
    PlayerProvider player,
  ) {
    if (search.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accentGlow),
      );
    }

    if (search.errorMessage != null) {
      return GlassCard(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                search.errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => search.search(search.query),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (search.query.isEmpty) {
      return GridView.builder(
        itemCount: _genres.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.9,
        ),
        itemBuilder: (context, index) {
          final genre = _genres[index];
          return GlassCard(
            onTap: () => _runSearch('$genre music'),
            borderColor: index.isEven
                ? AppColors.glassAccentBorder
                : AppColors.glassBorder,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                genre,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          );
        },
      );
    }

    if (search.results.isEmpty) {
      return GlassCard(
        child: Center(
          child: Text(
            'No results found for "${search.query}".',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      );
    }

    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: ListView.builder(
        itemCount: search.results.length,
        itemBuilder: (context, index) {
          final track = search.results[index];
          final isActive = player.currentTrack?.id == track.id;
          return TrackTile(
            track: track,
            isActive: isActive,
            onTap: () => player.playQueue(search.results, initialIndex: index),
            trailing: IconButton(
              onPressed: () {
                player.addToQueue(track);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Added "${track.title}" to queue'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              tooltip: 'Add to queue',
              icon: const Icon(
                Icons.playlist_add_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
            ),
          );
        },
      ),
    );
  }
}
