import 'dart:ui' show Offset;

import '../services/player_numbers.dart';
import 'player.dart';

/// Diziliş: savunmadan hücuma doğru her sıradaki oyuncu sayısı.
/// Örneğin `[2, 3, 1]` "2-3-1" demektir. Kaleci dahil değildir.
class Formation {
  final List<int> rows;

  const Formation(this.rows);

  int get playerCount => rows.fold(0, (sum, count) => sum + count);

  /// "2-3-1" gibi görünen ad.
  String get name => rows.join('-');

  @override
  bool operator ==(Object other) => other is Formation && other.name == name;

  @override
  int get hashCode => name.hashCode;

  static const Map<int, List<List<int>>> _presets = {
    3: [
      [1, 1, 1],
      [2, 1],
      [1, 2],
    ],
    4: [
      [2, 2],
      [1, 2, 1],
      [2, 1, 1],
    ],
    5: [
      [2, 2, 1],
      [1, 2, 2],
      [2, 1, 2],
      [3, 2],
    ],
    6: [
      [2, 3, 1],
      [3, 2, 1],
      [2, 2, 2],
      [3, 3],
    ],
    7: [
      [3, 3, 1],
      [2, 3, 2],
      [3, 2, 2],
      [2, 4, 1],
    ],
    8: [
      [3, 3, 2],
      [3, 4, 1],
      [4, 3, 1],
    ],
  };

  /// 9 saha oyuncusu için. Daha fazlası son sıraya eklenir.
  static const List<List<int>> _largePresets = [
    [4, 4, 1],
    [4, 3, 2],
    [3, 4, 2],
  ];

  /// Saha oyuncusu sayısına göre hazır dizilişler. İlki varsayılandır.
  static List<Formation> presetsFor(int fieldPlayers) {
    final presets = _presets[fieldPlayers];
    if (presets != null) {
      return [for (final rows in presets) Formation(rows)];
    }

    if (fieldPlayers >= 9) {
      final extra = fieldPlayers - 9;
      return [
        for (final rows in _largePresets)
          Formation([...rows.take(rows.length - 1), rows.last + extra]),
      ];
    }

    // Listede olmayan sayı (0–2): 3 sıraya olabildiğince eşit böl,
    // boş kalan sıraları atla.
    final rows = [
      for (var i = 0; i < 3; i++)
        fieldPlayers ~/ 3 + (i < fieldPlayers % 3 ? 1 : 0),
    ]..removeWhere((count) => count == 0);
    return [Formation(rows)];
  }
}

/// Dizilişteki konumlar, yarı saha içinde 0–1 arası. İlk eleman kalecidir.
///
/// `x = 0` sol kenar, `x = 1` sağ kenar. `y = 0` kendi kalesi (alt),
/// `y = 1` orta çizgi.
List<Offset> positions(Formation f) {
  const goalkeeper = Offset(0.5, 0.06);
  // Planda 0.25'ti. Kalecinin tam önündeki oyuncu kalecinin adını
  // kapatıyordu; ilk sıra biraz daha önde başlar.
  const firstRowY = 0.30;
  const lastRowY = 0.85;
  final rowCount = f.rows.length;

  return [
    goalkeeper,
    for (var row = 0; row < rowCount; row++)
      for (var i = 0; i < f.rows[row]; i++)
        Offset(
          _spread(i, f.rows[row], 0.15, 0.85),
          _spread(row, rowCount, firstRowY, lastRowY),
        ),
  ];
}

/// [count] elemanı [start] ile [end] arasına eşit aralıkla dağıtır.
/// Tek eleman varsa ortada durur.
double _spread(int index, int count, double start, double end) {
  if (count == 1) return (start + end) / 2;
  // Uçlar tam start ve end çıksın diye ağırlıklı ortalama.
  final t = index / (count - 1);
  return start * (1 - t) + end * t;
}

/// Bir takımın kalecisi ve saha oyuncuları.
class Lineup {
  final Player goalkeeper;

  /// Takımda kaleci yoksa kaleye geçici olarak geçen oyuncu.
  final bool isStandInGoalkeeper;

  final List<Player> fieldPlayers;

  const Lineup({
    required this.goalkeeper,
    required this.isStandInGoalkeeper,
    required this.fieldPlayers,
  });

  /// Kaleye puanı en yüksek kaleci geçer, diğer kaleciler sahada oynar.
  /// Takımda kaleci yoksa puanı en düşük oyuncu kaleye geçer.
  factory Lineup.fromTeam(List<Player> team) {
    final keepers = team.where((p) => p.isGoalkeeper).toList();
    final Player goalkeeper;
    if (keepers.isNotEmpty) {
      goalkeeper = keepers.reduce((a, b) => b.rating > a.rating ? b : a);
    } else {
      goalkeeper = team.reduce((a, b) => b.rating <= a.rating ? b : a);
    }

    return Lineup(
      goalkeeper: goalkeeper,
      isStandInGoalkeeper: keepers.isEmpty,
      fieldPlayers: team.where((p) => p != goalkeeper).toList(),
    );
  }
}

/// Bir takımın kadro ayarları: diziliş, oyuncu konumları ve forma
/// numaraları. Kurulan takımlar [toJson] ile kalıcı saklanır.
class TeamSquad {
  /// Maç içinde kaleci değişebilir ([makeGoalkeeper], [swapPlayers]).
  Lineup lineup;

  /// Kaleci önce, sonra saha oyuncuları puana göre azalan sırada.
  /// Varsayılan numaralar ve dizilişteki yerler bu sıraya göre verilir.
  /// Kaleci değişince yeni kaleciyle eski kaleci sıra değiştirir.
  final List<Player> players;

  late Formation formation;

  /// Oyuncu ID'sine karşılık yarı sahadaki konum (0–1 arası).
  final Map<String, Offset> playerPositions = {};

  /// Oyuncu ID'sine karşılık forma numarası.
  final Map<String, int> jerseyNumbers = {};

  TeamSquad(List<Player> team) : this._(Lineup.fromTeam(team));

  TeamSquad._(this.lineup)
    : players = [lineup.goalkeeper, ..._byRating(lineup.fieldPlayers)] {
    // Herkes kendi forma numarasıyla. Aynı takımda numarası çakışan (sırada
    // sonra gelen) ya da numarası olmayan oyuncuya o maç için takımda
    // kimsenin kullanmadığı en küçük numara verilir.
    final ownNumbers = {
      for (final player in players)
        if (player.number > 0) player.number,
    };
    final used = <int>{};
    for (final player in players) {
      var number = player.number;
      if (number <= 0 || used.contains(number)) {
        number = smallestFreeNumber({...ownNumbers, ...used});
      }
      used.add(number);
      jerseyNumbers[player.id] = number;
    }
    applyFormation(formations.first);
  }

  TeamSquad._restored(this.lineup, this.players, this.formation);

  /// Kadroyu saklanabilir hale getirir; oyuncular ID'leriyle yazılır.
  Map<String, dynamic> toJson() => {
    'players': [for (final player in players) player.id],
    'goalkeeper': lineup.goalkeeper.id,
    'standIn': lineup.isStandInGoalkeeper,
    'formation': formation.rows,
    'positions': {
      for (final entry in playerPositions.entries)
        entry.key: [entry.value.dx, entry.value.dy],
    },
    'numbers': jerseyNumbers,
  };

  /// [toJson] ile saklanan kadroyu güncel oyuncularla geri kurar. Kayıt
  /// eksikse ya da kadrodaki bir oyuncu [playersById]'de yoksa
  /// [FormatException] fırlatır.
  factory TeamSquad.fromJson(
    Map<String, dynamic> json,
    Map<String, Player> playersById,
  ) {
    Never invalid(String reason) => throw FormatException(reason);

    final ids = (json['players'] as List).cast<String>();
    if (ids.isEmpty || ids.toSet().length != ids.length) {
      invalid('Oyuncu listesi boş ya da tekrarlı');
    }
    final players = [
      for (final id in ids) playersById[id] ?? invalid('Oyuncu yok: $id'),
    ];
    final goalkeeper = players.firstWhere(
      (p) => p.id == json['goalkeeper'],
      orElse: () => invalid('Kaleci kadroda değil'),
    );
    final formation = Formation((json['formation'] as List).cast<int>());
    if (formation.rows.any((count) => count < 1) ||
        formation.playerCount != players.length - 1) {
      invalid('Diziliş kadroya uymuyor');
    }

    final squad = TeamSquad._restored(
      Lineup(
        goalkeeper: goalkeeper,
        isStandInGoalkeeper: json['standIn'] == true,
        fieldPlayers: players.where((p) => p != goalkeeper).toList(),
      ),
      players,
      formation,
    );
    final positions = json['positions'] as Map<String, dynamic>;
    final numbers = json['numbers'] as Map<String, dynamic>;
    for (final id in ids) {
      final position = (positions[id] as List).cast<num>();
      squad.playerPositions[id] = Offset(
        position[0].toDouble().clamp(0.0, 1.0),
        position[1].toDouble().clamp(0.0, 1.0),
      );
      squad.jerseyNumbers[id] = (numbers[id] as int).clamp(1, 99);
    }
    return squad;
  }

  /// Bu maçta kendi forma numarasından farklı numarayla mı oynuyor
  /// (çakışma ya da maç içinde elle değişiklik).
  bool hasTemporaryNumber(Player player) =>
      jerseyNumbers[player.id] != player.number;

  /// Bu takımın saha oyuncusu sayısına uyan hazır dizilişler.
  List<Formation> get formations =>
      Formation.presetsFor(lineup.fieldPlayers.length);

  /// Dizilişi değiştirir ve herkesi yeni dizilişteki yerine koyar.
  void applyFormation(Formation f) {
    formation = f;
    final spots = positions(f);
    for (var i = 0; i < players.length; i++) {
      playerPositions[players[i].id] = spots[i];
    }
  }

  /// Elle yapılan konum değişikliklerini geri alır.
  void resetPositions() => applyFormation(formation);

  /// İki oyuncunun yerini değiştirir. Biri kaleciyse kalecilik de geçer:
  /// kalede kim duruyorsa kaleci odur.
  void swapPlayers(Player a, Player b) {
    if (a == b) return;
    final positionOfA = playerPositions[a.id]!;
    playerPositions[a.id] = playerPositions[b.id]!;
    playerPositions[b.id] = positionOfA;

    final keeper = lineup.goalkeeper;
    if (a != keeper && b != keeper) return;
    final newKeeper = a == keeper ? b : a;

    // Dizilişe sıfırlayınca da yeni kaleci kalede kalsın.
    final indexOfA = players.indexOf(a);
    players[players.indexOf(b)] = a;
    players[indexOfA] = b;
    lineup = Lineup(
      goalkeeper: newKeeper,
      // Elle seçilen kaleci, gerçek kaleci gibi görünür.
      isStandInGoalkeeper: false,
      fieldPlayers: players.where((p) => p != newKeeper).toList(),
    );
  }

  /// Oyuncuyu bu maç için kaleye geçirir; eski kaleci onun yerine geçer.
  void makeGoalkeeper(Player player) => swapPlayers(lineup.goalkeeper, player);

  /// Takımlar arası takas: [outgoing] takımdan çıkar, yerine [incoming]
  /// gelir. Gelen, gidenin saha konumuna ve dizilişteki sırasına geçer;
  /// giden kaleciyse kaleci o olur. Kendi numarası takımda kullanılıyorsa o
  /// maç için boş bir numara alır.
  void replacePlayer(Player outgoing, Player incoming) {
    players[players.indexOf(outgoing)] = incoming;
    playerPositions[incoming.id] = playerPositions.remove(outgoing.id)!;

    jerseyNumbers.remove(outgoing.id);
    final used = jerseyNumbers.values.toSet();
    final number = incoming.number;
    jerseyNumbers[incoming.id] = number > 0 && !used.contains(number)
        ? number
        : smallestFreeNumber({
            ...used,
            for (final player in players)
              if (player.number > 0) player.number,
          });

    final wasGoalkeeper = lineup.goalkeeper == outgoing;
    final goalkeeper = wasGoalkeeper ? incoming : lineup.goalkeeper;
    lineup = Lineup(
      goalkeeper: goalkeeper,
      isStandInGoalkeeper: !wasGoalkeeper && lineup.isStandInGoalkeeper,
      fieldPlayers: players.where((p) => p != goalkeeper).toList(),
    );
  }

  /// Puana göre azalan sıralar. Eşit puanlılar mevcut sırasını korur.
  static List<Player> _byRating(List<Player> list) {
    final order = {for (var i = 0; i < list.length; i++) list[i].id: i};
    return [...list]..sort((a, b) {
      final byRating = b.rating.compareTo(a.rating);
      return byRating != 0 ? byRating : order[a.id]!.compareTo(order[b.id]!);
    });
  }
}
