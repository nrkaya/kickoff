import 'dart:math';

import '../models/player.dart';
import '../models/team_result.dart';

class TeamBalancer {
  /// Oyuncuları puan toplamı dengeli iki takıma böler.
  ///
  /// [random] testlerde sabit sonuç almak içindir. Uygulamada boş bırakılır.
  static TeamResult balance(List<Player> players, {Random? random}) {
    final rng = random ?? Random();

    // 1. En az 2 oyuncu gerekir.
    if (players.length < 2) {
      throw ArgumentError('Takım kurmak için en az 2 oyuncu gerekir.');
    }

    // 2. Takım boyutları: aradaki fark en fazla 1 kişi olur.
    final n = players.length;
    final sizeA = (n + 1) ~/ 2;
    final sizeB = n ~/ 2;

    final teamA = <Player>[];
    final teamB = <Player>[];
    final result = TeamResult(teamA: teamA, teamB: teamB);

    // 3. Kalecileri ayır, karıştır, puana göre büyükten küçüğe sırala.
    final goalkeepers = players.where((p) => p.isGoalkeeper).toList()
      ..shuffle(rng);
    _stableSort(goalkeepers, _byRatingDesc);

    final others = players.where((p) => !p.isGoalkeeper).toList();
    if (goalkeepers.length >= 2) {
      teamA.add(goalkeepers[0]);
      teamB.add(goalkeepers[1]);
      // Fazla kaleciler normal oyuncu gibi işleme girer.
      others.addAll(goalkeepers.skip(2));
    } else if (goalkeepers.length == 1) {
      teamA.add(goalkeepers[0]);
    }

    // 4. Kalanları karıştır, sonra stabil sırala. Böylece aynı puanlı
    // oyuncuların sırası her seferinde değişir.
    others.shuffle(rng);
    _stableSort(others, _byRatingDesc);

    // 5. Her oyuncuyu sırayla yerleştir.
    for (final player in others) {
      if (teamA.length == sizeA) {
        teamB.add(player); // A doldu
      } else if (teamB.length == sizeB) {
        teamA.add(player); // B doldu
      } else if (result.totalA < result.totalB) {
        teamA.add(player); // Puanı düşük olan takıma
      } else if (result.totalB < result.totalA) {
        teamB.add(player);
      } else if (teamA.length < teamB.length) {
        teamA.add(player); // Puanlar eşitse oyuncusu az olana
      } else if (teamB.length < teamA.length) {
        teamB.add(player);
      } else if (rng.nextBool()) {
        teamA.add(player); // O da eşitse rastgele
      } else {
        teamB.add(player);
      }
    }

    // 6. Takım içinde kaleci önce, sonra puana göre azalan sıra.
    _stableSort(teamA, _goalkeeperFirstThenRating);
    _stableSort(teamB, _goalkeeperFirstThenRating);

    return result;
  }

  static int _byRatingDesc(Player a, Player b) => b.rating.compareTo(a.rating);

  static int _goalkeeperFirstThenRating(Player a, Player b) {
    if (a.isGoalkeeper != b.isGoalkeeper) {
      return a.isGoalkeeper ? -1 : 1;
    }
    return _byRatingDesc(a, b);
  }

  /// Insertion sort. Dart'ın `sort`'u stabil değildir; bu fonksiyon
  /// eşit elemanların mevcut sırasını korur.
  static void _stableSort(
    List<Player> list,
    int Function(Player a, Player b) compare,
  ) {
    for (var i = 1; i < list.length; i++) {
      final current = list[i];
      var j = i - 1;
      while (j >= 0 && compare(list[j], current) > 0) {
        list[j + 1] = list[j];
        j--;
      }
      list[j + 1] = current;
    }
  }
}
