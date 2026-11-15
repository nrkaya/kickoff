import 'package:flutter/material.dart';

import '../models/match.dart';
import '../services/match_storage.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../utils/turkish.dart';
import '../widgets/app_card.dart';
import '../widgets/number_tag.dart';
import '../widgets/player_avatar.dart';
import '../widgets/save_guard.dart';
import '../widgets/team_colors.dart';
import 'match_record_screen.dart';

/// Kayıtlı bir maçın skoru ve oyuncu istatistikleri. Düzenlenebilir,
/// silinebilir. Silinirse true ile geri döner.
class MatchDetailScreen extends StatefulWidget {
  final Match match;

  /// Kayıtlı oyuncuların ID'leri. Maçta olup burada olmayanlar sonradan
  /// silinmiştir; soluk ve "(silindi)" etiketiyle görünürler.
  final Set<String> playerIds;

  const MatchDetailScreen({
    super.key,
    required this.match,
    required this.playerIds,
  });

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  late Match _match;

  @override
  void initState() {
    super.initState();
    _match = widget.match;
  }

  bool _isDeleted(PlayerMatchStat stat) =>
      !widget.playerIds.contains(stat.playerId);

  Future<void> _edit() async {
    final updated = await Navigator.push<Match>(
      context,
      MaterialPageRoute(
        builder: (context) => MatchRecordScreen.edit(
          match: _match,
          deletedPlayerIds: {
            for (final stat in _match.stats)
              if (_isDeleted(stat)) stat.playerId,
          },
        ),
      ),
    );
    if (updated == null) return;
    setState(() => _match = updated);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Maç silinsin mi?'),
        content: const Text(
          'Bu maçtaki goller, asistler ve kaleci istatistikleri de silinir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final deleted = await trySave(
      context,
      () => MatchStorage.deleteMatch(_match.id),
      message: 'Maç silinemedi. Tekrar dene.',
    );
    if (!deleted || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Maç silindi')));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maç Detayı'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            tooltip: 'Düzenle',
            onPressed: _edit,
          ),
          IconButton(
            icon: const Icon(Icons.delete_rounded),
            tooltip: 'Sil',
            onPressed: _delete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          _buildScoreboard(),
          for (final team in [PlayerMatchStat.red, PlayerMatchStat.blue]) ...[
            const SizedBox(height: 12),
            _buildTeam(team),
          ],
        ],
      ),
    );
  }

  Widget _buildScoreboard() {
    final colors = context.appColors;
    final scoreStyle = AppTheme.condensed(
      fontSize: 56,
      fontWeight: FontWeight.w800,
      color: colors.textPrimary,
      height: 1,
    );

    Widget side(String name, Color color, String formation) {
      return Column(
        children: [
          Text(
            turkishUpperCase(name),
            style: AppTheme.condensed(
              fontSize: 18,
              color: color,
              letterSpacing: 1,
            ),
          ),
          Text(
            formation,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: colors.textMuted),
          ),
        ],
      );
    }

    return AppCard(
      child: Column(
        children: [
          Text(
            formatMatchDate(_match.date),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: side('Kırmızı', colors.red, _match.redFormation)),
              Text(
                '${_match.redScore} — ${_match.blueScore}',
                style: scoreStyle,
              ),
              Expanded(child: side('Mavi', colors.blue, _match.blueFormation)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTeam(String team) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    // Kaleci en üstte.
    final stats = [
      ..._match.stats.where((s) => s.team == team && s.playedGoalkeeper),
      ..._match.stats.where((s) => s.team == team && !s.playedGoalkeeper),
    ];

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: teamColor(context, team),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                turkishUpperCase(teamName(team)),
                style: AppTheme.condensed(
                  fontSize: 20,
                  color: teamColor(context, team),
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final stat in stats)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              // Silinmiş oyuncu soluk görünür.
              child: Opacity(
                opacity: _isDeleted(stat) ? 0.6 : 1,
                child: Row(
                  children: [
                    PlayerAvatar(
                      name: stat.playerName,
                      isGoalkeeper: stat.playedGoalkeeper,
                      size: 36,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Maç anındaki isim: oyuncu silinmiş olsa da görünür.
                          NameWithNumber(
                            name: stat.playerName,
                            number: stat.number,
                            style: textTheme.titleSmall,
                            deleted: _isDeleted(stat),
                          ),
                          Text(
                            _summary(stat),
                            style: textTheme.bodySmall?.copyWith(
                              color: stat.playedGoalkeeper
                                  ? colors.gold
                                  : colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _summary(PlayerMatchStat stat) {
    if (stat.playedGoalkeeper) {
      return 'Kaleci · ${stat.saves} kurtarış · '
          '${stat.goalsConceded} yenen gol';
    }
    if (stat.goals == 0 && stat.assists == 0) return 'Gol ya da asist yok';
    return '${stat.goals} gol · ${stat.assists} asist';
  }
}
