import '../models/player.dart';
import '../models/team_result.dart';

/// WhatsApp'a gönderilecek kadro metnini üretir.
/// Puan yıldızları bilerek eklenmez: arkadaşlar birbirinin puanını görmesin.
String buildShareText(TeamResult r) {
  final buffer = StringBuffer()
    ..writeln('⚽ Bugünün Kadroları')
    ..writeln();
  _writeTeam(buffer, '🔴 Kırmızı Takım', r.teamA, r.totalA);
  buffer.writeln();
  _writeTeam(buffer, '🔵 Mavi Takım', r.teamB, r.totalB);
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
) {
  buffer.writeln('$title (Toplam: $total)');
  for (final player in team) {
    buffer.writeln(
      player.isGoalkeeper ? '🧤 ${player.name}' : '- ${player.name}',
    );
  }
}
