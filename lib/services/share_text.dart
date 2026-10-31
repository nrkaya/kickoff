import '../models/player.dart';
import '../models/team_result.dart';

/// WhatsApp'a gönderilecek kadro metnini üretir.
/// Puan yıldızları bilerek eklenmez: arkadaşlar birbirinin puanını görmesin.
///
/// İsimlerin yanında forma numarası yazar (`- Ahmet #10`). [numbers]
/// verilirse (oyuncu ID'si → maçtaki numara) o numaralar kullanılır.
String buildShareText(TeamResult r, {Map<String, int>? numbers}) {
  final buffer = StringBuffer()
    ..writeln('⚽ Bugünün Kadroları')
    ..writeln();
  _writeTeam(buffer, '🔴 Kırmızı Takım', r.teamA, r.totalA, numbers);
  buffer.writeln();
  _writeTeam(buffer, '🔵 Mavi Takım', r.teamB, r.totalB, numbers);
  buffer
    ..writeln()
    ..write('KickOff ile oluşturuldu');
  return buffer.toString();
}

void _writeTeam(
  StringBuffer buffer,
  String title,
  List<Player> team,
  int total,
  Map<String, int>? numbers,
) {
  buffer.writeln('$title (Toplam: $total)');
  for (final player in team) {
    final number = numbers?[player.id] ?? player.number;
    final name = number > 0 ? '${player.name} #$number' : player.name;
    buffer.writeln(player.isGoalkeeper ? '🧤 $name' : '- $name');
  }
}
