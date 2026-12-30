import 'package:audio_service/audio_service.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:nova_music/app.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/core/utils/constants.dart';
import 'package:nova_music/features/player/services/nova_audio_handler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox<dynamic>(AppConstants.playlistsBox);
  await Hive.openBox<dynamic>(AppConstants.metadataCacheBox);

  NovaAudioHandler? audioHandler;
  try {
    audioHandler = await AudioService.init<NovaAudioHandler>(
      builder: NovaAudioHandler.new,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.example.nova_music.channel.audio',
        androidNotificationChannelName: 'Nova Music Playback',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      ),
    );
  } catch (_) {
    // Fallback for platforms where background AudioService is unavailable.
    audioHandler = NovaAudioHandler();
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.amoledBlack,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(NovaMusicApp(audioHandler: audioHandler));
}
