/// Metadata parsed from a GitHub Release API payload.
class AppRelease {
  const AppRelease({
    required this.tagName,
    required this.version,
    required this.releaseNotes,
    required this.htmlUrl,
    this.buildNumber,
    this.apkDownloadUrl,
    this.apkSizeBytes,
  });

  final String tagName;
  final String version;
  final int? buildNumber;
  final String releaseNotes;
  final String htmlUrl;
  final String? apkDownloadUrl;
  final int? apkSizeBytes;

  /// Best URL to open when downloading or viewing this release.
  String get preferredDownloadUrl =>
      (apkDownloadUrl != null && apkDownloadUrl!.isNotEmpty)
          ? apkDownloadUrl!
          : htmlUrl;

  factory AppRelease.fromGitHubJson(Map<String, dynamic> json) {
    final tag = (json['tag_name'] as String? ?? '').trim();
    final parsed = _parseTagVersion(tag);
    final body = (json['body'] as String? ?? '').trim();
    final htmlUrl = (json['html_url'] as String? ?? '').trim();

    String? apkUrl;
    int? apkSize;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is Map<String, dynamic>) {
          final name = (asset['name'] as String? ?? '').toLowerCase();
          final downloadUrl = asset['browser_download_url'] as String?;
          if (name.endsWith('.apk') &&
              downloadUrl != null &&
              downloadUrl.isNotEmpty) {
            apkUrl = downloadUrl;
            apkSize = asset['size'] as int?;
            break;
          }
        }
      }
    }

    return AppRelease(
      tagName: tag,
      version: parsed.version,
      buildNumber: parsed.buildNumber,
      releaseNotes:
          body.isEmpty ? 'Bug fixes and performance improvements.' : body,
      htmlUrl: htmlUrl,
      apkDownloadUrl: apkUrl,
      apkSizeBytes: apkSize,
    );
  }

  /// Compares semantic version (`major.minor.patch`) and optional `+build`
  /// against [currentVersion] and [currentBuildNumber].
  bool isNewerThan({
    required String currentVersion,
    required String currentBuildNumber,
  }) {
    final remoteParts = _parseSemverParts(version);
    final localParts = _parseSemverParts(_parseTagVersion(currentVersion).version);

    final maxLength = remoteParts.length > localParts.length
        ? remoteParts.length
        : localParts.length;

    for (var i = 0; i < maxLength; i++) {
      final r = i < remoteParts.length ? remoteParts[i] : 0;
      final l = i < localParts.length ? localParts[i] : 0;
      if (r != l) {
        return r > l;
      }
    }

    final remoteBuild = buildNumber;
    final localBuild = int.tryParse(currentBuildNumber.trim());
    if (remoteBuild != null && localBuild != null) {
      return remoteBuild > localBuild;
    }

    return false;
  }

  static ({String version, int? buildNumber}) _parseTagVersion(String rawTag) {
    var cleaned = rawTag.trim();
    if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
      cleaned = cleaned.substring(1);
    }

    final plusIndex = cleaned.indexOf('+');
    if (plusIndex >= 0) {
      final versionPart = cleaned.substring(0, plusIndex);
      final buildPart = int.tryParse(cleaned.substring(plusIndex + 1));
      return (version: versionPart, buildNumber: buildPart);
    }

    return (version: cleaned, buildNumber: null);
  }

  static List<int> _parseSemverParts(String version) {
    final dashIndex = version.indexOf('-');
    final core = dashIndex >= 0 ? version.substring(0, dashIndex) : version;
    return core
        .split('.')
        .map((segment) => int.tryParse(segment.trim()) ?? 0)
        .toList();
  }
}
