import 'package:flutter/material.dart';

import 'screens/home_shell.dart';

void main() {
  runApp(const DenkApp());
}

class DenkApp extends StatelessWidget {
  const DenkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Denk',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
      ),
      home: const HomeShell(),
    );
  }
}
