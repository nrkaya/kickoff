import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _res = 'android/app/src/main/res';

void main() {
  test('açılış ekranı koyu arka planda simgenin topunu gösterir', () {
    // Android 11 ve öncesi: arka plan rengi ve ortada görsel.
    final launch = File('$_res/drawable/launch_background.xml')
        .readAsStringSync();
    expect(launch, contains('@drawable/background'));
    expect(launch, contains('android:gravity="center"'));
    expect(launch, contains('@drawable/splash'));
    expect(File('$_res/drawable-xxxhdpi/splash.png').existsSync(), isTrue);

    // Android 12 ve sonrası: sistemin açılış ekranı, açık ve koyu temada.
    for (final values in ['values-v31', 'values-night-v31']) {
      final styles = File('$_res/$values/styles.xml').readAsStringSync();
      expect(
        styles,
        contains(
          '<item name="android:windowSplashScreenBackground">#0D1310</item>',
        ),
        reason: values,
      );
      expect(styles, contains('@drawable/android12splash'), reason: values);
    }
    expect(
      File('$_res/drawable-xxxhdpi/android12splash.png').existsSync(),
      isTrue,
    );
  });
}
