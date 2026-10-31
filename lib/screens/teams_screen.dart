import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/formation.dart';
import '../models/player.dart';
import '../models/team_result.dart';
import '../services/share_text.dart';
import '../services/team_balancer.dart';
import '../utils/initials.dart';
import '../widgets/pitch_painter.dart';
import '../widgets/number_tag.dart';
import '../widgets/player_token.dart';
import '../widgets/star_rating.dart';
import '../widgets/team_colors.dart';
import 'match_record_screen.dart';

/// Rozet çapı: tam sahada küçük, yarı sahada büyük.
const _fullTokenSize = 38.0;
const _halfTokenSize = 52.0;

class TeamsScreen extends StatefulWidget {
  /// Seçilen oyuncular. Yeniden karıştırmak için gerekir.
  final List<Player> players;
  final TeamResult result;

  const TeamsScreen({super.key, required this.players, required this.result});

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

  @override
  void initState() {
    super.initState();
    _setResult(widget.result);
  }

  /// Yeni kadroyu kurar, diziliş ve yerleşimi varsayılana döndürür.
  void _setResult(TeamResult result) {
    _result = result;
    _redSquad = TeamSquad(result.teamA);
    _blueSquad = TeamSquad(result.teamB);
  }

  Future<void> _reshuffle() async {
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
          FilledButton(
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
          ShareParams(text: buildShareText(_result, numbers: _matchNumbers)),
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

  void _recordMatch() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MatchRecordScreen.newMatch(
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
      builder: (context) => _JerseyNumberSheet(squad: squad, player: player),
    );
    if (number == null) return;
    setState(() => squad.jerseyNumbers[player.id] = number);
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
            _buildTeamTab(_redSquad, redTeamColor),
            _buildTeamTab(_blueSquad, blueTeamColor),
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
                        onPressed: _reshuffle,
                        icon: const Icon(Icons.shuffle),
                        label: const Text('Yeniden Karıştır'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      // Builder: sekme denetleyicisine (DefaultTabController)
                      // buradan ulaşılır.
                      child: Builder(
                        builder: (context) => FilledButton.tonalIcon(
                          onPressed: () =>
                              _showShareMenu(DefaultTabController.of(context)),
                          icon: const Icon(Icons.share),
                          label: const Text('Paylaş'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _recordMatch,
                    icon: const Icon(Icons.scoreboard),
                    label: const Text('Maçı Kaydet'),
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
                      tokenSize: _fullTokenSize,
                      child: _buildPitch(
                        halfOnly: false,
                        placements: [
                          // Kırmızı alt yarıda, Mavi üst yarıda aynalanmış.
                          for (final player in _redSquad.players)
                            _Placement(
                              _redSquad,
                              player,
                              redTeamColor,
                              _toBottomHalf(
                                _redSquad.playerPositions[player.id]!,
                              ),
                            ),
                          for (final player in _blueSquad.players)
                            _Placement(
                              _blueSquad,
                              player,
                              blueTeamColor,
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

  /// Paylaşılan görselde ([_forShare]) puanlar görünmez: toplamların
  /// yerine sadece takım adları ve dizilişler kalır.
  Widget _buildScoreboard() {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '🔴 Kırmızı',
                  textAlign: TextAlign.right,
                  style: textTheme.titleMedium,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  _forShare ? '—' : '${_result.totalA} — ${_result.totalB}',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(child: Text('Mavi 🔵', style: textTheme.titleMedium)),
            ],
          ),
          Text(
            '${_redSquad.formation.name} vs ${_blueSquad.formation.name}',
            style: textTheme.bodySmall,
          ),
        ],
      ),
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
                tokenSize: _halfTokenSize,
                child: _buildPitch(
                  halfOnly: true,
                  interactive: true,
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
          onPressed: () => setState(squad.resetPositions),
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
                onSelected: (_) {
                  setState(() => squad.applyFormation(formation));
                },
              ),
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Saha ve rozetler (iki sekme de kullanır).

  /// Sahayı eldeki alana sığdırır. Altta, kale çizgisine yakın kalecinin
  /// taşan adına yer bırakır.
  Widget _fitPitch({
    required double aspectRatio,
    required double tokenSize,
    required Widget child,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(
          constraints.maxWidth,
          (constraints.maxHeight - tokenSize) * aspectRatio,
        );
        return Padding(
          padding: EdgeInsets.only(bottom: tokenSize),
          child: SizedBox(
            width: width,
            height: width / aspectRatio,
            child: child,
          ),
        );
      },
    );
  }

  Widget _buildPitch({
    required bool halfOnly,
    required List<_Placement> placements,
    bool interactive = false,
  }) {
    final tokenSize = halfOnly ? _halfTokenSize : _fullTokenSize;

    // Sürüklenen rozet diğerlerinin üstünde görünsün.
    final ordered = [
      ...placements.where((p) => p.player.id != _draggingId),
      ...placements.where((p) => p.player.id == _draggingId),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final field = PitchPainter.fieldRect(constraints.biggest);

        // Rozetlerin adı sahanın dışına taşabilir, kesilmesin.
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: PitchPainter(halfOnly: halfOnly)),
            ),
            for (final p in ordered)
              AnimatedPositioned(
                key: ValueKey(p.player.id),
                // Sürüklenen rozet parmağı gecikmeden izlesin.
                duration: p.player.id == _draggingId
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                // Rozet genişliği çapın 2.4 katı; dairenin merkezi konuma
                // gelsin.
                left:
                    field.left + p.position.dx * field.width - tokenSize * 1.2,
                top:
                    field.bottom - p.position.dy * field.height - tokenSize / 2,
                child: interactive
                    ? _buildDraggableToken(p, field)
                    : _buildToken(p, tokenSize),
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

  Widget _buildDraggableToken(_Placement p, Rect field) {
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
      onPanEnd: (_) => _finishDrag(squad, id, field),
      onPanCancel: () => _finishDrag(squad, id, field),
      child: _buildToken(p, _halfTokenSize),
    );
  }

  /// Rozet başka bir rozetin üstüne bırakıldıysa iki oyuncu yer değiştirir.
  /// Rozet merkezleri arası mesafe rozet çapından küçükse üstüne sayılır.
  void _finishDrag(TeamSquad squad, String id, Rect field) {
    final dropped = squad.playerPositions[id]!;
    String? targetId;
    var closest = _halfTokenSize;

    for (final other in squad.players) {
      if (other.id == id) continue;
      final position = squad.playerPositions[other.id]!;
      final distance = Offset(
        (position.dx - dropped.dx) * field.width,
        (position.dy - dropped.dy) * field.height,
      ).distance;
      if (distance < closest) {
        closest = distance;
        targetId = other.id;
      }
    }

    setState(() {
      if (targetId != null && _dragStart != null) {
        squad.playerPositions[id] = squad.playerPositions[targetId]!;
        squad.playerPositions[targetId] = _dragStart!;
      }
      _draggingId = null;
      _dragStart = null;
    });
  }
}

/// Rozete dokununca açılan sayfa: oyuncu bilgisi ve forma numarası.
class _JerseyNumberSheet extends StatefulWidget {
  final TeamSquad squad;
  final Player player;

  const _JerseyNumberSheet({required this.squad, required this.player});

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
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 2,
              decoration: InputDecoration(
                labelText: 'Forma numarası',
                border: const OutlineInputBorder(),
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Kaydet'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
