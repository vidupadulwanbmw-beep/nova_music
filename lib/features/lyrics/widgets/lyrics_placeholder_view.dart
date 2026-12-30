import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/widgets/glass_card.dart';

/// Placeholder lyrics view ready to be wired to a synced lyrics provider.
class LyricsPlaceholderView extends StatelessWidget {
  const LyricsPlaceholderView({
    required this.trackTitle,
    required this.artistName,
    super.key,
  });

  final String trackTitle;
  final String artistName;

  static const List<String> _placeholderLines = <String>[
    'Signals drifting through the quiet night,',
    'Neon reflections in an endless sky,',
    'Every frequency aligns in time,',
    'Waiting for the lyrics engine to come alive.',
    '...',
    'Synced LRC & live word highlighting coming soon.',
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x2B8B5CF6),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.glassAccentBorder),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.lyrics_outlined,
                        size: 14,
                        color: AppColors.accentGlow,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Lyrics Placeholder',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  artistName,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              trackTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                itemCount: _placeholderLines.length,
                separatorBuilder: (context, index) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final isHighlighted = index == 1;
                  return Text(
                    _placeholderLines[index],
                    style: TextStyle(
                      fontSize: isHighlighted ? 20 : 17,
                      height: 1.4,
                      fontWeight:
                          isHighlighted ? FontWeight.w700 : FontWeight.w500,
                      color: isHighlighted
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
