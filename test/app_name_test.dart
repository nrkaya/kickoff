import 'dart:io';

import 'package:denk/models/player.dart';
import 'package:denk/models/team_result.dart';
import 'package:denk/services/share_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('uygulamanın görünen adı her yerde KickOff', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(manifest, contains('android:label="KickOff"'));

    const team = [Player(id: 'a', name: 'Ali', rating: 3)];
    final text = buildShareText(const TeamResult(teamA: team, teamB: team));
    expect(text, endsWith('KickOff ile oluşturuldu'));

    expect(File('README.md').readAsLinesSync().first, '# KickOff');
    expect(File('PLAN.md').readAsLinesSync().first, startsWith('# KickOff'));
  });
}
