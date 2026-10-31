import 'player.dart';

class TeamResult {
  final List<Player> teamA;
  final List<Player> teamB;

  const TeamResult({required this.teamA, required this.teamB});

  int get totalA => _totalRating(teamA);
  int get totalB => _totalRating(teamB);
  int get difference => (totalA - totalB).abs();

  static int _totalRating(List<Player> team) {
    return team.fold(0, (sum, player) => sum + player.rating);
  }
}
