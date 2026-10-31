import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/player.dart';

class PlayerStorage {
  static const String _key = 'players';

  static Future<List<Player>> loadPlayers() async {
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

  static Future<void> savePlayers(List<Player> players) async {
    final raw = jsonEncode(players.map((player) => player.toJson()).toList());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, raw);
  }
}
