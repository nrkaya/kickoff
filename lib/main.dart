import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Tarihler Türkçe yazılsın ("31 Eki 2026, Cumartesi").
  await initializeDateFormatting('tr_TR');
  runApp(const KickOffApp());
}

class KickOffApp extends StatelessWidget {
  const KickOffApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KickOff',
      debugShowCheckedModeBanner: false,
      // Tarih seçici gibi hazır bileşenler de Türkçe görünsün.
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Tasarım koyu tema öncelikli; telefon açık temadaysa açık tema.
      themeMode: ThemeMode.system,
      darkTheme: AppTheme.dark(),
      theme: AppTheme.light(),
      home: const HomeShell(),
    );
  }
}
