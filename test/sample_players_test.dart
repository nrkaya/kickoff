import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/data/sample_players.dart';
import 'package:kickoff/models/player.dart';
import 'package:kickoff/screens/players_screen.dart';
import 'package:kickoff/services/player_storage.dart';
import 'package:kickoff/utils/turkish.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

void main() {
  test('örnek kadroda 2 kaleci ve 12 saha oyuncusu var', () {
    expect(samplePlayers, hasLength(14));
    expect(samplePlayers.where((p) => p.isGoalkeeper), hasLength(2));
    expect(samplePlayers.where((p) => !p.isGoalkeeper), hasLength(12));
  });

  test('numaralar ve isimler tekil', () {
    final numbers = samplePlayers.map((p) => p.number).toSet();
    expect(numbers, hasLength(14));
    expect(numbers.every((n) => n >= 1 && n <= 99), isTrue);
    for (final a in samplePlayers) {
      final sameName = samplePlayers.where((b) => isSameName(a.name, b.name));
      expect(sameName, hasLength(1), reason: a.name);
    }
  });

  test('eklenecekler yeni kimlik alır, listede aynı isimde olan eklenmez', () {
    final first = samplePlayersToAdd(const []);
    expect(first, hasLength(14));
    expect(first.map((p) => p.id).toSet(), hasLength(14));

    // İkinci kez: hepsi zaten var, hiçbiri eklenmez.
    expect(samplePlayersToAdd(first), isEmpty);

    // Büyük/küçük harf ve Türkçe harf farkı da aynı isim sayılır.
    final some = samplePlayersToAdd(const [
      Player(id: 'x', name: 'EMRE YILDIZ', rating: 3, number: 30),
      Player(id: 'y', name: 'ismail çakır', rating: 3, number: 31),
    ]);
    expect(some, hasLength(12));
    expect(some.any((p) => isSameName(p.name, 'Emre Yıldız')), isFalse);
  });

  test('numarası listede kullanılan örnek oyuncu ilk boş numarayı alır', () {
    // Mert Kaya 10, Can Öztürk 7 ister; ikisi de dolu.
    const existing = [
      Player(id: 'x', name: 'Kemal', rating: 3, number: 10),
      Player(id: 'y', name: 'Hakan', rating: 3, number: 7),
    ];
    final added = samplePlayersToAdd(existing);
    int numberOf(String name) =>
        added.firstWhere((p) => p.name == name).number;

    // Örnek kadronun numaraları 1–11, 14, 17 ve 23; 12 ilk boş numara.
    expect(numberOf('Mert Kaya'), 12);
    expect(numberOf('Can Öztürk'), 13);
    // Çakışmayanlar kendi numarasını korur.
    expect(numberOf('Oğuz Şahin'), 9);

    final all = [...existing, ...added].map((p) => p.number);
    expect(all.toSet(), hasLength(all.length));
  });

  group('Oyuncular ekranı', () {
    setUpWidgetTests();

    testWidgets('boş listede "Örnek Kadroyu Yükle", menüde ikinci ekleme '
        'tekrar etmez', (tester) async {
      useTallScreen(tester);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(testApp(const PlayersScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Örnek Kadroyu Yükle (14 oyuncu)'));
      await tester.pumpAndSettle();
      expect(find.text('14 örnek oyuncu eklendi'), findsOneWidget);
      expect(await PlayerStorage.loadPlayers(), hasLength(14));
      expect(find.text('Emre Yıldız'), findsOneWidget);

      await tester.tap(find.byTooltip('Diğer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Örnek oyuncuları ekle'));
      await tester.pumpAndSettle();
      expect(
        find.text('Örnek oyuncuların hepsi zaten listede'),
        findsOneWidget,
      );
      expect(await PlayerStorage.loadPlayers(), hasLength(14));
    });
  });
}
