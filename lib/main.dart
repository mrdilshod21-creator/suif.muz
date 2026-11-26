import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'providers/app_providers.dart';
import 'screens/downloads_screen.dart';
import 'screens/home_top_screen.dart';
import 'screens/library_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/search_screen.dart';
import 'services/local_storage_service.dart';
import 'widgets/app_background.dart';
import 'widgets/mini_player.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final localStorage = LocalStorageService();
  await localStorage.init();

  if (AppConfig.isSupabaseConfigured) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  }

  runApp(
    ProviderScope(
      overrides: [
        localStorageProvider.overrideWithValue(localStorage),
      ],
      child: const SuizMyzApp(),
    ),
  );
}

class SuizMyzApp extends ConsumerStatefulWidget {
  const SuizMyzApp({super.key});

  @override
  ConsumerState<SuizMyzApp> createState() => _SuizMyzAppState();
}

class _SuizMyzAppState extends ConsumerState<SuizMyzApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final profile =
          await ref.read(supabaseServiceProvider).ensureSessionOrGuest();
      if (mounted) {
        ref.read(userProfileProvider.notifier).state = profile;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'suiz.myz',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkEmerald,
      home: const MainShell(),
    );
  }
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final currentTrack = ref.watch(playerProvider.select((s) => s.currentTrack));

    final pages = [
      const HomeTopScreen(),
      const SearchScreen(),
      LibraryScreen(
        onOpenDownloads: () => setState(() => _currentIndex = 3),
      ),
      const DownloadsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: AppBackground(
        ambientImageUrl: currentTrack?.thumbUrl,
        child: Stack(
          children: [
            IndexedStack(
              index: _currentIndex,
              children: pages,
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MiniPlayer(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.local_fire_department_rounded),
            label: 'TOP',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search_rounded),
            label: 'Qidiruv',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_music_rounded),
            label: 'Kutubxona',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.download_rounded),
            label: 'Yuklamalar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
