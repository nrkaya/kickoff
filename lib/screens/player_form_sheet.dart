import 'package:flutter/material.dart';

import '../models/player.dart';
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
    builder: (context) => PlayerFormSheet(
      player: player,
      existingPlayers: existingPlayers,
    ),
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
  late int _rating;
  late bool _isGoalkeeper;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.player?.name ?? '');
    _rating = widget.player?.rating ?? 3;
    _isGoalkeeper = widget.player?.isGoalkeeper ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      setState(() => _errorText = 'İsim boş bırakılamaz');
      return;
    }

    // Düzenlenen oyuncunun kendi ismi tekrar sayılmasın.
    final nameTaken = widget.existingPlayers.any(
      (other) =>
          other.id != widget.player?.id &&
          other.name.toLowerCase() == name.toLowerCase(),
    );
    if (nameTaken) {
      setState(() => _errorText = 'Bu isimde oyuncu zaten var');
      return;
    }

    final player =
        widget.player?.copyWith(
          name: name,
          rating: _rating,
          isGoalkeeper: _isGoalkeeper,
        ) ??
        Player(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: name,
          rating: _rating,
          isGoalkeeper: _isGoalkeeper,
        );

    Navigator.pop(context, player);
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.player != null;

    return Padding(
      // Klavye açılınca form klavyenin üstüne çıksın.
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEditing ? 'Oyuncuyu Düzenle' : 'Yeni Oyuncu',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              autofocus: true,
              maxLength: 20,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'İsim',
                border: const OutlineInputBorder(),
                errorText: _errorText,
              ),
              onChanged: (_) {
                if (_errorText != null) setState(() => _errorText = null);
              },
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 8),
            Text('Puan', style: Theme.of(context).textTheme.titleSmall),
            StarRating(
              rating: _rating,
              size: 32,
              onChanged: (value) => setState(() => _rating = value),
            ),
            SwitchListTile(
              title: const Text('Kaleci'),
              contentPadding: EdgeInsets.zero,
              value: _isGoalkeeper,
              onChanged: (value) => setState(() => _isGoalkeeper = value),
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
