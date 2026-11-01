import 'dart:convert';

import 'package:kickoff/models/match.dart';
import 'package:kickoff/screens/match_detail_screen.dart';
import 'package:kickoff/screens/match_record_screen.dart';
import 'package:kickoff/screens/players_screen.dart';
import 'package:kickoff/services/match_storage.dart';
import 'package:kickoff/widgets/counter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

/// Kırmızı 1 – Mavi 3. Mavinin 2 golü Mehmet'in, 1 golü Kırmızının kendi
/// kalesine attığı gol. Eski kayıt biçimi: kendi kalesine goller yok.
final _oldMatchJson = {
  'id': 'm1',
  'date': DateTime(2026, 10, 31, 20).toIso8601String(),
  'redScore': 1,
  'blueScore': 3,
  'redFormation': '1',
  'blueFormation': '1',
  'stats': [
    {'playerId': 'p1', 'playerName': 'Ahmet', 'team': 'red', 'goals': 1},
    {'playerId': 'p2', 'playerName': 'Mehmet', 'team': 'blue', 'goals': 2},
  ],
};

/// Kendi kalesine gol sayaçlarının değeri: [Kırmızı, Mavi].
List<int> _ownGoalCounters(WidgetTester tester) => [
  for (final counter in tester.widgetList<Counter>(find.byType(Counter)))
    if (counter.label == 'Kendi kalesine') counter.value,
];

void main() {
  setUpWidgetTests();

  testWidgets(
    'golü olan oyuncu silinince maç düzenlemede kendi kalesine gol değişmez',
    (tester) async {
      useTallScreen(tester);
      SharedPreferences.setMockInitialValues({
        'players': jsonEncode([
          {'id': 'p1', 'name': 'Ahmet', 'rating': 3, 'number': 7},
          {'id': 'p2', 'name': 'Mehmet', 'rating': 3, 'number': 10},
        ]),
        'matches': jsonEncode([_oldMatchJson]),
      });

      // Oyuncular ekranında Mehmet'i sola kaydırıp sil.
      await tester.pumpWidget(testApp(const PlayersScreen()));
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Mehmet')),
      );
      await gesture.moveBy(const Offset(-40, 0));
      await gesture.moveBy(const Offset(-400, 0));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Oyuncu listeden ve istatistik tablolarından kaldırılacak. '
          'Maç geçmişinde ismi görünmeye devam edecek.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Sil'));
      await tester.pumpAndSettle();
      expect(find.text('Mehmet'), findsNothing);

      // Geri Al süresi dolsun, ekran kapansın.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();

      final match = (await MatchStorage.loadMatches()).single;
      expect(match.stats.map((s) => s.playerName), ['Ahmet', 'Mehmet']);

      await tester.pumpWidget(testApp(MatchRecordScreen.edit(match: match)));
      await tester.pumpAndSettle();
      expect(_ownGoalCounters(tester), [1, 0]);
    },
  );

  group('silinmiş oyuncu maç geçmişinde', () {
    final match = Match.fromJson({..._oldMatchJson, 'redOwnGoals': 1});

    testWidgets('maç detayında soluk ve "(silindi)" etiketiyle görünür', (
      tester,
    ) async {
      useTallScreen(tester);
      await tester.pumpWidget(
        testApp(MatchDetailScreen(match: match, playerIds: const {'p1'})),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mehmet'), findsOneWidget);
      expect(find.text('(silindi)'), findsOneWidget);
    });

    testWidgets('düzenleme ekranında sayaçları kilitli', (tester) async {
      useTallScreen(tester);
      await tester.pumpWidget(
        testApp(MatchRecordScreen.edit(match: match, deletedPlayerIds: {'p2'})),
      );
      await tester.pumpAndSettle();

      expect(find.text('(silindi)'), findsOneWidget);
      // Mehmet'in gol ve asist sayaçları kilitli; Ahmet'inkiler ve kendi
      // kalesine gol sayaçları açık.
      final counters = tester.widgetList<Counter>(find.byType(Counter));
      expect(counters.where((c) => !c.enabled), hasLength(2));
      expect(counters.where((c) => c.enabled), hasLength(4));
      // Kilitli sayaçta + ve − ikisi de pasif.
      final mehmetGoal = find.ancestor(
        of: find.byTooltip('Gol artır').last,
        matching: find.byType(IconButton),
      );
      expect(tester.widget<IconButton>(mehmetGoal).onPressed, isNull);
    });
  });
}
