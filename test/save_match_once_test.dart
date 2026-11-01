import 'package:kickoff/models/player.dart';
import 'package:kickoff/models/team_result.dart';
import 'package:kickoff/screens/teams_screen.dart';
import 'package:kickoff/services/match_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

const _red = [
  Player(id: 'k', name: 'Kerem', rating: 3, isGoalkeeper: true, number: 1),
  Player(id: 'a', name: 'Ali', rating: 5, number: 10),
];
const _blue = [
  Player(id: 't', name: 'Tolga', rating: 3, isGoalkeeper: true, number: 12),
  Player(id: 'e', name: 'Emre', rating: 5, number: 8),
];

/// Kayıt ekranında Ali'ye bir gol yazıp kaydeder.
Future<void> _scoreAndSave(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Gol artır').first);
  await tester.pump();
  await tester.tap(find.text('KAYDET'));
  await tester.pumpAndSettle();
}

void main() {
  setUpWidgetTests();

  testWidgets('kaydedilen maç tekrar kaydedilmez, "Maçı Düzenle" ile açılır', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      testApp(
        TeamsScreen(
          players: const [..._red, ..._blue],
          result: const TeamResult(teamA: _red, teamB: _blue),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('MAÇI KAYDET'));
    await tester.pumpAndSettle();
    await _scoreAndSave(tester);

    // Kayıttan sonra buton "Maçı Düzenle" olur ve aynı maçı açar.
    expect(find.text('MAÇI KAYDET'), findsNothing);
    await tester.tap(find.text('MAÇI DÜZENLE'));
    await tester.pumpAndSettle();
    expect(find.text('Maçı Düzenle'), findsOneWidget);
    await _scoreAndSave(tester);

    final matches = await MatchStorage.loadMatches();
    expect(matches, hasLength(1));
    expect(matches.single.redScore, 2);

    // Yeniden karıştırınca bağlantı sıfırlanır.
    await tester.tap(find.text('Yeniden Karıştır'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Karıştır'));
    await tester.pumpAndSettle();
    expect(find.text('MAÇI KAYDET'), findsOneWidget);
    expect(find.text('MAÇI DÜZENLE'), findsNothing);
  });
}
