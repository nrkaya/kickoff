import 'package:kickoff/models/player.dart';
import 'package:kickoff/screens/player_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_helpers.dart';

/// Formu kayıtlı oyuncularla açar.
Future<void> _openForm(WidgetTester tester, List<Player> existing) async {
  await tester.pumpWidget(
    testApp(
      Builder(
        builder: (context) => TextButton(
          onPressed: () =>
              showPlayerFormSheet(context, existingPlayers: existing),
          child: const Text('aç'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('aç'));
  await tester.pumpAndSettle();
}

void main() {
  setUpWidgetTests();

  testWidgets('kullanılan numara uyarısında isme ek getirilmez', (
    tester,
  ) async {
    await _openForm(tester, const [
      Player(id: '1', name: 'Kemal', rating: 3, number: 10),
      Player(id: '2', name: 'Alp', rating: 3, number: 7),
    ]);

    final numberField = find.widgetWithText(TextField, 'Forma No');
    await tester.enterText(numberField, '10');
    await tester.pump();
    expect(
      find.text('#10 numara zaten Kemal tarafından kullanılıyor'),
      findsOneWidget,
    );

    await tester.enterText(numberField, '7');
    await tester.pump();
    expect(
      find.text('#7 numara zaten Alp tarafından kullanılıyor'),
      findsOneWidget,
    );
  });

  testWidgets('boş isimle kaydetmeye çalışınca hata görünür', (tester) async {
    await _openForm(tester, const []);

    await tester.enterText(find.widgetWithText(TextField, 'İsim'), '   ');
    await tester.tap(find.text('KAYDET'));
    await tester.pumpAndSettle();

    expect(find.text('İsim boş bırakılamaz'), findsOneWidget);
    // Form kapanmadı.
    expect(find.text('KAYDET'), findsOneWidget);
  });

  testWidgets('aynı isimle kaydetmeye çalışınca uyarı görünür (büyük/küçük '
      've Türkçe harf farkıyla da)', (tester) async {
    await _openForm(tester, const [
      Player(id: '1', name: 'Ali', rating: 3, number: 4),
      Player(id: '2', name: 'İsmail', rating: 3, number: 5),
      Player(id: '3', name: 'Işık', rating: 3, number: 6),
    ]);

    for (final name in ['Ali', 'ALİ', 'ismail', 'IŞIK']) {
      await tester.enterText(find.widgetWithText(TextField, 'İsim'), name);
      await tester.tap(find.text('KAYDET'));
      await tester.pumpAndSettle();
      expect(
        find.text('Bu isimde oyuncu zaten var'),
        findsOneWidget,
        reason: name,
      );
    }
  });
}
