import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/match.dart';

class MatchStorage {
  static const String _key = 'matches';

  /// Kayıtlı maçlar, yeniden eskiye sıralı. Kayıt yoksa ya da bozuksa
  /// boş liste döner.
  static Future<List<Match>> loadMatches() async {
    final (matches, migrate) = await _read();
    // Kendi kalesine goller eskiden saklanmıyordu; hesaplanan değerler bir
    // kez kaydedilir.
    if (migrate) await _update((current) => current);
    return matches;
  }

  /// Maçlar ve eski biçimde kayıt olup olmadığı.
  static Future<(List<Match>, bool)> _read() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString(_key);
      if (raw == null) return (<Match>[], false);
      final items = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .toList();
      final matches = [for (final item in items) Match.fromJson(item)]
        ..sort((a, b) => b.date.compareTo(a.date));
      return (matches, items.any(Match.needsMigration));
    } catch (_) {
      // Kayıt bozuksa uygulama çökmesin, boş listeyle devam etsin.
      return (<Match>[], false);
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

  // Değişiklikler sırayla yapılır: aynı anda iki değişiklik gelirse biri
  // diğerinin kaydının üstüne eski listeyi yazmasın.
  static Future<void> _queue = Future.value();

  static Future<void> _update(List<Match> Function(List<Match>) change) {
    final next = _queue.then((_) async {
      final (matches, _) = await _read();
      await saveMatches(change(matches));
    });
    _queue = next.catchError((_) {});
    return next;
  }
}
