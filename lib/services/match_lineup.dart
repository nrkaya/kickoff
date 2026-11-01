import '../models/match.dart';
import '../models/player.dart';

/// Bir takımın o anki kadrosu: kayıtlı maçı kadroya uyarlamak için.
class TeamLineup {
  /// [PlayerMatchStat.red] ya da [PlayerMatchStat.blue].
  final String team;
  final Player goalkeeper;

  /// Kaleci dahil.
  final List<Player> players;
  final String formation;

  const TeamLineup({
    required this.team,
    required this.goalkeeper,
    required this.players,
    required this.formation,
  });
}

/// Kayıtlı maçı güncel kadroya uyarlar (kayıttan sonra takas ya da kaleci
/// değişikliği yapıldıysa). İstatistikler oyuncu ID'sine göre eşleşir:
///
/// - Takım değiştiren oyuncunun golleri ve asistleri onunla yeni takımına
///   geçer.
/// - Rolü değişen oyuncunun eski rolüne ait sayaçları sıfırlanır; yeni
///   kalecinin yenen golü rakip skoru izler. Her biri için kullanıcıya
///   gösterilecek bir bilgi satırı döner (isme ek getirmeden).
///
/// Kendi kalesine goller takımın istatistiğidir, olduğu gibi kalır.
({Match match, List<String> notices}) matchForLineup(
  Match saved, {
  required TeamLineup red,
  required TeamLineup blue,
  required Map<String, int> numbers,
}) {
  final previous = {for (final stat in saved.stats) stat.playerId: stat};
  final notices = <String>[];
  final newKeepers = <String>{};

  PlayerMatchStat statOf(Player player, TeamLineup lineup) {
    final inGoal = player == lineup.goalkeeper;
    final old = previous[player.id];
    final stat = PlayerMatchStat(
      playerId: player.id,
      playerName: player.name,
      team: lineup.team,
      number: numbers[player.id] ?? player.number,
      playedGoalkeeper: inGoal,
      goals: old?.goals ?? 0,
      assists: old?.assists ?? 0,
      saves: old?.saves ?? 0,
      goalsConceded: old?.goalsConceded ?? 0,
    );
    if (old == null || old.playedGoalkeeper == inGoal) return stat;

    if (inGoal) {
      if (stat.goals + stat.assists > 0) {
        notices.add(
          'Kaleye geçti: ${player.name} · goller ve asistler sıfırlandı',
        );
      }
      newKeepers.add(player.id);
      return stat.copyWith(goals: 0, assists: 0, saves: 0);
    }
    if (stat.saves + stat.goalsConceded > 0) {
      notices.add('Kaleci değişti: ${player.name} · kurtarışlar sıfırlandı');
    }
    return stat.copyWith(saves: 0, goalsConceded: 0);
  }

  // Kaleci listenin başında.
  List<PlayerMatchStat> statsFor(TeamLineup lineup) => [
    statOf(lineup.goalkeeper, lineup),
    for (final player in lineup.players)
      if (player != lineup.goalkeeper) statOf(player, lineup),
  ];

  final redStats = statsFor(red);
  final blueStats = statsFor(blue);
  int goals(List<PlayerMatchStat> stats) =>
      stats.fold(0, (sum, s) => sum + s.goals);
  final redScore = goals(redStats) + saved.blueOwnGoals;
  final blueScore = goals(blueStats) + saved.redOwnGoals;

  // Yeni kalecinin yenen golü, yeni maçtaki gibi rakip skordan başlar.
  PlayerMatchStat followScore(PlayerMatchStat stat, int opponentScore) =>
      newKeepers.contains(stat.playerId)
      ? stat.copyWith(goalsConceded: opponentScore)
      : stat;

  return (
    match: saved.copyWith(
      redScore: redScore,
      blueScore: blueScore,
      redFormation: red.formation,
      blueFormation: blue.formation,
      stats: List.unmodifiable([
        for (final stat in redStats) followScore(stat, blueScore),
        for (final stat in blueStats) followScore(stat, redScore),
      ]),
    ),
    notices: notices,
  );
}
