import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/updates/providers/update_provider.dart';
import 'package:nova_music/features/updates/services/github_update_service.dart';
import 'package:nova_music/features/updates/widgets/update_bottom_sheet.dart';
import 'package:nova_music/widgets/glass_card.dart';
import 'package:provider/provider.dart';

/// Settings screen featuring app metadata, GitHub repo config, and manual update checks.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  Future<void> _handleCheckUpdates(BuildContext context) async {
    final updateProvider = context.read<UpdateProvider>();
    final result = await updateProvider.checkForUpdates();

    if (!context.mounted) {
      return;
    }

    if (result.status == UpdateStatus.updateAvailable &&
        result.release != null) {
      await UpdateBottomSheet.show(
        context,
        release: result.release!,
        currentVersionLabel: result.formattedCurrentVersion,
      );
    }
  }

  Future<void> _editRepositoryDialog(BuildContext context) async {
    final updateProvider = context.read<UpdateProvider>();
    final ownerController =
        TextEditingController(text: updateProvider.githubOwner);
    final repoController =
        TextEditingController(text: updateProvider.githubRepo);

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surfaceElevated,
          title: const Text('GitHub Repository'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: ownerController,
                decoration: const InputDecoration(labelText: 'GitHub Owner'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: repoController,
                decoration: const InputDecoration(labelText: 'Repository Name'),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    final nextOwner = ownerController.text;
    final nextRepo = repoController.text;
    ownerController.dispose();
    repoController.dispose();

    if (saved == true && context.mounted) {
      updateProvider.updateRepository(nextOwner, nextRepo);
    }
  }

  @override
  Widget build(BuildContext context) {
    final updateProvider = context.watch<UpdateProvider>();
    final result = updateProvider.lastResult;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.pagePadding),
        children: <Widget>[
          Text(
            'Updates',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          GlassCard(
            onTap: updateProvider.isChecking
                ? null
                : () => _handleCheckUpdates(context),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0x1FFFFFFF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  child: _buildStatusIcon(updateProvider),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Check for updates',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _buildStatusSubtitle(updateProvider, result),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                if (updateProvider.status == UpdateStatus.updateAvailable)
                  const Icon(
                    Icons.open_in_new_rounded,
                    color: AppColors.accentGlow,
                    size: 20,
                  )
                else if (!updateProvider.isChecking)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GlassCard(
            onTap: () => _editRepositoryDialog(context),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.code_rounded,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Release Source',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'github.com/${updateProvider.repositorySlug}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.edit_outlined,
                  color: AppColors.textSecondary,
                  size: 18,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'About',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  AppConstants.appName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  result != null
                      ? 'Installed version: ${result.formattedCurrentVersion}'
                      : 'AMOLED dark music streaming player',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIcon(UpdateProvider provider) {
    return switch (provider.status) {
      UpdateStatus.checking => const Padding(
          padding: EdgeInsets.all(11),
          child: CircularProgressIndicator(
            strokeWidth: 2.2,
            color: AppColors.accentGlow,
          ),
        ),
      UpdateStatus.upToDate => const Icon(
          Icons.check_circle_rounded,
          color: AppColors.accentGlow,
        ),
      UpdateStatus.updateAvailable => const Icon(
          Icons.system_update_rounded,
          color: AppColors.accent,
        ),
      UpdateStatus.error => const Icon(
          Icons.error_outline_rounded,
          color: AppColors.error,
        ),
      UpdateStatus.idle => const Icon(
          Icons.update_rounded,
          color: AppColors.accent,
        ),
    };
  }

  String _buildStatusSubtitle(
    UpdateProvider provider,
    UpdateCheckResult? result,
  ) {
    return switch (provider.status) {
      UpdateStatus.checking => 'Checking GitHub Releases...',
      UpdateStatus.upToDate => result?.errorMessage != null
          ? 'Up to date (${result!.formattedCurrentVersion})'
          : 'Up to date — ${result?.formattedCurrentVersion ?? ''}',
      UpdateStatus.updateAvailable =>
        'Update available: ${result?.release?.tagName ?? ''} (tap to download)',
      UpdateStatus.error =>
        result?.errorMessage ?? 'Unable to check for updates.',
      UpdateStatus.idle => 'Check GitHub Releases for a newer APK',
    };
  }
}
