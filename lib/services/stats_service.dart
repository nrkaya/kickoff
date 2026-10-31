import '../models/match.dart';
import '../models/player.dart';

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

PlayerCareer careerFor(String playerId, List<Match> matches) {
  final career = PlayerCareer(playerId);

  for (final match in matches) {
    for (final stat in match.stats) {
      if (stat.playerId != playerId) continue;

      career.matches++;
      final isRed = stat.team == PlayerMatchStat.red;
      final own = isRed ? match.redScore : match.blueScore;
      final opponent = isRed ? match.blueScore : match.redScore;
      if (own > opponent) {
        career.wins++;
      } else if (own == opponent) {
        career.draws++;
      } else {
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
