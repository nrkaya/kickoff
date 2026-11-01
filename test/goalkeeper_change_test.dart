import 'package:kickoff/models/player.dart';
import 'package:kickoff/models/team_result.dart';
import 'package:kickoff/screens/teams_screen.dart';
import 'package:kickoff/widgets/player_avatar.dart';
import 'package:kickoff/widgets/player_token.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

const _red = [
  Player(id: 'k', name: 'Kerem', rating: 3, isGoalkeeper: true, number: 1),
  Player(id: 'a', name: 'Ali', rating: 5, number: 10),
  Player(id: 'b', name: 'Burak', rating: 4, number: 9),
];
const _blue = [
  Player(id: 't', name: 'Tolga', rating: 3, isGoalkeeper: true, number: 12),
  Player(id: 'e', name: 'Emre', rating: 4, number: 8),
  Player(id: 's', name: 'Serkan', rating: 5, number: 11),
];

/// Ekranda dokunulabilir durumdaki rozet.
Finder _token(String name) => find
    .byWidgetPredicate((w) => w is PlayerToken && w.name == name)
    .hitTestable();

void main() {
  setUpWidgetTests();

  testWidgets(
    'kaleci değiştirilince kayıt ekranında yeni kalecinin kurtarış sayaçları '
    'görünür',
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

      // Kırmızı sekmesinde Ali'nin rozetine dokunup kaleye geçir.
      await tester.tap(find.text('Kırmızı'));
      await tester.pumpAndSettle();
      await tester.tap(_token('Ali'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bu maçta kaleci yap'));
      await tester.pumpAndSettle();

      expect(tester.widget<PlayerToken>(_token('Ali')).isGoalkeeper, isTrue);
      expect(tester.widget<PlayerToken>(_token('Kerem')).isGoalkeeper, isFalse);

      await tester.tap(find.text('MAÇI KAYDET'));
      await tester.pumpAndSettle();

      // Kayıt ekranında kaleci satırında (kurtarış ve yenen gol) Ali var.
      bool keeperAvatar(Widget w, String name) =>
          w is PlayerAvatar && w.isGoalkeeper && w.name == name;
      expect(
        find.byWidgetPredicate((w) => keeperAvatar(w, 'Ali')),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate((w) => keeperAvatar(w, 'Kerem')),
        findsNothing,
      );
      expect(find.text('Kerem'), findsOneWidget);
    },
  );
}
