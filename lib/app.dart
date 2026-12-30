import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_theme.dart';
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/home/providers/home_provider.dart';
import 'package:nova_music/features/library/providers/library_provider.dart';
import 'package:nova_music/features/player/providers/player_provider.dart';
import 'package:nova_music/features/player/services/nova_audio_handler.dart';
import 'package:nova_music/features/player/services/youtube_music_service.dart';
import 'package:nova_music/features/search/providers/search_provider.dart';
import 'package:nova_music/features/updates/providers/update_provider.dart';
import 'package:nova_music/features/updates/services/github_update_service.dart';
import 'package:nova_music/widgets/main_shell.dart';
import 'package:provider/provider.dart';

/// Root widget configuring services, providers, AMOLED dark theme, and [MainShell].
class NovaMusicApp extends StatelessWidget {
  const NovaMusicApp({
    super.key,
    this.audioHandler,
    this.youtubeService,
    this.updateService,
    this.enableNetworkAutoLoad = true,
  });

  final NovaAudioHandler? audioHandler;
  final YoutubeMusicService? youtubeService;
  final GitHubUpdateService? updateService;
  final bool enableNetworkAutoLoad;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<YoutubeMusicService>(
          create: (_) => youtubeService ?? YoutubeMusicService(),
          dispose: (_, service) {
            if (youtubeService == null) {
              service.dispose();
            }
          },
        ),
        ChangeNotifierProvider<LibraryProvider>(
          create: (_) => LibraryProvider(),
        ),
        ChangeNotifierProvider<UpdateProvider>(
          create: (_) => UpdateProvider(service: updateService),
        ),
        ChangeNotifierProxyProvider2<YoutubeMusicService, LibraryProvider,
            PlayerProvider>(
          create: (ctx) => PlayerProvider(
            audioHandler: audioHandler,
            youtubeService: ctx.read<YoutubeMusicService>(),
            libraryProvider: ctx.read<LibraryProvider>(),
          ),
          update: (_, __, library, previous) {
            final player = previous ?? PlayerProvider(audioHandler: audioHandler);
            player.attachLibrary(library);
            return player;
          },
        ),
        ChangeNotifierProvider<SearchProvider>(
          create: (ctx) => SearchProvider(
            youtubeService: ctx.read<YoutubeMusicService>(),
          ),
        ),
        ChangeNotifierProvider<HomeProvider>(
          create: (ctx) => HomeProvider(
            youtubeService: ctx.read<YoutubeMusicService>(),
            autoLoad: enableNetworkAutoLoad,
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.amoledDark,
        home: MainShell(checkUpdatesOnStart: enableNetworkAutoLoad),
      ),
    );
  }
}
