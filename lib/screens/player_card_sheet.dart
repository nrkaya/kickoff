import 'package:flutter/material.dart';

import '../models/match.dart';
import '../models/player.dart';
import '../services/stats_service.dart';
import '../utils/initials.dart';
import '../widgets/star_rating.dart';
import '../widgets/number_tag.dart';

/// Oyuncu kartını alt sayfa olarak açar: rozet, yıldızlar ve kariyer
/// istatistikleri.
Future<void> showPlayerCard(
  BuildContext context, {
  required Player player,
  required List<Match> matches,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => PlayerCardSheet(player: player, matches: matches),
  );
}

class PlayerCardSheet extends StatelessWidget {
  final Player player;
  final List<Match> matches;

  const PlayerCardSheet({
    super.key,
    required this.player,
    required this.matches,
  });

  @override
  Widget build(BuildContext context) {
    final career = careerFor(player.id, matches);
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Büyük rozet: kaleci sarı.
            CircleAvatar(
              radius: 36,
              backgroundColor: player.isGoalkeeper
                  ? Colors.yellow.shade600
                  : Theme.of(context).colorScheme.primary,
              foregroundColor: player.isGoalkeeper
                  ? Colors.black
                  : Theme.of(context).colorScheme.onPrimary,
              child: Text(
                initials(player.name),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            NameWithNumber(
              name: player.name,
              number: player.number,
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            StarRating(rating: player.rating, size: 24),
            const SizedBox(height: 16),
            if (career.matches == 0)
              const Text('Henüz kayıtlı maçı yok.')
            else
              ..._buildStats(context, career),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildStats(BuildContext context, PlayerCareer career) {
    final textTheme = Theme.of(context).textTheme;
    final recent = recentOutcomes(player.id, matches);

    return [
      _StatGrid(
        stats: {
          'Maç': '${career.matches}',
          'G-B-M': '${career.wins}-${career.draws}-${career.losses}',
          'Gol': '${career.goals}',
          'Asist': '${career.assists}',
          'Gol+Asist': '${career.goalContributions}',
        },
      ),
      if (career.gkMatches > 0) ...[
        const SizedBox(height: 16),
        Text(
          'Kaleci olarak (${career.gkMatches} maç)',
          style: textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        _StatGrid(
          stats: {
            'Kurtarış': '${career.saves}',
            'Yenen gol': '${career.goalsConceded}',
            'Gol yemeden biten maç': '${career.cleanSheets}',
          },
        ),
      ],
      const SizedBox(height: 16),
      Text('Son maçlar (yeniden eskiye)', style: textTheme.titleSmall),
      const SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final outcome in recent)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _OutcomeDot(outcome: outcome),
            ),
        ],
      ),
    ];
  }
}

/// Değer ve altında küçük etiketten oluşan kutular.
class _StatGrid extends StatelessWidget {
  final Map<String, String> stats;

  const _StatGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final entry in stats.entries)
          Container(
            width: 96,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  entry.value,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  entry.key,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Maç sonucu: G yeşil, B gri, M kırmızı.
class _OutcomeDot extends StatelessWidget {
  final MatchOutcome outcome;

  const _OutcomeDot({required this.outcome});

  @override
  Widget build(BuildContext context) {
    final (letter, color, label) = switch (outcome) {
      MatchOutcome.win => ('G', Colors.green.shade600, 'Galibiyet'),
      MatchOutcome.draw => ('B', Colors.grey.shade600, 'Beraberlik'),
      MatchOutcome.loss => ('M', Colors.red.shade600, 'Mağlubiyet'),
    };

    return Tooltip(
      message: label,
      child: CircleAvatar(
        radius: 14,
        backgroundColor: color,
        foregroundColor: Colors.white,
        child: Text(
          letter,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
