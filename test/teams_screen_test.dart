import 'package:kickoff/models/player.dart';
import 'package:kickoff/models/team_result.dart';
import 'package:kickoff/screens/teams_screen.dart';
import 'package:kickoff/widgets/app_card.dart';
import 'package:kickoff/widgets/player_token.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// Ekranda dokunulabilir durumdaki rozet.
Finder token(String name) => find
    .byWidgetPredicate((w) => w is PlayerToken && w.name == name)
    .hitTestable();

Future<void> _openTeams(WidgetTester tester) async {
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
}

void main() {
  setUpWidgetTests();

  testWidgets('forma numarası sayfası temanın dolgulu alanını kullanır', (
    tester,
  ) async {
    await _openTeams(tester);
    await tester.tap(find.text('Kırmızı'));
    await tester.pumpAndSettle();
    await tester.tap(token('Ali'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
    );
    expect(field.autofocus, isTrue);
    expect(field.decoration?.prefixText, '#');
    // Kenarlık temadan gelir (dolgulu, kenarlıksız).
    expect(field.decoration?.border, isNull);
  });

  group('Maç sekmesinde takas', () {
    Future<void> swap(WidgetTester tester, String from, String to) async {
      await tester.tap(token(from));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Takas et'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: find.byType(BottomSheet), matching: find.text(to)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'iki oyuncu takım ve saha konumu değiştirir, puanlar güncellenir',
      (tester) async {
        await _openTeams(tester);
        // Başta 10 – 10.
        expect(find.text('10'), findsNWidgets(3)); // iki toplam + Ali'nin #10'u
        final serkanSpot = tester.getCenter(token('Serkan'));
        final redColor = tester.widget<PlayerToken>(token('Ali')).teamColor;
        final blueColor = tester.widget<PlayerToken>(token('Emre')).teamColor;

        await swap(tester, 'Burak', 'Serkan');

        expect(tester.widget<PlayerToken>(token('Burak')).teamColor, blueColor);
        expect(tester.widget<PlayerToken>(token('Serkan')).teamColor, redColor);
        expect(tester.getCenter(token('Burak')), serkanSpot);
        // Kırmızı 3 + 5 + 3 = 11, Mavi 3 + 4 + 2 = 9, fark 2.
        Finder onScoreboard(String text) => find.descendant(
          of: find.byType(AppCard),
          matching: find.text(text),
        );
        expect(onScoreboard('11'), findsOneWidget);
        expect(onScoreboard('9'), findsOneWidget);
        expect(onScoreboard('FARK 2'), findsOneWidget);
      },
    );

    testWidgets('kaleci kaleciyle takas edilince kalecilik de geçer', (
      tester,
    ) async {
      await _openTeams(tester);
      final blueColor = tester.widget<PlayerToken>(token('Emre')).teamColor;

      await swap(tester, 'Kerem', 'Tolga');

      final kerem = tester.widget<PlayerToken>(token('Kerem'));
      expect(kerem.teamColor, blueColor);
      expect(kerem.isGoalkeeper, isTrue);
      expect(tester.widget<PlayerToken>(token('Tolga')).isGoalkeeper, isTrue);
    });
  });

  group('küçük ekranda rozetler üst üste binmez', () {
    // 3 saha oyuncusu: varsayılan diziliş 1-1-1, herkes ortada tek sırada.
    const red = [
      Player(id: 'k', name: 'Kerem', rating: 3, isGoalkeeper: true, number: 1),
      Player(id: 'a', name: 'Ali', rating: 5, number: 10),
      Player(id: 'b', name: 'Burak', rating: 4, number: 9),
      Player(id: 'c', name: 'Can', rating: 2, number: 4),
    ];
    const blue = [
      Player(id: 't', name: 'Tolga', rating: 3, isGoalkeeper: true, number: 12),
      Player(id: 'e', name: 'Emre', rating: 5, number: 8),
      Player(id: 's', name: 'Serkan', rating: 4, number: 11),
      Player(id: 'd', name: 'Deniz', rating: 2, number: 6),
    ];

    /// Ekrandaki sekmenin rozetleri: dikeyde aynı hizadakiler (daireleri
    /// yatayda çakışanlar) birbirine binmemeli, rozetler okunacak boyda
    /// kalmalı.
    void expectReadableAndApart(WidgetTester tester, Size screen) {
      final tokens = [
        for (final element in find.byType(PlayerToken).evaluate())
          (
            widget: element.widget as PlayerToken,
            rect: tester.getRect(find.byWidget(element.widget)),
          ),
      ].where((t) => t.rect.center.dx > 0 && t.rect.center.dx < screen.width);
      expect(tokens.length, 8);

      for (final a in tokens) {
        expect(a.widget.size, greaterThanOrEqualTo(30), reason: a.widget.name);
        for (final b in tokens) {
          if (identical(a, b)) continue;
          final size = a.widget.size;
          final sameColumn = (a.rect.center.dx - b.rect.center.dx).abs() < size;
          if (!sameColumn || a.rect.top > b.rect.top) continue;
          // a üstte: a'nın ad etiketi b'nin dairesine değmemeli.
          expect(
            b.rect.top,
            greaterThanOrEqualTo(a.rect.bottom - 0.5),
            reason: '${a.widget.name} ile ${b.widget.name} üst üste',
          );
        }
      }
    }

    for (final screen in const [Size(360, 640), Size(412, 915)]) {
      testWidgets('${screen.width.toInt()}x${screen.height.toInt()}', (
        tester,
      ) async {
        await loadAppFonts(tester);
        tester.view.physicalSize = screen;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        SharedPreferences.setMockInitialValues({});
        await tester.pumpWidget(
          testApp(
            TeamsScreen(
              players: const [...red, ...blue],
              result: const TeamResult(teamA: red, teamB: blue),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tam saha: iki takım, sekiz rozet.
        expectReadableAndApart(tester, screen);

        // Kırmızı sekmesi: yarı saha. Diğer takımın rozetleri yok, kendi
        // dört rozetine bakılır.
        await tester.tap(find.text('Kırmızı'));
        await tester.pumpAndSettle();
        final half =
            [
                  for (final element in find.byType(PlayerToken).evaluate())
                    tester.getRect(find.byWidget(element.widget)),
                ]
                .where((r) => r.center.dx > 0 && r.center.dx < screen.width)
                .toList()
              ..sort((x, y) => x.top.compareTo(y.top));
        expect(half, hasLength(4));
        final sizes = [
          for (final element in find.byType(PlayerToken).evaluate())
            (element.widget as PlayerToken).size,
        ];
        expect(sizes.reduce((x, y) => x < y ? x : y), greaterThanOrEqualTo(30));
        for (var i = 1; i < half.length; i++) {
          expect(
            half[i].top,
            greaterThanOrEqualTo(half[i - 1].bottom - 0.5),
            reason: '$i. sıradaki rozet üsttekine biniyor',
          );
        }
        expect(tester.takeException(), isNull);
      });
    }
  });
}
