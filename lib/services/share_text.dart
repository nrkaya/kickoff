import '../models/player.dart';
import '../utils/turkish.dart';

/// WhatsApp'a gönderilecek kadro metnini üretir.
/// Puan yıldızları bilerek eklenmez: arkadaşlar birbirinin puanını görmesin.
///
/// Takımlar o maçın güncel kadrosuyla verilir: 🧤 oyuncunun kalıcı kaleci
/// bilgisine göre değil, bu maçta kalede duran [redGoalkeeper] ve
/// [blueGoalkeeper]'ın yanında çıkar. Kaleci en üstte, diğerleri forma
/// numarasına göre sıralanır. [numbers] oyuncu ID'si → bu maçtaki numara;
/// verilmeyen oyuncunun kendi numarası yazar (`- Ahmet #10`).
String buildShareText({
  required List<Player> redPlayers,
  required Player redGoalkeeper,
  required List<Player> bluePlayers,
  required Player blueGoalkeeper,
  Map<String, int> numbers = const {},
}) {
  final buffer = StringBuffer()
    ..writeln('⚽ Bugünün Kadroları')
    ..writeln();
  _writeTeam(buffer, '🔴 Kırmızı Takım', redPlayers, redGoalkeeper, numbers);
  buffer.writeln();
  _writeTeam(buffer, '🔵 Mavi Takım', bluePlayers, blueGoalkeeper, numbers);
  buffer
    ..writeln()
    ..write('KickOff ile oluşturuldu');
  return buffer.toString();
}

void _writeTeam(
  StringBuffer buffer,
  String title,
  List<Player> players,
  Player goalkeeper,
  Map<String, int> numbers,
) {
  int numberOf(Player player) => numbers[player.id] ?? player.number;
  String nameOf(Player player) {
    final number = numberOf(player);
    return number > 0 ? '${player.name} #$number' : player.name;
  }

  final total = players.fold(0, (sum, player) => sum + player.rating);
  final others = players.where((p) => p != goalkeeper).toList()
    ..sort((a, b) {
      final byNumber = numberOf(a).compareTo(numberOf(b));
      return byNumber != 0 ? byNumber : turkishCompare(a.name, b.name);
    });

  buffer
    ..writeln('$title (Toplam: $total)')
    ..writeln('🧤 ${nameOf(goalkeeper)}');
  for (final player in others) {
    buffer.writeln('- ${nameOf(player)}');
  }
}
