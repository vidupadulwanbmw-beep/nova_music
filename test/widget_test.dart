import 'package:flutter_test/flutter_test.dart';
import 'package:nova_music/app.dart';
import 'package:nova_music/features/library/providers/library_provider.dart';
import 'package:nova_music/features/player/models/track.dart';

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

    // Tap MiniPlayer to open NowPlayingScreen.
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
