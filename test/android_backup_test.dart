import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _main = 'android/app/src/main';

/// shared_preferences'ın Android'de yazdığı dosya.
const _prefsRule =
    '<include domain="sharedpref" path="FlutterSharedPreferences.xml" />';

void main() {
  test('Android yedeği açık, kurallar Android 12 ve öncesi için tanımlı', () {
    final manifest = File('$_main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:allowBackup="true"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
  });

  test('yalnızca shared_preferences yedeklenir', () {
    // Android 12 ve sonrası: bulut yedeği ve cihazdan cihaza aktarım.
    final rules = File('$_main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    for (final section in ['cloud-backup', 'device-transfer']) {
      final body = RegExp(
        '<$section>(.*?)</$section>',
        dotAll: true,
      ).firstMatch(rules)!.group(1)!;
      expect(_includes(body), [_prefsRule], reason: section);
    }

    // Android 11 ve öncesi.
    final legacy = File('$_main/res/xml/backup_rules.xml').readAsStringSync();
    expect(_includes(legacy), [_prefsRule]);
  });
}

/// Metindeki tüm `<include .../>` satırları; önbellek (cache) hiçbir kuralda
/// olmadığı için yedeğe girmez.
List<String> _includes(String xml) => [
  for (final match in RegExp(r'<include[^>]*/>').allMatches(xml))
    match.group(0)!.replaceAll(RegExp(r'\s+'), ' ').replaceAll('"/>', '" />'),
];
