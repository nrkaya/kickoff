/// Türkçe kurallarına göre büyük harfe çevirir.
///
/// Dart'ın `toUpperCase()` metodu "i" harfini "I" yapar, Türkçede ise
/// "İ" olmalı. "ı" harfi de "I" olmalı. Bu iki harf önce elle çevrilir.
String turkishUpperCase(String text) {
  return text.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
}

/// İsmin baş harflerini döndürür.
///
/// Birden fazla kelimede ilk ve son kelimenin baş harfi ("Muhammed Nur
/// Kaya" → "MK"), tek kelimede ilk iki harf ("Emre" → "EM").
String initials(String fullName) {
  final words = fullName.trim().split(RegExp(r'\s+'));
  if (words.first.isEmpty) return '';

  final String letters;
  if (words.length == 1) {
    letters = String.fromCharCodes(words.first.runes.take(2));
  } else {
    letters = String.fromCharCodes([
      words.first.runes.first,
      words.last.runes.first,
    ]);
  }
  return turkishUpperCase(letters);
}
