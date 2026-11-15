import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/formation.dart';
import '../models/match.dart';
import '../models/player.dart';
import '../models/team_result.dart';
import '../services/lineup_storage.dart';
import '../services/match_lineup.dart';
import '../services/match_storage.dart';
import '../services/share_text.dart';
import '../services/team_balancer.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../utils/initials.dart';
import '../utils/turkish.dart';
import '../widgets/pitch_painter.dart';
import '../widgets/app_card.dart';
import '../widgets/number_tag.dart';
import '../widgets/player_avatar.dart';
import '../widgets/player_token.dart';
import '../widgets/primary_button.dart';
import '../widgets/save_guard.dart';
import '../widgets/star_rating.dart';
import 'match_record_screen.dart';

/// Rozetin en büyük çapı: tam sahada küçük, yarı sahada büyük. Saha
/// aynı hizadaki rozetlere yetmeyecek kadar kısaysa rozetler küçülür.
const _fullTokenSize = 38.0;
const _halfTokenSize = 52.0;

/// Rozetler bundan küçülmez; altındaki ad okunamaz olur.
const _minTokenSize = 30.0;

/// Rozetin yüksekliği (daire ve altındaki ad) çapının en fazla bu katı
/// (ölçülen: 1,51). Yedek kalecinin adının altında bir satır daha
/// "(kaleci)" yazar (ölçülen: 1,83).
const _tokenHeightFactor = 1.55;
const _standInTokenHeightFactor = 1.85;

/// Yatayda bu kadar yakın (saha genişliğine oranla) iki rozet aynı hizada
/// sayılır: daireleri ve adları alt alta gelir.
const _sameColumn = 0.15;

/// Maç sekmesinde sahanın dışındaki her şeyin (skor tabelası ve boşluklar)
/// yaklaşık yüksekliği.
const _matchTabChrome = 104.0;

class TeamsScreen extends StatefulWidget {
  /// Seçilen oyuncular. Yeniden karıştırmak için gerekir.
  final List<Player> players;
  final TeamResult result;

  /// Kaldığı yerden açılan kadro (bkz. [TeamsScreen.restored]); yeni
  /// kurulan takımlarda null.
  final SavedLineup? lineup;

  /// [lineup] ile kaydedilmiş maç; yoksa null.
  final Match? savedMatch;

  const TeamsScreen({super.key, required this.players, required this.result})
    : lineup = null,
      savedMatch = null;

  /// Daha önce kurulup saklanmış takımları diziliş, yerleşim ve
  /// numaralarıyla açar.
  TeamsScreen.restored({
    super.key,
    required SavedLineup this.lineup,
    this.savedMatch,
  }) : players = lineup.players,
       result = TeamResult(
         teamA: lineup.red.players,
         teamB: lineup.blue.players,
       );

  @override
  State<TeamsScreen> createState() => _TeamsScreenState();
}

/// Sahadaki bir rozet: hangi takımın hangi oyuncusu, nerede.
/// [position] bu sahaya göre 0–1 arası, y alttan yukarı.
class _Placement {
  final TeamSquad squad;
  final Player player;
  final Color color;
  final Offset position;

  const _Placement(this.squad, this.player, this.color, this.position);
}

enum _ShareKind { image, text }

class _TeamsScreenState extends State<TeamsScreen> {
  late TeamResult _result;

  // Her takımın kadro ayarları (diziliş, konumlar, numaralar).
  late TeamSquad _redSquad;
  late TeamSquad _blueSquad;

  /// Rozetlerde numara mı baş harf mi yazsın. Üç sekme için ortak.
  bool _showNumbers = true;

  /// Sürüklenen rozetin oyuncusu ve sürüklemenin başladığı konum.
  String? _draggingId;
  Offset? _dragStart;

  /// Maç sekmesindeki saha ve skor tabelası; görsel paylaşımda resmi alınır.
  final _shareImageKey = GlobalKey();

  /// Görsel alınırken true: skor tabelası puanları göstermez.
  bool _forShare = false;

  /// "Yeniden Karıştır" ikonunun dönüşü: her basışta bir tur.
  double _shuffleTurns = 0;

  /// Bu kadroyla kaydedilen maç. Varsa buton "Maçı Düzenle" olur ve aynı
  /// maçı açar; böylece maç iki kez kaydedilmez. Yeniden karıştırınca
  /// sıfırlanır.
  Match? _savedMatch;

  /// Kayıttan sonra takas ya da kaleci değişikliği yapıldı: kayıtla kadro
  /// farklı. "Maçı Düzenle" butonunda turuncu nokta görünür.
  bool _lineupChanged = false;

  /// Alttaki ikincil butonlar: sahaya yer kalsın diye biraz alçak.
  static final _secondaryButtonStyle = OutlinedButton.styleFrom(
    minimumSize: const Size(0, 48),
    padding: const EdgeInsets.symmetric(horizontal: 12),
  );

  @override
  void initState() {
    super.initState();
    final lineup = widget.lineup;
    if (lineup == null) {
      _setResult(widget.result);
      _saveLineup();
    } else {
      _result = widget.result;
      _redSquad = lineup.red;
      _blueSquad = lineup.blue;
      _savedMatch = widget.savedMatch;
      _lineupChanged = lineup.lineupChanged && _savedMatch != null;
    }
  }

  /// Kadro her değişiklikte kalıcı saklanır: maç sürerken uygulama kapansa
  /// da Maç Kur ekranından kaldığı yerden açılır.
  void _saveLineup() {
    LineupStorage.save(
      SavedLineup(
        red: _redSquad,
        blue: _blueSquad,
        savedMatchId: _savedMatch?.id,
        lineupChanged: _lineupChanged,
      ),
      // Saklanamazsa ekran çalışmaya devam eder.
    ).catchError((Object _) {});
  }

  /// Yeni kadroyu kurar, diziliş ve yerleşimi varsayılana döndürür.
  void _setResult(TeamResult result) {
    _result = result;
    _redSquad = TeamSquad(result.teamA);
    _blueSquad = TeamSquad(result.teamB);
    _savedMatch = null;
    _lineupChanged = false;
    _lineupVersion++;
  }

  /// Maç kaydedildiyse kadro değişikliğinden (takas, kaleci) önce onay
  /// sorar. Kayıt yoksa sormadan true döner.
  Future<bool> _confirmLineupChange() async {
    if (_savedMatch == null) return true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kadro değişsin mi?'),
        content: const Text(
          'Bu maç kaydedildi. Kadroyu değiştirirsen maç kaydını da '
          'güncellemen gerekecek.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Değiştir'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  /// Onaylanan kadro değişikliğini uygular. Kayıtlı maç varsa "Maçı
  /// Düzenle" butonunda turuncu nokta çıkar.
  void _changeLineup(VoidCallback change) {
    setState(() {
      change();
      if (_savedMatch != null) _lineupChanged = true;
    });
    _saveLineup();
  }

  /// Diziliş değişince kayıtlı maça da sessizce yazılır.
  void _applyFormation(TeamSquad squad, Formation formation) {
    setState(() => squad.applyFormation(formation));
    _saveLineup();
    final saved = _savedMatch;
    if (saved == null) return;
    _savedMatch = saved.copyWith(
      redFormation: _redSquad.formation.name,
      blueFormation: _blueSquad.formation.name,
    );
    _saveSavedMatch();
  }

  /// Kayıtlı maçı sessizce günceller; yazılamazsa haber verir.
  void _saveSavedMatch() {
    final match = _savedMatch!;
    trySave(context, () => MatchStorage.saveMatch(match));
  }

  /// Her yeni kadroda artar: toplam puanlar 0'dan sayarak başlar. Takasta
  /// değişmez; puanlar eski değerden yenisine kayar.
  int _lineupVersion = 0;

  /// Maç sekmesinde rozete dokununca: oyuncuyu diğer takımdan biriyle
  /// takas etme sayfası.
  Future<void> _showSwapSheet(_Placement p) async {
    final isRed = p.squad == _redSquad;
    final opponent = isRed ? _blueSquad : _redSquad;
    final colors = context.appColors;

    final partner = await showModalBottomSheet<Player>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _SwapSheet(
        player: p.player,
        squad: p.squad,
        teamName: isRed ? 'Kırmızı' : 'Mavi',
        opponent: opponent,
        opponentColor: isRed ? colors.blue : colors.red,
      ),
    );
    if (partner == null || !mounted) return;
    if (!await _confirmLineupChange() || !mounted) return;

    final red = isRed ? p.player : partner;
    final blue = isRed ? partner : p.player;
    HapticFeedback.mediumImpact();
    // Rozetler kayarak birbirinin yerine geçer, puanlar sayarak güncellenir.
    _changeLineup(() {
      _redSquad.replacePlayer(red, blue);
      _blueSquad.replacePlayer(blue, red);
      _result = TeamResult(
        teamA: [for (final x in _result.teamA) x == red ? blue : x],
        teamB: [for (final x in _result.teamB) x == blue ? red : x],
      );
    });
  }

  Future<void> _reshuffle() async {
    // İkon 360° döner ve telefon titrer.
    HapticFeedback.mediumImpact();
    setState(() => _shuffleTurns += 1);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Yeniden karıştırılsın mı?'),
        content: const Text('Diziliş ve yerleşim ayarları sıfırlanacak.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Karıştır'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _setResult(TeamBalancer.balance(widget.players));
    });
    _saveLineup();
  }

  Future<void> _showShareMenu(TabController tabs) async {
    final kind = await showModalBottomSheet<_ShareKind>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.image),
              title: const Text('Görsel olarak paylaş'),
              onTap: () => Navigator.pop(context, _ShareKind.image),
            ),
            ListTile(
              leading: const Icon(Icons.notes),
              title: const Text('Metin olarak paylaş'),
              onTap: () => Navigator.pop(context, _ShareKind.text),
            ),
          ],
        ),
      ),
    );

    switch (kind) {
      case _ShareKind.image:
        await _shareImage(tabs);
      case _ShareKind.text:
        await SharePlus.instance.share(
          ShareParams(
            text: buildShareText(
              redPlayers: _redSquad.players,
              redGoalkeeper: _redSquad.lineup.goalkeeper,
              bluePlayers: _blueSquad.players,
              blueGoalkeeper: _blueSquad.lineup.goalkeeper,
              numbers: _matchNumbers,
            ),
          ),
        );
      case null:
        break;
    }
  }

  /// Maç sekmesindeki sahanın resmini alıp paylaşır.
  Future<void> _shareImage(TabController tabs) async {
    // Resim sadece ekranda çizilmiş sahadan alınabilir: Maç sekmesine geç.
    if (tabs.index != 0) {
      tabs.animateTo(0);
      await Future<void>.delayed(
        kTabScrollDuration + const Duration(milliseconds: 50),
      );
    }
    if (!mounted) return;

    // Tabelayı paylaşım moduna al (puanlar gizlenir) ve çizilmesini bekle.
    setState(() => _forShare = true);
    await WidgetsBinding.instance.endOfFrame;

    final ByteData? png;
    try {
      final boundary =
          _shareImageKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      png = await image.toByteData(format: ui.ImageByteFormat.png);
    } finally {
      if (mounted) setState(() => _forShare = false);
    }
    if (png == null) return;

    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/kickoff_kadro.png');
    await file.writeAsBytes(png.buffer.asUint8List());

    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'image/png')]),
    );
  }

  /// Takımın o anki kadrosu (kaleci, oyuncular, diziliş).
  TeamLineup _lineupOf(TeamSquad squad, String team) => TeamLineup(
    team: team,
    goalkeeper: squad.lineup.goalkeeper,
    players: squad.players,
    formation: squad.formation.name,
  );

  Future<void> _recordMatch() async {
    final saved = _savedMatch;
    // Kayıtlı maç her zaman güncel kadroyla açılır.
    final edited = saved == null
        ? null
        : matchForLineup(
            saved,
            red: _lineupOf(_redSquad, PlayerMatchStat.red),
            blue: _lineupOf(_blueSquad, PlayerMatchStat.blue),
            numbers: _matchNumbers,
          );
    final match = await Navigator.push<Match>(
      context,
      MaterialPageRoute(
        builder: (context) => edited != null
            ? MatchRecordScreen.edit(
                match: edited.match,
                notices: edited.notices,
              )
            : MatchRecordScreen.newMatch(
                redPlayers: _redSquad.players,
                bluePlayers: _blueSquad.players,
                // Kalecisi olmayan takımda kaleye konan oyuncu.
                redGoalkeeper: _redSquad.lineup.goalkeeper,
                blueGoalkeeper: _blueSquad.lineup.goalkeeper,
                redFormation: _redSquad.formation.name,
                blueFormation: _blueSquad.formation.name,
                numbers: _matchNumbers,
              ),
      ),
    );
    if (match == null || !mounted) return;
    setState(() {
      _savedMatch = match;
      _lineupChanged = false;
    });
    _saveLineup();
  }

  /// İki takımın bu maçtaki forma numaraları (oyuncu ID'si → numara).
  Map<String, int> get _matchNumbers => {
    ..._redSquad.jerseyNumbers,
    ..._blueSquad.jerseyNumbers,
  };

  Future<void> _editJerseyNumber(TeamSquad squad, Player player) async {
    final number = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _JerseyNumberSheet(
        squad: squad,
        player: player,
        // Rozetler yer değiştirirken kayarak yeni yerlerine geçer.
        onMakeGoalkeeper: () async {
          if (!await _confirmLineupChange() || !mounted) return;
          _changeLineup(() => squad.makeGoalkeeper(player));
        },
      ),
    );
    if (number == null) return;
    setState(() => squad.jerseyNumbers[player.id] = number);
    _saveLineup();
    // Numara değişince kayıtlı maça da sessizce yazılır.
    final saved = _savedMatch;
    if (saved == null) return;
    _savedMatch = saved.copyWith(
      stats: [
        for (final s in saved.stats)
          s.playerId == player.id ? s.copyWith(number: number) : s,
      ],
    );
    _saveSavedMatch();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Takımlar'),
          actions: [
            // Basınca geçilecek modun ikonu görünür.
            IconButton(
              icon: Icon(_showNumbers ? Icons.abc : Icons.tag),
              tooltip: _showNumbers
                  ? 'Baş harfleri göster'
                  : 'Numaraları göster',
              onPressed: () => setState(() => _showNumbers = !_showNumbers),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Maç'),
              Tab(text: 'Kırmızı'),
              Tab(text: 'Mavi'),
            ],
          ),
        ),
        body: TabBarView(
          // Rozet sürüklerken sekme kaymasın; sekmeler üstten seçilir.
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildMatchTab(),
            _buildTeamTab(_redSquad, context.appColors.red),
            _buildTeamTab(_blueSquad, context.appColors.blue),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: _secondaryButtonStyle,
                        onPressed: _reshuffle,
                        icon: AnimatedRotation(
                          turns: _shuffleTurns,
                          duration: AppMotion.of(context, AppMotion.slow),
                          curve: Curves.easeOutBack,
                          child: const Icon(Icons.shuffle_rounded),
                        ),
                        // Dar ekranda yazı tek satıra sığacak kadar küçülür.
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Yeniden Karıştır'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      // Builder: sekme denetleyicisine (DefaultTabController)
                      // buradan ulaşılır.
                      child: Builder(
                        builder: (context) => OutlinedButton.icon(
                          style: _secondaryButtonStyle,
                          onPressed: () =>
                              _showShareMenu(DefaultTabController.of(context)),
                          icon: const Icon(Icons.share_rounded),
                          label: const Text('Paylaş'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Turuncu nokta: kayıttan sonra kadro değişti, maç kaydı
                // güncellenmeli.
                Badge(
                  isLabelVisible: _lineupChanged,
                  smallSize: 12,
                  backgroundColor: context.appColors.warning,
                  child: PrimaryButton(
                    label: _savedMatch == null ? 'Maçı Kaydet' : 'Maçı Düzenle',
                    icon: _savedMatch == null
                        ? Icons.scoreboard_rounded
                        : Icons.edit_rounded,
                    onPressed: _recordMatch,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Maç sekmesi: iki takım tam sahada karşılıklı, sadece gösterim.

  Widget _buildMatchTab() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Kısa ekranda rozetler okunamayacak kadar küçülmesin: saha en az
        // en küçük rozetlerin üst üste binmeyeceği boyda olur, sekme
        // kaydırılır.
        final fieldHeight =
            _minTokenSize * _tokenHeightFactor / _narrowestGap(_matchSpots);
        final minHeight =
            _matchTabChrome +
            _fullTokenSize / 2 +
            _pitchBoxHeight(fieldHeight, PitchPainter.fullAspectRatio);

        final content = _buildMatchContent();
        if (constraints.maxHeight >= minHeight) return content;
        return SingleChildScrollView(
          child: SizedBox(height: minHeight, child: content),
        );
      },
    );
  }

  /// İki takımın dizilişteki yerleri, tam sahada.
  List<Offset> get _matchSpots => [
    for (final spot in positions(_redSquad.formation)) _toBottomHalf(spot),
    for (final spot in positions(_blueSquad.formation)) _toTopHalf(spot),
  ];

  Widget _buildMatchContent() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Align(
        alignment: Alignment.topCenter,
        // Paylaşılan görsel bu kutunun resmidir: tabela + saha.
        child: RepaintBoundary(
          key: _shareImageKey,
          child: ColoredBox(
            // Görselin zemini saydam kalmasın.
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildScoreboard(),
                  const SizedBox(height: 12),
                  Flexible(
                    child: _fitPitch(
                      aspectRatio: PitchPainter.fullAspectRatio,
                      bottomSpace: _fullTokenSize / 2,
                      child: _buildPitch(
                        halfOnly: false,
                        spots: _matchSpots,
                        placements: [
                          // Kırmızı alt yarıda, Mavi üst yarıda aynalanmış.
                          for (final player in _redSquad.players)
                            _Placement(
                              _redSquad,
                              player,
                              context.appColors.red,
                              _toBottomHalf(
                                _redSquad.playerPositions[player.id]!,
                              ),
                            ),
                          for (final player in _blueSquad.players)
                            _Placement(
                              _blueSquad,
                              player,
                              context.appColors.blue,
                              _toTopHalf(
                                _blueSquad.playerPositions[player.id]!,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Yarı saha konumunu tam sahanın alt yarısına çevirir.
  Offset _toBottomHalf(Offset p) => Offset(p.dx, p.dy / 2);

  /// Yarı saha konumunu tam sahanın üst yarısına aynalar.
  Offset _toTopHalf(Offset p) => Offset(p.dx, 1 - p.dy / 2);

  /// Skor tabelası kartı: solda Kırmızı, sağda Mavi. Paylaşılan görselde
  /// ([_forShare]) puanlar görünmez, sadece takım adları ve dizilişler kalır.
  Widget _buildScoreboard() {
    final colors = context.appColors;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: _buildScoreSide(
              name: 'Kırmızı',
              color: colors.red,
              formation: _redSquad.formation.name,
              total: _result.totalA,
              alignEnd: false,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'VS',
                  style: AppTheme.condensed(
                    fontSize: 16,
                    color: colors.textMuted,
                  ),
                ),
                if (!_forShare)
                  // Puan farkı; takasta eski değerden yenisine kayar.
                  TweenAnimationBuilder<double>(
                    key: ValueKey(_lineupVersion),
                    tween: Tween(end: _result.difference.toDouble()),
                    duration: AppMotion.of(
                      context,
                      const Duration(milliseconds: 600),
                    ),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => Text(
                      'FARK ${value.round()}',
                      style: AppTheme.condensed(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.textMuted,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _buildScoreSide(
              name: 'Mavi',
              color: colors.blue,
              formation: _blueSquad.formation.name,
              total: _result.totalB,
              alignEnd: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreSide({
    required String name,
    required Color color,
    required String formation,
    required int total,
    required bool alignEnd,
  }) {
    final colors = context.appColors;

    final label = Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          turkishUpperCase(name),
          style: AppTheme.condensed(
            fontSize: 20,
            color: color,
            letterSpacing: 1,
          ),
        ),
        Text(
          formation,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: colors.textMuted),
        ),
      ],
    );
    // Toplam puan 0'dan sayarak artar; yeniden karıştırınca baştan, takasta
    // eski değerden yenisine.
    final score = TweenAnimationBuilder<double>(
      key: ValueKey(_lineupVersion),
      tween: Tween(begin: 0, end: total.toDouble()),
      duration: AppMotion.of(context, const Duration(milliseconds: 600)),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => Text(
        '${value.round()}',
        style: AppTheme.condensed(
          fontSize: 40,
          fontWeight: FontWeight.w800,
          color: colors.textPrimary,
          height: 1,
        ),
      ),
    );

    // Puanlar ortadaki VS'nin iki yanında, takım adları kenarlarda.
    // Dar ekranda takım adı sığacak kadar küçülür.
    final fittedLabel = Flexible(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
        child: label,
      ),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: alignEnd
          ? [if (!_forShare) score, const SizedBox(width: 8), fittedLabel]
          : [fittedLabel, const SizedBox(width: 8), if (!_forShare) score],
    );
  }

  // ---------------------------------------------------------------------
  // Takım sekmesi: tek takımın yarı sahası, diziliş seçimi ve sürükleme.

  Widget _buildTeamTab(TeamSquad squad, Color color) {
    return Column(
      children: [
        _buildFormationPicker(squad),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: _fitPitch(
                aspectRatio: PitchPainter.halfAspectRatio,
                bottomSpace: _halfTokenSize / 2,
                child: _buildPitch(
                  halfOnly: true,
                  interactive: true,
                  spots: positions(squad.formation),
                  placements: [
                    for (final player in squad.players)
                      _Placement(
                        squad,
                        player,
                        color,
                        squad.playerPositions[player.id]!,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Text(
          'Rozeti sürükleyerek yerini değiştir, dokunarak numarasını düzenle.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        TextButton.icon(
          onPressed: () {
            setState(squad.resetPositions);
            _saveLineup();
          },
          icon: const Icon(Icons.restart_alt),
          label: const Text('Dizilişe Sıfırla'),
        ),
      ],
    );
  }

  Widget _buildFormationPicker(TeamSquad squad) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Text('Diziliş', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(width: 12),
          for (final formation in squad.formations)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(formation.name),
                selected: formation == squad.formation,
                onSelected: (_) => _applyFormation(squad, formation),
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Saha ve rozetler (iki sekme de kullanır).

  /// Sahayı eldeki alana sığdırır. Altta, kale çizgisine yakın kalecinin
  /// taşan adına [bottomSpace] kadar yer bırakır.
  Widget _fitPitch({
    required double aspectRatio,
    required double bottomSpace,
    required Widget child,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(
          constraints.maxWidth,
          (constraints.maxHeight - bottomSpace) * aspectRatio,
        );
        return Padding(
          padding: EdgeInsets.only(bottom: bottomSpace),
          child: SizedBox(
            width: width,
            height: width / aspectRatio,
            child: child,
          ),
        );
      },
    );
  }

  /// Saha yüksekliği [fieldHeight] olan saha kutusunun yüksekliği
  /// (kenar payları dahil, bkz. [PitchPainter.fieldRect]).
  double _pitchBoxHeight(double fieldHeight, double aspectRatio) =>
      fieldHeight / (1 - 0.08 * aspectRatio);

  /// Dizilişteki aynı hizadaki rozetler arası en dar dikey aralık, saha
  /// boyuna oranla. Örneğin 1-1-1'de kaleci ile önündeki oyuncu arası.
  double _narrowestGap(List<Offset> spots) {
    var gap = 1.0;
    for (var i = 0; i < spots.length; i++) {
      for (var j = i + 1; j < spots.length; j++) {
        if ((spots[i].dx - spots[j].dx).abs() >= _sameColumn) continue;
        gap = math.min(gap, (spots[i].dy - spots[j].dy).abs());
      }
    }
    return math.max(gap, 0.05);
  }

  /// [spots]: dizilişteki yerler. Rozetler, aynı hizadakiler üst üste
  /// binmeyecek kadar küçülür (elle sürüklenen yerler hesaba katılmaz).
  Widget _buildPitch({
    required bool halfOnly,
    required List<_Placement> placements,
    required List<Offset> spots,
    bool interactive = false,
  }) {
    final heightFactor =
        placements.any((p) => p.squad.lineup.isStandInGoalkeeper)
        ? _standInTokenHeightFactor
        : _tokenHeightFactor;

    // Sürüklenen rozet diğerlerinin üstünde görünsün.
    final ordered = [
      ...placements.where((p) => p.player.id != _draggingId),
      ...placements.where((p) => p.player.id == _draggingId),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final field = PitchPainter.fieldRect(constraints.biggest);
        final tokenSize = (_narrowestGap(spots) * field.height / heightFactor)
            .clamp(_minTokenSize, halfOnly ? _halfTokenSize : _fullTokenSize);

        // Rozetlerin adı sahanın dışına taşabilir, kesilmesin.
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: PitchPainter(
                  halfOnly: halfOnly,
                  colors: context.appColors,
                ),
              ),
            ),
            for (final p in ordered)
              AnimatedPositioned(
                key: ValueKey(p.player.id),
                // Sürüklenen rozet parmağı gecikmeden izlesin.
                duration: p.player.id == _draggingId
                    ? Duration.zero
                    : AppMotion.of(context, const Duration(milliseconds: 300)),
                curve: Curves.easeInOut,
                // Rozet genişliği çapın 2.4 katı; dairenin merkezi konuma
                // gelsin.
                left:
                    field.left + p.position.dx * field.width - tokenSize * 1.2,
                top:
                    field.bottom - p.position.dy * field.height - tokenSize / 2,
                // Maç sekmesinde dokununca takas sayfası açılır.
                child: interactive
                    ? _buildDraggableToken(p, field, tokenSize)
                    : GestureDetector(
                        onTap: () => _showSwapSheet(p),
                        child: _buildToken(p, tokenSize),
                      ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildToken(_Placement p, double size) {
    final lineup = p.squad.lineup;
    final inGoal = p.player == lineup.goalkeeper;

    return PlayerToken(
      label: _showNumbers
          ? '${p.squad.jerseyNumbers[p.player.id]}'
          : initials(p.player.name),
      name: p.player.name,
      teamColor: p.color,
      isGoalkeeper: inGoal && !lineup.isStandInGoalkeeper,
      isStandInGoalkeeper: inGoal && lineup.isStandInGoalkeeper,
      // Numara modunda, kendi numarasından farklı numarayla oynayana nokta.
      marked: _showNumbers && p.squad.hasTemporaryNumber(p.player),
      size: size,
    );
  }

  Widget _buildDraggableToken(_Placement p, Rect field, double size) {
    final squad = p.squad;
    final id = p.player.id;

    return GestureDetector(
      onTap: () => _editJerseyNumber(squad, p.player),
      onPanStart: (_) {
        setState(() {
          _draggingId = id;
          _dragStart = squad.playerPositions[id];
        });
      },
      onPanUpdate: (details) {
        // Parmağın hareketini 0–1 konuma çevir, yarı sahanın içinde tut.
        final current = squad.playerPositions[id]!;
        setState(() {
          squad.playerPositions[id] = Offset(
            (current.dx + details.delta.dx / field.width).clamp(0.0, 1.0),
            (current.dy - details.delta.dy / field.height).clamp(0.0, 1.0),
          );
        });
      },
      onPanEnd: (_) => _finishDrag(squad, id, field, size),
      onPanCancel: () => _finishDrag(squad, id, field, size),
      child: _buildToken(p, size),
    );
  }

  /// Rozet başka bir rozetin üstüne bırakıldıysa iki oyuncu yer değiştirir;
  /// biri kaleciyse kalecilik de geçer. Rozet merkezleri arası mesafe rozet
  /// çapından küçükse üstüne sayılır.
  Future<void> _finishDrag(
    TeamSquad squad,
    String id,
    Rect field,
    double size,
  ) async {
    final dropped = squad.playerPositions[id]!;
    Player? target;
    var closest = size;

    for (final other in squad.players) {
      if (other.id == id) continue;
      final position = squad.playerPositions[other.id]!;
      final distance = Offset(
        (position.dx - dropped.dx) * field.width,
        (position.dy - dropped.dy) * field.height,
      ).distance;
      if (distance < closest) {
        closest = distance;
        target = other;
      }
    }

    final start = _dragStart;
    setState(() {
      // Bir rozetin üstüne bırakıldıysa sürüklenen rozet başladığı yere
      // döner, ardından hedefle yer değiştirir.
      if (target != null && start != null) squad.playerPositions[id] = start;
      _draggingId = null;
      _dragStart = null;
    });
    if (target == null || start == null) {
      _saveLineup();
      return;
    }

    final dragged = squad.players.firstWhere((p) => p.id == id);
    final other = target;
    final keeper = squad.lineup.goalkeeper;
    if (dragged == keeper || other == keeper) {
      // Kalecilik de geçer: kayıtlı maç varsa önce onay.
      if (!await _confirmLineupChange() || !mounted) return;
      _changeLineup(() => squad.swapPlayers(dragged, other));
    } else {
      setState(() => squad.swapPlayers(dragged, other));
      _saveLineup();
    }
  }
}

/// Rozete dokununca açılan sayfa: oyuncu bilgisi, forma numarası ve
/// oyuncuyu kaleye geçirme.
class _JerseyNumberSheet extends StatefulWidget {
  final TeamSquad squad;
  final Player player;

  /// "Bu maçta kaleci yap" basılınca. Sayfayı kapatmak bu sayfanın işi.
  final VoidCallback onMakeGoalkeeper;

  const _JerseyNumberSheet({
    required this.squad,
    required this.player,
    required this.onMakeGoalkeeper,
  });

  @override
  State<_JerseyNumberSheet> createState() => _JerseyNumberSheetState();
}

class _JerseyNumberSheetState extends State<_JerseyNumberSheet> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: '${widget.squad.jerseyNumbers[widget.player.id]}',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final number = int.tryParse(_controller.text);
    if (number == null || number < 1 || number > 99) {
      setState(() => _errorText = 'Numara 1 ile 99 arasında olmalı');
      return;
    }

    final owner = widget.squad.players
        .where(
          (p) =>
              p.id != widget.player.id &&
              widget.squad.jerseyNumbers[p.id] == number,
        )
        .firstOrNull;
    if (owner != null) {
      setState(
        () => _errorText = 'Bu numara takımda ${owner.name} oyuncusunda',
      );
      return;
    }

    Navigator.pop(context, number);
  }

  @override
  Widget build(BuildContext context) {
    final lineup = widget.squad.lineup;
    final inGoal = widget.player == lineup.goalkeeper;

    return Padding(
      // Klavye açılınca form klavyenin üstüne çıksın.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Oyuncunun kalıcı forma numarasıyla.
            NameWithNumber(
              name: widget.player.name,
              number: widget.player.number,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                StarRating(rating: widget.player.rating, size: 20),
                if (inGoal) ...[
                  const SizedBox(width: 12),
                  Text(lineup.isStandInGoalkeeper ? 'Kaleye geçti' : 'Kaleci'),
                ],
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 2,
              // Oyuncu formundaki "Forma No" alanı gibi: temanın dolgulu alanı.
              decoration: InputDecoration(
                labelText: 'Forma numarası',
                prefixText: '#',
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 16),
            PrimaryButton(label: 'Kaydet', onPressed: _save),
            if (!inGoal) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () {
                  // Önce sayfa kapanır; açılacak onay penceresi yanlışlıkla
                  // kapanmasın.
                  Navigator.pop(context);
                  widget.onMakeGoalkeeper();
                },
                icon: const Icon(Icons.sports_handball_rounded),
                label: const Text('Bu maçta kaleci yap'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Maç sekmesinde rozete dokununca açılan sayfa. "Takas et" basılınca
/// diğer takımın oyuncuları listelenir; seçilen oyuncuyla dönülür.
class _SwapSheet extends StatefulWidget {
  final Player player;
  final TeamSquad squad;
  final String teamName;
  final TeamSquad opponent;
  final Color opponentColor;

  const _SwapSheet({
    required this.player,
    required this.squad,
    required this.teamName,
    required this.opponent,
    required this.opponentColor,
  });

  @override
  State<_SwapSheet> createState() => _SwapSheetState();
}

class _SwapSheetState extends State<_SwapSheet> {
  /// Takas edilecek oyuncu seçiliyor mu.
  bool _choosing = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final lineup = widget.squad.lineup;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: AnimatedSize(
          duration: AppMotion.of(context, AppMotion.medium),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NameWithNumber(
                name: widget.player.name,
                number: widget.squad.jerseyNumbers[widget.player.id] ?? 0,
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  StarRating(rating: widget.player.rating, size: 20),
                  const SizedBox(width: 12),
                  Text(
                    widget.player == lineup.goalkeeper
                        ? '${widget.teamName} · Kaleci'
                        : widget.teamName,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (!_choosing)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => setState(() => _choosing = true),
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: const Text('Takas et'),
                )
              else ...[
                Text('Kiminle takas edilsin?', style: textTheme.titleSmall),
                const SizedBox(height: 8),
                for (final other in widget.opponent.players)
                  _buildOpponent(other),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOpponent(Player other) {
    final isKeeper = other == widget.opponent.lineup.goalkeeper;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        onTap: () => Navigator.pop(context, other),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: widget.opponentColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            PlayerAvatar(name: other.name, isGoalkeeper: isKeeper, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: NameWithNumber(
                name: other.name,
                number: widget.opponent.jerseyNumbers[other.id] ?? 0,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            StarRating(rating: other.rating, size: 14),
          ],
        ),
      ),
    );
  }
}
