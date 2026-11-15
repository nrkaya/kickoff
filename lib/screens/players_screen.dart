import 'package:flutter/material.dart';

import '../data/sample_players.dart';
import '../models/match.dart';
import '../models/player.dart';
import '../services/match_storage.dart';
import '../services/player_storage.dart';
import '../services/stats_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../utils/turkish.dart';
import '../widgets/app_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/number_tag.dart';
import '../widgets/player_avatar.dart';
import '../widgets/save_guard.dart';
import '../widgets/search_field.dart';
import '../widgets/staggered_entry.dart';
import '../widgets/star_rating.dart';
import 'player_card_sheet.dart';
import 'player_form_sheet.dart';

enum _MenuAction { addSamples }

class PlayersScreen extends StatefulWidget {
  const PlayersScreen({super.key});

  @override
  State<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends State<PlayersScreen> {
  List<Player> _players = [];
  List<Match> _matches = [];
  bool _isLoading = true;
  String _query = '';

  /// Liste kaydırılınca "Oyuncu Ekle" butonu sadece ikona küçülür.
  final _scrollController = ScrollController();
  bool _fabExtended = true;

  /// Kayıt yazılamadığı için liste kaç kez kayıttan geri yüklendi.
  int _reloads = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      final extended = _scrollController.offset <= 0;
      if (extended != _fabExtended) setState(() => _fabExtended = extended);
    });
    _loadPlayers();
  }

  @override
  void dispose() {
    _scrollController.dispose();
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

  /// Listeyi kaydeder. Telefon yazamazsa haber verir, kayıttaki listeye
  /// döner ve false döner.
  Future<bool> _savePlayers() async {
    if (await trySave(context, () => PlayerStorage.savePlayers(_players))) {
      return true;
    }
    // Silinemeyen oyuncunun kaydırılıp atılmış kartı yeniden kullanılmasın.
    _reloads++;
    await _loadPlayers();
    return false;
  }

  void _sortPlayers() {
    _players.sort((a, b) => turkishCompare(a.name, b.name));
  }

  /// Arama metnine uyan oyuncular (büyük/küçük harf ve Türkçe harf farkı
  /// gözetmeden).
  List<Player> get _visiblePlayers {
    final query = turkishLowerCase(_query.trim());
    if (query.isEmpty) return _players;
    return _players
        .where((p) => turkishLowerCase(p.name).contains(query))
        .toList();
  }

  Future<void> _openForm([Player? player]) async {
    var result = await showPlayerFormSheet(
      context,
      player: player,
      existingPlayers: _players,
    );
    if (result == null) return;

    // Yeni oyuncu, maç geçmişindeki silinmiş bir oyuncuyla aynı isimdeyse
    // eski istatistikleriyle birleştirilebilir (düzenlemede sorulmaz).
    if (player == null) {
      final deletedId = findDeletedPlayerId(result.name, _players, _matches);
      if (deletedId != null && await _confirmMerge(deletedId)) {
        result = result.copyWith(id: deletedId);
      }
      if (!mounted) return;
    }
    final saved = result;

    setState(() {
      final index = _players.indexWhere((p) => p.id == saved.id);
      if (index == -1) {
        _players.add(saved);
      } else {
        _players[index] = saved;
      }
      _sortPlayers();
    });
    await _savePlayers();
  }

  /// Silinmiş oyuncunun eski istatistikleriyle birleştirilsin mi.
  Future<bool> _confirmMerge(String deletedId) async {
    final matchCount = careerFor(deletedId, _matches).matches;
    final merge = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eski istatistikler bulundu'),
        content: Text(
          'Geçmiş maçlarda bu isimde silinmiş bir oyuncu var '
          '($matchCount maç). Eski istatistikleriyle birleştirilsin mi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Yeni oyuncu olarak ekle'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Birleştir'),
          ),
        ],
      ),
    );
    return merge == true;
  }

  /// Maç kaydı olan oyuncu silinmeden önce onay sorulur. Maçlardaki
  /// istatistikleri silinmez, maç geçmişinde ismiyle görünmeye devam eder.
  Future<bool> _confirmDelete(Player player) async {
    final matchCount = careerFor(player.id, _matches).matches;
    if (matchCount == 0) return true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Oyuncu silinsin mi?'),
        content: const Text(
          'Oyuncu listeden ve istatistik tablolarından kaldırılacak. '
          'Maç geçmişinde ismi görünmeye devam edecek.',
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
    return confirmed == true;
  }

  Future<void> _deletePlayer(Player player) async {
    setState(() => _players.remove(player));
    if (!await _savePlayers() || !mounted) return;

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
              _savePlayers();
            },
          ),
        ),
      );
  }

  /// Örnek kadrodan listede aynı isimde olmayanları ekler.
  Future<void> _addSamplePlayers() async {
    final added = samplePlayersToAdd(_players);
    if (added.isNotEmpty) {
      setState(() {
        _players.addAll(added);
        _sortPlayers();
      });
      if (!await _savePlayers()) return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            added.isEmpty
                ? 'Örnek oyuncuların hepsi zaten listede'
                : '${added.length} örnek oyuncu eklendi',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        // Büyük başlık, yanında soluk renkle oyuncu sayısı.
        title: Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Oyuncular'),
              TextSpan(
                text: '  ${_players.length}',
                style: TextStyle(color: colors.textMuted),
              ),
            ],
          ),
        ),
        actions: [
          // Liste yüklenmeden eklenen oyuncular yüklenen listeyle karışmasın.
          if (!_isLoading)
            PopupMenuButton<_MenuAction>(
              tooltip: 'Diğer',
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (action) => switch (action) {
                _MenuAction.addSamples => _addSamplePlayers(),
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: _MenuAction.addSamples,
                  child: ListTile(
                    leading: Icon(Icons.playlist_add_rounded),
                    title: Text('Örnek oyuncuları ekle'),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: _buildBody(),
      // Liste yüklenmeden eklenen oyuncu, yüklenen listenin üstüne yazılmasın.
      floatingActionButton: _isLoading ? null : _buildAddButton(),
    );
  }

  /// "Oyuncu Ekle" butonu. Liste kaydırılınca yazısı soluklaşarak kayar ve
  /// buton sadece + ikonuna küçülür; en üste dönünce yeniden açılır.
  Widget _buildAddButton() {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _fabExtended ? 1 : 0),
      duration: AppMotion.of(context, AppMotion.medium),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => FloatingActionButton.extended(
        onPressed: () => _openForm(),
        tooltip: 'Oyuncu ekle',
        // Kapalıyken kare (56x56), açıkken normal kenar boşlukları.
        extendedPadding: EdgeInsetsDirectional.only(start: 16, end: 16 + 4 * t),
        extendedIconLabelSpacing: 8 * t,
        icon: const Icon(Icons.add),
        label: ClipRect(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: t,
            child: Opacity(
              opacity: t,
              child: Text(turkishUpperCase('Oyuncu Ekle')),
            ),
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
      return EmptyState(
        icon: Icons.group_add_rounded,
        title: 'Henüz oyuncu yok',
        message: 'Halı saha kadronu kurmak için ilk oyuncuyu ekle.',
        actionLabel: 'Oyuncu Ekle',
        onAction: () => _openForm(),
        secondaryActionLabel:
            'Örnek Kadroyu Yükle (${samplePlayers.length} oyuncu)',
        onSecondaryAction: _addSamplePlayers,
      );
    }

    final careers = {
      for (final career in allCareers(_players, _matches))
        career.playerId: career,
    };
    final visible = _visiblePlayers;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: SearchField(
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Sonuç yok',
                  message: '"${_query.trim()}" ile eşleşen oyuncu yok.',
                )
              : ListView.separated(
                  controller: _scrollController,
                  // Son satır + butonunun altında kalmasın.
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: visible.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final player = visible[index];
                    return StaggeredEntry(
                      index: index,
                      child: _SwipeToDelete(
                        key: ValueKey('${player.id}/$_reloads'),
                        id: player.id,
                        confirm: () => _confirmDelete(player),
                        onDeleted: () => _deletePlayer(player),
                        child: _buildPlayerCard(player, careers[player.id]!),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPlayerCard(Player player, PlayerCareer career) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => _openForm(player),
      // Uzun basınca oyuncu kartı; normal dokunuş düzenleme formunu açar.
      onLongPress: () =>
          showPlayerCard(context, player: player, matches: _matches),
      child: Row(
        children: [
          PlayerAvatar(name: player.name, isGoalkeeper: player.isGoalkeeper),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NameWithNumber(
                  name: player.name,
                  number: player.number,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                StarRating(rating: player.rating, size: 16),
                if (career.matches > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    '⚽ ${career.goals}  🅰️ ${career.assists}  '
                    '🏟️ ${career.matches} maç'
                    '${career.gkMatches > 0 ? '  🧤 ${career.saves} kurtarış' : ''}',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (player.isGoalkeeper)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: ShapeDecoration(
                color: colors.gold.withValues(alpha: 0.15),
                shape: const StadiumBorder(),
              ),
              child: Text(
                'Kaleci',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.gold,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sola kaydırınca silinen kart. Arkada kırmızı zeminde bir çöp kutusu
/// görünür; kaydırma ilerledikçe büyür.
class _SwipeToDelete extends StatefulWidget {
  final String id;
  final Future<bool> Function() confirm;
  final VoidCallback onDeleted;
  final Widget child;

  const _SwipeToDelete({
    super.key,
    required this.id,
    required this.confirm,
    required this.onDeleted,
    required this.child,
  });

  @override
  State<_SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<_SwipeToDelete> {
  /// Kaydırmanın ilerlemesi, 0–1.
  double _progress = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final iconScale = AppMotion.reduced(context)
        ? 1.0
        : 0.6 + (_progress * 1.6).clamp(0.0, 0.8);

    return Dismissible(
      key: ValueKey('sil-${widget.id}'),
      direction: DismissDirection.endToStart,
      onUpdate: (details) => setState(() => _progress = details.progress),
      confirmDismiss: (_) => widget.confirm(),
      onDismissed: (_) => widget.onDeleted(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: colors.red,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        ),
        child: Transform.scale(
          scale: iconScale,
          child: Icon(Icons.delete_rounded, color: colors.onTeam, size: 28),
        ),
      ),
      child: widget.child,
    );
  }
}
