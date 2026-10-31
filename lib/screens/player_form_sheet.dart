import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/player.dart';
import '../services/player_numbers.dart';
import '../theme/app_colors.dart';
import '../utils/turkish.dart';
import '../widgets/player_avatar.dart';
import '../widgets/primary_button.dart';
import '../widgets/section_header.dart';
import '../widgets/star_rating.dart';

/// Formu açar. Kaydedilirse yeni ya da güncellenmiş oyuncuyu döndürür,
/// vazgeçilirse null döner.
Future<Player?> showPlayerFormSheet(
  BuildContext context, {
  Player? player,
  required List<Player> existingPlayers,
}) {
  return showModalBottomSheet<Player>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) =>
        PlayerFormSheet(player: player, existingPlayers: existingPlayers),
  );
}

class PlayerFormSheet extends StatefulWidget {
  final Player? player;
  final List<Player> existingPlayers;

  const PlayerFormSheet({
    super.key,
    this.player,
    required this.existingPlayers,
  });

  @override
  State<PlayerFormSheet> createState() => _PlayerFormSheetState();
}

class _PlayerFormSheetState extends State<PlayerFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _numberController;
  late int _rating;
  late bool _isGoalkeeper;
  String? _errorText;
  String? _numberError;

  /// Numara başka oyuncuda varsa uyarı. Kaydetmeyi engellemez: halı sahada
  /// aynı numara olabilir.
  String? _numberWarning;

  /// Düzenlenen oyuncu dışındaki oyuncular.
  List<Player> get _others =>
      widget.existingPlayers.where((p) => p.id != widget.player?.id).toList();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.player?.name ?? '');
    // Yeni oyuncuda kullanılmayan en küçük numara.
    final number = widget.player != null && widget.player!.number > 0
        ? widget.player!.number
        : smallestFreeNumber({for (final p in _others) p.number});
    _numberController = TextEditingController(text: '$number');
    _rating = widget.player?.rating ?? 3;
    _isGoalkeeper = widget.player?.isGoalkeeper ?? false;
    _numberWarning = _warningFor(number);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  String? _warningFor(int? number) {
    if (number == null) return null;
    final owner = _others.where((p) => p.number == number).firstOrNull;
    // İsme ek getirilmez; "Alp'ın" gibi yanlış ek çıkmasın.
    return owner == null
        ? null
        : '#$number numara zaten ${owner.name} tarafından kullanılıyor';
  }

  void _onNumberChanged(String text) {
    setState(() {
      _numberError = null;
      _numberWarning = _warningFor(int.tryParse(text));
    });
  }

  void _save() {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      setState(() => _errorText = 'İsim boş bırakılamaz');
      return;
    }

    // Düzenlenen oyuncunun kendi ismi tekrar sayılmasın.
    final nameTaken = widget.existingPlayers.any(
      (other) => other.id != widget.player?.id && isSameName(other.name, name),
    );
    if (nameTaken) {
      setState(() => _errorText = 'Bu isimde oyuncu zaten var');
      return;
    }

    final number = int.tryParse(_numberController.text);
    if (number == null || number < 1 || number > 99) {
      setState(() => _numberError = '1–99');
      return;
    }

    final player =
        widget.player?.copyWith(
          name: name,
          rating: _rating,
          isGoalkeeper: _isGoalkeeper,
          number: number,
        ) ??
        Player(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name,
          rating: _rating,
          isGoalkeeper: _isGoalkeeper,
          number: number,
        );

    Navigator.pop(context, player);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.player != null;

    return Padding(
      // Klavye açılınca form klavyenin üstüne çıksın.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // İsim yazıldıkça güncellenen avatar önizlemesi.
            Center(
              child: ListenableBuilder(
                listenable: _nameController,
                builder: (context, _) => PlayerAvatar(
                  name: _nameController.text,
                  isGoalkeeper: _isGoalkeeper,
                  size: 72,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                isEditing ? 'Oyuncuyu Düzenle' : 'Yeni Oyuncu',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 16),
            // İsim geniş, numara dar; yan yana.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    autofocus: true,
                    maxLength: 20,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: 'İsim',
                      errorText: _errorText,
                    ),
                    onChanged: (_) {
                      if (_errorText != null) {
                        setState(() => _errorText = null);
                      }
                    },
                    onSubmitted: (_) => _save(),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 104,
                  child: TextField(
                    controller: _numberController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 2,
                    decoration: InputDecoration(
                      labelText: 'Forma No',
                      prefixText: '#',
                      errorText: _numberError,
                    ),
                    onChanged: _onNumberChanged,
                  ),
                ),
              ],
            ),
            if (_numberWarning != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _numberWarning!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.appColors.gold),
                ),
              ),
            const SectionHeader('Puan', padding: EdgeInsets.only(top: 8)),
            Center(
              child: StarRating(
                rating: _rating,
                size: 40,
                onChanged: (value) => setState(() => _rating = value),
              ),
            ),
            const SectionHeader(
              'Mevki',
              padding: EdgeInsets.only(top: 8, bottom: 8),
            ),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.directions_run_rounded),
                    label: Text('Saha Oyuncusu'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.sports_handball_rounded),
                    label: Text('Kaleci'),
                  ),
                ],
                selected: {_isGoalkeeper},
                onSelectionChanged: (selection) {
                  setState(() => _isGoalkeeper = selection.first);
                },
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(label: 'Kaydet', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
