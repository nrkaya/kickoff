import 'package:kickoff/models/player.dart';
import 'package:kickoff/models/team_result.dart';
import 'package:kickoff/services/share_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const result = TeamResult(
    teamA: [
      Player(id: '1', name: 'Ahmet', rating: 4, isGoalkeeper: true),
      Player(id: '2', name: 'Mehmet', rating: 5),
      Player(id: '3', name: 'Ali', rating: 3),
    ],
    teamB: [
      Player(id: '4', name: 'Can', rating: 3, isGoalkeeper: true),
      Player(id: '5', name: 'Emre', rating: 5),
      Player(id: '6', name: 'Şükrü', rating: 4),
    ],
  );

  test('metin iki takım adını ve tüm oyuncu isimlerini içeriyor', () {
    final text = buildShareText(result);

    expect(text, contains('Kırmızı Takım'));
    expect(text, contains('Mavi Takım'));
    for (final player in [...result.teamA, ...result.teamB]) {
      expect(text, contains(player.name));
    }
  });

  test('metin plandaki formatta, puan yıldızları yok', () {
    expect(
      buildShareText(result),
      '⚽ Bugünün Kadroları\n'
      '\n'
      '🔴 Kırmızı Takım (Toplam: 12)\n'
      '🧤 Ahmet\n'
      '- Mehmet\n'
      '- Ali\n'
      '\n'
      '🔵 Mavi Takım (Toplam: 12)\n'
      '🧤 Can\n'
      '- Emre\n'
      '- Şükrü\n'
      '\n'
      'KickOff ile oluşturuldu',
    );
  });

  test('forma numaraları ismin yanında yazar', () {
    const numbered = TeamResult(
      teamA: [
        Player(
          id: '1',
          name: 'Ahmet',
          rating: 4,
          isGoalkeeper: true,
          number: 1,
        ),
        Player(id: '2', name: 'Mehmet', rating: 5, number: 10),
      ],
      teamB: [Player(id: '3', name: 'Can', rating: 3, number: 7)],
    );

    final lines = buildShareText(numbered).split('\n');
    expect(lines, contains('🧤 Ahmet #1'));
    expect(lines, contains('- Mehmet #10'));
    expect(lines, contains('- Can #7'));

    // Maç içinde değişen numara verilirse o yazar.
    final changed = buildShareText(numbered, numbers: {'3': 9}).split('\n');
    expect(changed, contains('- Can #9'));
  });
}
