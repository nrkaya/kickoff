import '../models/match.dart';
import '../models/player.dart';
import '../utils/turkish.dart';

/// Bir oyuncunun tüm maçlardaki toplamları.
///
/// Ayrıca saklanmaz; kayıtlı maçlardan her seferinde hesaplanır. Böylece
/// bir maç düzenlenince ya da silinince toplamlar kendiliğinden doğru kalır.
class PlayerCareer {
  final String playerId;

  int matches = 0;
  int wins = 0;
  int draws = 0;
  int losses = 0;

  // Saha oyuncusu olarak
  int goals = 0;
  int assists = 0;

  // Kaleci olarak
  int gkMatches = 0;
  int saves = 0;
  int goalsConceded = 0;
  int cleanSheets = 0;

  PlayerCareer(this.playerId);

  int get goalContributions => goals + assists;
}

enum MatchOutcome { win, draw, loss }

/// Oyuncunun takımının skoruna göre maç sonucu.
MatchOutcome outcomeOf(Match match, PlayerMatchStat stat) {
  final isRed = stat.team == PlayerMatchStat.red;
  final own = isRed ? match.redScore : match.blueScore;
  final opponent = isRed ? match.blueScore : match.redScore;
  if (own > opponent) return MatchOutcome.win;
  if (own == opponent) return MatchOutcome.draw;
  return MatchOutcome.loss;
}

PlayerCareer careerFor(String playerId, List<Match> matches) {
  final career = PlayerCareer(playerId);

  for (final match in matches) {
    for (final stat in match.stats) {
      if (stat.playerId != playerId) continue;

      career.matches++;
      switch (outcomeOf(match, stat)) {
        case MatchOutcome.win:
          career.wins++;
        case MatchOutcome.draw:
          career.draws++;
        case MatchOutcome.loss:
          career.losses++;
      }

      career.goals += stat.goals;
      career.assists += stat.assists;

      if (stat.playedGoalkeeper) {
        career.gkMatches++;
        career.saves += stat.saves;
        career.goalsConceded += stat.goalsConceded;
        if (stat.goalsConceded == 0) career.cleanSheets++;
      }
    }
  }
  return career;
}

/// Sadece şu an kayıtlı oyuncular için, [players] sırasıyla. Silinmiş
/// oyuncuların eski kayıtları toplamlara karışmaz.
List<PlayerCareer> allCareers(List<Player> players, List<Match> matches) {
  return [for (final player in players) careerFor(player.id, matches)];
}

/// Oyuncunun son [count] maçının sonucu, yeniden eskiye.
List<MatchOutcome> recentOutcomes(
  String playerId,
  List<Match> matches, {
  int count = 5,
}) {
  final played =
      matches.where((m) => m.stats.any((s) => s.playerId == playerId)).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
  return [
    for (final match in played.take(count))
      outcomeOf(match, match.stats.firstWhere((s) => s.playerId == playerId)),
  ];
}

/// Maç geçmişinde [name] isimli (büyük/küçük ve Türkçe harf farkı
/// gözetmeden), kimliği artık [players] arasında olmayan, yani silinmiş
/// oyuncunun kimliği. Birden fazlaysa en çok maçı olan; yoksa null.
String? findDeletedPlayerId(
  String name,
  List<Player> players,
  List<Match> matches,
) {
  final registered = {for (final player in players) player.id};
  final matchCounts = <String, int>{};
  for (final match in matches) {
    for (final stat in match.stats) {
      if (registered.contains(stat.playerId) ||
          !isSameName(stat.playerName, name)) {
        continue;
      }
      matchCounts[stat.playerId] = (matchCounts[stat.playerId] ?? 0) + 1;
    }
  }
  if (matchCounts.isEmpty) return null;
  return matchCounts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}
