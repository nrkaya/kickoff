import 'dart:convert';

import 'package:kickoff/models/match.dart';
import 'package:kickoff/services/match_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Match sampleMatch({String id = 'm1', DateTime? date}) {
  return Match(
    id: id,
    date: date ?? DateTime(2026, 10, 31, 20, 30),
    redScore: 4,
    blueScore: 3,
    redOwnGoals: 1,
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
    expect(copy.redOwnGoals, 1);
    expect(copy.blueOwnGoals, 0);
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

  test('okunamayan maç kaydının ham hali saklanır', () async {
    SharedPreferences.setMockInitialValues({'matches': '{bozuk'});
    await MatchStorage.loadMatches();
    await MatchStorage.saveMatch(sampleMatch());

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('matches_corrupt'), '{bozuk');
    expect(await MatchStorage.loadMatches(), hasLength(1));
  });

  test('eski kayıtta kendi kalesine goller skordan hesaplanıp bir kez '
      'kaydediliyor', () async {
    final old = sampleMatch().toJson()
      ..remove('redOwnGoals')
      ..remove('blueOwnGoals');
    // Kırmızının golleri skordan fazla: 0'ın altına düşmez.
    final odd = sampleMatch(id: 'm2').toJson()
      ..remove('redOwnGoals')
      ..remove('blueOwnGoals')
      ..['blueScore'] = 1;
    SharedPreferences.setMockInitialValues({
      'matches': jsonEncode([old, odd]),
    });

    final matches = await MatchStorage.loadMatches();
    final m1 = matches.firstWhere((m) => m.id == 'm1');
    final m2 = matches.firstWhere((m) => m.id == 'm2');
    // Mavi 3 = Mehmet'in 2 golü + Kırmızının kendi kalesine 1 golü.
    expect(m1.redOwnGoals, 1);
    // Kırmızı 4, oyuncu golü yok: 4'ü de Mavinin kendi kalesine.
    expect(m1.blueOwnGoals, 4);
    expect(m2.redOwnGoals, 0);

    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString('matches')!) as List<dynamic>;
    for (final item in saved) {
      expect((item as Map<String, dynamic>).containsKey('redOwnGoals'), isTrue);
      expect(item.containsKey('blueOwnGoals'), isTrue);
    }
  });

  test('kayıtlı kendi kalesine goller korunuyor', () async {
    SharedPreferences.setMockInitialValues({});
    await MatchStorage.saveMatch(sampleMatch().copyWith(blueOwnGoals: 2));

    final match = (await MatchStorage.loadMatches()).single;
    expect(match.redOwnGoals, 1);
    expect(match.blueOwnGoals, 2);
  });

  test('aynı anda yapılan değişiklikler birbirini ezmiyor', () async {
    SharedPreferences.setMockInitialValues({});
    await MatchStorage.saveMatches([sampleMatch(id: 'a')]);

    // Beklemeden art arda: biri diğerinin eski listesini yazmamalı.
    await Future.wait([
      MatchStorage.saveMatch(sampleMatch(id: 'b')),
      MatchStorage.deleteMatch('a'),
      MatchStorage.saveMatch(sampleMatch(id: 'c')),
    ]);

    final matches = await MatchStorage.loadMatches();
    expect(matches.map((m) => m.id).toSet(), {'b', 'c'});
  });
}
