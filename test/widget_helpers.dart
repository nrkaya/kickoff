import 'package:denk/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Widget testlerinin ortak hazırlığı: yazı tipleri internetten
/// indirilmez, Türkçe tarih biçimi yüklenir.
void setUpWidgetTests() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('tr_TR');
  });
}

/// Ekranı uygulamanın temasıyla açar.
Widget testApp(Widget home) => MaterialApp(theme: AppTheme.dark(), home: home);

/// Listelerin tamamı ekrana sığsın, kaydırmadan bulunabilsin.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(600, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
