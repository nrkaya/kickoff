import 'package:flutter/material.dart';

import '../models/match.dart';
import '../models/player.dart';
import '../services/stats_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/number_tag.dart';
import '../widgets/player_avatar.dart';
import '../widgets/section_header.dart';
import '../widgets/star_rating.dart';

/// Oyuncu kartını alt sayfa olarak açar: avatar, yıldızlar ve kariyer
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
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: PlayerCardContent(player: player, matches: matches),
      ),
    ),
  );
}

/// Oyuncu kartı tam ekran (İstatistik listesinden büyüyerek açılır).
class PlayerCardPage extends StatelessWidget {
  final Player player;
  final List<Match> matches;

  const PlayerCardPage({
    super.key,
    required this.player,
    required this.matches,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Oyuncu Kartı')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: PlayerCardContent(player: player, matches: matches),
        ),
      ),
    );
  }
}

/// Kartın içeriği: alt sayfada ve tam ekranda aynı.
class PlayerCardContent extends StatelessWidget {
  final Player player;
  final List<Match> matches;

  const PlayerCardContent({
    super.key,
    required this.player,
    required this.matches,
  });

  @override
  Widget build(BuildContext context) {
    final career = careerFor(player.id, matches);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlayerAvatar(
          name: player.name,
          isGoalkeeper: player.isGoalkeeper,
          size: 84,
        ),
        const SizedBox(height: 12),
        NameWithNumber(
          name: player.name,
          number: player.number,
          style: textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        StarRating(rating: player.rating, size: 24),
        const SizedBox(height: 8),
        if (career.matches == 0)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              'Henüz kayıtlı maçı yok.',
              style: textTheme.bodyMedium?.copyWith(
                color: context.appColors.textMuted,
              ),
            ),
          )
        else
          ..._buildStats(context, career),
      ],
    );
  }

  List<Widget> _buildStats(BuildContext context, PlayerCareer career) {
    final recent = recentOutcomes(player.id, matches);
    const headerPadding = EdgeInsets.only(top: 20, bottom: 8);

    return [
      const SectionHeader('Kariyer', padding: headerPadding),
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
        SectionHeader(
          'Kaleci olarak (${career.gkMatches} maç)',
          padding: headerPadding,
        ),
        _StatGrid(
          stats: {
            'Kurtarış': '${career.saves}',
            'Yenen gol': '${career.goalsConceded}',
            'Gol yemeden biten maç': '${career.cleanSheets}',
          },
        ),
      ],
      const SectionHeader(
        'Son maçlar (yeniden eskiye)',
        padding: headerPadding,
      ),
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
    final colors = context.appColors;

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
              color: colors.surfaceHigh,
              borderRadius: BorderRadius.circular(AppTheme.inputRadius),
            ),
            child: Column(
              children: [
                Text(
                  entry.value,
                  style: AppTheme.condensed(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  entry.key,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Maç sonucu: G vurgu rengi, B soluk, M kırmızı.
class _OutcomeDot extends StatelessWidget {
  final MatchOutcome outcome;

  const _OutcomeDot({required this.outcome});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final (letter, background, foreground, label) = switch (outcome) {
      MatchOutcome.win => ('G', colors.accent, colors.onAccent, 'Galibiyet'),
      MatchOutcome.draw => (
        'B',
        colors.textMuted,
        colors.background,
        'Beraberlik',
      ),
      MatchOutcome.loss => ('M', colors.red, colors.onTeam, 'Mağlubiyet'),
    };

    return Tooltip(
      message: label,
      child: Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Text(
          letter,
          style: AppTheme.condensed(fontSize: 15, color: foreground),
        ),
      ),
    );
  }
}
