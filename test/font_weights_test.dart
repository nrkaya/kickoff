import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/models/match.dart';
import 'package:kickoff/models/player.dart';
import 'package:kickoff/models/team_result.dart';
import 'package:kickoff/screens/home_shell.dart';
import 'package:kickoff/screens/match_detail_screen.dart';
import 'package:kickoff/screens/match_record_screen.dart';
import 'package:kickoff/screens/player_card_sheet.dart';
import 'package:kickoff/screens/player_form_sheet.dart';
import 'package:kickoff/screens/teams_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

/// pubspec.yaml'da gömülü ağırlıklar.
const _embedded = {
  'BarlowCondensed': {600, 700, 800},
  'Inter': {400, 500, 600},
};

const _players = [
  Player(id: 'k', name: 'Kerem', rating: 4, isGoalkeeper: true, number: 1),
  Player(id: 'a', name: 'Ali', rating: 5, number: 10),
  Player(id: 'b', name: 'Burak', rating: 3, number: 9),
  Player(id: 't', name: 'Tolga', rating: 3, isGoalkeeper: true, number: 12),
  Player(id: 'e', name: 'Emre', rating: 4, number: 8),
  Player(id: 's', name: 'Serkan', rating: 2, number: 11),
];

final _match = Match(
  id: 'm1',
  date: DateTime(2026, 10, 31),
  redScore: 2,
  blueScore: 1,
  redFormation: '2',
  blueFormation: '2',
  stats: const [
    PlayerMatchStat(
      playerId: 'k',
      playerName: 'Kerem',
      team: 'red',
      number: 1,
      playedGoalkeeper: true,
      saves: 3,
      goalsConceded: 1,
    ),
    PlayerMatchStat(
      playerId: 'a',
      playerName: 'Ali',
      team: 'red',
      number: 10,
      goals: 2,
      assists: 1,
    ),
    PlayerMatchStat(
      playerId: 't',
      playerName: 'Tolga',
      team: 'blue',
      number: 12,
      playedGoalkeeper: true,
      saves: 2,
      goalsConceded: 2,
    ),
    PlayerMatchStat(
      playerId: 'e',
      playerName: 'Emre',
      team: 'blue',
      number: 8,
      goals: 1,
    ),
  ],
);

/// Ekrandaki metinlerde gömülü olmayan (aile, ağırlık) çiftleri.
Set<String> _missingWeights(WidgetTester tester) {
  final missing = <String>{};
  void visit(InlineSpan span, TextStyle inherited) {
    final style = inherited.merge(span.style);
    if (span is! TextSpan) return;
    final family = style.fontFamily;
    final weight = (style.fontWeight ?? FontWeight.w400).value;
    final allowed = _embedded[family];
    if (allowed != null &&
        (span.text ?? '').trim().isNotEmpty &&
        !allowed.contains(weight)) {
      missing.add('$family w$weight: "${span.text}"');
    }
    for (final child in span.children ?? const <InlineSpan>[]) {
      visit(child, style);
    }
  }

  for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
    visit(rich.text, const TextStyle());
  }
  return missing;
}

void main() {
  setUpWidgetTests();

  testWidgets('ekranlarda sadece gömülü yazı ağırlıkları kullanılır', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'players': jsonEncode([for (final p in _players) p.toJson()]),
      'matches': jsonEncode([_match.toJson()]),
    });
    final missing = <String>{};
    Future<void> check(Widget screen) async {
      await tester.pumpWidget(testApp(screen));
      await tester.pumpAndSettle();
      missing.addAll(_missingWeights(tester));
    }

    // Ana sekmeler (alt gezinme çubuğu dahil).
    await check(const HomeShell());
    for (final tab in ['Maç Kur', 'İstatistik']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      missing.addAll(_missingWeights(tester));
    }
    await tester.tap(find.byIcon(Icons.history_rounded));
    await tester.pumpAndSettle();
    missing.addAll(_missingWeights(tester));

    await check(
      TeamsScreen(
        players: _players,
        result: TeamResult(
          teamA: _players.sublist(0, 3),
          teamB: _players.sublist(3),
        ),
      ),
    );
    await tester.tap(find.text('Kırmızı'));
    await tester.pumpAndSettle();
    missing.addAll(_missingWeights(tester));

    await check(MatchRecordScreen.edit(match: _match));
    await check(MatchDetailScreen(match: _match, playerIds: const {'k', 'a'}));
    await check(PlayerCardPage(player: _players[1], matches: [_match]));

    await check(
      Builder(
        builder: (context) => TextButton(
          onPressed: () =>
              showPlayerFormSheet(context, existingPlayers: _players),
          child: const Text('aç'),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    missing.addAll(_missingWeights(tester));

    expect(missing, isEmpty);
  });
}
