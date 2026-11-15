import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/match.dart';
import '../models/player.dart';
import '../services/match_storage.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../utils/turkish.dart';
import '../widgets/app_card.dart';
import '../widgets/counter.dart';
import '../widgets/number_tag.dart';
import '../widgets/player_avatar.dart';
import '../widgets/primary_button.dart';
import '../widgets/save_guard.dart';
import '../widgets/team_colors.dart';

const _red = PlayerMatchStat.red;
const _blue = PlayerMatchStat.blue;
const _teams = [_red, _blue];

/// Bir sayacın genişliği (iki 40'lık buton, rakam ve kenar boşluğu).
const _counterWidth = 112.0;

/// İsim sayaçların yanında bundan dara kalırsa sayaçların üstüne geçer.
const _minNameWidth = 96.0;

/// Maç sonucunu ve oyuncu istatistiklerini girme ekranı.
/// Kaydedilince kaydedilen [Match] ile geri döner.
class MatchRecordScreen extends StatefulWidget {
  /// Ekranın başladığı maç. Yeni maçta herkesin istatistiği 0'dır.
  final Match initial;
  final bool isEditing;

  /// Maçtan sonra silinmiş oyuncular. Soluk ve "(silindi)" etiketiyle
  /// görünürler, sayaçları kilitlidir.
  final Set<String> deletedPlayerIds;

  /// Ekranın üstünde bilgi şeridinde gösterilir (ör. kaleci değiştiği için
  /// sıfırlanan sayaçlar).
  final List<String> notices;

  /// Takımlar ekranından yeni maç kaydı.
  MatchRecordScreen.newMatch({
    super.key,
    required List<Player> redPlayers,
    required List<Player> bluePlayers,
    required Player redGoalkeeper,
    required Player blueGoalkeeper,
    required String redFormation,
    required String blueFormation,

    /// Oyuncu ID'si → bu maçtaki forma numarası.
    required Map<String, int> numbers,
  }) : isEditing = false,
       deletedPlayerIds = const {},
       notices = const [],
       initial = Match(
         id: DateTime.now().microsecondsSinceEpoch.toString(),
         date: DateTime.now(),
         redScore: 0,
         blueScore: 0,
         redFormation: redFormation,
         blueFormation: blueFormation,
         stats: [
           ..._emptyStats(redPlayers, redGoalkeeper, _red, numbers),
           ..._emptyStats(bluePlayers, blueGoalkeeper, _blue, numbers),
         ],
       );

  /// Kayıtlı maçı düzenleme.
  const MatchRecordScreen.edit({
    super.key,
    required Match match,
    this.deletedPlayerIds = const {},
    this.notices = const [],
  }) : initial = match,
       isEditing = true;

  /// Takımın herkesi için 0'lı istatistik; kaleci en üstte.
  static List<PlayerMatchStat> _emptyStats(
    List<Player> players,
    Player goalkeeper,
    String team,
    Map<String, int> numbers,
  ) {
    return [
      for (final player in [
        goalkeeper,
        ...players.where((p) => p != goalkeeper),
      ])
        PlayerMatchStat(
          playerId: player.id,
          playerName: player.name,
          number: numbers[player.id] ?? player.number,
          team: team,
          playedGoalkeeper: player == goalkeeper,
        ),
    ];
  }

  @override
  State<MatchRecordScreen> createState() => _MatchRecordScreenState();
}

class _MatchRecordScreenState extends State<MatchRecordScreen> {
  late DateTime _date;
  late List<PlayerMatchStat> _stats;

  /// Takımın kendi kalesine attığı goller. Rakibin skoruna yazılır.
  final Map<String, int> _ownGoals = {};

  /// Kalecinin yenen golü rakibin skorunu izlesin mi. Kullanıcı elle
  /// değiştirince o maç için durur.
  final Map<String, bool> _concededFollowsScore = {};

  /// Kaydedilmemiş bir değişiklik var mı.
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    final match = widget.initial;
    _date = match.date;
    _stats = [...match.stats];

    _ownGoals[_red] = match.redOwnGoals;
    _ownGoals[_blue] = match.blueOwnGoals;

    for (final team in _teams) {
      final keeper = _keeperIndex(team);
      // Silinmiş kalecinin istatistiği kilitli, skorla da değişmez.
      _concededFollowsScore[team] =
          keeper != -1 &&
          !widget.deletedPlayerIds.contains(_stats[keeper].playerId) &&
          _stats[keeper].goalsConceded == _score(_opponent(team));
    }
  }

  String _opponent(String team) => team == _red ? _blue : _red;

  int _goals(String team) =>
      _stats.where((s) => s.team == team).fold(0, (sum, s) => sum + s.goals);

  int _assists(String team) =>
      _stats.where((s) => s.team == team).fold(0, (sum, s) => sum + s.assists);

  /// Skor otomatik: takımın golleri artı rakibin kendi kalesine attıkları.
  int _score(String team) => _goals(team) + (_ownGoals[_opponent(team)] ?? 0);

  int _keeperIndex(String team) =>
      _stats.indexWhere((s) => s.team == team && s.playedGoalkeeper);

  bool get _isEmpty =>
      _score(_red) == 0 &&
      _score(_blue) == 0 &&
      _stats.every(
        (s) =>
            s.goals == 0 &&
            s.assists == 0 &&
            s.saves == 0 &&
            s.goalsConceded == 0,
      );

  void _updateStat(int index, PlayerMatchStat stat) {
    setState(() {
      _stats[index] = stat;
      _changed = true;
      _syncConceded();
    });
  }

  void _setOwnGoals(String team, int value) {
    setState(() {
      _ownGoals[team] = value;
      _changed = true;
      _syncConceded();
    });
  }

  /// Yenen gol elle değişti: bu kaleci artık skoru izlemez.
  void _setConceded(int index, int value) {
    setState(() {
      _stats[index] = _stats[index].copyWith(goalsConceded: value);
      _concededFollowsScore[_stats[index].team] = false;
      _changed = true;
    });
  }

  /// Skoru izleyen kalecilerin yenen golünü rakip skora eşitler.
  void _syncConceded() {
    for (final team in _teams) {
      final keeper = _keeperIndex(team);
      if (keeper == -1 || _concededFollowsScore[team] != true) continue;
      _stats[keeper] = _stats[keeper].copyWith(
        goalsConceded: _score(_opponent(team)),
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      );
      _changed = true;
    });
  }

  Future<bool> _confirm({
    required String title,
    required String content,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _save() async {
    if (_teams.any((team) => _assists(team) > _goals(team))) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Asist toplamı gol toplamını geçemez.')),
        );
      return;
    }

    if (_isEmpty) {
      final confirmed = await _confirm(
        title: 'Boş maç kaydedilsin mi?',
        content: 'Skor 0-0 ve hiç istatistik girilmedi.',
        action: 'Kaydet',
      );
      if (!confirmed) return;
    }

    final match = widget.initial.copyWith(
      date: _date,
      redScore: _score(_red),
      blueScore: _score(_blue),
      redOwnGoals: _ownGoals[_red] ?? 0,
      blueOwnGoals: _ownGoals[_blue] ?? 0,
      stats: List.unmodifiable(_stats),
    );
    if (!mounted) return;
    // Kaydedilemezse ekran açık kalır, girilenler kaybolmaz.
    final saved = await trySave(context, () => MatchStorage.saveMatch(match));
    if (!saved || !mounted) return;

    // Ekranda kalmış bir uyarı varsa yeni mesaj onun arkasında beklemesin.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Maç kaydedildi')));
    Navigator.pop(context, match);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Girilen veri varsa geri tuşunda önce onay sorulur.
      canPop: !_changed,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await _confirm(
          title: 'Çıkılsın mı?',
          content: 'Kaydedilmemiş değişiklikler kaybolacak.',
          action: 'Çık',
        );
        if (leave && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditing ? 'Maçı Düzenle' : 'Maçı Kaydet'),
        ),
        body: Column(
          children: [
            _buildScoreboard(),
            TextButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_rounded),
              label: Text(formatMatchDate(_date)),
            ),
            if (widget.notices.isNotEmpty) _buildNotices(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                children: [
                  for (final team in _teams) ...[
                    _buildTeamCard(team),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: PrimaryButton(
              label: 'Kaydet',
              icon: Icons.save_rounded,
              onPressed: _save,
            ),
          ),
        ),
      ),
    );
  }

  /// Bilgi şeridi: kadro değiştiği için sıfırlanan sayaçlar.
  Widget _buildNotices() {
    final colors = context.appColors;
    final style = Theme.of(context).textTheme.bodySmall;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTheme.inputRadius),
        border: Border.all(color: colors.warning),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: colors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final notice in widget.notices) Text(notice, style: style),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Büyük skor: "4 — 3". Rakam değişince kısa bir büyüyüp küçülür.
  Widget _buildScoreboard() {
    final colors = context.appColors;

    Widget side(String name, Color color, int score) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            turkishUpperCase(name),
            style: AppTheme.condensed(
              fontSize: 16,
              color: color,
              letterSpacing: 1.2,
            ),
          ),
          _PoppingScore(score: score),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: side('Kırmızı', colors.red, _score(_red))),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              '—',
              style: AppTheme.condensed(fontSize: 40, color: colors.textMuted),
            ),
          ),
          Expanded(child: side('Mavi', colors.blue, _score(_blue))),
        ],
      ),
    );
  }

  Widget _buildTeamCard(String team) {
    final colors = context.appColors;
    final keeper = _keeperIndex(team);
    final fieldIndexes = [
      for (var i = 0; i < _stats.length; i++)
        if (_stats[i].team == team && !_stats[i].playedGoalkeeper) i,
    ];
    final goals = _goals(team);
    final assists = _assists(team);
    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: colors.textMuted,
      fontWeight: FontWeight.w600,
      letterSpacing: 1,
    );

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: teamColor(context, team),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                turkishUpperCase(teamName(team)),
                style: AppTheme.condensed(
                  fontSize: 20,
                  color: teamColor(context, team),
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (keeper != -1) _buildKeeperRow(keeper),
          if (fieldIndexes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 0, 4),
              child: Row(
                children: [
                  Expanded(
                    // Dar ekranda tek satıra sığacak kadar küçülür.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        turkishUpperCase('Saha oyuncuları'),
                        style: labelStyle,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: _counterWidth,
                    child: Text(
                      'GOL',
                      textAlign: TextAlign.center,
                      style: labelStyle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: _counterWidth,
                    child: Text(
                      turkishUpperCase('Asist'),
                      textAlign: TextAlign.center,
                      style: labelStyle,
                    ),
                  ),
                ],
              ),
            ),
          for (final index in fieldIndexes)
            _buildFieldRow(index, canAssist: assists < goals),
          // Asist sınırına gelindiyse ya da aşıldıysa (gol azaltılınca) uyarı.
          if (assists > 0 && assists >= goals)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Text(
                'Asist toplamı gol toplamını geçemez.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: assists > goals ? colors.red : colors.gold,
                ),
              ),
            ),
          const Divider(height: 24),
          Row(
            children: [
              const Expanded(child: Text('Kendi kalesine (rakibe yazılır)')),
              Counter(
                label: 'Kendi kalesine',
                value: _ownGoals[team] ?? 0,
                onChanged: (value) => _setOwnGoals(team, value),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeeperRow(int index) {
    final colors = context.appColors;
    final stat = _stats[index];
    final deleted = widget.deletedPlayerIds.contains(stat.playerId);
    final labelStyle = Theme.of(context).textTheme.labelSmall
        ?.copyWith(color: colors.textMuted);

    Widget captioned(String caption, Widget counter) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(caption, style: labelStyle),
          const SizedBox(height: 2),
          counter,
        ],
      );
    }

    // Kaleci satırı ince altın kenarlıkla ayrılır.
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.gold.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppTheme.inputRadius),
        border: Border.all(color: colors.gold),
      ),
      child: Column(
        children: [
          Row(
            children: [
              PlayerAvatar(name: stat.playerName, isGoalkeeper: true, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: NameWithNumber(
                  name: stat.playerName,
                  number: stat.number,
                  deleted: deleted,
                ),
              ),
              Text(
                'Kaleci',
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: colors.gold, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              captioned(
                'Kurtarış',
                Counter(
                  label: 'Kurtarış',
                  enabled: !deleted,
                  value: stat.saves,
                  onChanged: (value) =>
                      _updateStat(index, stat.copyWith(saves: value)),
                ),
              ),
              const SizedBox(width: 6),
              captioned(
                'Yenen Gol',
                Counter(
                  label: 'Yenen gol',
                  enabled: !deleted,
                  value: stat.goalsConceded,
                  onChanged: (value) => _setConceded(index, value),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFieldRow(int index, {required bool canAssist}) {
    final stat = _stats[index];
    final deleted = widget.deletedPlayerIds.contains(stat.playerId);
    final name = NameWithNumber(
      name: stat.playerName,
      number: stat.number,
      deleted: deleted,
    );
    final counters = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Counter(
          label: 'Gol',
          enabled: !deleted,
          value: stat.goals,
          onChanged: (value) => _updateStat(index, stat.copyWith(goals: value)),
        ),
        const SizedBox(width: 6),
        Counter(
          label: 'Asist',
          enabled: !deleted,
          value: stat.assists,
          canIncrement: canAssist,
          onChanged: (value) =>
              _updateStat(index, stat.copyWith(assists: value)),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 3, 0, 3),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final nameWidth = constraints.maxWidth - 2 * _counterWidth - 6;
          if (nameWidth >= _minNameWidth) {
            return Row(
              children: [
                Expanded(child: name),
                counters,
              ],
            );
          }
          // Dar ekranda isim okunabilsin diye sayaçların üstünde durur.
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              name,
              const SizedBox(height: 4),
              Align(alignment: Alignment.centerRight, child: counters),
            ],
          );
        },
      ),
    );
  }
}

/// Büyük skor rakamı. Değer değişince kısa bir büyüyüp küçülür
/// (1.0 → 1.25 → 1.0); ekran ilk açılırken oynamaz.
class _PoppingScore extends StatefulWidget {
  final int score;

  const _PoppingScore({required this.score});

  @override
  State<_PoppingScore> createState() => _PoppingScoreState();
}

class _PoppingScoreState extends State<_PoppingScore>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.medium,
  );

  @override
  void didUpdateWidget(_PoppingScore oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.score != oldWidget.score && !AppMotion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.scale(
        scale: 1 + 0.25 * math.sin(math.pi * _controller.value),
        child: child,
      ),
      child: Text(
        '${widget.score}',
        style: AppTheme.condensed(
          fontSize: 64,
          fontWeight: FontWeight.w800,
          color: context.appColors.textPrimary,
          height: 1,
        ),
      ),
    );
  }
}
