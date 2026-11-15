import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/formation.dart';
import '../models/player.dart';
import 'write_queue.dart';

/// Kurulan takımlar: iki takımın kadro ayarları ve bu kadroyla kaydedilen
/// maç.
class SavedLineup {
  final TeamSquad red;
  final TeamSquad blue;

  /// Bu kadroyla kaydedilen maçın kimliği; maç henüz kaydedilmediyse null.
  final String? savedMatchId;

  /// Kayıttan sonra takas ya da kaleci değişikliği yapıldı, maç kaydı
  /// güncellenmedi.
  final bool lineupChanged;

  const SavedLineup({
    required this.red,
    required this.blue,
    this.savedMatchId,
    this.lineupChanged = false,
  });

  List<Player> get players => [...red.players, ...blue.players];

  Map<String, dynamic> toJson() => {
    'red': red.toJson(),
    'blue': blue.toJson(),
    'savedMatchId': savedMatchId,
    'lineupChanged': lineupChanged,
  };

  /// Kayıt eksikse ya da kadrodaki bir oyuncu [playersById]'de yoksa
  /// [FormatException] fırlatır.
  factory SavedLineup.fromJson(
    Map<String, dynamic> json,
    Map<String, Player> playersById,
  ) {
    final red = TeamSquad.fromJson(
      json['red'] as Map<String, dynamic>,
      playersById,
    );
    final blue = TeamSquad.fromJson(
      json['blue'] as Map<String, dynamic>,
      playersById,
    );
    if (red.players.any(blue.players.contains)) {
      throw const FormatException('Aynı oyuncu iki takımda');
    }
    final savedMatchId = json['savedMatchId'];
    return SavedLineup(
      red: red,
      blue: blue,
      savedMatchId: savedMatchId is String ? savedMatchId : null,
      lineupChanged: json['lineupChanged'] == true,
    );
  }
}

/// Kurulan takımları kalıcı saklar. Maç sürerken uygulama kapansa da
/// takımlar kaybolmaz; Maç Kur ekranından kaldığı yerden açılır.
class LineupStorage {
  static const String _key = 'lineup';

  /// Kayıt, okuma ve silme sırayla çalışır (bkz. [WriteQueue]).
  static final _queue = WriteQueue();

  static Future<void> save(SavedLineup lineup) {
    // Kadro o anki haliyle yazılır; sırasını beklerken değişse de.
    final raw = jsonEncode(lineup.toJson());
    return _queue.run(() async {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(_key, raw)) throw StorageWriteException(_key);
    });
  }

  /// Kayıtlı kadro, [players] içindeki güncel oyuncularla. Kayıt yoksa
  /// null. Kayıt bozuksa ya da kadrodaki bir oyuncu artık yoksa kadro
  /// geçersizdir: silinir ve null döner.
  static Future<SavedLineup?> load(List<Player> players) {
    return _queue.run(() async {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      try {
        return SavedLineup.fromJson(jsonDecode(raw) as Map<String, dynamic>, {
          for (final player in players) player.id: player,
        });
      } catch (_) {
        await prefs.remove(_key);
        return null;
      }
    });
  }

  static Future<void> clear() {
    return _queue.run(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    });
  }
}
