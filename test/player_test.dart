import 'package:denk/models/player.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('toJson ve fromJson sonrası değerler aynı kalıyor', () {
    const player = Player(
      id: '123',
      name: 'Ahmet',
      rating: 4,
      isGoalkeeper: true,
    );

    final copy = Player.fromJson(player.toJson());

    expect(copy.id, '123');
    expect(copy.name, 'Ahmet');
    expect(copy.rating, 4);
    expect(copy.isGoalkeeper, isTrue);
  });

  test('fromJson rating 0 değerini 1 yapıyor', () {
    final player = Player.fromJson({
      'id': '1',
      'name': 'Ali',
      'rating': 0,
      'isGoalkeeper': false,
    });

    expect(player.rating, 1);
  });

  test('fromJson rating 9 değerini 5 yapıyor', () {
    final player = Player.fromJson({
      'id': '2',
      'name': 'Can',
      'rating': 9,
      'isGoalkeeper': false,
    });

    expect(player.rating, 5);
  });
}
