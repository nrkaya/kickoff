import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/match.dart';
import '../models/player.dart';
import '../services/match_storage.dart';
import '../services/player_storage.dart';
import '../services/stats_service.dart';
import '../utils/dates.dart';
import 'match_detail_screen.dart';
import '../widgets/number_tag.dart';

enum _View { players, matches }

/// Oyuncular görünümündeki sıralama ölçütü.
enum _Ranking {
  goals('Gol'),
  assists('Asist'),
  contributions('Gol+Asist'),
  matches('Maç'),
  wins('Galibiyet');

  final String label;

  const _Ranking(this.label);

  int valueOf(PlayerCareer career) => switch (this) {
    _Ranking.goals => career.goals,
    _Ranking.assists => career.assists,
    _Ranking.contributions => career.goalContributions,
    _Ranking.matches => career.matches,
    _Ranking.wins => career.wins,
  };
}

// İlk üç sıranın rozet renkleri.
const _medalColors = [
  Color(0xFFFFC107), // altın
  Color(0xFFB0BEC5), // gümüş
  Color(0xFFCD7F32), // bronz
];

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  List<Player> _players = [];
  List<Match> _matches = [];
  bool _isLoading = true;

  _View _view = _View.players;
  _Ranking _ranking = _Ranking.goals;

  // HomeShell sekme değişince bu ekranı yeniden oluşturur; veriler her
  // açılışta yeniden yüklenir.
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final players = await PlayerStorage.loadPlayers();
    final matches = await MatchStorage.loadMatches();
    if (!mounted) return;
    setState(() {
      _players = players;
      _matches = matches;
      _isLoading = false;
    });
  }

  Future<void> _openMatch(Match match) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => MatchDetailScreen(match: match)),
    );
    // Maç düzenlenmiş ya da silinmiş olabilir.
    await _load();
  }

  String _nameOf(String playerId) =>
      _players.firstWhere((p) => p.id == playerId).name;

  int _numberOf(String playerId) =>
      _players.firstWhere((p) => p.id == playerId).number;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İstatistik')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_matches.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            "Henüz kayıtlı maç yok. Takımları kurup maç sonunda 'Maçı Kaydet'e bas.",
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SegmentedButton<_View>(
            segments: const [
              ButtonSegment(
                value: _View.players,
                icon: Icon(Icons.person),
                label: Text('Oyuncular'),
              ),
              ButtonSegment(
                value: _View.matches,
                icon: Icon(Icons.history),
                label: Text('Maçlar'),
              ),
            ],
            selected: {_view},
            onSelectionChanged: (selection) {
              setState(() => _view = selection.first);
            },
          ),
        ),
        Expanded(
          child: _view == _View.players
              ? _buildPlayersView()
              : _buildMatchesView(),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // Oyuncular: sıralama tablosu ve kaleciler.

  Widget _buildPlayersView() {
    final careers = allCareers(_players, _matches);
    int byName(PlayerCareer a, PlayerCareer b) =>
        _nameOf(a.playerId)
            .toLowerCase()
            .compareTo(_nameOf(b.playerId).toLowerCase());

    // Maçı olanlar ölçüte göre, hiç oynamamışlar en sonda.
    final played = careers.where((c) => c.matches > 0).toList()
      ..sort((a, b) {
        final byValue = _ranking.valueOf(b).compareTo(_ranking.valueOf(a));
        return byValue != 0 ? byValue : byName(a, b);
      });
    final unplayed = careers.where((c) => c.matches == 0).toList()
      ..sort(byName);

    final keepers = careers.where((c) => c.gkMatches > 0).toList()
      ..sort((a, b) {
        final bySaves = b.saves.compareTo(a.saves);
        return bySaves != 0 ? bySaves : b.gkMatches.compareTo(a.gkMatches);
      });

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final ranking in _Ranking.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(ranking.label),
                    selected: ranking == _ranking,
                    onSelected: (_) => setState(() => _ranking = ranking),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < played.length; i++)
          _buildRankingTile(played[i], rank: i + 1),
        for (final career in unplayed)
          // Hiç maçı olmayanlar soluk.
          Opacity(opacity: 0.45, child: _buildRankingTile(career)),
        if (keepers.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
            child: Text(
              'Kaleciler',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final career in keepers) _buildKeeperTile(career),
        ],
      ],
    );
  }

  Widget _buildRankingTile(PlayerCareer career, {int? rank}) {
    // İlk üçe madalya; ölçütte 0'da kalana (ör. hiç gol atmamış) verilmez.
    final medal = rank != null && rank <= 3 && _ranking.valueOf(career) > 0
        ? _medalColors[rank - 1]
        : null;
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: medal ?? colorScheme.surfaceContainerHighest,
        foregroundColor: medal != null ? Colors.black : colorScheme.onSurface,
        child: Text(
          rank == null ? '–' : '$rank',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      title: NameWithNumber(
        name: _nameOf(career.playerId),
        number: _numberOf(career.playerId),
      ),
      subtitle: Text(
        '${career.matches} maç · ${career.wins}G '
        '${career.draws}B ${career.losses}M',
      ),
      trailing: Text(
        '${_ranking.valueOf(career)}',
        style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildKeeperTile(PlayerCareer career) {
    // Maç başına yenen gol, bir ondalık basamak ("1,8").
    final perMatch = NumberFormat(
      '0.0',
      'tr_TR',
    ).format(career.goalsConceded / career.gkMatches);

    return ListTile(
      leading: CircleAvatar(
        radius: 16,
        backgroundColor: Colors.yellow.shade600,
        foregroundColor: Colors.black,
        child: const Icon(Icons.sports_handball, size: 18),
      ),
      title: NameWithNumber(
        name: _nameOf(career.playerId),
        number: _numberOf(career.playerId),
      ),
      subtitle: Text(
        '${career.gkMatches} maç · ${career.goalsConceded} yenen gol · '
        '${career.cleanSheets} gol yemeden · maç başı $perMatch',
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${career.saves}',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          Text('kurtarış', style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Maçlar: geçmiş.

  Widget _buildMatchesView() {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: _matches.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final match = _matches[index];
        return ListTile(
          title: Text(formatMatchDate(match.date)),
          subtitle: Text('${match.redFormation} vs ${match.blueFormation}'),
          trailing: _buildScore(match),
          onTap: () => _openMatch(match),
        );
      },
    );
  }

  /// Skor; kazanan takımın skoru kalın.
  Widget _buildScore(Match match) {
    final style = Theme.of(context).textTheme.titleLarge;
    final bold = style?.copyWith(fontWeight: FontWeight.w900);
    final light = style?.copyWith(fontWeight: FontWeight.w300);

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '${match.redScore}',
            style: match.redScore > match.blueScore ? bold : light,
          ),
          TextSpan(text: ' — ', style: light),
          TextSpan(
            text: '${match.blueScore}',
            style: match.blueScore > match.redScore ? bold : light,
          ),
        ],
      ),
    );
  }
}
