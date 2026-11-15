import 'dart:math';

import '../models/player.dart';
import '../models/team_result.dart';

class TeamBalancer {
  /// Oyuncuları puan toplamı dengeli iki takıma böler: kurallara uyan tüm
  /// dağılımlar içinde puan farkı en küçük olanlardan biri seçilir.
  ///
  /// [random] testlerde sabit sonuç almak içindir. Uygulamada boş bırakılır.
  static TeamResult balance(List<Player> players, {Random? random}) {
    final rng = random ?? Random();

    // 1. En az 2 oyuncu gerekir.
    if (players.length < 2) {
      throw ArgumentError('Takım kurmak için en az 2 oyuncu gerekir.');
    }

    // 2. Takım boyutları: aradaki fark en fazla 1 kişi olur.
    final sizeA = (players.length + 1) ~/ 2;

    // 3. Oyuncular karıştırılır. Böylece eşit derecede dengeli dağılımlar
    // arasından her seferinde başka biri çıkar.
    final shuffled = [...players]..shuffle(rng);

    // 4. En az 2 kaleci varsa puanı en yüksek iki kaleci ayrı takımlara
    // düşer. Fazla kaleciler normal oyuncu gibi dağıtılır.
    final goalkeepers = shuffled.where((p) => p.isGoalkeeper).toList();
    _stableSort(goalkeepers, _byRatingDesc);
    final mustSplit = goalkeepers.length >= 2
        ? {goalkeepers[0], goalkeepers[1]}
        : <Player>{};

    // 5. A takımı, puan farkı en küçük olacak şekilde seçilir.
    final inA = _pickTeamA(shuffled, sizeA, mustSplit, rng);
    final teamA = shuffled.where(inA.contains).toList();
    final teamB = shuffled.where((p) => !inA.contains(p)).toList();

    // 6. Takım içinde kaleci önce, sonra puana göre azalan sıra.
    _stableSort(teamA, _goalkeeperFirstThenRating);
    _stableSort(teamB, _goalkeeperFirstThenRating);

    // 7. Hangi takımın Kırmızı (A) olacağı rastgeledir: oyuncu sayısı
    // tekse fazla oyuncu hep aynı takıma gitmesin.
    return rng.nextBool()
        ? TeamResult(teamA: teamA, teamB: teamB)
        : TeamResult(teamA: teamB, teamB: teamA);
  }

  /// [players] içinden A takımına girecek [sizeA] oyuncuyu seçer; iki
  /// takımın puan farkı mümkün olan en küçük değerde olur. [mustSplit]
  /// boş değilse içindeki iki oyuncudan tam biri A'ya girer.
  ///
  /// Tüm dağılımları tek tek denemek yerine oyuncular sırayla ele alınır
  /// ve her adımda ulaşılabilen durumlar tutulur. Durum: A'ya kaç oyuncu
  /// girdi, puanları toplamı kaç, [mustSplit]'ten kaçı A'da. Aynı duruma
  /// iki yoldan ulaşılırsa biri rastgele tutulur.
  static Set<Player> _pickTeamA(
    List<Player> players,
    int sizeA,
    Set<Player> mustSplit,
    Random rng,
  ) {
    final total = players.fold(0, (sum, p) => sum + p.rating);
    int key(int count, int sum, int split) =>
        (count * (total + 1) + sum) * 3 + split;
    int countOf(int key) => key ~/ 3 ~/ (total + 1);
    int sumOf(int key) => key ~/ 3 % (total + 1);

    // steps[i]: ilk i oyuncudan sonra ulaşılabilen durumlar ve her birine
    // hangi durumdan gelindiği.
    final steps = [
      {key(0, 0, 0): -1},
    ];
    for (final player in players) {
      final next = <int, int>{};
      void reach(int state, int from) {
        if (!next.containsKey(state) || rng.nextBool()) next[state] = from;
      }

      for (final state in steps.last.keys) {
        reach(state, state); // Oyuncu B'ye.
        if (countOf(state) == sizeA) continue;
        final split = state % 3 + (mustSplit.contains(player) ? 1 : 0);
        reach(
          key(countOf(state) + 1, sumOf(state) + player.rating, split),
          state,
        ); // Oyuncu A'ya.
      }
      steps.add(next);
    }

    // Kurallara uyan son durumlardan farkı en küçük olanlar.
    int difference(int state) => (total - 2 * sumOf(state)).abs();
    final valid = steps.last.keys.where(
      (state) =>
          countOf(state) == sizeA && (mustSplit.isEmpty || state % 3 == 1),
    );
    final smallest = valid.map(difference).reduce(min);
    final best = valid.where((s) => difference(s) == smallest).toList();

    // Seçilen durumdan geriye gidilerek A'ya giren oyuncular bulunur.
    var state = best[rng.nextInt(best.length)];
    final inA = <Player>{};
    for (var i = players.length; i > 0; i--) {
      final from = steps[i][state]!;
      if (countOf(from) != countOf(state)) inA.add(players[i - 1]);
      state = from;
    }
    return inA;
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
