import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/match.dart';
import '../models/player.dart';
import '../services/match_storage.dart';
import '../utils/dates.dart';
import '../utils/initials.dart';
import '../widgets/counter.dart';
import '../widgets/team_colors.dart';
import '../widgets/number_tag.dart';

const _red = PlayerMatchStat.red;
const _blue = PlayerMatchStat.blue;
const _teams = [_red, _blue];

/// Maç sonucunu ve oyuncu istatistiklerini girme ekranı.
/// Kaydedilince kaydedilen [Match] ile geri döner.
class MatchRecordScreen extends StatefulWidget {
  /// Ekranın başladığı maç. Yeni maçta herkesin istatistiği 0'dır.
  final Match initial;
  final bool isEditing;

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
  const MatchRecordScreen.edit({super.key, required Match match})
    : initial = match,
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

    // Düzenlemede kendi kalesine goller, skor ile gollerin farkından bulunur.
    _ownGoals[_red] = math.max(0, match.blueScore - _goals(_blue));
    _ownGoals[_blue] = math.max(0, match.redScore - _goals(_red));

    for (final team in _teams) {
      final keeper = _keeperIndex(team);
      _concededFollowsScore[team] =
          keeper != -1 &&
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
      stats: List.unmodifiable(_stats),
    );
    await MatchStorage.saveMatch(match);
    if (!mounted) return;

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
              icon: const Icon(Icons.calendar_today),
              label: Text(formatMatchDate(_date)),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  for (final team in _teams) ..._buildTeamSection(team),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Kaydet'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScoreboard() {
    final textTheme = Theme.of(context).textTheme;
    TextStyle? teamStyle(Color color) => textTheme.titleLarge?.copyWith(
      color: color,
      fontWeight: FontWeight.bold,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Kırmızı',
              textAlign: TextAlign.right,
              style: teamStyle(redTeamColor),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '${_score(_red)} — ${_score(_blue)}',
              style: textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(child: Text('Mavi', style: teamStyle(blueTeamColor))),
        ],
      ),
    );
  }

  List<Widget> _buildTeamSection(String team) {
    final keeper = _keeperIndex(team);
    final fieldIndexes = [
      for (var i = 0; i < _stats.length; i++)
        if (_stats[i].team == team && !_stats[i].playedGoalkeeper) i,
    ];
    final goals = _goals(team);
    final assists = _assists(team);
    final labelStyle = Theme.of(context).textTheme.labelSmall;

    return [
      Container(
        color: teamColor(team),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          teamName(team),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      if (keeper != -1) _buildKeeperRow(keeper),
      if (fieldIndexes.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              Expanded(child: Text('Saha oyuncuları', style: labelStyle)),
              SizedBox(
                width: 108,
                child: Text(
                  'Gol',
                  textAlign: TextAlign.center,
                  style: labelStyle,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 108,
                child: Text(
                  'Asist',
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
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Text(
            'Asist toplamı gol toplamını geçemez.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: assists > goals
                  ? Theme.of(context).colorScheme.error
                  : _warningColor(context),
            ),
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            const Expanded(child: Text('Kendi kalesine (rakibe yazılır)')),
            Counter(
              label: 'Kendi kalesine',
              value: _ownGoals[team] ?? 0,
              onChanged: (value) => _setOwnGoals(team, value),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _buildKeeperRow(int index) {
    final stat = _stats[index];
    final labelStyle = Theme.of(context).textTheme.labelSmall;

    Widget captioned(String caption, Widget counter) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(caption, style: labelStyle),
          counter,
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          Row(
            children: [
              // Kaleci sarı rozetle gösterilir.
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.yellow.shade600,
                child: Text(
                  initials(stat.playerName),
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: NameWithNumber(
                  name: stat.playerName,
                  number: stat.number,
                ),
              ),
              Text('Kaleci', style: labelStyle),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              captioned(
                'Kurtarış',
                Counter(
                  label: 'Kurtarış',
                  value: stat.saves,
                  onChanged: (value) =>
                      _updateStat(index, stat.copyWith(saves: value)),
                ),
              ),
              const SizedBox(width: 8),
              captioned(
                'Yenen Gol',
                Counter(
                  label: 'Yenen gol',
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: NameWithNumber(name: stat.playerName, number: stat.number),
          ),
          Counter(
            label: 'Gol',
            value: stat.goals,
            onChanged: (value) =>
                _updateStat(index, stat.copyWith(goals: value)),
          ),
          const SizedBox(width: 8),
          Counter(
            label: 'Asist',
            value: stat.assists,
            canIncrement: canAssist,
            onChanged: (value) =>
                _updateStat(index, stat.copyWith(assists: value)),
          ),
        ],
      ),
    );
  }

  Color _warningColor(BuildContext context) {
    // Açık temada koyu, koyu temada açık turuncu: iki temada da okunsun.
    return Theme.of(context).brightness == Brightness.dark
        ? Colors.orange.shade300
        : Colors.orange.shade800;
  }
}
