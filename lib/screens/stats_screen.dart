import 'dart:convert';
import 'dart:io';

import 'package:animations/animations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/match.dart';
import '../models/player.dart';
import '../services/backup.dart';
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
import '../widgets/press_scale.dart';
import '../widgets/save_guard.dart';
import '../widgets/section_header.dart';
import '../widgets/staggered_entry.dart';
import 'match_detail_screen.dart';
import 'player_card_sheet.dart';

enum _View { players, matches }

enum _BackupAction { export, restore }

/// Bundan büyük dosya bir KickOff yedeği olamaz; belleğe okunmaz.
const _maxBackupBytes = 5 * 1024 * 1024;

/// Oyuncular görünümündeki sıralama ölçütü.
enum _Ranking {
  goals('Gol'),
  assists('Asist'),
  contributions('Gol+Asist'),
  matches('Maç'),
  wins('Galibiyet');

  final String label;

  const _Ranking(this.label);

  int valueOf(PlayerCareer career) => switch (this) {
    _Ranking.goals => career.goals,
    _Ranking.assists => career.assists,
    _Ranking.contributions => career.goalContributions,
    _Ranking.matches => career.matches,
    _Ranking.wins => career.wins,
  };
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  List<Player> _players = [];
  List<Match> _matches = [];
  bool _isLoading = true;

  _View _view = _View.players;
  _Ranking _ranking = _Ranking.goals;

  // HomeShell sekme değişince bu ekranı yeniden oluşturur; veriler her
  // açılışta yeniden yüklenir.
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final players = await PlayerStorage.loadPlayers();
    final matches = await MatchStorage.loadMatches();
    if (!mounted) return;
    setState(() {
      _players = players;
      _matches = matches;
      _isLoading = false;
    });
  }

  Future<void> _openMatch(Match match) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MatchDetailScreen(
          match: match,
          playerIds: {for (final player in _players) player.id},
        ),
      ),
    );
    // Maç düzenlenmiş ya da silinmiş olabilir.
    await _load();
  }

  Player _playerOf(String playerId) =>
      _players.firstWhere((p) => p.id == playerId);

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// Tüm oyuncular ve maçlar tek bir JSON dosyası olarak paylaşılır.
  Future<void> _exportBackup() async {
    final backup = await currentBackup();
    if (backup.players.isEmpty && backup.matches.isEmpty) {
      if (mounted) _showMessage('Henüz yedeklenecek veri yok');
      return;
    }
    final text = backup.toJsonString();
    final directory = await getTemporaryDirectory();
    await deleteOldBackupFiles(directory);
    final file = File('${directory.path}/${Backup.fileName(DateTime.now())}');
    if (!mounted) return;
    final written = await trySave(
      context,
      () => file.writeAsString(text),
      message:
          'Yedek dosyası oluşturulamadı. Telefonda boş yer olduğundan emin '
          'olup tekrar dene.',
    );
    if (!written) return;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'KickOff yedeği',
      ),
    );
  }

  /// Seçilen yedek dosyası doğrulanır, onay alınınca mevcut verilerin
  /// yerine yüklenir.
  Future<void> _restoreBackup() async {
    // Seçicide sadece JSON dosyaları görünür.
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked == null || !mounted) return;

    final Backup backup;
    try {
      final size = picked.lengthSync() ?? await picked.length();
      if (size != null && size > _maxBackupBytes) {
        throw const BackupFormatException(
          'Dosya çok büyük, bir KickOff yedeği değil.',
        );
      }
      final bytes = await picked.readAsBytes();
      backup = await Backup.parseInBackground(utf8.decode(bytes));
    } on BackupFormatException catch (e) {
      if (mounted) _showMessage(e.message);
      return;
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Dosya okunamadı. Yedeği dışa aktardığın JSON dosyasını seç.',
        );
      }
      return;
    }
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yedek yüklensin mi?'),
        content: Text(
          'Mevcut tüm veriler silinip yedekteki veriler yüklenecek.\n\n'
          'Yedekte ${backup.players.length} oyuncu ve '
          '${backup.matches.length} maç var.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yükle'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await restoreBackup(backup);
    } catch (_) {
      // Yarım kalan yükleme geri alındı; eski veriler yerinde.
      if (mounted) _showMessage('Yedek yüklenemedi, mevcut veriler korundu');
      return;
    }
    await _load();
    if (!mounted) return;
    _showMessage(
      'Yedek yüklendi: ${backup.players.length} oyuncu, '
      '${backup.matches.length} maç',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('İstatistik'),
        actions: [
          PopupMenuButton<_BackupAction>(
            tooltip: 'Yedekleme',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (action) => switch (action) {
              _BackupAction.export => _exportBackup(),
              _BackupAction.restore => _restoreBackup(),
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _BackupAction.export,
                child: ListTile(
                  leading: Icon(Icons.upload_file_rounded),
                  title: Text('Yedeği Dışa Aktar'),
                ),
              ),
              PopupMenuItem(
                value: _BackupAction.restore,
                child: ListTile(
                  leading: Icon(Icons.settings_backup_restore_rounded),
                  title: Text('Yedekten Geri Yükle'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_matches.isEmpty) {
      return const EmptyState(
        icon: Icons.leaderboard_rounded,
        title: 'Henüz kayıtlı maç yok',
        message: "Takımları kurup maç sonunda 'Maçı Kaydet'e bas.",
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_View>(
              segments: const [
                ButtonSegment(
                  value: _View.players,
                  icon: Icon(Icons.person_rounded),
                  label: Text('Oyuncular'),
                ),
                ButtonSegment(
                  value: _View.matches,
                  icon: Icon(Icons.history_rounded),
                  label: Text('Maçlar'),
                ),
              ],
              selected: {_view},
              onSelectionChanged: (selection) {
                setState(() => _view = selection.first);
              },
            ),
          ),
        ),
        Expanded(
          child: _view == _View.players
              ? _buildPlayersView()
              : _buildMatchesView(),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // Oyuncular: kürsü, sıralama listesi ve kaleciler.

  Widget _buildPlayersView() {
    final careers = allCareers(_players, _matches);
    int byName(PlayerCareer a, PlayerCareer b) =>
        turkishCompare(_playerOf(a.playerId).name, _playerOf(b.playerId).name);

    // Maçı olanlar ölçüte göre, hiç oynamamışlar en sonda.
    final played = careers.where((c) => c.matches > 0).toList()
      ..sort((a, b) {
        final byValue = _ranking.valueOf(b).compareTo(_ranking.valueOf(a));
        return byValue != 0 ? byValue : byName(a, b);
      });
    final unplayed = careers.where((c) => c.matches == 0).toList()
      ..sort(byName);

    // Kürsüye ölçütte 0'dan büyük değeri olan ilk üç oyuncu çıkar.
    final podium = played
        .takeWhile((c) => _ranking.valueOf(c) > 0)
        .take(3)
        .toList();
    final rest = played.skip(podium.length).toList();

    final keepers = careers.where((c) => c.gkMatches > 0).toList()
      ..sort((a, b) {
        final bySaves = b.saves.compareTo(a.saves);
        return bySaves != 0 ? bySaves : b.gkMatches.compareTo(a.gkMatches);
      });

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final ranking in _Ranking.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(ranking.label),
                    selected: ranking == _ranking,
                    onSelected: (_) => setState(() => _ranking = ranking),
                  ),
                ),
            ],
          ),
        ),
        if (podium.isNotEmpty) _buildPodium(podium),
        const SizedBox(height: 8),
        for (var i = 0; i < rest.length; i++)
          StaggeredEntry(
            index: i,
            child: _buildRankingRow(rest[i], rank: podium.length + i + 1),
          ),
        for (var i = 0; i < unplayed.length; i++)
          StaggeredEntry(
            index: rest.length + i,
            // Hiç maçı olmayanlar soluk.
            child: Opacity(opacity: 0.45, child: _buildRankingRow(unplayed[i])),
          ),
        if (keepers.isNotEmpty) ...[
          const SectionHeader('Kaleciler'),
          for (var i = 0; i < keepers.length; i++)
            StaggeredEntry(index: i, child: _buildKeeperRow(keepers[i])),
        ],
      ],
    );
  }

  /// İlk üç: ortada 1. (en yüksek), solda 2., sağda 3.
  Widget _buildPodium(List<PlayerCareer> top) {
    final colors = context.appColors;
    final medals = [colors.gold, colors.silver, colors.bronze];
    const heights = [76.0, 56.0, 42.0];
    const avatarSizes = [64.0, 52.0, 52.0];

    Widget place(int index) {
      if (index >= top.length) return const Expanded(child: SizedBox());
      final career = top[index];
      final player = _playerOf(career.playerId);

      return Expanded(
        // Dokununca diğer satırlar gibi oyuncu kartı büyüyerek açılır.
        child: _playerCardOpener(
          player,
          closedColor: colors.background,
          closedShape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PlayerAvatar(
                name: player.name,
                isGoalkeeper: player.isGoalkeeper,
                size: avatarSizes[index],
              ),
              const SizedBox(height: 6),
              NameWithNumber(
                name: player.name,
                number: player.number,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              Text(
                '${_ranking.valueOf(career)}',
                style: AppTheme.condensed(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: heights[index],
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: medals[index],
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(14),
                  ),
                ),
                child: Text(
                  '${index + 1}',
                  style: AppTheme.condensed(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: colors.onGold,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          place(1),
          const SizedBox(width: 8),
          place(0),
          const SizedBox(width: 8),
          place(2),
        ],
      ),
    );
  }

  Widget _buildRankingRow(PlayerCareer career, {int? rank}) {
    final colors = context.appColors;
    final player = _playerOf(career.playerId);

    return _openablePlayerRow(
      player,
      Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              rank == null ? '–' : '$rank',
              style: AppTheme.condensed(fontSize: 20, color: colors.textMuted),
            ),
          ),
          PlayerAvatar(
            name: player.name,
            isGoalkeeper: player.isGoalkeeper,
            size: 36,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NameWithNumber(
                  name: player.name,
                  number: player.number,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  '${career.matches} maç · ${career.wins}G '
                  '${career.draws}B ${career.losses}M',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          Text(
            '${_ranking.valueOf(career)}',
            style: AppTheme.condensed(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeeperRow(PlayerCareer career) {
    final colors = context.appColors;
    final player = _playerOf(career.playerId);
    // Maç başına yenen gol, bir ondalık basamak ("1,8").
    final perMatch = NumberFormat(
      '0.0',
      'tr_TR',
    ).format(career.goalsConceded / career.gkMatches);

    return _openablePlayerRow(
      player,
      Row(
        children: [
          PlayerAvatar(name: player.name, isGoalkeeper: true, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NameWithNumber(
                  name: player.name,
                  number: player.number,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  '${career.gkMatches} maç · ${career.goalsConceded} yenen '
                  'gol · ${career.cleanSheets} gol yemeden · maç başı '
                  '$perMatch',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${career.saves}',
                style: AppTheme.condensed(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: colors.gold,
                ),
              ),
              Text(
                'kurtarış',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Kart görünümlü satır. Dokununca oyuncu kartı büyüyerek tam ekrana
  /// açılır.
  Widget _openablePlayerRow(Player player, Widget content) {
    final colors = context.appColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: _playerCardOpener(
        player,
        closedColor: colors.surface,
        closedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          side: BorderSide(color: colors.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: content,
        ),
      ),
    );
  }

  /// [child]'a dokununca oyuncu kartı ondan büyüyerek tam ekrana açılır.
  Widget _playerCardOpener(
    Player player, {
    required Color closedColor,
    required ShapeBorder closedShape,
    required Widget child,
  }) {
    final colors = context.appColors;

    return PressScale(
      child: OpenContainer(
        transitionDuration: AppMotion.of(context, AppMotion.slow),
        closedElevation: 0,
        openElevation: 0,
        closedColor: closedColor,
        middleColor: colors.surface,
        openColor: colors.background,
        closedShape: closedShape,
        closedBuilder: (context, open) => child,
        openBuilder: (context, close) =>
            PlayerCardPage(player: player, matches: _matches),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Maçlar: geçmiş.

  Widget _buildMatchesView() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _matches.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) =>
          StaggeredEntry(index: index, child: _buildMatchCard(_matches[index])),
    );
  }

  Widget _buildMatchCard(Match match) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final redWon = match.redScore > match.blueScore;
    final blueWon = match.blueScore > match.redScore;

    TextStyle scoreStyle(bool won) => AppTheme.condensed(
      fontSize: 30,
      fontWeight: won ? FontWeight.w800 : FontWeight.w600,
      color: won ? colors.textPrimary : colors.textMuted,
    );

    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => _openMatch(match),
      child: Row(
        children: [
          // Tarih kutusu: gün büyük, ay küçük.
          Container(
            width: 56,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: colors.surfaceHigh,
              borderRadius: BorderRadius.circular(AppTheme.inputRadius),
            ),
            child: Column(
              children: [
                Text(
                  DateFormat('d', 'tr_TR').format(match.date),
                  style: AppTheme.condensed(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                    height: 1,
                  ),
                ),
                Text(
                  turkishUpperCase(
                    DateFormat('MMM', 'tr_TR').format(match.date),
                  ),
                  style: textTheme.labelSmall?.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('EEEE, y', 'tr_TR').format(match.date),
                  style: textTheme.titleSmall,
                ),
                Text(
                  '${match.redFormation} vs ${match.blueFormation}',
                  style: textTheme.bodySmall?.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          // Kazanan takımın rengi skorun yanında küçük bir şerit.
          Container(
            width: 4,
            height: 32,
            decoration: BoxDecoration(
              color: redWon
                  ? colors.red
                  : blueWon
                  ? colors.blue
                  : colors.outline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${match.redScore}', style: scoreStyle(redWon)),
                TextSpan(text: ' — ', style: scoreStyle(false)),
                TextSpan(
                  text: '${match.blueScore}',
                  style: scoreStyle(blueWon),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
