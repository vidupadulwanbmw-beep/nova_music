import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:nova_music/core/theme/app_colors.dart';
import 'package:nova_music/features/home/screens/home_screen.dart';
import 'package:nova_music/features/library/screens/library_screen.dart';
import 'package:nova_music/features/player/providers/player_provider.dart';
import 'package:nova_music/features/player/widgets/mini_player.dart';
import 'package:nova_music/features/search/screens/search_screen.dart';
import 'package:nova_music/features/updates/providers/update_provider.dart';
import 'package:nova_music/features/updates/services/github_update_service.dart';
import 'package:nova_music/features/updates/widgets/update_bottom_sheet.dart';
import 'package:provider/provider.dart';

/// Root navigation shell with AMOLED bottom navigation and docked [MiniPlayer].
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.checkUpdatesOnStart = true});

  final bool checkUpdatesOnStart;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  String? _lastShownError;
  PlayerProvider? _playerProvider;

  static const List<Widget> _pages = <Widget>[
    HomeScreen(),
    SearchScreen(),
    LibraryScreen(),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.checkUpdatesOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_checkForUpdatesSilently());
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final player = context.read<PlayerProvider>();
    if (_playerProvider != player) {
      _playerProvider?.removeListener(_handlePlayerChange);
      _playerProvider = player;
      _playerProvider?.addListener(_handlePlayerChange);
    }
  }

  @override
  void dispose() {
    _playerProvider?.removeListener(_handlePlayerChange);
    super.dispose();
  }

  void _handlePlayerChange() {
    final error = _playerProvider?.errorMessage;
    if (error == null) {
      _lastShownError = null;
      return;
    }
    if (error == _lastShownError || !mounted) {
      return;
    }
    _lastShownError = error;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceCard,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
          content: Text(
            error,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textPrimary),
          ),
          action: SnackBarAction(
            label: 'Dismiss',
            textColor: AppColors.accentGlow,
            onPressed: () => _playerProvider?.clearError(),
          ),
        ),
      );
    });
  }

  Future<void> _checkForUpdatesSilently() async {
    if (!mounted) {
      return;
    }
    final result = await context.read<UpdateProvider>().checkForUpdates();
    if (!mounted) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: false,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.amoledBlack,
          gradient: RadialGradient(
            center: Alignment(-0.7, -0.9),
            radius: 1.2,
            colors: <Color>[
              Color(0x268B5CF6),
              AppColors.amoledBlack,
            ],
          ),
        ),
        child: IndexedStack(
          index: _selectedIndex,
          children: _pages,
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const MiniPlayer(),
          Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.divider, width: 0.7),
              ),
            ),
            child: BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) => setState(() => _selectedIndex = index),
              items: const <BottomNavigationBarItem>[
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.search_rounded),
                  activeIcon: Icon(Icons.search_rounded),
                  label: 'Search',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.library_music_outlined),
                  activeIcon: Icon(Icons.library_music_rounded),
                  label: 'Library',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
