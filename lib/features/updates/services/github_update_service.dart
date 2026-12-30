import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/updates/models/app_release.dart';
import 'package:package_info_plus/package_info_plus.dart';

enum UpdateStatus {
  idle,
  checking,
  updateAvailable,
  upToDate,
  error,
}

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.status,
    required this.currentVersion,
    required this.currentBuildNumber,
    this.release,
    this.errorMessage,
  });

  final UpdateStatus status;
  final String currentVersion;
  final String currentBuildNumber;
  final AppRelease? release;
  final String? errorMessage;

  String get formattedCurrentVersion => currentBuildNumber.isNotEmpty
      ? 'v$currentVersion ($currentBuildNumber)'
      : 'v$currentVersion';
}

typedef PackageInfoLoader = Future<PackageInfo> Function();

/// Checks GitHub Releases API for newer versions of Nova Music.
class GitHubUpdateService {
  GitHubUpdateService({
    http.Client? httpClient,
    PackageInfoLoader? packageInfoLoader,
  })  : _client = httpClient ?? http.Client(),
        _ownsClient = httpClient == null,
        _packageInfoLoader = packageInfoLoader ?? PackageInfo.fromPlatform;

  final http.Client _client;
  final bool _ownsClient;
  final PackageInfoLoader _packageInfoLoader;

  Future<UpdateCheckResult> checkForUpdate({
    String owner = AppConstants.githubOwner,
    String repo = AppConstants.githubRepo,
  }) async {
    String currentVersion = '0.1.0';
    String currentBuildNumber = '1';

    try {
      final info = await _packageInfoLoader();
      if (info.version.isNotEmpty) {
        currentVersion = info.version;
      }
      if (info.buildNumber.isNotEmpty) {
        currentBuildNumber = info.buildNumber;
      }
    } catch (_) {
      // Fallback to default pubspec values if platform metadata is unavailable.
    }

    final endpoint = Uri.https(
      'api.github.com',
      '/repos/${owner.trim()}/${repo.trim()}/releases/latest',
    );

    try {
      final response = await _client.get(
        endpoint,
        headers: const <String, String>{
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
        },
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode == 404) {
        return UpdateCheckResult(
          status: UpdateStatus.upToDate,
          currentVersion: currentVersion,
          currentBuildNumber: currentBuildNumber,
          errorMessage: 'No published releases found on GitHub yet.',
        );
      }

      if (response.statusCode != 200) {
        return UpdateCheckResult(
          status: UpdateStatus.error,
          currentVersion: currentVersion,
          currentBuildNumber: currentBuildNumber,
          errorMessage: 'GitHub returned HTTP ${response.statusCode}.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return UpdateCheckResult(
          status: UpdateStatus.error,
          currentVersion: currentVersion,
          currentBuildNumber: currentBuildNumber,
          errorMessage: 'Unexpected response format from GitHub.',
        );
      }

      final release = AppRelease.fromGitHubJson(decoded);
      if (release.tagName.isEmpty) {
        return UpdateCheckResult(
          status: UpdateStatus.error,
          currentVersion: currentVersion,
          currentBuildNumber: currentBuildNumber,
          errorMessage: 'Release payload did not include a tag name.',
        );
      }

      final hasUpdate = release.isNewerThan(
        currentVersion: currentVersion,
        currentBuildNumber: currentBuildNumber,
      );

      return UpdateCheckResult(
        status: hasUpdate ? UpdateStatus.updateAvailable : UpdateStatus.upToDate,
        currentVersion: currentVersion,
        currentBuildNumber: currentBuildNumber,
        release: release,
      );
    } catch (error) {
      return UpdateCheckResult(
        status: UpdateStatus.error,
        currentVersion: currentVersion,
        currentBuildNumber: currentBuildNumber,
        errorMessage: 'Could not reach GitHub: $error',
      );
    }
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
