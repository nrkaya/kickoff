import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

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

  // GEÇİCİ (Aşama 6B.1–6B.2): saha çizimini ve rozetleri telefonda kontrol
  // etmek için. 6B.5'te bu ekran sekmeli yapıya geçince kaldırılacak.
  List<Widget> _buildTemporaryPreview() {
    final red = Colors.red.shade700;
    final blue = Colors.blue.shade700;

    Widget pitchWithTokens(bool half, List<Widget> tokens) {
      return Stack(
        children: [
          AspectRatio(
            aspectRatio: half
                ? PitchPainter.halfAspectRatio
                : PitchPainter.fullAspectRatio,
            child: CustomPaint(painter: PitchPainter(halfOnly: half)),
          ),
          Positioned.fill(
            child: Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                runSpacing: 8,
                children: tokens,
              ),
            ),
          ),
        ],
      );
    }

    return [
      pitchWithTokens(false, [
        for (var i = 0; i < _result.teamA.length; i++)
          PlayerToken(
            label: '${i + 1}',
            name: _result.teamA[i].name,
            teamColor: red,
            isGoalkeeper: _result.teamA[i].isGoalkeeper,
          ),
        for (final player in _result.teamB)
          PlayerToken(
            label: initials(player.name),
            name: player.name,
            teamColor: blue,
            isGoalkeeper: player.isGoalkeeper,
          ),
      ]),
      const SizedBox(height: 16),
      pitchWithTokens(true, [
        for (final player in _result.teamA)
          PlayerToken(
            label: initials(player.name),
            name: player.name,
            teamColor: red,
            isGoalkeeper: player.isGoalkeeper,
            size: 52,
          ),
      ]),
      const SizedBox(height: 16),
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
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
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

    return Column(
      children: [red, const SizedBox(height: 16), blue],
    );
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
