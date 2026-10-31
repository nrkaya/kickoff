import 'package:flutter/material.dart';

import 'players_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Her sekmenin kendi ScaffoldMessenger'ı var. Böylece SnackBar
      // sekmenin kendi ekranında (+ butonunun altında) çıkar ve
      // sekme değişince kapanır.
      body: ScaffoldMessenger(
        key: ValueKey(_selectedIndex),
        child: _buildTab(),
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
            icon: Icon(Icons.people),
            label: 'Oyuncular',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_soccer),
            label: 'Maç Kur',
          ),
        ],
      ),
    );
  }

  Widget _buildTab() {
    if (_selectedIndex == 0) {
      return const PlayersScreen();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Maç Kur')),
      body: Center(
        child: Text(
          'Maç Kur',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
    );
  }
}
