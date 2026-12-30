import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';

/// Displays cached track artwork with an AMOLED gradient fallback.
class TrackArtwork extends StatelessWidget {
  const TrackArtwork({
    super.key,
    this.imageUrl,
    this.size = 48,
    this.borderRadius = 10,
    this.iconSize = 22,
  });

  final String? imageUrl;
  final double size;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    final radius = BorderRadius.circular(borderRadius);

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: size,
        height: size,
        child: (url == null || url.isEmpty)
            ? _ArtworkFallback(iconSize: iconSize)
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (context, url) =>
                    _ArtworkFallback(iconSize: iconSize),
                errorWidget: (context, url, error) =>
                    _ArtworkFallback(iconSize: iconSize),
              ),
      ),
    );
  }
}

class _ArtworkFallback extends StatelessWidget {
  const _ArtworkFallback({required this.iconSize});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFF2E1065),
            Color(0xFF0F172A),
            Color(0xFF083344),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.music_note_rounded,
          color: AppColors.textPrimary,
          size: iconSize,
        ),
      ),
    );
  }
}
