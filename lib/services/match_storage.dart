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

  /// Maçı ekler, aynı ID'li maç varsa yerine koyar.
  static Future<void> saveMatch(Match match) {
    return _update(
      (matches) => [...matches.where((m) => m.id != match.id), match],
    );
  }

  static Future<void> deleteMatch(String id) {
    return _update((matches) => matches.where((m) => m.id != id).toList());
  }

  /// Silinen oyuncunun istatistiklerini bütün maçlardan kaldırır.
  /// Maç skorları değişmez.
  static Future<void> removePlayerStats(String playerId) {
    return _update(
      (matches) => [
        for (final match in matches)
          match.copyWith(
            stats: match.stats.where((s) => s.playerId != playerId).toList(),
          ),
      ],
    );
  }

  // Değişiklikler sırayla yapılır: aynı anda iki değişiklik gelirse biri
  // diğerinin kaydının üstüne eski listeyi yazmasın.
  static Future<void> _queue = Future.value();

  static Future<void> _update(List<Match> Function(List<Match>) change) {
    final next = _queue.then((_) async {
      final matches = await loadMatches();
      await saveMatches(change(matches));
    });
    _queue = next.catchError((_) {});
    return next;
  }
}
