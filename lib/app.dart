import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_theme.dart';
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/home/providers/home_provider.dart';
import 'package:nova_music/features/library/providers/library_provider.dart';
import 'package:nova_music/features/player/providers/player_provider.dart';
import 'package:nova_music/features/player/services/nova_audio_handler.dart';
import 'package:nova_music/features/player/services/youtube_music_service.dart';
import 'package:nova_music/features/player/youtube_audio_service.dart';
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
    this.youtubeAudioService,
    this.youtubeService,
    this.updateService,
    this.enableNetworkAutoLoad = true,
  });

  final NovaAudioHandler? audioHandler;
  final YoutubeAudioService? youtubeAudioService;
  final YoutubeMusicService? youtubeService;
  final GitHubUpdateService? updateService;
  final bool enableNetworkAutoLoad;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<YoutubeAudioService>(
          create: (_) => youtubeAudioService ?? YoutubeAudioService(),
          dispose: (_, service) {
            if (youtubeAudioService == null) {
              service.dispose();
            }
          },
        ),
        Provider<YoutubeMusicService>(
          create: (ctx) =>
              youtubeService ??
              YoutubeMusicService(
                audioService: ctx.read<YoutubeAudioService>(),
              ),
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
        ChangeNotifierProxyProvider3<YoutubeAudioService, YoutubeMusicService,
            LibraryProvider, PlayerProvider>(
          create: (ctx) => PlayerProvider(
            audioHandler: audioHandler,
            audioService: ctx.read<YoutubeAudioService>(),
            youtubeService: ctx.read<YoutubeMusicService>(),
            libraryProvider: ctx.read<LibraryProvider>(),
          ),
          update: (_, __, ___, library, previous) {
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
