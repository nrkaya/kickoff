import 'package:flutter/material.dart';

import '../models/player.dart';
import '../models/team_result.dart';

class TeamsScreen extends StatelessWidget {
  /// Seçilen oyuncular. Yeniden karıştırmak için gerekecek.
  final List<Player> players;
  final TeamResult result;

  const TeamsScreen({super.key, required this.players, required this.result});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Takımlar')),
      body: ListView(
        children: [
          _buildTeam(context, 'Kırmızı Takım', result.teamA, result.totalA),
          _buildTeam(context, 'Mavi Takım', result.teamB, result.totalB),
        ],
      ),
    );
  }

  Widget _buildTeam(
    BuildContext context,
    String name,
    List<Player> team,
    int total,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          title: Text(name, style: Theme.of(context).textTheme.titleMedium),
          trailing: Text('Toplam: $total'),
        ),
        for (final player in team)
          ListTile(
            dense: true,
            title: Text(player.name, overflow: TextOverflow.ellipsis),
          ),
      ],
    );
  }
}
