import 'package:flutter/material.dart';

import '../models/match.dart';
import '../models/player.dart';
import '../services/match_storage.dart';
import '../services/player_storage.dart';
import '../services/stats_service.dart';
import '../utils/initials.dart';
import '../widgets/star_rating.dart';
import 'player_card_sheet.dart';
import 'player_form_sheet.dart';
import '../widgets/number_tag.dart';

class PlayersScreen extends StatefulWidget {
  const PlayersScreen({super.key});

  @override
  State<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends State<PlayersScreen> {
  List<Player> _players = [];
  List<Match> _matches = [];
  bool _isLoading = true;

  /// Silinmiş ama Geri Al süresi dolmamış oyuncular. Geri alınmazlarsa
  /// maçlardaki istatistikleri de silinir.
  final Set<String> _pendingDeletions = {};

  @override
  void initState() {
    super.initState();
    _loadPlayers();
  }

  @override
  void dispose() {
    // Sekme değişince SnackBar kapanır ama sonucu gelmez; Geri Al artık
    // mümkün değil, bekleyen silmeleri tamamla.
    _pendingDeletions.forEach(MatchStorage.removePlayerStats);
    super.dispose();
  }

  Future<void> _loadPlayers() async {
    final players = await PlayerStorage.loadPlayers();
    final matches = await MatchStorage.loadMatches();
    if (!mounted) return;
    setState(() {
      _players = players;
      _matches = matches;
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

  /// Maç kaydı olan oyuncu silinmeden önce onay sorulur.
  Future<bool> _confirmDelete(Player player) async {
    final matchCount = careerFor(player.id, _matches).matches;
    if (matchCount == 0) return true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Oyuncu silinsin mi?'),
        content: Text(
          '${withGenitive(player.name)} $matchCount maçlık istatistikleri de '
          'silinecek. Emin misin?',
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
    return confirmed == true;
  }

  void _deletePlayer(Player player) {
    setState(() => _players.remove(player));
    PlayerStorage.savePlayers(_players);
    _pendingDeletions.add(player.id);

    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final snackBar = messenger.showSnackBar(
      SnackBar(
        content: Text('${player.name} silindi'),
        // Aksiyonlu SnackBar varsayılan olarak kapanmıyor, kapansın.
        persist: false,
        action: SnackBarAction(
          label: 'Geri Al',
          onPressed: () {
            // İstatistikler henüz silinmedi; oyuncuyla birlikte geri gelir.
            _pendingDeletions.remove(player.id);
            setState(() {
              _players.add(player);
              _sortPlayers();
            });
            PlayerStorage.savePlayers(_players);
          },
        ),
      ),
    );

    snackBar.closed.then((reason) {
      // Geri alınmadan kapandı: oyuncunun maç istatistiklerini sil.
      if (reason != SnackBarClosedReason.action &&
          _pendingDeletions.remove(player.id)) {
        MatchStorage.removePlayerStats(player.id);
      }
    });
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

    final careers = {
      for (final career in allCareers(_players, _matches))
        career.playerId: career,
    };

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
          confirmDismiss: (_) => _confirmDelete(player),
          onDismissed: (_) => _deletePlayer(player),
          child: _buildPlayerTile(player, careers[player.id]!),
        );
      },
    );
  }

  Widget _buildPlayerTile(Player player, PlayerCareer career) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListTile(
      leading: CircleAvatar(
        child: Text(player.name.characters.first.toUpperCase()),
      ),
      title: NameWithNumber(name: player.name, number: player.number),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          StarRating(rating: player.rating, size: 16),
          if (career.matches > 0)
            Text(
              '⚽ ${career.goals}  🅰️ ${career.assists}  '
              '🏟️ ${career.matches} maç'
              '${career.gkMatches > 0 ? '  🧤 ${career.saves} kurtarış' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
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
      // Uzun basınca oyuncu kartı; normal dokunuş düzenleme formunu açar.
      onLongPress: () =>
          showPlayerCard(context, player: player, matches: _matches),
    );
  }
}
