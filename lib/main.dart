import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'models/media_item.dart';
import 'screens/library_screen.dart';
import 'screens/player_screen.dart';
import 'screens/playlists_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/sync_screen.dart';
import 'services/library_store.dart';
import 'services/playback_controller.dart';
import 'widgets/mini_player.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const SadaMediaApp());
}

class SadaMediaApp extends StatefulWidget {
  const SadaMediaApp({super.key});

  @override
  State<SadaMediaApp> createState() => _SadaMediaAppState();
}

class _SadaMediaAppState extends State<SadaMediaApp> {
  late final LibraryStore _store;
  late final PlaybackController _playback;

  @override
  void initState() {
    super.initState();
    _store = LibraryStore();
    _playback = PlaybackController(_store);
    _store.init();
  }

  @override
  void dispose() {
    _playback.dispose();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.teal,
        surface: AppColors.surface,
        error: AppColors.rose,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceElevated,
        contentTextStyle: const TextStyle(color: AppColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );

    return MaterialApp(
      title: 'صدى ميديا',
      debugShowCheckedModeBanner: false,
      theme: baseTheme,
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: HomeShell(store: _store, playback: _playback),
    );
  }
}

class HomeShell extends StatefulWidget {
  final LibraryStore store;
  final PlaybackController playback;

  const HomeShell({
    super.key,
    required this.store,
    required this.playback,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  void _openFullPlayer() {
    if (!widget.playback.hasActiveMedia) return;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, animation, _) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: PlayerScreen(
              store: widget.store,
              playback: widget.playback,
              onSendToSync: () => setState(() => _selectedIndex = 1),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.store, widget.playback]),
      builder: (context, _) {
        if (!widget.store.initialized) {
          return const Scaffold(
            backgroundColor: AppColors.bg,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.teal),
            ),
          );
        }

        final pages = [
          LibraryScreen(
            store: widget.store,
            playback: widget.playback,
            onOpenPlayer: _openFullPlayer,
            onOpenSyncTab: () => setState(() => _selectedIndex = 1),
          ),
          SyncScreen(
            store: widget.store,
            playback: widget.playback,
          ),
          PlaylistsScreen(
            store: widget.store,
            playback: widget.playback,
            onOpenPlayer: _openFullPlayer,
          ),
          SettingsScreen(
            store: widget.store,
            playback: widget.playback,
          ),
        ];

        return Scaffold(
          backgroundColor: AppColors.bg,
          body: SafeArea(
            child: Stack(
              children: [
                IndexedStack(
                  index: _selectedIndex,
                  children: pages,
                ),
                if (widget.playback.hasActiveMedia && _selectedIndex != 1)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: MiniPlayerBar(
                      playback: widget.playback,
                      onTap: _openFullPlayer,
                    ),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border, width: 0.8),
              ),
            ),
            child: NavigationBar(
              backgroundColor: AppColors.surface,
              indicatorColor: AppColors.primary.withValues(alpha: 0.22),
              selectedIndex: _selectedIndex,
              onDestinationSelected: (idx) =>
                  setState(() => _selectedIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(
                    Icons.home_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'المكتبة',
                ),
                NavigationDestination(
                  icon: Icon(Icons.layers_outlined),
                  selectedIcon: Icon(
                    Icons.layers_rounded,
                    color: AppColors.teal,
                  ),
                  label: 'معاً',
                ),
                NavigationDestination(
                  icon: Icon(Icons.queue_music_outlined),
                  selectedIcon: Icon(
                    Icons.queue_music_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'القوائم',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(
                    Icons.settings_rounded,
                    color: AppColors.primary,
                  ),
                  label: 'الإعدادات',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
