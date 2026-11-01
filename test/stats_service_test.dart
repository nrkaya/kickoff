import 'package:kickoff/models/match.dart';
import 'package:kickoff/models/player.dart';
import 'package:kickoff/services/stats_service.dart';
import 'package:flutter_test/flutter_test.dart';

const red = PlayerMatchStat.red;
const blue = PlayerMatchStat.blue;

PlayerMatchStat stat(
  String id,
  String team, {
  bool keeper = false,
  int goals = 0,
  int assists = 0,
  int saves = 0,
  int conceded = 0,
}) {
  return PlayerMatchStat(
    playerId: id,
    playerName: id,
    team: team,
    playedGoalkeeper: keeper,
    goals: goals,
    assists: assists,
    saves: saves,
    goalsConceded: conceded,
  );
}

Match match(String id, int redScore, int blueScore, List<PlayerMatchStat> s) {
  return Match(
    id: id,
    date: DateTime(2026, 10, int.parse(id.substring(1))),
    redScore: redScore,
    blueScore: blueScore,
    redFormation: '',
    blueFormation: '',
    stats: s,
  );
}

// Kırmızı 3-1 kazanır, 0-0 berabere, Kırmızı 1-2 kaybeder.
// C oyuncusu üçüncü maçta Mavi'de oynar, B üçüncü maçta kaleye geçer.
final m1 = match('m1', 3, 1, [
  stat('A', red, keeper: true, saves: 4, conceded: 1),
  stat('B', red, goals: 2),
  stat('C', red, goals: 1, assists: 1),
  stat('D', blue, keeper: true, saves: 2, conceded: 3),
  stat('E', blue, goals: 1),
]);
final m2 = match('m2', 0, 0, [
  stat('A', red, keeper: true, saves: 3),
  stat('B', red),
  stat('D', blue, keeper: true, saves: 1),
  stat('E', blue),
]);
final m3 = match('m3', 1, 2, [
  stat('B', red, keeper: true, saves: 1, conceded: 2),
  stat('A', red, goals: 1),
  stat('D', blue, keeper: true, conceded: 1),
  stat('E', blue, goals: 1),
  stat('C', blue, goals: 1, assists: 1),
]);
final matches = [m3, m2, m1];

void main() {
  test('3 maçta gol ve asist toplamları doğru', () {
    expect(careerFor('B', matches).goals, 2);
    expect(careerFor('B', matches).assists, 0);
    expect(careerFor('C', matches).goals, 2);
    expect(careerFor('C', matches).assists, 2);
    expect(careerFor('C', matches).goalContributions, 4);
    expect(careerFor('E', matches).goals, 2);
    expect(careerFor('A', matches).goals, 1);
  });

  test('galibiyet, beraberlik ve mağlubiyet takımın skoruna göre', () {
    final a = careerFor('A', matches);
    expect([a.matches, a.wins, a.draws, a.losses], [3, 1, 1, 1]);

    // C iki maçta iki farklı takımda oynadı, ikisini de kazandı.
    final c = careerFor('C', matches);
    expect([c.matches, c.wins, c.draws, c.losses], [2, 2, 0, 0]);

    final d = careerFor('D', matches);
    expect([d.matches, d.wins, d.draws, d.losses], [3, 1, 1, 1]);
  });

  test('kaleci istatistikleri ve clean sheet sadece kalecide', () {
    final a = careerFor('A', matches);
    expect(a.gkMatches, 2);
    expect(a.saves, 7);
    expect(a.goalsConceded, 1);
    expect(a.cleanSheets, 1); // 0-0 maç

    final b = careerFor('B', matches);
    expect(b.gkMatches, 1);
    expect(b.cleanSheets, 0); // kaleci olduğu maçta 2 gol yedi

    // E 0-0 maçta oynadı ama kaleci değildi.
    expect(careerFor('E', matches).cleanSheets, 0);
    expect(careerFor('E', matches).gkMatches, 0);
  });

  test('bir maç silinince toplamlar düşüyor', () {
    final withoutFirst = [m3, m2];

    final b = careerFor('B', withoutFirst);
    expect(b.goals, 0);
    expect(b.matches, 2);
    expect(careerFor('A', withoutFirst).wins, 0);
    expect(careerFor('C', withoutFirst).goals, 1);
  });

  test('silinmiş oyuncu allCareers sonucunda yer almıyor', () {
    const players = [
      Player(id: 'A', name: 'A', rating: 3),
      Player(id: 'B', name: 'B', rating: 3),
      Player(id: 'E', name: 'E', rating: 3),
      Player(id: 'F', name: 'Yeni', rating: 3),
    ];

    final careers = allCareers(players, matches);

    // C ve D kayıtlı değil; F hiç oynamadı ama listede.
    expect(careers.map((c) => c.playerId), ['A', 'B', 'E', 'F']);
    expect(careers.last.matches, 0);
  });

  test('son maçların sonucu yeniden eskiye, en fazla istenen sayıda', () {
    // Liste sırası karışık verilse de tarihe göre sıralanır.
    expect(recentOutcomes('A', [m1, m3, m2]), [
      MatchOutcome.loss, // m3
      MatchOutcome.draw, // m2
      MatchOutcome.win, // m1
    ]);
    expect(recentOutcomes('A', matches, count: 2), [
      MatchOutcome.loss,
      MatchOutcome.draw,
    ]);
    expect(recentOutcomes('C', matches), [MatchOutcome.win, MatchOutcome.win]);
    expect(recentOutcomes('Z', matches), isEmpty);
  });
}
