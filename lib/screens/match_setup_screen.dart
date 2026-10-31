import 'package:flutter/material.dart';

import '../models/match.dart';
import '../models/player.dart';
import '../services/match_storage.dart';
import '../services/player_storage.dart';
import '../services/team_balancer.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../utils/turkish.dart';
import '../widgets/app_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/number_tag.dart';
import '../widgets/player_avatar.dart';
import '../widgets/primary_button.dart';
import '../widgets/staggered_entry.dart';
import '../widgets/star_rating.dart';
import 'teams_screen.dart';

class MatchSetupScreen extends StatefulWidget {
  const MatchSetupScreen({super.key});

  @override
  State<MatchSetupScreen> createState() => _MatchSetupScreenState();
}

class _MatchSetupScreenState extends State<MatchSetupScreen> {
  List<Player> _players = [];
  final Set<String> _selectedIds = {};
  bool _isLoading = true;
  String _query = '';

  /// En son kaydedilen maç; "Son maçın kadrosu" için. Hiç maç yoksa null.
  Match? _lastMatch;

  /// "Takımları Kur"a basıldı, takımlar kuruluyor.
  bool _isBalancing = false;

  // HomeShell sekme değişince bu ekranı yeniden oluşturur. Bu yüzden
  // Oyuncular sekmesindeki değişiklikler burada hep güncel görünür.
  @override
  void initState() {
    super.initState();
    _loadPlayers();
  }

  Future<void> _loadPlayers() async {
    final players = await PlayerStorage.loadPlayers();
    final matches = await MatchStorage.loadMatches();
    if (!mounted) return;
    setState(() {
      _players = players..sort((a, b) => turkishCompare(a.name, b.name));
      // Maçlar yeniden eskiye sıralı gelir.
      _lastMatch = matches.firstOrNull;
      _isLoading = false;
    });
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

  /// Son maçta oynayıp hâlâ kayıtlı olan oyuncuları seçer.
  void _selectLastLineup() {
    final playedIds = {for (final stat in _lastMatch!.stats) stat.playerId};
    setState(() {
      _selectedIds
        ..clear()
        ..addAll(_players.map((p) => p.id).where(playedIds.contains));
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

  void _toggle(Player player) {
    setState(() {
      if (!_selectedIds.remove(player.id)) _selectedIds.add(player.id);
    });
  }

  Future<void> _buildTeams() async {
    setState(() => _isBalancing = true);
    // Algoritma anında çalışıyor; bu kısa bekleme sadece "dengeleniyor"
    // hissi için. Animasyonlar kapalıysa beklenmez.
    if (!AppMotion.reduced(context)) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
    if (!mounted) return;

    final selected = _selectedPlayers;
    final result = TeamBalancer.balance(selected);
    setState(() => _isBalancing = false);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TeamsScreen(players: selected, result: result),
      ),
    );
  }

  /// "12 oyuncu · 6v6"; tek sayıda "7v6".
  String get _summary {
    final count = _selectedIds.length;
    if (count < 2) return '$count oyuncu seçildi';
    return '$count oyuncu · ${(count + 1) ~/ 2}v${count ~/ 2}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Maç Kur')),
      body: _buildBody(),
      bottomNavigationBar: _players.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: PrimaryButton(
                  label: 'Takımları Kur',
                  icon: Icons.groups_rounded,
                  loading: _isBalancing,
                  loadingLabel: 'Dengeleniyor…',
                  loadingIndicator: const _SpinningBall(),
                  onPressed: _selectedIds.length < 2 ? null : _buildTeams,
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
      return const EmptyState(
        icon: Icons.sports_soccer_rounded,
        title: 'Henüz oyuncu yok',
        message: 'Önce Oyuncular sekmesinden oyuncu ekle.',
      );
    }

    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final selectedGoalkeepers = _selectedPlayers
        .where((p) => p.isGoalkeeper)
        .length;
    final visible = _visiblePlayers;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Oyuncu ara',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            textInputAction: TextInputAction.search,
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 0),
          child: Row(
            children: [
              Expanded(child: Text(_summary, style: textTheme.titleMedium)),
              TextButton(
                onPressed: _toggleAll,
                child: Text(_allSelected ? 'Seçimi Temizle' : 'Tümünü Seç'),
              ),
            ],
          ),
        ),
        if (_lastMatch != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                avatar: const Icon(Icons.history_rounded),
                label: const Text('Son maçın kadrosu'),
                onPressed: _selectLastLineup,
              ),
            ),
          ),
        if (selectedGoalkeepers < 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: colors.gold),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Kaleci sayısı 2\'den az, takımlardan biri kalecisiz olabilir.',
                    style: textTheme.bodySmall?.copyWith(color: colors.gold),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: visible.isEmpty
              ? EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Sonuç yok',
                  message: '"${_query.trim()}" ile eşleşen oyuncu yok.',
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 128,
                  ),
                  itemCount: visible.length,
                  itemBuilder: (context, index) => StaggeredEntry(
                    index: index,
                    child: _buildPlayerCard(visible[index]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildPlayerCard(Player player) {
    final colors = context.appColors;
    final selected = _selectedIds.contains(player.id);

    // Seçili kart: vurgu kenarlığı, onay işareti ve hafif büyüme.
    return AnimatedScale(
      scale: selected ? 1.03 : 1,
      duration: AppMotion.of(context, AppMotion.fast),
      child: AppCard(
        padding: const EdgeInsets.all(12),
        borderColor: selected ? colors.accent : null,
        borderWidth: selected ? 2 : 1,
        onTap: () => _toggle(player),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlayerAvatar(
                  name: player.name,
                  isGoalkeeper: player.isGoalkeeper,
                  size: 40,
                ),
                const Spacer(),
                AnimatedSwitcher(
                  duration: AppMotion.of(context, AppMotion.fast),
                  child: selected
                      ? Icon(
                          Icons.check_circle_rounded,
                          key: const ValueKey('secili'),
                          color: colors.accent,
                          semanticLabel: 'Seçili',
                        )
                      : Icon(
                          Icons.radio_button_unchecked_rounded,
                          key: const ValueKey('secili-degil'),
                          color: colors.outline,
                        ),
                ),
              ],
            ),
            const Spacer(),
            NameWithNumber(
              name: player.name,
              number: player.number,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            StarRating(rating: player.rating, size: 14),
          ],
        ),
      ),
    );
  }
}

/// "Dengeleniyor…" sırasında dönen top.
class _SpinningBall extends StatefulWidget {
  const _SpinningBall();

  @override
  State<_SpinningBall> createState() => _SpinningBallState();
}

class _SpinningBallState extends State<_SpinningBall>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: const Icon(Icons.sports_soccer_rounded),
    );
  }
}
