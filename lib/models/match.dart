/// Bir oyuncunun tek bir maçtaki istatistikleri.
class PlayerMatchStat {
  static const String red = 'red';
  static const String blue = 'blue';

  final String playerId;

  /// Maç anındaki isim. Oyuncu sonradan silinse de geçmişte görünür.
  final String playerName;

  /// [red] ya da [blue].
  final String team;

  /// Maçtaki forma numarası. 0: bilinmiyor (numaralardan önceki kayıt).
  final int number;
  final bool playedGoalkeeper;

  // Saha oyuncusu
  final int goals;
  final int assists;

  // Kaleci
  final int saves;
  final int goalsConceded;

  const PlayerMatchStat({
    required this.playerId,
    required this.playerName,
    required this.team,
    this.number = 0,
    this.playedGoalkeeper = false,
    this.goals = 0,
    this.assists = 0,
    this.saves = 0,
    this.goalsConceded = 0,
  });

  PlayerMatchStat copyWith({
    String? playerId,
    String? playerName,
    String? team,
    int? number,
    bool? playedGoalkeeper,
    int? goals,
    int? assists,
    int? saves,
    int? goalsConceded,
  }) {
    return PlayerMatchStat(
      playerId: playerId ?? this.playerId,
      playerName: playerName ?? this.playerName,
      team: team ?? this.team,
      number: number ?? this.number,
      playedGoalkeeper: playedGoalkeeper ?? this.playedGoalkeeper,
      goals: goals ?? this.goals,
      assists: assists ?? this.assists,
      saves: saves ?? this.saves,
      goalsConceded: goalsConceded ?? this.goalsConceded,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'playerId': playerId,
      'playerName': playerName,
      'team': team,
      'number': number,
      'playedGoalkeeper': playedGoalkeeper,
      'goals': goals,
      'assists': assists,
      'saves': saves,
      'goalsConceded': goalsConceded,
    };
  }

  /// Eksik ya da bozuk alanlarda 0 (ya da boş) kullanılır.
  factory PlayerMatchStat.fromJson(Map<String, dynamic> json) {
    return PlayerMatchStat(
      playerId: _string(json['playerId']),
      playerName: _string(json['playerName']),
      team: json['team'] == blue ? blue : red,
      number: _count(json['number']).clamp(0, 99),
      playedGoalkeeper: json['playedGoalkeeper'] == true,
      goals: _count(json['goals']),
      assists: _count(json['assists']),
      saves: _count(json['saves']),
      goalsConceded: _count(json['goalsConceded']),
    );
  }
}

class Match {
  final String id;
  final DateTime date;
  final int redScore;
  final int blueScore;

  /// Örneğin "2-3-1".
  final String redFormation;
  final String blueFormation;
  final List<PlayerMatchStat> stats;

  const Match({
    required this.id,
    required this.date,
    required this.redScore,
    required this.blueScore,
    required this.redFormation,
    required this.blueFormation,
    required this.stats,
  });

  Match copyWith({
    String? id,
    DateTime? date,
    int? redScore,
    int? blueScore,
    String? redFormation,
    String? blueFormation,
    List<PlayerMatchStat>? stats,
  }) {
    return Match(
      id: id ?? this.id,
      date: date ?? this.date,
      redScore: redScore ?? this.redScore,
      blueScore: blueScore ?? this.blueScore,
      redFormation: redFormation ?? this.redFormation,
      blueFormation: blueFormation ?? this.blueFormation,
      stats: stats ?? this.stats,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'redScore': redScore,
      'blueScore': blueScore,
      'redFormation': redFormation,
      'blueFormation': blueFormation,
      'stats': stats.map((s) => s.toJson()).toList(),
    };
  }

  /// Eksik ya da bozuk alanlarda 0 (ya da boş) kullanılır, bozuk
  /// istatistik satırları atlanır.
  factory Match.fromJson(Map<String, dynamic> json) {
    final rawStats = json['stats'];
    return Match(
      id: _string(json['id']),
      date:
          DateTime.tryParse(_string(json['date'])) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      redScore: _count(json['redScore']),
      blueScore: _count(json['blueScore']),
      redFormation: _string(json['redFormation']),
      blueFormation: _string(json['blueFormation']),
      stats: [
        if (rawStats is List)
          for (final item in rawStats)
            if (item is Map<String, dynamic>) PlayerMatchStat.fromJson(item),
      ],
    );
  }
}

String _string(Object? value) => value is String ? value : '';

/// Sayı değilse ya da negatifse 0.
int _count(Object? value) {
  if (value is num && value > 0) return value.toInt();
  return 0;
}
