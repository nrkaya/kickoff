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

/// Türk alfabesi; Türkçede olmayan q, w, x Latin alfabesindeki yerinde.
const _alphabet = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';

/// İki metni Türk alfabesi sırasına göre karşılaştırır, büyük/küçük harf
/// farkı gözetmez: "Cem" < "Çağrı" < "Deniz", "Işık" < "İsmail".
/// `List.sort` ile kullanılabilir.
int turkishCompare(String a, String b) {
  final left = turkishLowerCase(a).runes.toList();
  final right = turkishLowerCase(b).runes.toList();
  for (var i = 0; i < left.length && i < right.length; i++) {
    final byLetter = _rank(left[i]).compareTo(_rank(right[i]));
    if (byLetter != 0) return byLetter;
  }
  final byLength = left.length.compareTo(right.length);
  // Sadece büyük/küçük harf farkı varsa sıra yine de hep aynı olsun.
  return byLength != 0 ? byLength : a.compareTo(b);
}

/// Harfin sıradaki yeri. Boşluk, rakam ve noktalama harflerden önce,
/// alfabe dışındaki harfler (é gibi) z'den sonra gelir.
int _rank(int rune) {
  final index = _alphabet.indexOf(String.fromCharCode(rune));
  if (index != -1) return 1000 + index;
  return rune < 128 ? rune : 2000 + rune;
}

/// İki isim aynı mı: baştaki/sondaki boşluklar, büyük/küçük harf ve Türkçe
/// harf farkı ("IŞIK" = "ışık", "İsmail" = "ismail") gözetilmez.
bool isSameName(String a, String b) =>
    turkishLowerCase(a.trim()) == turkishLowerCase(b.trim());
