import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/formation.dart';
import '../models/player.dart';
import '../models/team_result.dart';
import '../services/share_text.dart';
import '../services/team_balancer.dart';
import '../utils/initials.dart';
import '../widgets/pitch_painter.dart';
import '../widgets/player_token.dart';
import '../widgets/star_rating.dart';

class TeamsScreen extends StatefulWidget {
  /// Seçilen oyuncular. Yeniden karıştırmak için gerekir.
  final List<Player> players;
  final TeamResult result;

  const TeamsScreen({super.key, required this.players, required this.result});

  @override
  State<TeamsScreen> createState() => _TeamsScreenState();
}

class _TeamsScreenState extends State<TeamsScreen> {
  late TeamResult _result;

  @override
  void initState() {
    super.initState();
    _result = widget.result;
  }

  void _reshuffle() {
    setState(() {
      _result = TeamBalancer.balance(widget.players);
    });
  }

  Future<void> _share() async {
    await SharePlus.instance.share(ShareParams(text: buildShareText(_result)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Takımlar')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildBalanceIndicator(),
            const SizedBox(height: 16),
            ..._buildTemporaryPreview(),
            _buildTeams(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _reshuffle,
                  icon: const Icon(Icons.shuffle),
                  label: const Text('Yeniden Karıştır'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _share,
                  icon: const Icon(Icons.share),
                  label: const Text('Paylaş'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // GEÇİCİ (Aşama 6B.1–6B.3): saha, rozet ve dizilişi telefonda kontrol
  // etmek için. 6B.5'te bu ekran sekmeli yapıya geçince kaldırılacak.
  List<Widget> _buildTemporaryPreview() {
    return [
      ..._previewTeam('Kırmızı', _result.teamA, Colors.red.shade700),
      ..._previewTeam('Mavi', _result.teamB, Colors.blue.shade700),
    ];
  }

  List<Widget> _previewTeam(String name, List<Player> team, Color color) {
    const tokenSize = 52.0;
    final lineup = Lineup.fromTeam(team);
    final formation = Formation.presetsFor(lineup.fieldPlayers.length).first;
    final spots = positions(formation);
    final players = [lineup.goalkeeper, ...lineup.fieldPlayers];

    return [
      Text(
        '$name · ${formation.name}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      const SizedBox(height: 8),
      AspectRatio(
        aspectRatio: PitchPainter.halfAspectRatio,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final field = PitchPainter.fieldRect(constraints.biggest);
            // Kaleci kale çizgisine çok yakın; adı sahanın altına taşabilir,
            // kesilmesin.
            return Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: PitchPainter(halfOnly: true)),
                ),
                for (var i = 0; i < players.length; i++)
                  Positioned(
                    // Rozet genişliği çapın 2.4 katı; dairenin merkezi
                    // konuma gelsin.
                    left:
                        field.left +
                        spots[i].dx * field.width -
                        tokenSize * 1.2,
                    top:
                        field.bottom -
                        spots[i].dy * field.height -
                        tokenSize / 2,
                    child: PlayerToken(
                      label: initials(players[i].name),
                      name: players[i].name,
                      teamColor: color,
                      isGoalkeeper: i == 0 && !lineup.isStandInGoalkeeper,
                      isStandInGoalkeeper: i == 0 && lineup.isStandInGoalkeeper,
                      size: tokenSize,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      // Kalecinin taşan adına yer.
      const SizedBox(height: tokenSize * 0.8),
    ];
  }

  Widget _buildBalanceIndicator() {
    final difference = _result.difference;
    // Açık temada koyu, koyu temada açık ton: iki temada da okunsun.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = difference >= 3
        ? (isDark ? Colors.orange.shade300 : Colors.orange.shade800)
        : (isDark ? Colors.green.shade300 : Colors.green.shade800);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.balance, color: color),
        const SizedBox(width: 8),
        Text(
          difference == 0 ? 'Tam denk!' : 'Puan farkı: $difference',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: color, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildTeams() {
    final red = _buildTeamCard(
      'Kırmızı Takım',
      Colors.red.shade700,
      _result.teamA,
      _result.totalA,
    );
    final blue = _buildTeamCard(
      'Mavi Takım',
      Colors.blue.shade700,
      _result.teamB,
      _result.totalB,
    );

    // Geniş ekranda (tablet, yatay telefon) kartlar yan yana.
    if (MediaQuery.sizeOf(context).width > 600) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: red),
          const SizedBox(width: 16),
          Expanded(child: blue),
        ],
      );
    }

    return Column(children: [red, const SizedBox(height: 16), blue]);
  }

  Widget _buildTeamCard(
    String name,
    Color color,
    List<Player> team,
    int total,
  ) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Kartın üst şeridi takımın renginde. İki satır: dar kartlarda
          // yan yana sığmıyor.
          Container(
            color: color,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${team.length} oyuncu · Toplam: $total',
                  style: const TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          for (final player in team)
            ListTile(
              leading: player.isGoalkeeper
                  ? Icon(Icons.shield, color: color, semanticLabel: 'Kaleci')
                  : const SizedBox(width: 24),
              title: Text(player.name, overflow: TextOverflow.ellipsis),
              trailing: StarRating(rating: player.rating, size: 14),
            ),
        ],
      ),
    );
  }
}
