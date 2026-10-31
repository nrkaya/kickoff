import 'dart:convert';

import 'package:denk/models/match.dart';
import 'package:denk/services/match_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Match sampleMatch({String id = 'm1', DateTime? date}) {
  return Match(
    id: id,
    date: date ?? DateTime(2026, 10, 31, 20, 30),
    redScore: 4,
    blueScore: 3,
    redFormation: '2-3-1',
    blueFormation: '3-2-1',
    stats: const [
      PlayerMatchStat(
        playerId: 'p1',
        playerName: 'Ahmet',
        team: PlayerMatchStat.red,
        playedGoalkeeper: true,
        saves: 5,
        goalsConceded: 3,
      ),
      PlayerMatchStat(
        playerId: 'p2',
        playerName: 'Mehmet',
        team: PlayerMatchStat.blue,
        number: 10,
        goals: 2,
        assists: 1,
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('toJson ve fromJson sonrası değerler aynı kalıyor', () {
    final match = sampleMatch();

    // Gerçek kayıttaki gibi önce metne çevrilip geri okunur.
    final copy = Match.fromJson(
      jsonDecode(jsonEncode(match.toJson())) as Map<String, dynamic>,
    );

    expect(copy.id, 'm1');
    expect(copy.date, DateTime(2026, 10, 31, 20, 30));
    expect(copy.redScore, 4);
    expect(copy.blueScore, 3);
    expect(copy.redFormation, '2-3-1');
    expect(copy.blueFormation, '3-2-1');
    expect(copy.stats, hasLength(2));

    final keeper = copy.stats[0];
    expect(keeper.playerId, 'p1');
    expect(keeper.playerName, 'Ahmet');
    expect(keeper.team, PlayerMatchStat.red);
    expect(keeper.playedGoalkeeper, isTrue);
    expect(keeper.saves, 5);
    expect(keeper.goalsConceded, 3);

    final striker = copy.stats[1];
    expect(striker.team, PlayerMatchStat.blue);
    expect(striker.playedGoalkeeper, isFalse);
    expect(striker.goals, 2);
    expect(striker.assists, 1);
    expect(striker.number, 10);
    // Numarasız eski kayıt: 0.
    expect(keeper.number, 0);
  });

  test('eksik veya bozuk alanlarda 0 kullanılıyor, çökmüyor', () {
    final match = Match.fromJson({
      'id': 'm2',
      'date': 'bozuk tarih',
      'redScore': 'üç',
      'stats': [
        {'playerId': 'p1', 'goals': null, 'assists': 2.0, 'saves': -4},
        'bozuk satır',
      ],
    });

    expect(match.redScore, 0);
    expect(match.blueScore, 0);
    expect(match.redFormation, '');
    expect(match.stats, hasLength(1));
    expect(match.stats.single.goals, 0);
    expect(match.stats.single.assists, 2);
    expect(match.stats.single.saves, 0);
    expect(match.stats.single.goalsConceded, 0);
    expect(match.stats.single.playedGoalkeeper, isFalse);
  });

  test('copyWith sadece verilen alanları değiştiriyor', () {
    final match = sampleMatch().copyWith(redScore: 5);
    expect(match.redScore, 5);
    expect(match.blueScore, 3);

    final stat = match.stats[1].copyWith(goals: 3);
    expect(stat.goals, 3);
    expect(stat.assists, 1);
  });

  test('kayıt: maçlar yeniden eskiye sıralı dönüyor', () async {
    SharedPreferences.setMockInitialValues({});
    await MatchStorage.saveMatches([
      sampleMatch(id: 'eski', date: DateTime(2026, 9, 1)),
      sampleMatch(id: 'yeni', date: DateTime(2026, 10, 31)),
      sampleMatch(id: 'orta', date: DateTime(2026, 10, 1)),
    ]);

    final matches = await MatchStorage.loadMatches();
    expect(matches.map((m) => m.id), ['yeni', 'orta', 'eski']);
  });

  test('kayıt yoksa ya da bozuksa boş liste', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await MatchStorage.loadMatches(), isEmpty);

    SharedPreferences.setMockInitialValues({'matches': '{bozuk'});
    expect(await MatchStorage.loadMatches(), isEmpty);
  });

  test(
    'oyuncunun istatistikleri bütün maçlardan silinir, skor değişmez',
    () async {
      SharedPreferences.setMockInitialValues({});
      await MatchStorage.saveMatches([
        sampleMatch(id: 'a', date: DateTime(2026, 10, 1)),
        sampleMatch(id: 'b', date: DateTime(2026, 10, 2)),
      ]);

      await MatchStorage.removePlayerStats('p2');

      final matches = await MatchStorage.loadMatches();
      for (final match in matches) {
        expect(match.stats.map((s) => s.playerId), ['p1']);
        expect([match.redScore, match.blueScore], [4, 3]);
      }
    },
  );

  test('aynı anda yapılan değişiklikler birbirini ezmiyor', () async {
    SharedPreferences.setMockInitialValues({});
    await MatchStorage.saveMatches([sampleMatch(id: 'a')]);

    // Beklemeden art arda: biri diğerinin eski listesini yazmamalı.
    await Future.wait([
      MatchStorage.removePlayerStats('p1'),
      MatchStorage.saveMatch(sampleMatch(id: 'b')),
      MatchStorage.removePlayerStats('p2'),
    ]);

    final matches = await MatchStorage.loadMatches();
    expect(matches.map((m) => m.id).toSet(), {'a', 'b'});
    expect(matches.firstWhere((m) => m.id == 'a').stats, isEmpty);
  });
}
