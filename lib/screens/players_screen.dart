import 'package:flutter/material.dart';

import '../models/player.dart';
import '../services/player_storage.dart';
import '../widgets/star_rating.dart';
import 'player_form_sheet.dart';

class PlayersScreen extends StatefulWidget {
  const PlayersScreen({super.key});

  @override
  State<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends State<PlayersScreen> {
  List<Player> _players = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPlayers();
  }

  Future<void> _loadPlayers() async {
    final players = await PlayerStorage.loadPlayers();
    if (!mounted) return;
    setState(() {
      _players = players;
      _sortPlayers();
      _isLoading = false;
    });
  }

  void _sortPlayers() {
    _players.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
  }

  Future<void> _openForm([Player? player]) async {
    final result = await showPlayerFormSheet(
      context,
      player: player,
      existingPlayers: _players,
    );
    if (result == null) return;

    setState(() {
      final index = _players.indexWhere((p) => p.id == result.id);
      if (index == -1) {
        _players.add(result);
      } else {
        _players[index] = result;
      }
      _sortPlayers();
    });
    await PlayerStorage.savePlayers(_players);
  }

  void _deletePlayer(Player player) {
    setState(() => _players.remove(player));
    PlayerStorage.savePlayers(_players);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${player.name} silindi'),
          // Aksiyonlu SnackBar varsayılan olarak kapanmıyor, kapansın.
          persist: false,
          action: SnackBarAction(
            label: 'Geri Al',
            onPressed: () {
              setState(() {
                _players.add(player);
                _sortPlayers();
              });
              PlayerStorage.savePlayers(_players);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Oyuncular (${_players.length})')),
      body: _buildBody(),
      // Liste yüklenmeden eklenen oyuncu, yüklenen listenin üstüne yazılmasın.
      floatingActionButton: _isLoading
          ? null
          : FloatingActionButton(
              onPressed: () => _openForm(),
              tooltip: 'Oyuncu ekle',
              child: const Icon(Icons.add),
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
            'Henüz oyuncu yok. + ile ilk oyuncuyu ekle.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      // Son satır + butonunun altında kalmasın.
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: _players.length,
      itemBuilder: (context, index) {
        final player = _players[index];
        return Dismissible(
          key: ValueKey(player.id),
          direction: DismissDirection.endToStart,
          background: Container(
            color: Theme.of(context).colorScheme.error,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Icon(
              Icons.delete,
              color: Theme.of(context).colorScheme.onError,
            ),
          ),
          onDismissed: (_) => _deletePlayer(player),
          child: _buildPlayerTile(player),
        );
      },
    );
  }

  Widget _buildPlayerTile(Player player) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      leading: CircleAvatar(
        child: Text(player.name.characters.first.toUpperCase()),
      ),
      title: Text(player.name, overflow: TextOverflow.ellipsis),
      subtitle: StarRating(rating: player.rating, size: 16),
      trailing: player.isGoalkeeper
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shield, color: colorScheme.primary, size: 20),
                const SizedBox(width: 4),
                Text('Kaleci', style: TextStyle(color: colorScheme.primary)),
              ],
            )
          : null,
      onTap: () => _openForm(player),
    );
  }
}
