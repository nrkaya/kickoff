import 'dart:convert';

import 'package:kickoff/models/match.dart';
import 'package:kickoff/models/player.dart';
import 'package:kickoff/screens/stats_screen.dart';
import 'package:kickoff/services/backup.dart';
import 'package:kickoff/services/match_storage.dart';
import 'package:kickoff/services/player_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
