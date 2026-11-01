import '../models/player.dart';
import '../services/player_numbers.dart';
import '../utils/turkish.dart';

/// Örnek kadro: 14 oyuncu (2 kaleci, 12 saha oyuncusu). İsimlerdeki Türkçe
/// harfler sıralama ve aramayı denemek için bilerek seçildi. Kimlikler
/// eklenirken yeniden verilir (bkz. [samplePlayersToAdd]).
const samplePlayers = [
  Player(
    id: 'ornek-01',
    name: 'Emre Yıldız',
    number: 1,
    rating: 4,
    isGoalkeeper: true,
  ),
  Player(
    id: 'ornek-02',
    name: 'Burak Aydın',
    number: 23,
    rating: 3,
    isGoalkeeper: true,
  ),
  Player(id: 'ornek-03', name: 'Mert Kaya', number: 10, rating: 5),
  Player(id: 'ornek-04', name: 'Can Öztürk', number: 7, rating: 5),
  Player(id: 'ornek-05', name: 'Oğuz Şahin', number: 9, rating: 4),
  Player(id: 'ornek-06', name: 'İsmail Çakır', number: 8, rating: 4),
  Player(id: 'ornek-07', name: 'Kerem Arslan', number: 11, rating: 4),
  Player(id: 'ornek-08', name: 'Şükrü Doğan', number: 6, rating: 3),
  Player(id: 'ornek-09', name: 'Ahmet Koç', number: 4, rating: 3),
  Player(id: 'ornek-10', name: 'Çağrı Kurt', number: 5, rating: 3),
  Player(id: 'ornek-11', name: 'Yusuf Polat', number: 14, rating: 2),
  Player(id: 'ornek-12', name: 'Gökhan Erdem', number: 3, rating: 2),
  Player(id: 'ornek-13', name: 'Ümit Aksoy', number: 17, rating: 2),
  Player(id: 'ornek-14', name: 'Barış Özdemir', number: 2, rating: 1),
];

/// [existing] listesinde aynı isimde (büyük/küçük ve Türkçe harf farkı
/// gözetmeden) oyuncu olmayan örnek oyuncular, her biri yeni bir kimlikle.
/// Böylece silinip yeniden eklenen örnek oyuncu eski maç kayıtlarıyla
/// karışmaz. Numarası listede kullanılan örnek oyuncu 1–99 arasındaki ilk
/// boş numarayı alır.
List<Player> samplePlayersToAdd(List<Player> existing) {
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final toAdd = [
    for (final (index, sample) in samplePlayers.indexed)
      if (!existing.any((p) => isSameName(p.name, sample.name)))
        sample.copyWith(id: '${stamp}_$index'),
  ];
  final existingNumbers = {for (final p in existing) p.number};
  // Boş numara, eklenecek diğer örnek oyuncuların numaralarına da denk
  // gelmesin.
  final used = {...existingNumbers, for (final p in toAdd) p.number};
  return [
    for (final player in toAdd)
      if (existingNumbers.contains(player.number))
        player.copyWith(number: _takeFreeNumber(used))
      else
        player,
  ];
}

int _takeFreeNumber(Set<int> used) {
  final number = smallestFreeNumber(used);
  used.add(number);
  return number;
}
