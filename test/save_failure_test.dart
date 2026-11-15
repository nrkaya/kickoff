import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/models/match.dart';
import 'package:kickoff/screens/match_record_screen.dart';
import 'package:kickoff/screens/players_screen.dart';
import 'package:kickoff/widgets/save_guard.dart';

import 'widget_helpers.dart';

final _ali = jsonEncode([
  {'id': 'a', 'name': 'Ali', 'rating': 3, 'number': 5},
]);

void main() {
  setUpWidgetTests();

  testWidgets('maç kaydedilemezse mesaj çıkar, ekran ve girilenler kalır', (
    tester,
  ) async {
    useTallScreen(tester);
    useFailingStore({'flutter.matches'});
    final match = Match(
      id: 'm1',
      date: DateTime(2026, 10, 31),
      redScore: 0,
      blueScore: 0,
      redFormation: '1',
      blueFormation: '1',
      stats: const [
        PlayerMatchStat(playerId: 'a', playerName: 'Ali', team: 'red'),
        PlayerMatchStat(playerId: 'e', playerName: 'Emre', team: 'blue'),
      ],
    );
    await tester.pumpWidget(testApp(MatchRecordScreen.edit(match: match)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Gol artır').first);
    await tester.pump();

    await tester.tap(find.text('KAYDET'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(saveFailedMessage), findsOneWidget);
    expect(find.text('Maç kaydedildi'), findsNothing);
    expect(find.byType(MatchRecordScreen), findsOneWidget);
  });

  testWidgets('oyuncular kaydedilemezse mesaj çıkar, liste kayıttaki haline '
      'döner', (tester) async {
    useTallScreen(tester);
    useFailingStore({'flutter.players'}, {'flutter.players': _ali});
    await tester.pumpWidget(testApp(const PlayersScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Diğer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Örnek oyuncuları ekle'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(saveFailedMessage), findsOneWidget);
    expect(find.text('14 örnek oyuncu eklendi'), findsNothing);
    expect(find.text('Ali'), findsOneWidget);
    expect(find.text('Emre Yıldız'), findsNothing);
  });

  testWidgets('oyuncu silinemezse mesaj çıkar, oyuncu listede kalır', (
    tester,
  ) async {
    useTallScreen(tester);
    useFailingStore({'flutter.players'}, {'flutter.players': _ali});
    await tester.pumpWidget(testApp(const PlayersScreen()));
    await tester.pumpAndSettle();

    await tester.drag(find.text('Ali'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(saveFailedMessage), findsOneWidget);
    expect(find.text('Ali'), findsOneWidget);
  });
}
