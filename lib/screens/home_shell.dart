import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import 'match_setup_screen.dart';
import 'players_screen.dart';
import 'stats_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  /// Maç Kur'da seçilen oyuncular; sekme değişince kaybolmasın diye burada
  /// tutulur.
  final Set<String> _matchSelection = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Sekme değişince içerik solup yenisi belirerek değişir.
      body: PageTransitionSwitcher(
        duration: AppMotion.of(context, const Duration(milliseconds: 300)),
        transitionBuilder: (child, primaryAnimation, secondaryAnimation) {
          return FadeThroughTransition(
            animation: primaryAnimation,
            secondaryAnimation: secondaryAnimation,
            fillColor: context.appColors.background,
            child: child,
          );
        },
        // Her sekmenin kendi ScaffoldMessenger'ı var. Böylece SnackBar
        // sekmenin kendi ekranında (+ butonunun altında) çıkar ve sekme
        // değişince kapanır.
        child: ScaffoldMessenger(
          key: ValueKey(_selectedIndex),
          child: _buildTab(),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_rounded),
            label: 'Oyuncular',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_soccer_rounded),
            label: 'Maç Kur',
          ),
          NavigationDestination(
            icon: Icon(Icons.leaderboard_rounded),
            label: 'İstatistik',
          ),
        ],
      ),
    );
  }

  // Sekme her değiştiğinde ekran yeniden oluşturulur ve listeyi
  // güncel olarak yükler.
  Widget _buildTab() {
    return switch (_selectedIndex) {
      0 => const PlayersScreen(),
      1 => MatchSetupScreen(selection: _matchSelection),
      _ => const StatsScreen(),
    };
  }
}
