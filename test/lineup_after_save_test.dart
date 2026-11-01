import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/models/player.dart';
import 'package:kickoff/models/team_result.dart';
import 'package:kickoff/screens/teams_screen.dart';
import 'package:kickoff/services/match_storage.dart';
import 'package:kickoff/widgets/player_token.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

const _red = [
  Player(id: 'k', name: 'Kerem', rating: 3, isGoalkeeper: true, number: 1),
  Player(id: 'a', name: 'Ali', rating: 5, number: 10),
  Player(id: 'b', name: 'Burak', rating: 2, number: 9),
];
const _blue = [
  Player(id: 't', name: 'Tolga', rating: 3, isGoalkeeper: true, number: 12),
  Player(id: 'e', name: 'Emre', rating: 4, number: 8),
  Player(id: 's', name: 'Serkan', rating: 3, number: 11),
];

Finder _token(String name) => find
    .byWidgetPredicate((w) => w is PlayerToken && w.name == name)
    .hitTestable();

/// "Maçı Düzenle" butonundaki turuncu nokta görünüyor mu.
bool _dotVisible(WidgetTester tester) =>
    tester.widget<Badge>(find.byType(Badge)).isLabelVisible;

void main() {
  setUpWidgetTests();

  testWidgets('kayıttan sonra takas yapılınca düzenlemede oyuncunun golü '
      'yeni takımın skoruna geçer', (tester) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      testApp(
        TeamsScreen(
          players: const [..._red, ..._blue],
          result: const TeamResult(teamA: _red, teamB: _blue),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Maçı kaydet: Ali (Kırmızı) 1 gol.
    await tester.tap(find.text('MAÇI KAYDET'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Gol artır').first);
    await tester.pump();
    await tester.tap(find.text('KAYDET'));
    await tester.pumpAndSettle();
    expect(_dotVisible(tester), isFalse);

    // Ali ile Emre takas edilir; önce onay sorulur.
    await tester.tap(_token('Ali'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Takas et'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Emre'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Bu maç kaydedildi. Kadroyu değiştirirsen maç kaydını da güncellemen '
        'gerekecek.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Değiştir'));
    await tester.pumpAndSettle();
    expect(_dotVisible(tester), isTrue);

    // Düzenleme güncel kadroyla açılır; kaydedince maç güncellenir.
    await tester.tap(find.text('MAÇI DÜZENLE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('KAYDET'));
    await tester.pumpAndSettle();

    final match = (await MatchStorage.loadMatches()).single;
    expect([match.redScore, match.blueScore], [0, 1]);
    final ali = match.stats.firstWhere((s) => s.playerId == 'a');
    expect([ali.team, ali.goals], ['blue', 1]);
    expect(_dotVisible(tester), isFalse);
  });

  testWidgets(
    'kayıttan sonra diziliş değişince kayıtlı maça sessizce yazılır',
    (tester) async {
      useTallScreen(tester);
      SharedPreferences.setMockInitialValues({});
      // 3 saha oyuncusu: 1-1-1, 2-1 ve 1-2 dizilişleri var.
      const red = [..._red, Player(id: 'c', name: 'Can', rating: 1, number: 4)];
      const blue = [
        ..._blue,
        Player(id: 'd', name: 'Deniz', rating: 1, number: 6),
      ];
      await tester.pumpWidget(
        testApp(
          TeamsScreen(
            players: const [...red, ...blue],
            result: const TeamResult(teamA: red, teamB: blue),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('MAÇI KAYDET'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Gol artır').first);
      await tester.pump();
      await tester.tap(find.text('KAYDET'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kırmızı'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2-1'));
      await tester.pumpAndSettle();

      final match = (await MatchStorage.loadMatches()).single;
      expect(match.redFormation, '2-1');
      // Diziliş için onay sorulmaz, nokta çıkmaz.
      expect(find.byType(AlertDialog), findsNothing);
      expect(_dotVisible(tester), isFalse);
    },
  );

  testWidgets(
    'kayıttan sonra forma numarası değişince kayıtlı maça sessizce yazılır',
    (tester) async {
      useTallScreen(tester);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        testApp(
          TeamsScreen(
            players: const [..._red, ..._blue],
            result: const TeamResult(teamA: _red, teamB: _blue),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('MAÇI KAYDET'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Gol artır').first);
      await tester.pump();
      await tester.tap(find.text('KAYDET'));
      await tester.pumpAndSettle();

      // Kırmızı sekmesinde Ali'nin numarası 10'dan 77'ye.
      await tester.tap(find.text('Kırmızı'));
      await tester.pumpAndSettle();
      await tester.tap(_token('Ali'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '77');
      await tester.tap(find.text('KAYDET'));
      await tester.pumpAndSettle();

      final match = (await MatchStorage.loadMatches()).single;
      final ali = match.stats.firstWhere((s) => s.playerId == 'a');
      expect(ali.number, 77);
      // Numara için onay sorulmaz, nokta çıkmaz.
      expect(find.byType(AlertDialog), findsNothing);
      expect(_dotVisible(tester), isFalse);
    },
  );
}
