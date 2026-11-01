import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/models/match.dart';
import 'package:kickoff/models/player.dart';
import 'package:kickoff/screens/players_screen.dart';
import 'package:kickoff/services/player_storage.dart';
import 'package:kickoff/services/stats_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

/// [playerId] / [name] oyuncusunun oynadığı maç.
Match _match(String id, String playerId, String name) => Match(
  id: id,
  date: DateTime(2026, 10, 31),
  redScore: 1,
  blueScore: 0,
  redFormation: '1',
  blueFormation: '1',
  stats: [
    PlayerMatchStat(
      playerId: playerId,
      playerName: name,
      team: 'red',
      goals: 1,
    ),
  ],
);

void main() {
  group('findDeletedPlayerId', () {
    const registered = [Player(id: 'a', name: 'Ali', rating: 3)];

    test('maç geçmişinde aynı isimde silinmiş oyuncu yoksa null', () {
      expect(findDeletedPlayerId('Mert', registered, const []), isNull);
      // Ali kayıtlı: silinmiş sayılmaz.
      expect(
        findDeletedPlayerId('Ali', registered, [_match('m1', 'a', 'Ali')]),
        isNull,
      );
    });

    test('aynı isimdeki silinmiş oyuncunun kimliği; harf farkı önemsiz', () {
      final matches = [_match('m1', 'eski', 'Mert Kaya')];
      expect(findDeletedPlayerId('Mert Kaya', registered, matches), 'eski');
      expect(findDeletedPlayerId('MERT KAYA ', registered, matches), 'eski');
      expect(findDeletedPlayerId('Mert', registered, matches), isNull);
    });

    test('birden fazla silinmiş kimlik varsa en çok maçı olan', () {
      final matches = [
        _match('m1', 'az', 'Mert Kaya'),
        _match('m2', 'cok', 'Mert Kaya'),
        _match('m3', 'cok', 'Mert Kaya'),
      ];
      expect(findDeletedPlayerId('Mert Kaya', registered, matches), 'cok');
    });
  });

  group('Oyuncular ekranında yeni oyuncu', () {
    setUpWidgetTests();

    Future<void> openWithHistory(WidgetTester tester) async {
      useTallScreen(tester);
      SharedPreferences.setMockInitialValues({
        'players': jsonEncode([
          const Player(id: 'a', name: 'Ali', rating: 3, number: 4).toJson(),
        ]),
        'matches': jsonEncode([
          _match('m1', 'eski', 'Mert Kaya').toJson(),
          _match('m2', 'eski', 'Mert Kaya').toJson(),
        ]),
      });
      await tester.pumpWidget(testApp(const PlayersScreen()));
      await tester.pumpAndSettle();
    }

    Future<void> addPlayer(WidgetTester tester, String name) async {
      await tester.tap(find.byTooltip('Oyuncu ekle'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'İsim'), name);
      await tester.tap(find.text('KAYDET'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      '"Birleştir" eski kimlikle kaydeder, istatistikler geri gelir',
      (tester) async {
        await openWithHistory(tester);
        await addPlayer(tester, 'mert kaya');

        expect(
          find.text(
            'Geçmiş maçlarda bu isimde silinmiş bir oyuncu var (2 maç). Eski '
            'istatistikleriyle birleştirilsin mi?',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Birleştir'));
        await tester.pumpAndSettle();

        final players = await PlayerStorage.loadPlayers();
        expect(players.map((p) => p.id), containsAll(['a', 'eski']));
        expect(find.textContaining('2 maç'), findsOneWidget);
      },
    );

    testWidgets('"Yeni oyuncu olarak ekle" yeni kimlik verir', (tester) async {
      await openWithHistory(tester);
      await addPlayer(tester, 'Mert Kaya');
      await tester.tap(find.text('Yeni oyuncu olarak ekle'));
      await tester.pumpAndSettle();

      final players = await PlayerStorage.loadPlayers();
      expect(players, hasLength(2));
      expect(players.map((p) => p.id), isNot(contains('eski')));
    });

    testWidgets('düzenlemede isim değiştirince sorulmaz', (tester) async {
      await openWithHistory(tester);
      await tester.tap(find.text('Ali'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'İsim'),
        'Mert Kaya',
      );
      await tester.tap(find.text('KAYDET'));
      await tester.pumpAndSettle();

      expect(find.text('Birleştir'), findsNothing);
      final players = await PlayerStorage.loadPlayers();
      expect(players.single.id, 'a');
    });
  });
}
