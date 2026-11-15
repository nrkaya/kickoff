import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/main.dart' as app;
import 'package:kickoff/models/player.dart';
import 'package:kickoff/models/team_result.dart';
import 'package:kickoff/screens/home_shell.dart';
import 'package:kickoff/screens/players_screen.dart';
import 'package:kickoff/screens/teams_screen.dart';
import 'package:kickoff/theme/app_colors.dart';
import 'package:kickoff/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

const _red = [
  Player(id: 'k', name: 'Kerem', rating: 3, isGoalkeeper: true, number: 1),
  Player(id: 'a', name: 'Ali', rating: 5, number: 10),
];
const _blue = [
  Player(id: 't', name: 'Tolga', rating: 3, isGoalkeeper: true, number: 12),
  Player(id: 'e', name: 'Emre', rating: 4, number: 8),
];

/// main() ekran yönünü kilitlerken telefona mesaj gönderir; testte yanıt
/// veren bir telefon yok, yanıtı bu verir.
void _answerPlatformCalls(WidgetTester tester) {
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async => null,
  );
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
}

void main() {
  testWidgets('main() uygulamayı açar: Oyuncular ekranı ve üç sekme', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    _answerPlatformCalls(tester);

    await app.main();
    await tester.pumpAndSettle();

    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(PlayersScreen), findsOneWidget);
    for (final tab in ['Oyuncular', 'Maç Kur', 'İstatistik']) {
      expect(find.text(tab), findsWidgets, reason: tab);
    }
    expect(find.text('Henüz oyuncu yok'), findsOneWidget);

    // Gömülü yazı tiplerinin lisansları lisans listesine eklenmiş.
    final packages = await tester.runAsync(
      () async => [
        await for (final license in LicenseRegistry.licenses)
          ...license.packages,
      ],
    );
    expect(packages, containsAll(['Barlow Condensed', 'Inter']));
  });

  group('tema', () {
    setUpWidgetTests();

    for (final (brightness, colors) in [
      (Brightness.light, AppColors.light),
      (Brightness.dark, AppColors.dark),
    ]) {
      testWidgets('telefon ${brightness.name} temadaysa uygulama da öyle', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

        await tester.pumpWidget(const app.KickOffApp());
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(HomeShell));
        expect(Theme.of(context).brightness, brightness);
        expect(context.appColors.background, colors.background);
      });
    }

    testWidgets('açık temada Takımlar ekranı hatasız çizilir', (tester) async {
      useTallScreen(tester);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: TeamsScreen(
            players: const [..._red, ..._blue],
            result: const TeamResult(teamA: _red, teamB: _blue),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final tab in ['Kırmızı', 'Mavi', 'Maç']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
      }

      expect(tester.takeException(), isNull);
      final context = tester.element(find.byType(TeamsScreen));
      expect(context.appColors.surface, AppColors.light.surface);
    });
  });
}
