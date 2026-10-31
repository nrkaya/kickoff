import '../models/player.dart';

/// [used] içinde olmayan en küçük forma numarası ([from]'dan başlayarak).
/// 1–99 arası doluysa 99.
int smallestFreeNumber(Set<int> used, {int from = 1}) {
  for (var number = from; number <= 99; number++) {
    if (!used.contains(number)) return number;
  }
  return 99;
}

/// Numarası olmayan (eski kayıt) oyunculara sırayla numara verir:
/// kaleciye 1 boşsa 1, diğerlerine 2'den başlayarak ilk boş numara.
List<Player> assignMissingNumbers(List<Player> players) {
  final used = {
    for (final player in players)
      if (player.number > 0) player.number,
  };

  final result = <Player>[];
  for (final player in players) {
    if (player.number > 0) {
      result.add(player);
      continue;
    }
    final number = player.isGoalkeeper && !used.contains(1)
        ? 1
        : smallestFreeNumber(used, from: 2);
    used.add(number);
    result.add(player.copyWith(number: number));
  }
  return result;
}
