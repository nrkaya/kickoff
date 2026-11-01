import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/models/match.dart';
import 'package:kickoff/models/player.dart';
import 'package:kickoff/services/match_lineup.dart';

const _kerem = Player(
  id: 'k',
  name: 'Kerem',
  rating: 3,
  isGoalkeeper: true,
  number: 1,
);
const _ali = Player(id: 'a', name: 'Ali', rating: 5, number: 10);
const _tolga = Player(
  id: 't',
  name: 'Tolga',
  rating: 3,
  isGoalkeeper: true,
  number: 12,
);
const _emre = Player(id: 'e', name: 'Emre', rating: 4, number: 8);

/// Kırmızı 2 – Mavi 1: Ali 2 gol, Emre 1 gol; Kerem 3 kurtarış.
final _saved = Match(
  id: 'm1',
  date: DateTime(2026, 11, 1),
  redScore: 2,
  blueScore: 1,
  redFormation: '1',
  blueFormation: '1',
  stats: const [
    PlayerMatchStat(
      playerId: 'k',
      playerName: 'Kerem',
      team: 'red',
      playedGoalkeeper: true,
      saves: 3,
      goalsConceded: 1,
    ),
    PlayerMatchStat(playerId: 'a', playerName: 'Ali', team: 'red', goals: 2),
    PlayerMatchStat(
      playerId: 't',
      playerName: 'Tolga',
      team: 'blue',
      playedGoalkeeper: true,
      saves: 1,
      goalsConceded: 2,
    ),
    PlayerMatchStat(playerId: 'e', playerName: 'Emre', team: 'blue', goals: 1),
  ],
);

PlayerMatchStat _statOf(Match m, String id) =>
    m.stats.firstWhere((s) => s.playerId == id);

void main() {
  test('takım değiştiren oyuncunun golleri onunla yeni takımına geçer', () {
    // Ali ile Emre takas edildi.
    final result = matchForLineup(
      _saved,
      red: const TeamLineup(
        team: PlayerMatchStat.red,
        goalkeeper: _kerem,
        players: [_kerem, _emre],
        formation: '1',
      ),
      blue: const TeamLineup(
        team: PlayerMatchStat.blue,
        goalkeeper: _tolga,
        players: [_tolga, _ali],
        formation: '1',
      ),
      numbers: const {'k': 1, 'a': 10, 't': 12, 'e': 8},
    );

    expect(_statOf(result.match, 'a').team, PlayerMatchStat.blue);
    expect(_statOf(result.match, 'a').goals, 2);
    expect(result.match.blueScore, 2);
    expect(result.match.redScore, 1);
    expect(result.notices, isEmpty);
  });

  test(
    'rolü değişen oyuncunun eski rol sayaçları sıfırlanır, bilgi verilir',
    () {
      // Kırmızıda Ali kaleye geçti, Kerem sahaya çıktı.
      final result = matchForLineup(
        _saved,
        red: const TeamLineup(
          team: PlayerMatchStat.red,
          goalkeeper: _ali,
          players: [_ali, _kerem],
          formation: '1',
        ),
        blue: const TeamLineup(
          team: PlayerMatchStat.blue,
          goalkeeper: _tolga,
          players: [_tolga, _emre],
          formation: '1',
        ),
        numbers: const {'k': 1, 'a': 10, 't': 12, 'e': 8},
      );

      final kerem = _statOf(result.match, 'k');
      expect(kerem.playedGoalkeeper, isFalse);
      expect([kerem.saves, kerem.goalsConceded], [0, 0]);

      final ali = _statOf(result.match, 'a');
      expect(ali.playedGoalkeeper, isTrue);
      expect([ali.goals, ali.assists, ali.saves], [0, 0, 0]);
      // Yeni kalecinin yenen golü rakip skoru izler.
      expect(ali.goalsConceded, result.match.blueScore);

      expect(
        result.notices,
        unorderedEquals([
          'Kaleci değişti: Kerem · kurtarışlar sıfırlandı',
          'Kaleye geçti: Ali · goller ve asistler sıfırlandı',
        ]),
      );
      // Kaleci listenin başında.
      expect(
        result.match.stats.where((s) => s.team == 'red').first.playerId,
        'a',
      );
    },
  );
}
