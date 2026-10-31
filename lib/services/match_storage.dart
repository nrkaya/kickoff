import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/match.dart';

class MatchStorage {
  static const String _key = 'matches';

  /// Kayıtlı maçlar, yeniden eskiye sıralı. Kayıt yoksa ya da bozuksa
  /// boş liste döner.
  static Future<List<Match>> loadMatches() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString(_key);
      if (raw == null) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final item in list)
          if (item is Map<String, dynamic>) Match.fromJson(item),
      ]..sort((a, b) => b.date.compareTo(a.date));
    } catch (_) {
      // Kayıt bozuksa uygulama çökmesin, boş listeyle devam etsin.
      return [];
    }
  }

  static Future<void> saveMatches(List<Match> matches) async {
    final raw = jsonEncode(matches.map((match) => match.toJson()).toList());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, raw);
  }
}
