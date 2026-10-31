import 'package:denk/models/player.dart';
import 'package:denk/models/team_result.dart';
import 'package:denk/screens/teams_screen.dart';
import 'package:denk/widgets/player_token.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

const _red = [
  Player(id: 'k', name: 'Kerem', rating: 3, isGoalkeeper: true, number: 1),
  Player(id: 'a', name: 'Ali', rating: 5, number: 10),
  Player(id: 'b', name: 'Burak', rating: 2, number: 9),
];
const _blue = [
  Player(id: 't', name: 'Tolga', rating: 3, isGoalkeeper: true, number: 12),
  Player(id: 'e', name: 'Emre', rating: 4, number: 8),
  Player(id: 's', name: 'Serkan', rating: 3, number: 11),
];

/// Ekranda dokunulabilir durumdaki rozet.
Finder token(String name) => find
    .byWidgetPredicate((w) => w is PlayerToken && w.name == name)
    .hitTestable();

Future<void> _openTeams(WidgetTester tester) async {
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
}

void main() {
  setUpWidgetTests();

  testWidgets('forma numarası sayfası temanın dolgulu alanını kullanır', (
    tester,
  ) async {
    await _openTeams(tester);
    await tester.tap(find.text('Kırmızı'));
    await tester.pumpAndSettle();
    await tester.tap(token('Ali'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
    );
    expect(field.autofocus, isTrue);
    expect(field.decoration?.prefixText, '#');
    // Kenarlık temadan gelir (dolgulu, kenarlıksız).
    expect(field.decoration?.border, isNull);
  });
}
