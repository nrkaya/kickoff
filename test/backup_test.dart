import 'dart:convert';
import 'dart:io';

import 'package:kickoff/models/match.dart';
import 'package:kickoff/models/player.dart';
import 'package:kickoff/screens/stats_screen.dart';
import 'package:kickoff/services/backup.dart';
import 'package:kickoff/services/match_storage.dart';
import 'package:kickoff/services/player_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'widget_helpers.dart';

const _players = [
  Player(id: 'k', name: 'Kerem', rating: 4, isGoalkeeper: true, number: 1),
  Player(id: 'a', name: 'Ali', rating: 5, number: 10),
  Player(id: 'ç', name: 'Çağrı', rating: 2, number: 99),
];

final _matches = [
  Match(
    id: 'm2',
    date: DateTime(2026, 10, 31, 20, 30),
    redScore: 3,
    blueScore: 1,
    blueOwnGoals: 1,
    redFormation: '2-1',
    blueFormation: '1-2',
    stats: const [
      PlayerMatchStat(
        playerId: 'a',
        playerName: 'Ali',
        team: PlayerMatchStat.red,
        number: 10,
        goals: 2,
        assists: 1,
      ),
      PlayerMatchStat(
        playerId: 'k',
        playerName: 'Kerem',
        team: PlayerMatchStat.blue,
        number: 1,
        playedGoalkeeper: true,
        saves: 4,
        goalsConceded: 3,
      ),
      // Sonradan silinmiş oyuncu: maç geçmişinde kalır.
      PlayerMatchStat(
        playerId: 'eski',
        playerName: 'Eski Oyuncu',
        team: PlayerMatchStat.blue,
        goals: 1,
      ),
    ],
  ),
  Match(
    id: 'm1',
    date: DateTime(2026, 10, 1),
    redScore: 0,
    blueScore: 0,
    redFormation: '2-1',
    blueFormation: '2-1',
    stats: const [],
  ),
];

List<Map<String, dynamic>> _json(List<dynamic> items) => [
  for (final item in items) item.toJson() as Map<String, dynamic>,
];

/// Maç kaydını ilk seferde yazamayan telefon deposu: geri yükleme yarıda
/// kalır.
class _FailingStore extends InMemorySharedPreferencesStore {
  _FailingStore(super.data) : super.withData();

  bool _failed = false;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (key == 'flutter.matches' && !_failed) {
      _failed = true;
      return false;
    }
    return super.setValue(valueType, key, value);
  }
}

void main() {
  test('dışa aktarılan yedek içe aktarılınca oyuncular ve maçlar birebir '
      'aynı gelir', () async {
    SharedPreferences.setMockInitialValues({});
    await PlayerStorage.savePlayers(_players);
    await MatchStorage.saveMatches(_matches);

    final text = await exportBackup();
    expect((jsonDecode(text) as Map)['version'], 1);

    // Başka bir telefonda, içinde başka veriler varken geri yükleme.
    SharedPreferences.setMockInitialValues({});
    await PlayerStorage.savePlayers(const [
      Player(id: 'x', name: 'Başkası', rating: 3, number: 5),
    ]);
    await restoreBackup(Backup.parse(text));

    expect(_json(await PlayerStorage.loadPlayers()), _json(_players));
    expect(_json(await MatchStorage.loadMatches()), _json(_matches));
  });

  test('yedek arka planda ayrıştırılır, hata mesajı aynen gelir', () async {
    final text = Backup(players: _players, matches: _matches).toJsonString();
    final backup = await Backup.parseInBackground(text);
    expect(_json(backup.players), _json(_players));
    expect(_json(backup.matches), _json(_matches));

    await expectLater(
      Backup.parseInBackground('{"version": 2, "players": [], "matches": []}'),
      throwsA(
        isA<BackupFormatException>().having(
          (e) => e.message,
          'message',
          'Bu yedek uygulamanın başka bir sürümüyle alınmış, yüklenemiyor.',
        ),
      ),
    );
  });

  test('geri yüklemede maçlar yazılamazsa eski oyuncular ve maçlar geri '
      'yazılır', () async {
    final store = _FailingStore({
      'flutter.players': jsonEncode(_json(_players)),
      'flutter.matches': jsonEncode(_json(_matches)),
    });
    SharedPreferencesStorePlatform.instance = store;
    SharedPreferences.resetStatic();

    const other = Player(id: 'x', name: 'Başkası', rating: 3, number: 5);
    await expectLater(
      restoreBackup(const Backup(players: [other], matches: [])),
      throwsA(anything),
    );

    expect(_json(await PlayerStorage.loadPlayers()), _json(_players));
    expect(_json(await MatchStorage.loadMatches()), _json(_matches));
    // Telefondaki kayıt da eski haliyle.
    final stored = await store.getAll();
    expect(jsonDecode(stored['flutter.players'] as String), _json(_players));
    expect(jsonDecode(stored['flutter.matches'] as String), _json(_matches));
  });

  test(
    'dışa aktarmadan önce geçici klasördeki eski yedekler silinir',
    () async {
      final directory = await Directory.systemTemp.createTemp('kickoff_test');
      addTearDown(() => directory.delete(recursive: true));
      const oldBackups = [
        'kickoff_yedek_2026-10-30.json',
        'kickoff_yedek_2026-10-31.json',
      ];
      const others = [
        'kickoff_kadro.png',
        'baska.json',
        'kickoff_yedek_notlar.txt',
      ];
      for (final name in [...oldBackups, ...others]) {
        File('${directory.path}/$name').writeAsStringSync('{}');
      }

      await deleteOldBackupFiles(directory);

      final left = [
        for (final entity in directory.listSync()) entity.uri.pathSegments.last,
      ];
      expect(left, unorderedEquals(others));
    },
  );

  test('yedek dosyasının adı tarihli', () {
    expect(
      Backup.fileName(DateTime(2026, 10, 31, 23, 59)),
      'kickoff_yedek_2026-10-31.json',
    );
    expect(
      Backup.fileName(DateTime(2027, 1, 5)),
      'kickoff_yedek_2027-01-05.json',
    );
  });

  test('bozuk ya da yanlış dosyada anlaşılır hata, çökme yok', () {
    const bad = [
      '',
      'merhaba',
      '[]',
      '{"players": [], "matches": []}',
      '{"version": 1}',
      '{"version": 2, "players": [], "matches": []}',
      '{"version": 1, "players": "x", "matches": []}',
      '{"version": 1, "players": [{"name": "Ali"}], "matches": []}',
      '{"version": 1, "players": [], "matches": [{"date": "2026"}]}',
      '{"version": 1, "players": [5], "matches": []}',
    ];
    for (final text in bad) {
      expect(
        () => Backup.parse(text),
        throwsA(
          isA<BackupFormatException>().having(
            (e) => e.message,
            'message',
            isNotEmpty,
          ),
        ),
        reason: text,
      );
    }
  });

  test('aynı kimliğe sahip birden fazla kayıt varsa reddedilir', () {
    const duplicates = [
      '{"version": 1, "players": ['
          '{"id": "a", "name": "Ali", "rating": 3}, '
          '{"id": "a", "name": "Veli", "rating": 4}'
          '], "matches": []}',
      '{"version": 1, "players": [], "matches": ['
          '{"id": "m1", "date": "2026-10-31"}, '
          '{"id": "m1", "date": "2026-11-01"}'
          ']}',
    ];
    for (final text in duplicates) {
      expect(
        () => Backup.parse(text),
        throwsA(
          isA<BackupFormatException>().having(
            (e) => e.message,
            'message',
            'Yedek dosyası bozuk: aynı kimliğe sahip birden fazla kayıt var',
          ),
        ),
        reason: text,
      );
    }
  });

  group('yedek doğrulama kuralları', () {
    // Geçerli bir yedeğin JSON'u; her test bir kuralı bozar.
    late Map<String, dynamic> root;
    late Map<String, dynamic> player;
    late Map<String, dynamic> match;
    late Map<String, dynamic> stat;

    setUp(() {
      root = jsonDecode(
        Backup(players: _players, matches: _matches).toJsonString(),
      ) as Map<String, dynamic>;
      player = root['players'][0] as Map<String, dynamic>;
      match = root['matches'][0] as Map<String, dynamic>;
      stat = match['stats'][0] as Map<String, dynamic>;
    });

    void expectRejected(String rule, {String? reason}) {
      expect(
        () => Backup.parse(jsonEncode(root)),
        throwsA(
          isA<BackupFormatException>().having(
            (e) => e.message,
            'message',
            'Yedek dosyası bozuk: $rule',
          ),
        ),
        reason: reason,
      );
    }

    test('sınırdaki değerler kabul edilir', () {
      player['name'] = 'a' * 50;
      stat['playerName'] = 'ş' * 50;
      match['redFormation'] = '1-1-1-1-1-1-1-1-1-11';
      for (final key in ['redScore', 'blueScore', 'blueOwnGoals']) {
        match[key] = 999;
      }
      stat['goals'] = 999;
      // Aynı oyuncu farklı maçlarda yer alabilir.
      (root['matches'][1]['stats'] as List).add({...stat});

      final backup = Backup.parse(jsonEncode(root));
      expect(backup.players.first.name, 'a' * 50);
      expect(backup.matches.first.redScore, 999);
    });

    test('isimler tek satırlı olmalı', () {
      for (final (target, key, value) in [
        (player, 'name', 'Ali\nVeli'),
        (player, 'name', 'Ali\r'),
        (stat, 'playerName', 'Ali Veli'),
      ]) {
        final old = target[key];
        target[key] = value;
        expectRejected('bir isim birden fazla satırdan oluşuyor');
        target[key] = old;
      }
    });

    test('isimlerde kontrol karakteri olmamalı', () {
      for (final (target, key, value) in [
        (player, 'name', 'Ali\u0000'),
        (player, 'name', '\tAli'),
        (stat, 'playerName', 'Ali\u007F'),
      ]) {
        final old = target[key];
        target[key] = value;
        expectRejected('bir isimde kontrol karakteri var');
        target[key] = old;
      }
    });

    test('isimler en fazla 50 karakter olmalı', () {
      player['name'] = 'a' * 51;
      expectRejected('bir isim 50 karakterden uzun');
      player['name'] = 'Ali';
      stat['playerName'] = 'ğ' * 51;
      expectRejected('bir isim 50 karakterden uzun');
    });

    test('dizilişler en fazla 20 karakter olmalı', () {
      match['blueFormation'] = '1-1-1-1-1-1-1-1-1-1-1';
      expectRejected('bir diziliş 20 karakterden uzun');
    });

    test('oyuncu listesinde aynı isim tekrar etmemeli', () {
      // Büyük/küçük harf ve baştaki/sondaki boşluk farkı aynı isim sayılır.
      (root['players'] as List).add({
        'id': 'z',
        'name': ' ALİ ',
        'rating': 3,
        'number': 30,
      });
      expectRejected('oyuncu listesinde aynı isim birden fazla kez var');
    });

    test('maçlarda playerId ve playerName boş olmamalı', () {
      for (final (key, value) in [
        ('playerId', ''),
        ('playerId', null),
        ('playerName', '  '),
        ('playerName', 5),
      ]) {
        final old = stat[key];
        stat[key] = value;
        expectRejected(
          'bir maçta oyuncu kimliği ya da ismi boş',
          reason: '$key: $value',
        );
        stat[key] = old;
      }
    });

    test('aynı maçta playerId tekrar etmemeli', () {
      (match['stats'] as List).add({...stat, 'playerName': 'Başka'});
      expectRejected('bir maçta aynı oyuncu birden fazla kez var');
    });

    test('tüm sayılar 0–999 arasında olmalı', () {
      const rule =
          'gol, asist, kurtarış, yenen gol, skor ve kendi kalesine sayıları '
          '0 ile 999 arasında olmalı';
      for (final (target, keys) in [
        (match, ['redScore', 'blueScore', 'redOwnGoals', 'blueOwnGoals']),
        (stat, ['goals', 'assists', 'saves', 'goalsConceded']),
      ]) {
        for (final key in keys) {
          for (final value in [-1, 1000, 2.5, '3']) {
            final old = target[key];
            target[key] = value;
            expectRejected(rule, reason: '$key: $value');
            target[key] = old;
          }
        }
      }
    });
  });

  group('İstatistik menüsü', () {
    setUpWidgetTests();

    testWidgets('sağ üstte yedekleme seçenekleri var', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(testApp(const StatsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Yedekleme'));
      await tester.pumpAndSettle();

      expect(find.text('Yedeği Dışa Aktar'), findsOneWidget);
      expect(find.text('Yedekten Geri Yükle'), findsOneWidget);
    });

    testWidgets('hiç veri yokken dışa aktarma paylaşımı açmaz', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(testApp(const StatsScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Yedekleme'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yedeği Dışa Aktar'));
      await tester.pumpAndSettle();

      expect(find.text('Henüz yedeklenecek veri yok'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
