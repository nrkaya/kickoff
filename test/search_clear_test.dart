import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/screens/match_setup_screen.dart';
import 'package:kickoff/screens/players_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

void main() {
  setUpWidgetTests();

  for (final (name, screen) in [
    ('Oyuncular', const PlayersScreen()),
    ('Maç Kur', const MatchSetupScreen()),
  ]) {
    testWidgets('$name: ✕ aramayı temizler ve klavyeyi kapatır', (
      tester,
    ) async {
      useTallScreen(tester);
      SharedPreferences.setMockInitialValues({
        'players': jsonEncode([
          {'id': 'a', 'name': 'Ali', 'rating': 3, 'number': 4},
          {'id': 'b', 'name': 'Burak', 'rating': 3, 'number': 5},
        ]),
      });
      await tester.pumpWidget(testApp(screen));
      await tester.pumpAndSettle();

      // Metin yokken buton görünmez.
      expect(find.byTooltip('Aramayı temizle'), findsNothing);

      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'ali');
      await tester.pumpAndSettle();
      expect(find.text('Burak'), findsNothing);

      await tester.tap(find.byTooltip('Aramayı temizle'));
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, isEmpty);
      expect(find.text('Burak'), findsOneWidget);
      expect(find.byTooltip('Aramayı temizle'), findsNothing);
      // Klavye kapandı: alanın odağı yok.
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.focusNode.hasFocus, isFalse);
    });
  }
}
