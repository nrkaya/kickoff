import 'dart:convert';

import 'package:kickoff/screens/match_setup_screen.dart';
import 'package:kickoff/screens/players_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_helpers.dart';

void _savePlayers(List<String> names) {
  SharedPreferences.setMockInitialValues({
    'players': jsonEncode([
      for (var i = 0; i < names.length; i++)
        {'id': '$i', 'name': names[i], 'rating': 3, 'number': i + 2},
    ]),
  });
}

/// İsimlerin ekrandaki sırası (yukarıdan aşağıya, soldan sağa).
List<String> _orderOnScreen(WidgetTester tester, List<String> names) {
  Offset at(String name) => tester.getTopLeft(find.text(name).first);
  return [...names]..sort((a, b) {
    final dy = at(a).dy.compareTo(at(b).dy);
    return dy != 0 ? dy : at(a).dx.compareTo(at(b).dx);
  });
}

void main() {
  setUpWidgetTests();

  testWidgets('Oyuncular listesi Türk alfabesine göre sıralı', (tester) async {
    useTallScreen(tester);
    _savePlayers(['Deniz', 'Çağrı', 'Cem', 'İsmail', 'Işık']);
    await tester.pumpWidget(testApp(const PlayersScreen()));
    await tester.pumpAndSettle();

    expect(
      _orderOnScreen(tester, ['Deniz', 'Çağrı', 'Cem', 'İsmail', 'Işık']),
      ['Cem', 'Çağrı', 'Deniz', 'Işık', 'İsmail'],
    );
  });

  testWidgets('Maç Kur listesi Türk alfabesine göre sıralı', (tester) async {
    useTallScreen(tester);
    _savePlayers(['Deniz', 'Çağrı', 'Cem']);
    await tester.pumpWidget(testApp(const MatchSetupScreen()));
    await tester.pumpAndSettle();

    expect(_orderOnScreen(tester, ['Deniz', 'Çağrı', 'Cem']), [
      'Cem',
      'Çağrı',
      'Deniz',
    ]);
  });
}
