import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/models/formation.dart';
import 'package:kickoff/models/player.dart';
import 'package:kickoff/services/share_text.dart';

/// Kadroların o anki halinden paylaşım metni.
String _textOf(TeamSquad red, TeamSquad blue) => buildShareText(
  redPlayers: red.players,
  redGoalkeeper: red.lineup.goalkeeper,
  bluePlayers: blue.players,
  blueGoalkeeper: blue.lineup.goalkeeper,
  numbers: {...red.jerseyNumbers, ...blue.jerseyNumbers},
);

void main() {
  const ahmet = Player(
    id: '1',
    name: 'Ahmet',
    rating: 4,
    isGoalkeeper: true,
    number: 1,
  );
  const mehmet = Player(id: '2', name: 'Mehmet', rating: 5, number: 10);
  const ali = Player(id: '3', name: 'Ali', rating: 3, number: 7);
  const can = Player(
    id: '4',
    name: 'Can',
    rating: 3,
    isGoalkeeper: true,
    number: 12,
  );
  const emre = Player(id: '5', name: 'Emre', rating: 5, number: 9);
  const sukru = Player(id: '6', name: 'Şükrü', rating: 4, number: 4);

  test('plandaki biçim: kaleci başta, diğerleri numaraya göre, yıldız yok', () {
    final text = _textOf(
      TeamSquad(const [mehmet, ali, ahmet]),
      TeamSquad(const [can, emre, sukru]),
    );
    expect(
      text,
      '⚽ Bugünün Kadroları\n'
      '\n'
      '🔴 Kırmızı Takım (Toplam: 12)\n'
      '🧤 Ahmet #1\n'
      '- Ali #7\n'
      '- Mehmet #10\n'
      '\n'
      '🔵 Mavi Takım (Toplam: 12)\n'
      '🧤 Can #12\n'
      '- Şükrü #4\n'
      '- Emre #9\n'
      '\n'
      'KickOff ile oluşturuldu',
    );
  });

  test('maç içinde değişen numara yazar', () {
    final red = TeamSquad(const [ahmet, mehmet]);
    red.jerseyNumbers['2'] = 99;
    final lines = _textOf(red, TeamSquad(const [can, emre])).split('\n');
    expect(lines, contains('- Mehmet #99'));
  });

  group('🧤 o maçın kalecisinin yanında', () {
    List<String> gloved(String text) => [
      for (final line in text.split('\n'))
        if (line.startsWith('🧤 ')) line,
    ];

    test('kalecisi olmayan takımda kaleye geçen yedek kaleci', () {
      // Kırmızıda kaleci yok: puanı en düşük Ali kaleye geçer.
      final text = _textOf(
        TeamSquad(const [mehmet, ali]),
        TeamSquad(const [can, emre]),
      );
      expect(gloved(text), ['🧤 Ali #7', '🧤 Can #12']);
    });

    test('"Bu maçta kaleci yap" ile seçilen kaleci', () {
      final red = TeamSquad(const [ahmet, mehmet, ali]);
      red.makeGoalkeeper(mehmet);
      final text = _textOf(red, TeamSquad(const [can, emre]));
      // Ahmet kalıcı olarak kaleci ama bu maçta sahada.
      expect(gloved(text), ['🧤 Mehmet #10', '🧤 Can #12']);
      expect(text.split('\n'), contains('- Ahmet #1'));
    });

    test('takas edilen kaleci', () {
      final red = TeamSquad(const [ahmet, mehmet]);
      final blue = TeamSquad(const [can, emre]);
      // Kaleciler takas edildi: her biri diğer takımın kalesinde.
      red.replacePlayer(ahmet, can);
      blue.replacePlayer(can, ahmet);
      final text = _textOf(red, blue);
      final lines = text.split('\n');
      expect(gloved(text), ['🧤 Can #12', '🧤 Ahmet #1']);
      expect(
        lines.indexOf('🧤 Can #12'),
        lessThan(lines.indexOf('🔵 Mavi Takım (Toplam: 9)')),
      );

      // Kaleci sahadaki bir oyuncuyla takas edilirse kalede kim duruyorsa
      // 🧤 onda.
      final red2 = TeamSquad(const [ahmet, mehmet]);
      final blue2 = TeamSquad(const [can, emre]);
      red2.replacePlayer(ahmet, emre);
      blue2.replacePlayer(emre, ahmet);
      expect(gloved(_textOf(red2, blue2)), ['🧤 Emre #9', '🧤 Can #12']);
    });
  });
}
