import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

// İsim uzunluğu, formdaki gibi harf (grafem) sayısıyla ölçülür.
import 'package:flutter/widgets.dart' show StringCharacters;

import '../models/match.dart';
import '../models/player.dart';
import '../utils/turkish.dart';
import 'match_storage.dart';
import 'player_storage.dart';

/// Seçilen dosya okunamadı ya da bir KickOff yedeği değil. [message]
/// kullanıcıya gösterilir.
class BackupFormatException implements Exception {
  final String message;

  const BackupFormatException(this.message);

  @override
  String toString() => message;
}

const _notABackup = BackupFormatException(
  'Bu dosya bir KickOff yedeği değil. Yedeği dışa aktardığın JSON dosyasını '
  'seç.',
);

/// Yedek dosyası bir kurala uymuyor; [rule] hangisi olduğunu söyler.
BackupFormatException _broken(String rule) =>
    BackupFormatException('Yedek dosyası bozuk: $rule');

/// Tüm oyuncular ve maçlar; tek bir JSON dosyası olarak dışa aktarılır.
class Backup {
  /// Yedek biçiminin sürümü. Biçim değişirse artar.
  static const int version = 1;

  static const int maxNameLength = 50;
  static const int maxFormationLength = 20;

  /// Gol, asist, kurtarış, yenen gol, skor ve kendi kalesine sayılarının
  /// üst sınırı.
  static const int maxCount = 999;

  final List<Player> players;
  final List<Match> matches;

  const Backup({required this.players, required this.matches});

  /// "kickoff_yedek_2026-10-31.json"
  static String fileName(DateTime date) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return 'kickoff_yedek_${date.year}-${twoDigits(date.month)}-'
        '${twoDigits(date.day)}.json';
  }

  String toJsonString() {
    return const JsonEncoder.withIndent('  ').convert({
      'version': version,
      'app': 'KickOff',
      'players': [for (final player in players) player.toJson()],
      'matches': [for (final match in matches) match.toJson()],
    });
  }

  /// Dosya içeriğini doğrulayıp yedeğe çevirir. Bozuk ya da yanlış bir
  /// dosyada [BackupFormatException] fırlatır; uygulama çökmez.
  static Backup parse(String text) {
    final Object? root;
    try {
      // Bazı düzenleyiciler dosyanın başına görünmez bir işaret (BOM) koyar.
      root = jsonDecode(text.replaceFirst('﻿', ''));
    } catch (_) {
      throw const BackupFormatException(
        'Dosya okunamadı. Yedeği dışa aktardığın JSON dosyasını seç.',
      );
    }

    if (root is! Map<String, dynamic> || !root.containsKey('version')) {
      throw _notABackup;
    }
    if (root['version'] != version) {
      throw const BackupFormatException(
        'Bu yedek uygulamanın başka bir sürümüyle alınmış, yüklenemiyor.',
      );
    }
    final rawPlayers = root['players'];
    final rawMatches = root['matches'];
    if (rawPlayers is! List || rawMatches is! List) throw _notABackup;

    final Backup backup;
    try {
      backup = Backup(
        players: [for (final item in rawPlayers) _player(item)],
        matches: [for (final item in rawMatches) _match(item)],
      );
    } on BackupFormatException {
      rethrow;
    } catch (_) {
      throw _notABackup;
    }

    // Aynı kimlikli iki kayıt, yüklendiğinde birbirinin yerine geçerdi.
    bool hasDuplicates(Iterable<String> ids) =>
        ids.toSet().length != ids.length;
    if (hasDuplicates(backup.players.map((p) => p.id)) ||
        hasDuplicates(backup.matches.map((m) => m.id))) {
      throw _broken('aynı kimliğe sahip birden fazla kayıt var');
    }
    final players = backup.players;
    for (final (i, a) in players.indexed) {
      if (players.skip(i + 1).any((b) => isSameName(a.name, b.name))) {
        throw _broken('oyuncu listesinde aynı isim birden fazla kez var');
      }
    }
    return backup;
  }

  /// [parse] ayrı bir isolate'te: büyük dosyada arayüz donmaz. Hatalar
  /// aynı [BackupFormatException] olarak gelir.
  static Future<Backup> parseInBackground(String text) =>
      Isolate.run(() => parse(text));

  static Player _player(Object? item) {
    if (item is! Map<String, dynamic> ||
        !_hasText(item['id']) ||
        !_hasText(item['name'])) {
      throw _notABackup;
    }
    _checkName(item['name'] as String);
    return Player.fromJson(item);
  }

  static Match _match(Object? item) {
    if (item is! Map<String, dynamic> ||
        !_hasText(item['id']) ||
        DateTime.tryParse('${item['date']}') == null) {
      throw _notABackup;
    }
    for (final key in ['redFormation', 'blueFormation']) {
      final formation = item[key];
      if (formation is String &&
          formation.characters.length > maxFormationLength) {
        throw _broken('bir diziliş $maxFormationLength karakterden uzun');
      }
    }
    _checkCounts(item, [
      'redScore',
      'blueScore',
      'redOwnGoals',
      'blueOwnGoals',
    ]);

    final rawStats = item['stats'] ?? const [];
    if (rawStats is! List) throw _notABackup;
    final playerIds = <String>{};
    for (final stat in rawStats) {
      if (stat is! Map<String, dynamic>) throw _notABackup;
      final playerId = stat['playerId'];
      final playerName = stat['playerName'];
      if (!_hasText(playerId) || !_hasText(playerName)) {
        throw _broken('bir maçta oyuncu kimliği ya da ismi boş');
      }
      _checkName(playerName as String);
      if (!playerIds.add(playerId as String)) {
        throw _broken('bir maçta aynı oyuncu birden fazla kez var');
      }
      _checkCounts(stat, ['goals', 'assists', 'saves', 'goalsConceded']);
    }
    return Match.fromJson(item);
  }

  static void _checkName(String name) {
    if (name.contains(RegExp(r'[\n\r\u0085\u2028\u2029]'))) {
      throw _broken('bir isim birden fazla satırdan oluşuyor');
    }
    if (name.contains(RegExp(r'[\u0000-\u001F\u007F-\u009F]'))) {
      throw _broken('bir isimde kontrol karakteri var');
    }
    if (name.characters.length > maxNameLength) {
      throw _broken('bir isim $maxNameLength karakterden uzun');
    }
  }

  /// Eksik sayı alanı 0 sayılır; varsa 0 ile [maxCount] arasında tam sayı
  /// olmalı.
  static void _checkCounts(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      if (!json.containsKey(key)) continue;
      final value = json[key];
      if (value is! int || value < 0 || value > maxCount) {
        throw _broken(
          'gol, asist, kurtarış, yenen gol, skor ve kendi kalesine sayıları '
          '0 ile $maxCount arasında olmalı',
        );
      }
    }
  }

  static bool _hasText(Object? value) =>
      value is String && value.trim().isNotEmpty;
}

/// Kayıtlı tüm oyuncular ve maçlar.
Future<Backup> currentBackup() async {
  return Backup(
    players: await PlayerStorage.loadPlayers(),
    matches: await MatchStorage.loadMatches(),
  );
}

/// [directory] içindeki eski yedek dosyalarını (kickoff_yedek_*.json)
/// siler: her dışa aktarmada geçici klasörde yeni bir dosya birikmesin.
/// Silinemeyen dosya atlanır.
Future<void> deleteOldBackupFiles(Directory directory) async {
  await for (final entity in directory.list()) {
    final name = entity.uri.pathSegments.last;
    if (entity is! File ||
        !name.startsWith('kickoff_yedek_') ||
        !name.endsWith('.json')) {
      continue;
    }
    try {
      await entity.delete();
    } on FileSystemException {
      // Başka bir uygulama hâlâ okuyor olabilir; sonraki sefer silinir.
    }
  }
}

/// Kayıtlı tüm oyuncular ve maçlar, yedek dosyasının içeriği olarak.
Future<String> exportBackup() async => (await currentBackup()).toJsonString();

/// Mevcut tüm oyuncuları ve maçları silip yedektekileri yükler. Ya hepsi
/// yüklenir ya hiçbiri: iki yazmadan biri başarısız olursa eski veriler
/// geri yazılır ve hata yeniden fırlatılır.
Future<void> restoreBackup(Backup backup) async {
  final previous = await currentBackup();
  try {
    await PlayerStorage.savePlayers(backup.players);
    await MatchStorage.saveMatches(backup.matches);
  } catch (_) {
    await PlayerStorage.savePlayers(previous.players);
    await MatchStorage.saveMatches(previous.matches);
    rethrow;
  }
}
