import 'dart:convert';

import 'package:kickoff/models/player.dart';
import 'package:kickoff/screens/home_shell.dart';
import 'package:kickoff/screens/match_setup_screen.dart';
import 'package:kickoff/services/player_storage.dart';
import 'package:kickoff/screens/teams_screen.dart';
import 'package:kickoff/widgets/app_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

String _players(List<String> ids) => jsonEncode([
  for (var i = 0; i < ids.length; i++)
    {'id': ids[i], 'name': ids[i], 'rating': 3, 'number': i + 2},
]);

/// [playerIds] oyuncularının oynadığı maç.
Map<String, dynamic> _match(String id, DateTime date, List<String> playerIds) {
  return {
    'id': id,
    'date': date.toIso8601String(),
    'redScore': 0,
    'blueScore': 0,
    'redOwnGoals': 0,
    'blueOwnGoals': 0,
    'stats': [
      for (final playerId in playerIds)
        {'playerId': playerId, 'playerName': playerId, 'team': 'red'},
    ],
  };
}

Future<void> _open(WidgetTester tester) async {
  useTallScreen(tester);
  await tester.pumpWidget(testApp(const MatchSetupScreen()));
  await tester.pumpAndSettle();
}

void main() {
  setUpWidgetTests();

  testWidgets('arama Türkçe harf farkını gözeterek süzer', (tester) async {
    SharedPreferences.setMockInitialValues({
      'players': _players(['Ali', 'Işık', 'İsmail']),
    });
    await _open(tester);

    await tester.enterText(find.byType(TextField), 'IŞ');
    await tester.pumpAndSettle();

    expect(find.text('Işık'), findsOneWidget);
    expect(find.text('İsmail'), findsNothing);
    expect(find.text('Ali'), findsNothing);
  });

  testWidgets(
    '"Son maçın kadrosu" son maçta oynayan kayıtlı oyuncuları seçer',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'players': _players(['Ali', 'Burak', 'Can', 'Deniz']),
        'matches': jsonEncode([
          _match('eski', DateTime(2026, 10, 1), ['Can', 'Deniz']),
          // "Silinen" artık kayıtlı değil: seçilmez.
          _match('son', DateTime(2026, 10, 31), ['Ali', 'Burak', 'Silinen']),
        ]),
      });
      await _open(tester);
      expect(find.text('0 oyuncu seçildi'), findsOneWidget);

      await tester.tap(find.text('Son maçın kadrosu'));
      await tester.pumpAndSettle();

      expect(find.text('2 oyuncu · 1v1'), findsOneWidget);
      bool isSelected(String name) => find
          .descendant(
            of: find.ancestor(
              of: find.text(name),
              matching: find.byType(AppCard),
            ),
            matching: find.byIcon(Icons.check_circle_rounded),
          )
          .evaluate()
          .isNotEmpty;
      expect(['Ali', 'Burak', 'Can', 'Deniz'].where(isSelected), [
        'Ali',
        'Burak',
      ]);
    },
  );

  testWidgets('takımlar dengelenirken seçim değiştirilemez, basıldığı andaki '
      'kadro kurulur', (tester) async {
    SharedPreferences.setMockInitialValues({
      'players': _players(['Ali', 'Burak']),
    });
    await _open(tester);
    await tester.tap(find.text('Ali'));
    await tester.tap(find.text('Burak'));
    await tester.pump();

    await tester.tap(find.text('TAKIMLARI KUR'));
    await tester.pump(const Duration(milliseconds: 100));
    // "Dengeleniyor…" beklemesinde bir oyuncunun seçimi kaldırılmaya
    // çalışılır.
    await tester.tap(find.text('Burak'), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(TeamsScreen), findsOneWidget);
    expect(find.text('Burak'), findsWidgets);
  });

  testWidgets('seçim başka sekmeye gidip dönünce korunur, silinen oyuncu '
      'seçimden düşer', (tester) async {
    SharedPreferences.setMockInitialValues({
      'players': _players(['Ali', 'Burak', 'Can']),
    });
    useTallScreen(tester);
    await tester.pumpWidget(testApp(const HomeShell()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Maç Kur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ali'));
    await tester.tap(find.text('Burak'));
    await tester.pump();
    expect(find.text('2 oyuncu · 1v1'), findsOneWidget);

    await tester.tap(find.text('İstatistik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Maç Kur'));
    await tester.pumpAndSettle();
    expect(find.text('2 oyuncu · 1v1'), findsOneWidget);

    // Burak başka sekmedeyken silinir.
    await tester.tap(find.text('İstatistik'));
    await tester.pumpAndSettle();
    await PlayerStorage.savePlayers(const [
      Player(id: 'Ali', name: 'Ali', rating: 3, number: 2),
      Player(id: 'Can', name: 'Can', rating: 3, number: 4),
    ]);
    await tester.tap(find.text('Maç Kur'));
    await tester.pumpAndSettle();
    expect(find.text('1 oyuncu seçildi'), findsOneWidget);
  });

  testWidgets('hiç maç yoksa "Son maçın kadrosu" görünmez', (tester) async {
    SharedPreferences.setMockInitialValues({
      'players': _players(['Ali', 'Burak']),
    });
    await _open(tester);

    expect(find.text('Son maçın kadrosu'), findsNothing);
  });
}
