import 'package:kickoff/models/match.dart';
import 'package:kickoff/screens/match_record_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

/// [tooltip] ipuçlu sayaç butonu (ör. "Asist artır"), [index]'inci.
IconButton _button(WidgetTester tester, String tooltip, int index) {
  return tester.widget<IconButton>(
    find
        .ancestor(
          of: find.byTooltip(tooltip),
          matching: find.byType(IconButton),
        )
        .at(index),
  );
}

void main() {
  setUpWidgetTests();

  testWidgets('takımın gol toplamı kadar asist girilince asist + pasif olur', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({});
    final match = Match(
      id: 'm1',
      date: DateTime(2026, 10, 31),
      redScore: 0,
      blueScore: 0,
      redFormation: '2',
      blueFormation: '2',
      stats: const [
        PlayerMatchStat(playerId: 'a', playerName: 'Ali', team: 'red'),
        PlayerMatchStat(playerId: 'v', playerName: 'Veli', team: 'red'),
        PlayerMatchStat(playerId: 'e', playerName: 'Emre', team: 'blue'),
        PlayerMatchStat(playerId: 's', playerName: 'Serkan', team: 'blue'),
      ],
    );
    await tester.pumpWidget(testApp(MatchRecordScreen.edit(match: match)));
    await tester.pumpAndSettle();

    // Sıra: Ali, Veli (Kırmızı), Emre, Serkan (Mavi).
    // Gol yokken asist girilemez.
    expect(_button(tester, 'Asist artır', 0).onPressed, isNull);

    // Ali 1 gol: Kırmızıda asist açılır, Veli 1 asist girer.
    await tester.tap(find.byTooltip('Gol artır').at(0));
    await tester.pump();
    expect(_button(tester, 'Asist artır', 1).onPressed, isNotNull);
    await tester.tap(find.byTooltip('Asist artır').at(1));
    await tester.pumpAndSettle();

    // Asist toplamı gol toplamına ulaştı: Kırmızının tüm asist + pasif.
    expect(_button(tester, 'Asist artır', 0).onPressed, isNull);
    expect(_button(tester, 'Asist artır', 1).onPressed, isNull);
    // Mavi etkilenmez ama golü olmadığı için onun da + pasif.
    expect(_button(tester, 'Asist artır', 2).onPressed, isNull);

    // Bir gol daha: yeniden asist girilebilir.
    await tester.tap(find.byTooltip('Gol artır').at(0));
    await tester.pump();
    expect(_button(tester, 'Asist artır', 0).onPressed, isNotNull);
  });
}
