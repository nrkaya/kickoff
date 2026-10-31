import 'turkish.dart';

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
