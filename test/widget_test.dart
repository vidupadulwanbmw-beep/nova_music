import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nova_music/app.dart';
import 'package:nova_music/features/library/providers/library_provider.dart';
import 'package:nova_music/features/player/models/track.dart';
import 'package:nova_music/features/updates/models/app_release.dart';
import 'package:nova_music/features/updates/services/github_update_service.dart';
import 'package:package_info_plus/package_info_plus.dart';

PackageInfo _fakePackageInfo({
  String version = '0.1.0',
  String buildNumber = '1',
}) {
  return PackageInfo(
    appName: 'Nova Music',
    packageName: 'com.example.nova_music',
    version: version,
    buildNumber: buildNumber,
  );
}

void main() {
  test('Track serializes and deserializes cleanly', () {
    const track = Track(
      id: 'abc123',
      title: 'Night Drive',
      artist: 'Nova Artist',
      album: 'AMOLED',
      duration: Duration(minutes: 3, seconds: 15),
      artworkUrl: 'https://example.com/art.jpg',
      streamSourceId: 'abc123',
    );

    final restored = Track.fromJson(track.toJson());
    expect(restored.id, track.id);
    expect(restored.title, track.title);
    expect(restored.artist, track.artist);
    expect(restored.duration, track.duration);
    expect(restored.streamSourceId, track.streamSourceId);
  });

  test('LibraryProvider manages likes and playlists', () {
    final library = LibraryProvider();
    const track = Track(
      id: 't1',
      title: 'Signal',
      artist: 'Echo',
      album: 'LP',
      duration: Duration(minutes: 2),
    );

    expect(library.isLiked(track.id), isFalse);
    library.toggleLike(track);
    expect(library.isLiked(track.id), isTrue);

    final playlist = library.createPlaylist('Chill');
    library.addTrackToPlaylist(playlist.id, track);
    expect(library.playlists.first.tracks, hasLength(1));

    library.removeTrackFromPlaylist(playlist.id, track.id);
    expect(library.playlists.first.tracks, isEmpty);
  });

  test('AppRelease parses GitHub JSON and compares versions accurately', () {
    final release = AppRelease.fromGitHubJson(<String, dynamic>{
      'tag_name': 'v0.2.0+3',
      'body': '- Added synced lyrics\n- Improved AMOLED glow',
      'html_url': 'https://github.com/user/nova_music/releases/tag/v0.2.0+3',
      'assets': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'nova-music.apk',
          'size': 25165824,
          'browser_download_url':
              'https://github.com/user/nova_music/releases/download/v0.2.0+3/nova-music.apk',
        },
      ],
    });

    expect(release.version, '0.2.0');
    expect(release.buildNumber, 3);
    expect(
      release.apkDownloadUrl,
      'https://github.com/user/nova_music/releases/download/v0.2.0+3/nova-music.apk',
    );
    expect(
      release.isNewerThan(currentVersion: '0.1.0', currentBuildNumber: '1'),
      isTrue,
    );
    expect(
      release.isNewerThan(currentVersion: '0.2.0', currentBuildNumber: '2'),
      isTrue,
    );
    expect(
      release.isNewerThan(currentVersion: '0.2.0', currentBuildNumber: '3'),
      isFalse,
    );
    expect(
      release.isNewerThan(currentVersion: '0.3.0', currentBuildNumber: '1'),
      isFalse,
    );
  });

  test('GitHubUpdateService returns updateAvailable and upToDate states',
      () async {
    final updateClient = MockClient((_) async {
      return http.Response(
        jsonEncode(<String, dynamic>{
          'tag_name': 'v0.2.0',
          'body': 'New streaming engine',
          'html_url': 'https://github.com/u/r/releases/tag/v0.2.0',
          'assets': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'nova-music.apk',
              'browser_download_url': 'https://github.com/u/r/nova-music.apk',
            },
          ],
        }),
        200,
      );
    });

    final updateService = GitHubUpdateService(
      httpClient: updateClient,
      packageInfoLoader: () async => _fakePackageInfo(
        version: '0.1.0',
        buildNumber: '1',
      ),
    );

    final available = await updateService.checkForUpdate();
    expect(available.status, UpdateStatus.updateAvailable);
    expect(available.release?.tagName, 'v0.2.0');
    expect(
      available.release?.apkDownloadUrl,
      'https://github.com/u/r/nova-music.apk',
    );

    final sameVersionService = GitHubUpdateService(
      httpClient: updateClient,
      packageInfoLoader: () async => _fakePackageInfo(
        version: '0.2.0',
        buildNumber: '1',
      ),
    );
    final upToDate = await sameVersionService.checkForUpdate();
    expect(upToDate.status, UpdateStatus.upToDate);
  });

  testWidgets('Settings manual update check shows loading and Up to date states',
      (tester) async {
    final completer = Completer<http.Response>();
    final service = GitHubUpdateService(
      httpClient: MockClient((_) => completer.future),
      packageInfoLoader: () async => _fakePackageInfo(
        version: '0.1.0',
        buildNumber: '1',
      ),
    );

    await tester.pumpWidget(
      NovaMusicApp(
        enableNetworkAutoLoad: false,
        updateService: service,
      ),
    );

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Check for updates'), findsOneWidget);

    await tester.tap(find.text('Check for updates'));
    await tester.pump();

    expect(find.text('Checking GitHub Releases...'), findsOneWidget);

    completer.complete(
      http.Response(
        jsonEncode(<String, dynamic>{
          'tag_name': 'v0.1.0',
          'body': 'Initial release',
          'html_url': 'https://github.com/u/r/releases/tag/v0.1.0',
          'assets': <dynamic>[],
        }),
        200,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Up to date'), findsOneWidget);
  });

  testWidgets('Settings update check opens UpdateBottomSheet when update exists',
      (tester) async {
    final service = GitHubUpdateService(
      httpClient: MockClient((_) async {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'tag_name': 'v1.0.0',
            'body': 'Major Nova Music update with offline cache.',
            'html_url': 'https://github.com/u/r/releases/tag/v1.0.0',
            'assets': <Map<String, dynamic>>[
              <String, dynamic>{
                'name': 'nova-music.apk',
                'size': 20971520,
                'browser_download_url':
                    'https://github.com/u/r/releases/download/v1.0.0/nova-music.apk',
              },
            ],
          }),
          200,
        );
      }),
      packageInfoLoader: () async => _fakePackageInfo(
        version: '0.1.0',
        buildNumber: '1',
      ),
    );

    await tester.pumpWidget(
      NovaMusicApp(
        enableNetworkAutoLoad: false,
        updateService: service,
      ),
    );

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Check for updates'));
    await tester.pumpAndSettle();

    expect(find.text('UPDATE AVAILABLE'), findsOneWidget);
    expect(find.text('Nova Music v1.0.0'), findsOneWidget);
    expect(
      find.text('Major Nova Music update with offline cache.'),
      findsOneWidget,
    );
    expect(find.text('Download APK'), findsOneWidget);
  });

  testWidgets('NovaMusicApp renders MainShell, MiniPlayer, and NowPlayingScreen',
      (tester) async {
    await tester.pumpWidget(const NovaMusicApp(enableNetworkAutoLoad: false));

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);

    expect(
      find.text('lofi hip hop radio - beats to relax/study to'),
      findsWidgets,
    );

    await tester.tap(find.text('Lofi Girl').last);
    await tester.pumpAndSettle();

    expect(find.text('NOW PLAYING'), findsOneWidget);
    expect(find.text('Lyrics'), findsOneWidget);
    expect(find.text('Queue'), findsOneWidget);

    await tester.tap(find.text('Lyrics'));
    await tester.pumpAndSettle();
    expect(find.text('Lyrics Placeholder'), findsOneWidget);

    await tester.tap(find.text('Queue'));
    await tester.pumpAndSettle();
    expect(find.text('Up Next'), findsOneWidget);
  });
}
