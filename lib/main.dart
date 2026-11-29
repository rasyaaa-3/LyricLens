import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/favorites_provider.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'theme.dart';
import 'widgets/app_background.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => FavoritesProvider()..load(),
      child: const LyricLensApp(),
    ),
  );
}

/// Mengizinkan geser dengan mouse (carousel) saat dijalankan di PC/web.
class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class LyricLensApp extends StatelessWidget {
  const LyricLensApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LyricLens',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      scrollBehavior: AppScrollBehavior(),
      home: const RootShell(),
    );
  }
}

/// Navigasi bawah: Beranda, Cari, Favorit.
/// Detail dan Mode baca dibuka lewat Navigator.push.
/// Di layar lebar, isi dibatasi 1280 px dan di tengah; sisanya diisi latar dekoratif.
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  int _index = 0;
  static const _pages = [HomeScreen(), SearchScreen(), FavoritesScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1280),
            child: Column(
              children: [
                Expanded(child: IndexedStack(index: _index, children: _pages)),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.bg.withValues(alpha: 0.92),
                    border: const Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: BottomNavigationBar(
                    currentIndex: _index,
                    onTap: (i) => setState(() => _index = i),
                    items: const [
                      BottomNavigationBarItem(
                          icon: Icon(Icons.local_fire_department_outlined),
                          activeIcon: Icon(Icons.local_fire_department),
                          label: 'Beranda'),
                      BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Cari'),
                      BottomNavigationBarItem(
                          icon: Icon(Icons.favorite_border),
                          activeIcon: Icon(Icons.favorite),
                          label: 'Favorit'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
