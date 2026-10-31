import 'package:flutter/material.dart';

import '../models/player.dart';
import '../services/player_storage.dart';
import '../services/team_balancer.dart';
import '../widgets/star_rating.dart';
import 'teams_screen.dart';
import '../widgets/number_tag.dart';

class MatchSetupScreen extends StatefulWidget {
  const MatchSetupScreen({super.key});

  @override
  State<MatchSetupScreen> createState() => _MatchSetupScreenState();
}

class _MatchSetupScreenState extends State<MatchSetupScreen> {
  List<Player> _players = [];
  final Set<String> _selectedIds = {};
  bool _isLoading = true;

  // HomeShell sekme değişince bu ekranı yeniden oluşturur. Bu yüzden
  // Oyuncular sekmesindeki değişiklikler burada hep güncel görünür.
  @override
  void initState() {
    super.initState();
    _loadPlayers();
  }

  Future<void> _loadPlayers() async {
    final players = await PlayerStorage.loadPlayers();
    if (!mounted) return;
    setState(() {
      _players = players
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      _isLoading = false;
    });
  }

  List<Player> get _selectedPlayers =>
      _players.where((p) => _selectedIds.contains(p.id)).toList();

  bool get _allSelected =>
      _players.isNotEmpty && _selectedIds.length == _players.length;

  void _toggleAll() {
    setState(() {
      if (_allSelected) {
        _selectedIds.clear();
      } else {
        _selectedIds.addAll(_players.map((p) => p.id));
      }
    });
  }

  void _buildTeams() {
    final selected = _selectedPlayers;
    final result = TeamBalancer.balance(selected);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TeamsScreen(players: selected, result: result),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Maç Kur')),
      body: _buildBody(),
      bottomNavigationBar: _players.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: _selectedIds.length < 2 ? null : _buildTeams,
                icon: const Icon(Icons.groups),
                label: const Text('Takımları Kur'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_players.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Önce Oyuncular sekmesinden oyuncu ekle.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final selectedGoalkeepers = _selectedPlayers
        .where((p) => p.isGoalkeeper)
        .length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${_selectedIds.length} oyuncu seçildi',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: _toggleAll,
                child: Text(_allSelected ? 'Seçimi Temizle' : 'Tümünü Seç'),
              ),
            ],
          ),
        ),
        if (selectedGoalkeepers < 2) _buildGoalkeeperWarning(),
        const Divider(),
        Expanded(
          child: ListView.builder(
            itemCount: _players.length,
            itemBuilder: (context, index) => _buildPlayerTile(_players[index]),
          ),
        ),
      ],
    );
  }

  Widget _buildGoalkeeperWarning() {
    // Açık temada koyu, koyu temada açık turuncu: iki temada da okunsun.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? Colors.orange.shade300 : Colors.orange.shade800;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Kaleci sayısı 2\'den az, takımlardan biri kalecisiz olabilir.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerTile(Player player) {
    return CheckboxListTile(
      value: _selectedIds.contains(player.id),
      onChanged: (checked) {
        setState(() {
          if (checked == true) {
            _selectedIds.add(player.id);
          } else {
            _selectedIds.remove(player.id);
          }
        });
      },
      controlAffinity: ListTileControlAffinity.leading,
      title: NameWithNumber(name: player.name, number: player.number),
      subtitle: StarRating(rating: player.rating, size: 16),
      secondary: player.isGoalkeeper
          ? Icon(
              Icons.shield,
              color: Theme.of(context).colorScheme.primary,
              semanticLabel: 'Kaleci',
            )
          : null,
    );
  }
}
