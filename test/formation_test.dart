import 'package:kickoff/models/formation.dart';
import 'package:kickoff/models/player.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> names(List<Formation> formations) =>
    formations.map((f) => f.name).toList();

void main() {
  test('her dizilişte konum sayısı oyuncu sayısına eşit, koordinatlar 0–1 arasında', () {
    for (var fieldPlayers = 0; fieldPlayers <= 15; fieldPlayers++) {
      final presets = Formation.presetsFor(fieldPlayers);
      expect(presets, isNotEmpty, reason: '$fieldPlayers saha oyuncusu');

      for (final formation in presets) {
        final reason = '${formation.name} ($fieldPlayers saha oyuncusu)';
        expect(formation.playerCount, fieldPlayers, reason: reason);

        final spots = positions(formation);
        // Kaleci de dahil: takımdaki oyuncu sayısı kadar konum.
        expect(spots.length, fieldPlayers + 1, reason: reason);
        for (final spot in spots) {
          expect(spot.dx, inInclusiveRange(0, 1), reason: reason);
          expect(spot.dy, inInclusiveRange(0, 1), reason: reason);
        }
      }
    }
  });

  test('plandaki hazır dizilişler', () {
    expect(names(Formation.presetsFor(3)), ['1-1-1', '2-1', '1-2']);
    expect(names(Formation.presetsFor(6)), ['2-3-1', '3-2-1', '2-2-2', '3-3']);
    expect(names(Formation.presetsFor(8)), ['3-3-2', '3-4-1', '4-3-1']);
    expect(names(Formation.presetsFor(9)), ['4-4-1', '4-3-2', '3-4-2']);
    // 9'dan fazlası son sıraya eklenir.
    expect(names(Formation.presetsFor(11)), ['4-4-3', '4-3-4', '3-4-4']);
  });

  test('listede olmayan sayılar 3 sıraya bölünür, boş sıra atlanır', () {
    expect(names(Formation.presetsFor(2)), ['1-1']);
    expect(names(Formation.presetsFor(1)), ['1']);
    expect(Formation.presetsFor(0).single.rows, isEmpty);
  });

  test(
    'konumlar: kaleci altta ortada, sıralar 0.30–0.85, oyuncular 0.15–0.85',
    () {
      final spots = positions(const Formation([2, 3, 1]));

      expect(spots.first, const Offset(0.5, 0.06));
      // Savunma (2 kişi)
      expect(spots[1], const Offset(0.15, 0.30));
      expect(spots[2], const Offset(0.85, 0.30));
      // Orta saha (3 kişi)
      expect(spots[3].dy, closeTo(0.575, 1e-9));
      expect(spots[4].dx, closeTo(0.5, 1e-9));
      // Hücum (tek kişi ortada)
      expect(spots[6], const Offset(0.5, 0.85));
    },
  );

  test('kalecinin önündeki oyuncu adını kapatacak kadar yakın değil', () {
    // Tam sahada rozet ve altındaki ad yaklaşık 0.24 yarı saha boyu yer
    // tutar; kaleciyle aynı hizadaki oyuncu en az bu kadar önde olmalı.
    for (var fieldPlayers = 1; fieldPlayers <= 15; fieldPlayers++) {
      for (final formation in Formation.presetsFor(fieldPlayers)) {
        final spots = positions(formation);
        final keeper = spots.first;
        for (final spot in spots.skip(1)) {
          if ((spot.dx - keeper.dx).abs() < 0.2) {
            expect(
              spot.dy - keeper.dy,
              greaterThanOrEqualTo(0.24 - 1e-9),
              reason: formation.name,
            );
          }
        }
      }
    }
  });

  group('kaleci seçimi', () {
    const keeperA = Player(
      id: 'k1',
      name: 'Kaleci A',
      rating: 4,
      isGoalkeeper: true,
    );
    const keeperB = Player(
      id: 'k2',
      name: 'Kaleci B',
      rating: 2,
      isGoalkeeper: true,
    );
    const strong = Player(id: 's', name: 'Güçlü', rating: 5);
    const weak = Player(id: 'w', name: 'Zayıf', rating: 1);

    test('kaleci varsa kaleye o geçer', () {
      final lineup = Lineup.fromTeam(const [keeperA, strong, weak]);
      expect(lineup.goalkeeper, keeperA);
      expect(lineup.isStandInGoalkeeper, isFalse);
      expect(lineup.fieldPlayers, [strong, weak]);
    });

    test('kaleci yoksa puanı en düşük oyuncu kaleye geçer', () {
      final lineup = Lineup.fromTeam(const [strong, weak]);
      expect(lineup.goalkeeper, weak);
      expect(lineup.isStandInGoalkeeper, isTrue);
      expect(lineup.fieldPlayers, [strong]);
    });

    test('2 kaleci varsa puanı yüksek olan kalede, diğeri sahada', () {
      final lineup = Lineup.fromTeam(const [weak, keeperB, strong, keeperA]);
      expect(lineup.goalkeeper, keeperA);
      expect(lineup.isStandInGoalkeeper, isFalse);
      expect(lineup.fieldPlayers, [weak, keeperB, strong]);
    });
  });

  group('kadro durumu', () {
    // Sıra bilerek karışık: numaralar puan sırasına göre verilmeli.
    const team = [
      Player(id: 'c', name: 'Can', rating: 3),
      Player(id: 'k', name: 'Kaleci', rating: 2, isGoalkeeper: true),
      Player(id: 'a', name: 'Ali', rating: 5),
      Player(id: 'e', name: 'Emre', rating: 3),
      Player(id: 'v', name: 'Veli', rating: 4),
    ];

    test('varsayılan: kaleciye 1, diğerlerine puan sırasıyla 2, 3, 4…', () {
      final squad = TeamSquad(team);

      expect(squad.jerseyNumbers, {'k': 1, 'a': 2, 'v': 3, 'c': 4, 'e': 5});
      expect(squad.players.map((p) => p.id), ['k', 'a', 'v', 'c', 'e']);
    });

    test('varsayılan: ilk hazır diziliş, herkesin bir konumu var', () {
      final squad = TeamSquad(team);

      expect(squad.formation.name, '2-2');
      expect(squad.playerPositions.keys.toSet(), {'k', 'a', 'v', 'c', 'e'});
      expect(squad.playerPositions['k'], const Offset(0.5, 0.06));
      // Savunmadan hücuma puan sırasıyla: önce Ali ve Veli.
      expect(squad.playerPositions['a'], const Offset(0.15, 0.30));
      expect(squad.playerPositions['v'], const Offset(0.85, 0.30));
    });

    test('diziliş değişince konumlar yeni dizilişe göre güncellenir', () {
      final squad = TeamSquad(team);
      final formation = squad.formations[1]; // 1-2-1

      squad.applyFormation(formation);

      expect(squad.formation, formation);
      expect(squad.playerPositions['a'], const Offset(0.5, 0.30));
      expect(squad.playerPositions['e'], const Offset(0.5, 0.85));
    });

    test('elle değişen konumlar dizilişe sıfırlanabilir', () {
      final squad = TeamSquad(team);
      squad.playerPositions['a'] = const Offset(0.3, 0.7);

      squad.resetPositions();

      expect(squad.playerPositions['a'], const Offset(0.15, 0.30));
    });

    test('kalecisi olmayan takımda kaleye geçen oyuncu 1 numara', () {
      final squad = TeamSquad(const [
        Player(id: 'a', name: 'Ali', rating: 5),
        Player(id: 'b', name: 'Burak', rating: 1),
      ]);

      expect(squad.lineup.isStandInGoalkeeper, isTrue);
      expect(squad.jerseyNumbers, {'b': 1, 'a': 2});
    });
  });

  group('takımlar arası takas (replacePlayer)', () {
    const keeper = Player(
      id: 'k',
      name: 'Kerem',
      rating: 3,
      isGoalkeeper: true,
      number: 1,
    );
    const ali = Player(id: 'a', name: 'Ali', rating: 5, number: 10);
    const burak = Player(id: 'b', name: 'Burak', rating: 2, number: 9);
    const team = [keeper, ali, burak];

    test('gelen oyuncu gidenin yerine ve sırasına geçer', () {
      final squad = TeamSquad(team);
      final burakSpot = squad.playerPositions['b'];
      final burakIndex = squad.players.indexOf(burak);
      const serkan = Player(id: 's', name: 'Serkan', rating: 3, number: 11);

      squad.replacePlayer(burak, serkan);

      expect(squad.playerPositions['s'], burakSpot);
      expect(squad.playerPositions.containsKey('b'), isFalse);
      expect(squad.players[burakIndex], serkan);
      expect(squad.lineup.goalkeeper, keeper);
      expect(squad.lineup.fieldPlayers, unorderedEquals([ali, serkan]));
      expect(squad.jerseyNumbers['s'], 11);
      expect(squad.jerseyNumbers.containsKey('b'), isFalse);
    });

    test('kalecinin yerine gelen kaleci olur', () {
      final squad = TeamSquad(team);
      const tolga = Player(
        id: 't',
        name: 'Tolga',
        rating: 3,
        isGoalkeeper: true,
        number: 12,
      );

      squad.replacePlayer(keeper, tolga);

      expect(squad.lineup.goalkeeper, tolga);
      expect(squad.lineup.isStandInGoalkeeper, isFalse);
      expect(squad.players.first, tolga);
    });

    test('numarası takımda kullanılıyorsa o maç için boş numara alır', () {
      final squad = TeamSquad(team);
      const other = Player(id: 'o', name: 'Onur', rating: 2, number: 10);

      squad.replacePlayer(burak, other);

      expect(squad.jerseyNumbers['a'], 10);
      expect(squad.jerseyNumbers['o'], isNot(10));
      expect(squad.hasTemporaryNumber(other), isTrue);
    });
  });

  group('kaleci değiştirme', () {
    const keeper = Player(
      id: 'k',
      name: 'Kaleci',
      rating: 2,
      isGoalkeeper: true,
    );
    const ali = Player(id: 'a', name: 'Ali', rating: 5);
    const veli = Player(id: 'v', name: 'Veli', rating: 4);
    const can = Player(id: 'c', name: 'Can', rating: 3);
    const team = [keeper, ali, veli, can];

    test('"Bu maçta kaleci yap": oyuncu kaleye, eski kaleci onun yerine', () {
      final squad = TeamSquad(team);
      final goalSpot = squad.playerPositions['k'];
      final aliSpot = squad.playerPositions['a'];

      squad.makeGoalkeeper(ali);

      expect(squad.lineup.goalkeeper, ali);
      // Elle seçilen kaleci gerçek kaleci gibi (altın rozet) görünür.
      expect(squad.lineup.isStandInGoalkeeper, isFalse);
      expect(squad.lineup.fieldPlayers, unorderedEquals([keeper, veli, can]));
      expect(squad.playerPositions['a'], goalSpot);
      expect(squad.playerPositions['k'], aliSpot);
      expect(squad.players.first, ali);
    });

    test('dizilişe sıfırlayınca yeni kaleci kalede kalır', () {
      final squad = TeamSquad(team);
      final goalSpot = squad.playerPositions['k'];
      final aliSpot = squad.playerPositions['a'];

      squad.makeGoalkeeper(ali);
      squad.resetPositions();

      expect(squad.playerPositions['a'], goalSpot);
      expect(squad.playerPositions['k'], aliSpot);
    });

    test(
      'kaleci rozeti başka oyuncuyla yer değiştirirse kalecilik de geçer',
      () {
        final squad = TeamSquad(team);
        final goalSpot = squad.playerPositions['k'];
        final canSpot = squad.playerPositions['c'];

        squad.swapPlayers(keeper, can);

        expect(squad.lineup.goalkeeper, can);
        expect(squad.playerPositions['c'], goalSpot);
        expect(squad.playerPositions['k'], canSpot);

        // Ters yönde sürükleme de aynı: kalede kim duruyorsa kaleci o.
        squad.swapPlayers(keeper, can);
        expect(squad.lineup.goalkeeper, keeper);
      },
    );

    test('iki saha oyuncusu yer değiştirince kaleci değişmez', () {
      final squad = TeamSquad(team);
      final aliSpot = squad.playerPositions['a'];
      final veliSpot = squad.playerPositions['v'];

      squad.swapPlayers(ali, veli);

      expect(squad.lineup.goalkeeper, keeper);
      expect(squad.playerPositions['a'], veliSpot);
      expect(squad.playerPositions['v'], aliSpot);
      // Elle yapılan yer değişikliği "Dizilişe Sıfırla" ile geri alınır.
      squad.resetPositions();
      expect(squad.playerPositions['a'], aliSpot);
    });
  });

  group('forma numaraları', () {
    test('herkes kendi numarasıyla sahaya çıkar', () {
      final squad = TeamSquad(const [
        Player(
          id: 'k',
          name: 'Kerem',
          rating: 3,
          isGoalkeeper: true,
          number: 12,
        ),
        Player(id: 'a', name: 'Ali', rating: 5, number: 10),
        Player(id: 'v', name: 'Veli', rating: 4, number: 7),
      ]);
      expect(squad.jerseyNumbers, {'k': 12, 'a': 10, 'v': 7});
      expect(squad.players.where(squad.hasTemporaryNumber), isEmpty);
    });

    test('aynı takımda çakışan numaraya o maç için boş numara verilir', () {
      final squad = TeamSquad(const [
        Player(
          id: 'k',
          name: 'Kerem',
          rating: 3,
          isGoalkeeper: true,
          number: 1,
        ),
        Player(id: 'a', name: 'Ali', rating: 5, number: 10),
        Player(id: 'v', name: 'Veli', rating: 4, number: 10),
        Player(id: 'c', name: 'Can', rating: 3, number: 2),
      ]);

      // Sırada önce gelen (puanı yüksek) Ali #10'u korur. Veli, takımda
      // kimsenin kullanmadığı en küçük numarayı alır (1 ve 2 dolu).
      expect(squad.jerseyNumbers, {'k': 1, 'a': 10, 'v': 3, 'c': 2});
      expect(squad.jerseyNumbers.values.toSet(), hasLength(4));
      final temporary = squad.players.where(squad.hasTemporaryNumber);
      expect(temporary.map((p) => p.id), ['v']);
    });
  });
}
