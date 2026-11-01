import 'dart:convert';

import 'package:kickoff/screens/player_card_sheet.dart';
import 'package:kickoff/screens/stats_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

void main() {
  setUpWidgetTests();

  testWidgets('kürsüdeki oyuncuya dokununca oyuncu kartı açılır', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'players': jsonEncode([
        {'id': 'a', 'name': 'Ali', 'rating': 3, 'number': 10},
        {'id': 'v', 'name': 'Veli', 'rating': 3, 'number': 7},
      ]),
      'matches': jsonEncode([
        {
          'id': 'm1',
          'date': DateTime(2026, 10, 31).toIso8601String(),
          'redScore': 2,
          'blueScore': 1,
          'redOwnGoals': 0,
          'blueOwnGoals': 0,
          'stats': [
            {'playerId': 'a', 'playerName': 'Ali', 'team': 'red', 'goals': 2},
            {'playerId': 'v', 'playerName': 'Veli', 'team': 'blue', 'goals': 1},
          ],
        },
      ]),
    });
    await tester.pumpWidget(testApp(const StatsScreen()));
    await tester.pumpAndSettle();

    // İkisi de kürsüde (gol > 0); sıralama listesinde satırları yok.
    await tester.tap(find.text('Ali'));
    await tester.pumpAndSettle();

    expect(find.byType(PlayerCardPage), findsOneWidget);
  });
}
