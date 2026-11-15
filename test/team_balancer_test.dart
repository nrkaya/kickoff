import 'dart:math';

import 'package:kickoff/models/player.dart';
import 'package:kickoff/models/team_result.dart';
import 'package:kickoff/services/team_balancer.dart';
import 'package:flutter_test/flutter_test.dart';

/// Verilen puanlarla oyuncu listesi üretir. İlk [goalkeepers] oyuncu kalecidir.
List<Player> makePlayers(List<int> ratings, {int goalkeepers = 0}) {
  return [
    for (var i = 0; i < ratings.length; i++)
      Player(
        id: 'p$i',
        name: 'Oyuncu $i',
        rating: ratings[i],
        isGoalkeeper: i < goalkeepers,
      ),
  ];
}

List<String> ids(List<Player> team) => team.map((p) => p.id).toList();

/// Tüm dağılımlar denenerek bulunan en küçük puan farkı. Kurallar: takım
/// boyutları en fazla 1 kişi farklı; 2 ve üzeri kaleci varsa puanı en
/// yüksek iki kaleci ayrı takımlarda.
int bestDifference(List<Player> players) {
  final n = players.length;
  final total = players.fold(0, (sum, p) => sum + p.rating);
  final keepers = [
    for (var i = 0; i < n; i++)
      if (players[i].isGoalkeeper) i,
  ]..sort((a, b) => players[b].rating.compareTo(players[a].rating));
  var best = total;
  for (var mask = 0; mask < (1 << n); mask++) {
    bool inA(int i) => mask & (1 << i) != 0;
    var size = 0, sum = 0;
    for (var i = 0; i < n; i++) {
      if (!inA(i)) continue;
      size++;
      sum += players[i].rating;
    }
    if (size != (n + 1) ~/ 2) continue;
    if (keepers.length >= 2 && inA(keepers[0]) == inA(keepers[1])) continue;
    best = min(best, (total - 2 * sum).abs());
  }
  return best;
}

void main() {
  test('herkes tam bir kez yer alıyor', () {
    final players = makePlayers([5, 4, 4, 3, 3, 3, 2, 2, 1, 1], goalkeepers: 2);

    final result = TeamBalancer.balance(players, random: Random(1));
    final allIds = [...ids(result.teamA), ...ids(result.teamB)];

    expect(allIds.length, 10);
    expect(allIds.toSet().length, 10);
    expect(allIds.toSet(), ids(players).toSet());
  });

  test('takım boyutları dengeli: 10 oyuncuda 5-5, 11 oyuncuda 6-5', () {
    // Puanlar bilerek dengesiz: sadece puana bakılsaydı 1 puanlılar
    // hep aynı takıma yığılırdı.
    final tenPlayers = makePlayers([5, 1, 1, 1, 1, 1, 1, 1, 1, 1]);
    final elevenPlayers = makePlayers([5, 5, 1, 1, 1, 1, 1, 1, 1, 1, 1]);

    for (var seed = 0; seed < 20; seed++) {
      final ten = TeamBalancer.balance(tenPlayers, random: Random(seed));
      expect(ten.teamA.length, 5, reason: 'seed $seed');
      expect(ten.teamB.length, 5, reason: 'seed $seed');

      final eleven = TeamBalancer.balance(elevenPlayers, random: Random(seed));
      expect(
        [eleven.teamA.length, eleven.teamB.length]..sort(),
        [5, 6],
        reason: 'seed $seed',
      );
    }
  });

  test('fazla oyuncu ve tek kaleci hep aynı takıma gitmez', () {
    final players = makePlayers([4, 5, 3, 3, 2, 2, 1], goalkeepers: 1);
    final largerTeams = <String>{};
    final keeperTeams = <String>{};

    for (var seed = 0; seed < 40; seed++) {
      final result = TeamBalancer.balance(players, random: Random(seed));
      largerTeams.add(result.teamA.length > result.teamB.length ? 'A' : 'B');
      keeperTeams.add(result.teamA.any((p) => p.isGoalkeeper) ? 'A' : 'B');
    }

    expect(largerTeams, {'A', 'B'});
    expect(keeperTeams, {'A', 'B'});
  });

  test('puan dengesi: [5,5,4,4,3,3,2,2,1,1] için fark en fazla 1', () {
    final players = makePlayers([5, 5, 4, 4, 3, 3, 2, 2, 1, 1]);

    for (var seed = 0; seed < 20; seed++) {
      final result = TeamBalancer.balance(players, random: Random(seed));
      expect(result.difference, lessThanOrEqualTo(1), reason: 'seed $seed');
    }
  });

  test('puan farkı mümkün olan en küçük değerde', () {
    final rng = Random(7);
    for (var trial = 0; trial < 500; trial++) {
      final count = 4 + rng.nextInt(9); // 4–12 oyuncu
      final players = makePlayers([
        for (var i = 0; i < count; i++) 1 + rng.nextInt(5),
      ], goalkeepers: rng.nextInt(4));

      final result = TeamBalancer.balance(players, random: rng);
      expect(
        result.difference,
        bestDifference(players),
        reason: '${players.map((p) => '${p.rating}${p.isGoalkeeper ? 'K' : ''}')}',
      );
      // Takım boyutları ve kaleci kuralı bozulmaz.
      expect((result.teamA.length - result.teamB.length).abs(), count % 2);
      if (players.where((p) => p.isGoalkeeper).length >= 2) {
        expect(result.teamA.any((p) => p.isGoalkeeper), isTrue);
        expect(result.teamB.any((p) => p.isGoalkeeper), isTrue);
      }
    }
  });

  test('kalabalık kadroda da hızlı ve dengeli', () {
    final rng = Random(3);
    final players = makePlayers([
      for (var i = 0; i < 40; i++) 1 + rng.nextInt(5),
    ], goalkeepers: 4);

    final watch = Stopwatch()..start();
    final result = TeamBalancer.balance(players, random: rng);
    expect(watch.elapsedMilliseconds, lessThan(1000));

    expect(result.teamA.length, 20);
    expect(result.teamB.length, 20);
    expect(result.difference, lessThanOrEqualTo(1));
  });

  test('2 kaleci varsa her takımda bir kaleci var', () {
    final players = makePlayers([5, 2, 4, 4, 3, 3, 2, 2, 1, 1], goalkeepers: 2);

    for (var seed = 0; seed < 20; seed++) {
      final result = TeamBalancer.balance(players, random: Random(seed));
      expect(
        result.teamA.where((p) => p.isGoalkeeper).length,
        1,
        reason: 'seed $seed',
      );
      expect(
        result.teamB.where((p) => p.isGoalkeeper).length,
        1,
        reason: 'seed $seed',
      );
    }
  });

  test('tek kaleci varsa hata yok, kaleci bir takımda', () {
    final players = makePlayers([4, 5, 3, 3, 2, 2, 1], goalkeepers: 1);

    final result = TeamBalancer.balance(players, random: Random(1));
    final goalkeepers = [
      ...result.teamA,
      ...result.teamB,
    ].where((p) => p.isGoalkeeper);

    expect(goalkeepers.length, 1);
    expect(goalkeepers.single.id, 'p0');
  });

  test('2\'den az oyuncu varsa ArgumentError fırlatıyor', () {
    expect(() => TeamBalancer.balance([]), throwsArgumentError);
    expect(
      () => TeamBalancer.balance(makePlayers([3])),
      throwsArgumentError,
    );
  });

  test('farklı seed\'lerle farklı kadro çıkıyor, fark en fazla 1', () {
    final players = makePlayers(List.filled(10, 3));
    final lineups = <String>{};

    for (var seed = 0; seed < 20; seed++) {
      final result = TeamBalancer.balance(players, random: Random(seed));
      expect(result.difference, lessThanOrEqualTo(1), reason: 'seed $seed');
      lineups.add((ids(result.teamA)..sort()).join(','));
    }

    expect(lineups.length, greaterThan(1));
  });

  test('aynı seed iki kez çalıştırılınca aynı sonuç çıkıyor', () {
    final players = makePlayers([5, 4, 4, 3, 3, 3, 2, 2, 1, 1], goalkeepers: 2);

    final first = TeamBalancer.balance(players, random: Random(42));
    final second = TeamBalancer.balance(players, random: Random(42));

    expect(ids(first.teamA), ids(second.teamA));
    expect(ids(first.teamB), ids(second.teamB));
  });

  test('takım içinde kaleci önce, sonra puana göre azalan sırada', () {
    // 3 kaleci: puanı 1 olan üçüncü kaleci normal oyuncu gibi dağıtılır,
    // ama takımında yine en üstte durmalı.
    final players = makePlayers([5, 4, 1, 2, 5, 3, 3, 2, 4, 1], goalkeepers: 3);

    for (var seed = 0; seed < 20; seed++) {
      final result = TeamBalancer.balance(players, random: Random(seed));
      for (final team in [result.teamA, result.teamB]) {
        final goalkeeperCount = team.where((p) => p.isGoalkeeper).length;
        final goalkeepersOnTop = team.take(goalkeeperCount);
        expect(
          goalkeepersOnTop.every((p) => p.isGoalkeeper),
          isTrue,
          reason: 'seed $seed',
        );

        final ratings = team.skip(goalkeeperCount).map((p) => p.rating).toList();
        final sorted = [...ratings]..sort((a, b) => b.compareTo(a));
        expect(ratings, sorted, reason: 'seed $seed');
      }
    }
  });

  test('TeamResult toplamları ve farkı doğru hesaplıyor', () {
    final players = makePlayers([5, 4, 1]);
    final result = TeamResult(
      teamA: [players[0], players[2]],
      teamB: [players[1]],
    );

    expect(result.totalA, 6);
    expect(result.totalB, 4);
    expect(result.difference, 2);
  });
}
