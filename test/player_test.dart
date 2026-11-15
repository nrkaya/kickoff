import 'dart:convert';

import 'package:kickoff/models/player.dart';
import 'package:kickoff/services/player_numbers.dart';
import 'package:kickoff/services/player_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('toJson ve fromJson sonrası değerler aynı kalıyor', () {
    const player = Player(
      id: '123',
      name: 'Ahmet',
      rating: 4,
      isGoalkeeper: true,
    );

    final copy = Player.fromJson(player.toJson());

    expect(copy.id, '123');
    expect(copy.name, 'Ahmet');
    expect(copy.rating, 4);
    expect(copy.isGoalkeeper, isTrue);
  });

  test('fromJson rating 0 değerini 1 yapıyor', () {
    final player = Player.fromJson({
      'id': '1',
      'name': 'Ali',
      'rating': 0,
      'isGoalkeeper': false,
    });

    expect(player.rating, 1);
  });

  test('fromJson rating 9 değerini 5 yapıyor', () {
    final player = Player.fromJson({
      'id': '2',
      'name': 'Can',
      'rating': 9,
      'isGoalkeeper': false,
    });

    expect(player.rating, 5);
  });

  test("forma numarası JSON'da saklanıyor, 1–99 arasına sıkışıyor", () {
    const player = Player(id: '1', name: 'Ali', rating: 3, number: 10);
    expect(Player.fromJson(player.toJson()).number, 10);
    expect(
      Player.fromJson({'id': '1', 'name': 'Ali', 'rating': 3, 'number': 150})
          .number,
      99,
    );
    // Eski kayıtta numara yok: 0 (henüz verilmemiş).
    expect(Player.fromJson({'id': '1', 'name': 'Ali', 'rating': 3}).number, 0);
  });

  test('numarası 0 olan oyuncu kaydedilip okununca numarasız kalır, '
      'yüklenirken boş bir numara alır', () async {
    // 0 ve negatif numara "henüz verilmemiş" demektir, 1'e yuvarlanmaz.
    for (final number in [0, -3]) {
      final json = {'id': '1', 'name': 'Ali', 'rating': 3, 'number': number};
      expect(Player.fromJson(json).number, 0, reason: '$number');
    }

    SharedPreferences.setMockInitialValues({});
    await PlayerStorage.savePlayers(const [
      Player(id: 'a', name: 'Ali', rating: 3),
      Player(id: 'b', name: 'Veli', rating: 3),
      Player(id: 'c', name: 'Can', rating: 3, number: 2),
    ]);

    final numbers = [
      for (final player in await PlayerStorage.loadPlayers()) player.number,
    ];
    expect(numbers.toSet(), hasLength(3));
    expect(numbers.every((n) => n >= 1), isTrue);
    expect(numbers.last, 2);
  });

  test('kullanılmayan en küçük numara', () {
    expect(smallestFreeNumber({}), 1);
    expect(smallestFreeNumber({1, 2, 4}), 3);
    expect(smallestFreeNumber({1, 3}, from: 2), 2);
  });

  test(
    "numarasız oyunculara numara verilir: kaleciye 1, diğerlerine 2'den",
    () {
      final players = assignMissingNumbers(const [
        Player(id: 'a', name: 'Ali', rating: 3),
        Player(id: 'b', name: 'Burak', rating: 3, number: 2),
        Player(id: 'c', name: 'Can', rating: 3, isGoalkeeper: true),
        Player(id: 'd', name: 'Deniz', rating: 3),
        Player(id: 'e', name: 'Emre', rating: 3, isGoalkeeper: true),
      ]);

      expect(players.map((p) => p.number), [3, 2, 1, 4, 5]);
    },
  );

  test(
    'eski formatta kayıtlı oyuncular açılışta numara alıp kaydediliyor',
    () async {
      SharedPreferences.setMockInitialValues({
        'players': jsonEncode([
          {'id': 'a', 'name': 'Ali', 'rating': 3, 'isGoalkeeper': false},
          {'id': 'k', 'name': 'Kerem', 'rating': 4, 'isGoalkeeper': true},
        ]),
      });

      final players = await PlayerStorage.loadPlayers();
      expect(players.map((p) => p.number), [2, 1]);

      // Kayıt da güncellendi: bir daha yüklenince aynı numaralar.
      final prefs = await SharedPreferences.getInstance();
      final saved = jsonDecode(prefs.getString('players')!) as List;
      expect(saved.map((p) => p['number']), [2, 1]);
    },
  );

  test('aynı anda yapılan kayıtlar birbirini ezmiyor', () async {
    // Eski kayıt: yüklenince numaralandırılıp yeniden kaydedilir.
    SharedPreferences.setMockInitialValues({
      'players': jsonEncode([
        {'id': 'a', 'name': 'Ali', 'rating': 3},
      ]),
    });
    const newList = [
      Player(id: 'a', name: 'Ali', rating: 3, number: 7),
      Player(id: 'b', name: 'Burak', rating: 4, number: 9),
    ];
    // Uygulamadaki gibi kayıt deposu zaten açık olsun.
    await SharedPreferences.getInstance();

    // Yükleme sürerken yeni liste kaydedilir: eski liste onu ezmemeli.
    await Future.wait([
      PlayerStorage.loadPlayers(),
      PlayerStorage.savePlayers(newList),
    ]);

    final players = await PlayerStorage.loadPlayers();
    expect(players.map((p) => p.name), ['Ali', 'Burak']);
    expect(players.map((p) => p.number), [7, 9]);
  });

  group('bozuk kayıt', () {
    test('bozuk tek kayıt atlanır, diğer oyuncular yüklenir', () async {
      final raw = jsonEncode([
        {'id': 'a', 'name': 'Ali', 'rating': 3, 'number': 5},
        {'id': 'b', 'name': 'Veli', 'number': 6}, // puan yok
        'oyuncu değil',
        {'id': 'c', 'name': 'Can', 'rating': 4, 'number': 7},
      ]);
      SharedPreferences.setMockInitialValues({'players': raw});

      final players = await PlayerStorage.loadPlayers();
      expect(players.map((p) => p.name), ['Ali', 'Can']);

      // Okunamayan kayıt sonraki kaydetmede kaybolmasın diye ham hali
      // ayrı bir anahtarda saklanır.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('players_corrupt'), raw);
    });

    test('liste hiç okunamıyorsa ham hali saklanır', () async {
      SharedPreferences.setMockInitialValues({'players': '[{"id": "a", '});

      expect(await PlayerStorage.loadPlayers(), isEmpty);
      await PlayerStorage.savePlayers(const [
        Player(id: 'x', name: 'Yeni', rating: 3, number: 1),
      ]);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('players_corrupt'), '[{"id": "a", ');
    });

    test('sağlam kayıtta yedek anahtarı oluşmaz', () async {
      SharedPreferences.setMockInitialValues({
        'players': jsonEncode([
          {'id': 'a', 'name': 'Ali', 'rating': 3, 'number': 5},
        ]),
      });
      await PlayerStorage.loadPlayers();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('players_corrupt'), isFalse);
    });
  });
}
