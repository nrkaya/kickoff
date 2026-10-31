import 'package:flutter/material.dart';

import '../models/match.dart';
import '../services/match_storage.dart';
import '../utils/dates.dart';
import '../utils/initials.dart';
import '../widgets/team_colors.dart';
import 'match_record_screen.dart';
import '../widgets/number_tag.dart';

/// Kayıtlı bir maçın skoru ve oyuncu istatistikleri. Düzenlenebilir,
/// silinebilir. Silinirse true ile geri döner.
class MatchDetailScreen extends StatefulWidget {
  final Match match;

  const MatchDetailScreen({super.key, required this.match});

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

  Future<void> _edit() async {
    final updated = await Navigator.push<Match>(
      context,
      MaterialPageRoute(
        builder: (context) => MatchRecordScreen.edit(match: _match),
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
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await MatchStorage.deleteMatch(_match.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Maç silindi')));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(formatMatchDate(_match.date)),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Düzenle',
            onPressed: _edit,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Sil',
            onPressed: _delete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _buildScoreboard(),
          for (final team in [PlayerMatchStat.red, PlayerMatchStat.blue])
            ..._buildTeam(team),
        ],
      ),
    );
  }

  Widget _buildScoreboard() {
    final textTheme = Theme.of(context).textTheme;
    TextStyle? teamStyle(Color color) => textTheme.titleLarge?.copyWith(
      color: color,
      fontWeight: FontWeight.bold,
    );

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kırmızı',
                  textAlign: TextAlign.right,
                  style: teamStyle(redTeamColor),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '${_match.redScore} — ${_match.blueScore}',
                  style: textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(child: Text('Mavi', style: teamStyle(blueTeamColor))),
            ],
          ),
          Text(
            '${_match.redFormation} vs ${_match.blueFormation}',
            style: textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTeam(String team) {
    // Kaleci en üstte.
    final stats = [
      ..._match.stats.where((s) => s.team == team && s.playedGoalkeeper),
      ..._match.stats.where((s) => s.team == team && !s.playedGoalkeeper),
    ];

    return [
      Container(
        color: teamColor(team),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          teamName(team),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      for (final stat in stats)
        ListTile(
          leading: CircleAvatar(
            backgroundColor: stat.playedGoalkeeper
                ? Colors.yellow.shade600
                : teamColor(team),
            foregroundColor: stat.playedGoalkeeper
                ? Colors.black
                : Colors.white,
            child: Text(initials(stat.playerName)),
          ),
          // Maç anındaki isim: oyuncu silinmiş olsa da görünür.
          title: NameWithNumber(name: stat.playerName, number: stat.number),
          subtitle: Text(_summary(stat)),
        ),
    ];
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
