import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/player.dart';
import 'player_numbers.dart';
import 'write_queue.dart';

class PlayerStorage {
  static const String _key = 'players';

  /// Kayıtlar sırayla yazılır (bkz. [WriteQueue]).
  static final _queue = WriteQueue();

  static Future<List<Player>> loadPlayers() async {
    final players = await _read();
    if (!players.any((player) => player.number == 0)) return players;

    // Forma numarası gelmeden önce kaydedilmiş oyunculara numara verilir.
    // Bu arada başka bir kayıt yapılmış olabilir; sırası gelince güncel
    // liste yeniden okunur.
    return _queue.run(() async {
      final numbered = assignMissingNumbers(await _read());
      await _write(numbered);
      return numbered;
    });
  }

  static Future<void> savePlayers(List<Player> players) {
    return _queue.run(() => _write(players));
  }

  static Future<List<Player>> _read() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString(_key);
      if (raw == null) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((item) => Player.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Kayıt bozuksa uygulama çökmesin, boş listeyle devam etsin.
      return [];
    }
  }

  static Future<void> _write(List<Player> players) async {
    final raw = jsonEncode(players.map((player) => player.toJson()).toList());
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, raw)) throw StorageWriteException(_key);
  }
}
