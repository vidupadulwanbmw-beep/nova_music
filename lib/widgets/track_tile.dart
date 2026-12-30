import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/core/utils/duration_formatter.dart';
import 'package:nova_music/features/library/providers/library_provider.dart';
import 'package:nova_music/features/player/models/track.dart';
import 'package:nova_music/widgets/track_artwork.dart';
import 'package:provider/provider.dart';

/// Shared track row displaying artwork, metadata, duration, and like button.
class TrackTile extends StatelessWidget {
  const TrackTile({
    required this.track,
    required this.onTap,
    super.key,
    this.isActive = false,
    this.trailing,
  });

  final Track track;
  final VoidCallback onTap;
  final bool isActive;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final liked = library.isLiked(track.id);

    return ListTile(
      onTap: onTap,
      leading: TrackArtwork(
        imageUrl: track.artworkUrl,
        size: 46,
        borderRadius: 10,
      ),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isActive ? AppColors.accentGlow : AppColors.textPrimary,
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      subtitle: Text(
        track.artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (track.duration > Duration.zero)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                DurationFormatter.format(track.duration),
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          IconButton(
            onPressed: () => library.toggleLike(track),
            tooltip: liked ? 'Remove from Liked Songs' : 'Like song',
            icon: Icon(
              liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: 20,
              color: liked ? AppColors.accent : AppColors.textSecondary,
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
