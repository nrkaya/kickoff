import 'dart:io';

import 'package:kickoff/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// Widget testlerinin ortak hazırlığı: Türkçe tarih biçimi yüklenir.
void setUpWidgetTests() {
  setUpAll(() => initializeDateFormatting('tr_TR'));
}

/// Ekranı uygulamanın temasıyla açar.
Widget testApp(Widget home) => MaterialApp(theme: AppTheme.dark(), home: home);

/// Uygulamaya gömülü yazı tiplerini yükler. Test yazı tipi her harfi kare
/// çizer; ölçülerin telefondakine yakın olması gereken testlerde kullanılır.
Future<void> loadAppFonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final (family, weights) in [
      ('BarlowCondensed', ['SemiBold', 'Bold', 'ExtraBold']),
      ('Inter', ['Regular', 'Medium', 'SemiBold']),
    ]) {
      final loader = FontLoader(family);
      for (final weight in weights) {
        final bytes = File('assets/fonts/$family-$weight.ttf')
            .readAsBytesSync();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await loader.load();
    }
  });
}

/// Listelerin tamamı ekrana sığsın, kaydırmadan bulunabilsin.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(600, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// [failingKeys] anahtarlarını (ör. "flutter.players") yazamayan telefon
/// deposu: depolama dolduğunda olduğu gibi.
class _FailingStore extends InMemorySharedPreferencesStore {
  _FailingStore(super.data, this.failingKeys) : super.withData();

  final Set<String> failingKeys;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (failingKeys.contains(key)) return false;
    return super.setValue(valueType, key, value);
  }
}

/// Kayıtlar [data] ile başlar; [failingKeys] anahtarları yazılamaz.
void useFailingStore(
  Set<String> failingKeys, [
  Map<String, Object> data = const {},
]) {
  SharedPreferencesStorePlatform.instance = _FailingStore(data, failingKeys);
  SharedPreferences.resetStatic();
}
