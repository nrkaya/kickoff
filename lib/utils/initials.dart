/// Türkçe kurallarına göre büyük harfe çevirir.
///
/// Dart'ın `toUpperCase()` metodu "i" harfini "I" yapar, Türkçede ise
/// "İ" olmalı. "ı" harfi de "I" olmalı. Bu iki harf önce elle çevrilir.
String turkishUpperCase(String text) {
  return text.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
}

/// Türkçe kurallarına göre küçük harfe çevirir: "I" → "ı", "İ" → "i".
String turkishLowerCase(String text) {
  return text.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();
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

/// İsme Türkçe "-in" ekini ünlü uyumuna göre ekler: "Ahmet'in", "Ali'nin",
/// "Can'ın", "Oğuz'un", "Ömür'ün".
String withGenitive(String name) {
  // Son ünlüye göre ekin ünlüsü.
  const suffixVowels = {
    'a': 'ı',
    'ı': 'ı',
    'A': 'ı',
    'I': 'ı',
    'e': 'i',
    'i': 'i',
    'E': 'i',
    'İ': 'i',
    'o': 'u',
    'u': 'u',
    'O': 'u',
    'U': 'u',
    'ö': 'ü',
    'ü': 'ü',
    'Ö': 'ü',
    'Ü': 'ü',
  };
  final letters = name.trim().split('');
  if (letters.isEmpty) return name;

  final lastVowel = letters.lastWhere(
    suffixVowels.containsKey,
    orElse: () => 'e',
  );
  // Ünlüyle biten isimde araya "n" girer: Ali'nin.
  final buffer = suffixVowels.containsKey(letters.last) ? 'n' : '';
  return "${name.trim()}'$buffer${suffixVowels[lastVowel]}n";
}

/// İsme Türkçe "-de/-da/-te/-ta" ekini ekler: "Ahmet'te", "Ali'de",
/// "Can'da", "Burak'ta".
String withLocative(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return name;

  // Son ünlü inceyse -de, kalınsa -da.
  const frontVowels = 'eiöüEİÖÜ';
  const backVowels = 'aıouAIOU';
  final letters = trimmed.split('');
  final lastVowel = letters.lastWhere(
    (c) => frontVowels.contains(c) || backVowels.contains(c),
    orElse: () => 'e',
  );
  final vowel = frontVowels.contains(lastVowel) ? 'e' : 'a';

  // Sert ünsüzle (f, s, t, k, ç, ş, h, p) biten isimde d yerine t.
  const hardConsonants = 'fstkçşhpFSTKÇŞHP';
  final consonant = hardConsonants.contains(letters.last) ? 't' : 'd';
  return "$trimmed'$consonant$vowel";
}
