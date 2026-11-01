import 'dart:io';

import 'package:kickoff/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tema gömülü yazı tiplerini kullanır', () {
    final theme = AppTheme.dark();
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Inter');
    expect(theme.textTheme.titleLarge?.fontFamily, 'BarlowCondensed');
    expect(AppTheme.condensed(fontSize: 20).fontFamily, 'BarlowCondensed');
  });

  test('yazı tipi dosyaları pubspec.yaml\'da tanımlı ve mevcut', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    const files = [
      'assets/fonts/BarlowCondensed-SemiBold.ttf',
      'assets/fonts/BarlowCondensed-Bold.ttf',
      'assets/fonts/BarlowCondensed-ExtraBold.ttf',
      'assets/fonts/Inter-Regular.ttf',
      'assets/fonts/Inter-Medium.ttf',
      'assets/fonts/Inter-SemiBold.ttf',
    ];
    expect(pubspec, contains('family: BarlowCondensed'));
    expect(pubspec, contains('family: Inter'));
    for (final file in files) {
      expect(pubspec, contains(file));
      expect(File(file).existsSync(), isTrue, reason: file);
    }
    // google_fonts paketi kaldırıldı.
    expect(pubspec, isNot(contains('google_fonts')));
  });

  test('release yapılandırmasında internet izni yok', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, isNot(contains('android.permission.INTERNET')));
    // Geliştirme için debug manifestinde kalır.
    final debug = File('android/app/src/debug/AndroidManifest.xml')
        .readAsStringSync();
    expect(debug, contains('android.permission.INTERNET'));
  });
}
