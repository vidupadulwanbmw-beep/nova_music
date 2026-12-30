import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/updates/models/app_release.dart';
import 'package:nova_music/features/updates/services/github_update_service.dart';
import 'package:url_launcher/url_launcher.dart';

/// Holds update check state, repository settings, and APK download actions.
class UpdateProvider extends ChangeNotifier {
  UpdateProvider({GitHubUpdateService? service})
      : _service = service ?? GitHubUpdateService(),
        _ownsService = service == null {
    _loadRepoConfig();
  }

  static const String _ownerKey = 'github_owner';
  static const String _repoKey = 'github_repo';

  final GitHubUpdateService _service;
  final bool _ownsService;

  String _githubOwner = AppConstants.githubOwner;
  String _githubRepo = AppConstants.githubRepo;
  UpdateStatus _status = UpdateStatus.idle;
  UpdateCheckResult? _lastResult;
  DateTime? _lastCheckedAt;

  String get githubOwner => _githubOwner;
  String get githubRepo => _githubRepo;
  String get repositorySlug => '$_githubOwner/$_githubRepo';
  UpdateStatus get status => _status;
  bool get isChecking => _status == UpdateStatus.checking;
  UpdateCheckResult? get lastResult => _lastResult;
  AppRelease? get availableRelease =>
      _status == UpdateStatus.updateAvailable ? _lastResult?.release : null;
  DateTime? get lastCheckedAt => _lastCheckedAt;

  void updateRepository(String owner, String repo) {
    final cleanOwner = owner.trim();
    final cleanRepo = repo.trim();
    if (cleanOwner.isEmpty || cleanRepo.isEmpty) {
      return;
    }
    _githubOwner = cleanOwner;
    _githubRepo = cleanRepo;
    _status = UpdateStatus.idle;
    _lastResult = null;
    if (Hive.isBoxOpen(AppConstants.metadataCacheBox)) {
      final box = Hive.box<dynamic>(AppConstants.metadataCacheBox);
      box.put(_ownerKey, _githubOwner);
      box.put(_repoKey, _githubRepo);
    }
    notifyListeners();
  }

  Future<UpdateCheckResult> checkForUpdates() async {
    if (_status == UpdateStatus.checking) {
      return _lastResult ??
          const UpdateCheckResult(
            status: UpdateStatus.checking,
            currentVersion: '0.1.0',
            currentBuildNumber: '1',
          );
    }

    _status = UpdateStatus.checking;
    notifyListeners();

    final result = await _service.checkForUpdate(
      owner: _githubOwner,
      repo: _githubRepo,
    );

    _lastResult = result;
    _status = result.status;
    _lastCheckedAt = DateTime.now();
    notifyListeners();
    return result;
  }

  Future<bool> openReleaseDownload(AppRelease release) async {
    final uri = Uri.tryParse(release.preferredDownloadUrl);
    if (uri == null) {
      return false;
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _loadRepoConfig() {
    if (!Hive.isBoxOpen(AppConstants.metadataCacheBox)) {
      return;
    }
    final box = Hive.box<dynamic>(AppConstants.metadataCacheBox);
    final savedOwner = box.get(_ownerKey) as String?;
    final savedRepo = box.get(_repoKey) as String?;
    if (savedOwner != null && savedOwner.trim().isNotEmpty) {
      _githubOwner = savedOwner.trim();
    }
    if (savedRepo != null && savedRepo.trim().isNotEmpty) {
      _githubRepo = savedRepo.trim();
    }
  }

  @override
  void dispose() {
    if (_ownsService) {
      _service.dispose();
    }
    super.dispose();
  }
}
