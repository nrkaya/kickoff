import 'dart:io';

import 'package:kickoff/models/player.dart';
import 'package:kickoff/services/share_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uygulamanın görünen adı her yerde KickOff', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:label="KickOff"'));

    const ali = Player(id: 'a', name: 'Ali', rating: 3);
    final text = buildShareText(
      redPlayers: const [ali],
      redGoalkeeper: ali,
      bluePlayers: const [ali],
      blueGoalkeeper: ali,
    );
    expect(text, endsWith('KickOff ile oluşturuldu'));

    expect(File('README.md').readAsLinesSync().first, '# KickOff');
    expect(File('PLAN.md').readAsLinesSync().first, startsWith('# KickOff'));
  });

  test('paket adı ve Android uygulama kimliği kickoff', () {
    expect(File('pubspec.yaml').readAsLinesSync().first, 'name: kickoff');

    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('namespace = "com.kickoff.app"'));
    expect(gradle, contains('applicationId = "com.kickoff.app"'));

    final activity = File(
      'android/app/src/main/kotlin/com/kickoff/app/MainActivity.kt',
    );
    expect(activity.readAsLinesSync().first, 'package com.kickoff.app');
    // Eski paket klasörü kalmadı.
    final packages = Directory('android/app/src/main/kotlin/com').listSync();
    expect(
      packages.map((d) => d.uri.pathSegments.lastWhere((s) => s.isNotEmpty)),
      ['kickoff'],
    );
  });
}
