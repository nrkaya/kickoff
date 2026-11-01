import 'dart:convert';

import '../models/match.dart';
import '../models/player.dart';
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

/// Tüm oyuncular ve maçlar; tek bir JSON dosyası olarak dışa aktarılır.
class Backup {
  /// Yedek biçiminin sürümü. Biçim değişirse artar.
  static const int version = 1;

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
      throw const BackupFormatException(
        'Yedek dosyası bozuk: aynı kimliğe sahip birden fazla kayıt var',
      );
    }
    return backup;
  }

  static Player _player(Object? item) {
    if (item is! Map<String, dynamic> ||
        !_hasText(item['id']) ||
        !_hasText(item['name'])) {
      throw _notABackup;
    }
    return Player.fromJson(item);
  }

  static Match _match(Object? item) {
    if (item is! Map<String, dynamic> ||
        !_hasText(item['id']) ||
        DateTime.tryParse('${item['date']}') == null) {
      throw _notABackup;
    }
    return Match.fromJson(item);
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

/// Kayıtlı tüm oyuncular ve maçlar, yedek dosyasının içeriği olarak.
Future<String> exportBackup() async => (await currentBackup()).toJsonString();

/// Mevcut tüm oyuncuları ve maçları silip yedektekileri yükler.
Future<void> restoreBackup(Backup backup) async {
  await PlayerStorage.savePlayers(backup.players);
  await MatchStorage.saveMatches(backup.matches);
}
