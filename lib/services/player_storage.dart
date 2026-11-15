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

  /// Bozuk tek kayıt atlanır, diğerleri yüklenir; uygulama çökmez.
  /// Okunamayan bir şey varsa kaydın ham hali [corruptKeyOf] anahtarında
  /// saklanır: sonraki kaydetme onu geri gelmeyecek şekilde silmesin.
  static Future<List<Player>> _read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];

    final players = <Player>[];
    var corrupt = false;
    try {
      for (final item in jsonDecode(raw) as List<dynamic>) {
        try {
          players.add(Player.fromJson(item as Map<String, dynamic>));
        } catch (_) {
          corrupt = true;
        }
      }
    } catch (_) {
      corrupt = true;
    }
    if (corrupt) await prefs.setString(corruptKeyOf(_key), raw);
    return players;
  }

  static Future<void> _write(List<Player> players) async {
    final raw = jsonEncode(players.map((player) => player.toJson()).toList());
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, raw)) throw StorageWriteException(_key);
  }
}
