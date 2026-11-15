import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/models/formation.dart';
import 'package:kickoff/models/player.dart';
import 'package:kickoff/models/team_result.dart';
import 'package:kickoff/screens/match_setup_screen.dart';
import 'package:kickoff/screens/teams_screen.dart';
import 'package:kickoff/services/lineup_storage.dart';
import 'package:kickoff/services/match_storage.dart';
import 'package:kickoff/services/player_storage.dart';
import 'package:kickoff/widgets/player_token.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

const _red = [
  Player(id: 'k', name: 'Kerem', rating: 3, isGoalkeeper: true, number: 1),
  Player(id: 'a', name: 'Ali', rating: 5, number: 10),
  Player(id: 'b', name: 'Burak', rating: 2, number: 9),
  Player(id: 'c', name: 'Can', rating: 1, number: 4),
];
const _blue = [
  Player(id: 't', name: 'Tolga', rating: 3, isGoalkeeper: true, number: 12),
  Player(id: 'e', name: 'Emre', rating: 4, number: 8),
  Player(id: 's', name: 'Serkan', rating: 3, number: 11),
  Player(id: 'd', name: 'Deniz', rating: 1, number: 6),
];
const _all = [..._red, ..._blue];

Future<SavedLineup?> _load([List<Player> players = _all]) =>
    LineupStorage.load(players);

void main() {
  group('LineupStorage', () {
    test('kayıt yoksa null', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await _load(), isNull);
    });

    test('kaydedilen kadro diziliş, yerleşim, kaleci ve numaralarıyla geri '
        'gelir', () async {
      SharedPreferences.setMockInitialValues({});
      final red = TeamSquad(_red)
        ..applyFormation(const Formation([2, 1]))
        ..makeGoalkeeper(_red[1])
        ..playerPositions['b'] = const Offset(0.3, 0.7)
        ..jerseyNumbers['c'] = 77;
      final blue = TeamSquad(_blue);

      await LineupStorage.save(
        SavedLineup(
          red: red,
          blue: blue,
          savedMatchId: 'm1',
          lineupChanged: true,
        ),
      );
      final loaded = (await _load())!;

      expect(loaded.savedMatchId, 'm1');
      expect(loaded.lineupChanged, isTrue);
      expect(loaded.red.players, red.players);
      expect(loaded.red.lineup.goalkeeper, _red[1]);
      expect(loaded.red.lineup.isStandInGoalkeeper, isFalse);
      expect(loaded.red.lineup.fieldPlayers, red.lineup.fieldPlayers);
      expect(loaded.red.formation, const Formation([2, 1]));
      expect(loaded.red.playerPositions, red.playerPositions);
      expect(loaded.red.jerseyNumbers, red.jerseyNumbers);
      expect(loaded.blue.players, blue.players);
      expect(loaded.blue.formation, blue.formation);
      expect(loaded.blue.playerPositions, blue.playerPositions);
    });

    test(
      'kadrodaki bir oyuncu silinmişse kadro geçersizdir ve silinir',
      () async {
        SharedPreferences.setMockInitialValues({});
        await LineupStorage.save(
          SavedLineup(red: TeamSquad(_red), blue: TeamSquad(_blue)),
        );

        final withoutAli = _all.where((p) => p.id != 'a').toList();
        expect(await _load(withoutAli), isNull);
        // Sonradan aynı oyuncu geri gelse de eski kadro dönmez.
        expect(await _load(), isNull);
      },
    );

    test('bozuk kayıtta null, çökme yok', () async {
      for (final raw in [
        '{bozuk',
        '[]',
        '{"red": 5}',
        jsonEncode({
          'red': {'players': <String>[]},
          'blue': {'players': <String>[]},
        }),
      ]) {
        SharedPreferences.setMockInitialValues({'lineup': raw});
        expect(await _load(), isNull, reason: raw);
      }
    });

    test('clear kaydı siler', () async {
      SharedPreferences.setMockInitialValues({});
      await LineupStorage.save(
        SavedLineup(red: TeamSquad(_red), blue: TeamSquad(_blue)),
      );
      await LineupStorage.clear();
      expect(await _load(), isNull);
    });
  });

  group('ekranlar', () {
    setUpWidgetTests();

    Finder token(String name) => find
        .byWidgetPredicate((w) => w is PlayerToken && w.name == name)
        .hitTestable();

    Future<void> openSetup(WidgetTester tester) async {
      useTallScreen(tester);
      await tester.pumpWidget(testApp(const MatchSetupScreen()));
      await tester.pumpAndSettle();
    }

    testWidgets('Takımlar ekranı kadroyu ve değişiklikleri kaydeder', (
      tester,
    ) async {
      useTallScreen(tester);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        testApp(
          TeamsScreen(
            players: _all,
            result: const TeamResult(teamA: _red, teamB: _blue),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect((await _load())!.red.formation.name, '1-1-1');

      await tester.tap(find.text('Kırmızı'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2-1'));
      await tester.pumpAndSettle();
      expect((await _load())!.red.formation.name, '2-1');

      // Ali kaleye geçer.
      await tester.tap(token('Ali'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bu maçta kaleci yap'));
      await tester.pumpAndSettle();
      expect((await _load())!.red.lineup.goalkeeper.id, 'a');
    });

    testWidgets('uygulama kapanıp açılınca Maç Kur kurulu takımları gösterir, '
        'dokununca aynı kadro açılır', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await PlayerStorage.savePlayers(_all);
      await LineupStorage.save(
        SavedLineup(
          red: TeamSquad(_red)..makeGoalkeeper(_red[1]),
          blue: TeamSquad(_blue),
        ),
      );

      await openSetup(tester);
      expect(find.text('Kurulu takımlar var'), findsOneWidget);
      expect(find.text('4v4 · devam etmek için dokun'), findsOneWidget);

      await tester.tap(find.text('Kurulu takımlar var'));
      await tester.pumpAndSettle();
      expect(find.byType(TeamsScreen), findsOneWidget);
      expect(find.text('MAÇI KAYDET'), findsOneWidget);
      await tester.tap(find.text('Kırmızı'));
      await tester.pumpAndSettle();
      expect(tester.widget<PlayerToken>(token('Ali')).isGoalkeeper, isTrue);
      expect(token('Emre'), findsNothing);
    });

    testWidgets('kurulu takım yokken ya da silinince şerit görünmez', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await PlayerStorage.savePlayers(_all);
      await openSetup(tester);
      expect(find.text('Kurulu takımlar var'), findsNothing);

      await LineupStorage.save(
        SavedLineup(red: TeamSquad(_red), blue: TeamSquad(_blue)),
      );
      await tester.pumpWidget(const SizedBox());
      await openSetup(tester);
      expect(find.text('Kurulu takımlar var'), findsOneWidget);

      await tester.tap(find.byTooltip('Kurulu takımları sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
      expect(find.text('Kurulu takımlar var'), findsNothing);
      expect(await _load(), isNull);
    });

    testWidgets('maç kaydedilip Takımlar ekranından çıkılınca kurulu takım '
        'kalmaz; kaydedilmeden çıkılınca kalır', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await PlayerStorage.savePlayers(_all);
      await LineupStorage.save(
        SavedLineup(red: TeamSquad(_red), blue: TeamSquad(_blue)),
      );
      await openSetup(tester);

      // Kaydetmeden çık: takımlar duruyor.
      await tester.tap(find.text('Kurulu takımlar var'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Kurulu takımlar var'), findsOneWidget);

      // Maçı kaydet, sonra çık.
      await tester.tap(find.text('Kurulu takımlar var'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MAÇI KAYDET'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Gol artır').first);
      await tester.pump();
      await tester.tap(find.text('KAYDET'));
      await tester.pumpAndSettle();
      // Uygulama bu anda kapansa maç kaydıyla birlikte geri gelir.
      expect((await _load())!.savedMatchId, isNotNull);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Kurulu takımlar var'), findsNothing);
      expect(await _load(), isNull);
      expect(await MatchStorage.loadMatches(), hasLength(1));
    });

    testWidgets('kayıtlı maçı olan kurulu takım "Maçı Düzenle" ile açılır', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await PlayerStorage.savePlayers(_all);
      // Önce maç kaydedilir, uygulama Takımlar ekranı açıkken kapanır.
      useTallScreen(tester);
      await tester.pumpWidget(
        testApp(
          TeamsScreen(
            players: _all,
            result: const TeamResult(teamA: _red, teamB: _blue),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('MAÇI KAYDET'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Gol artır').first);
      await tester.pump();
      await tester.tap(find.text('KAYDET'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());

      await openSetup(tester);
      await tester.tap(find.text('Kurulu takımlar var'));
      await tester.pumpAndSettle();
      expect(find.text('MAÇI DÜZENLE'), findsOneWidget);
    });

    testWidgets('kurulu takım varken yeniden kurmadan önce onay sorulur', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await PlayerStorage.savePlayers(_all);
      await LineupStorage.save(
        SavedLineup(red: TeamSquad(_red), blue: TeamSquad(_blue)),
      );
      await openSetup(tester);
      await tester.tap(find.text('Tümünü Seç'));
      await tester.pump();

      await tester.tap(find.text('TAKIMLARI KUR'));
      await tester.pumpAndSettle();
      expect(find.text('Takımlar yeniden kurulsun mu?'), findsOneWidget);
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(find.byType(TeamsScreen), findsNothing);

      await tester.tap(find.text('TAKIMLARI KUR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yeniden Kur'));
      await tester.pumpAndSettle();
      expect(find.byType(TeamsScreen), findsOneWidget);
    });
  });
}
