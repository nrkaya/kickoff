import 'package:kickoff/utils/turkish.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Türkçe büyük ve küçük harf: i ↔ İ, ı ↔ I', () {
    expect(turkishUpperCase('çiğdem ışık'), 'ÇİĞDEM IŞIK');
    expect(turkishLowerCase('İSMAİL IŞIK'), 'ismail ışık');
  });

  group('turkishCompare', () {
    List<String> sorted(List<String> names) => [...names]..sort(turkishCompare);

    test('Çağrı, Cem\'den sonra ve Deniz\'den önce gelir', () {
      expect(sorted(['Deniz', 'Çağrı', 'Cem']), ['Cem', 'Çağrı', 'Deniz']);
    });

    test('Türk alfabesi sırası: ı i, o ö, s ş, u ü, g ğ', () {
      expect(sorted(['İsmail', 'Işık', 'Hakan']), ['Hakan', 'Işık', 'İsmail']);
      expect(sorted(['Ömer', 'Pelin', 'Oğuz']), ['Oğuz', 'Ömer', 'Pelin']);
      expect(sorted(['Şule', 'Tolga', 'Selin']), ['Selin', 'Şule', 'Tolga']);
      expect(sorted(['Veli', 'Ümit', 'Uğur']), ['Uğur', 'Ümit', 'Veli']);
      expect(sorted(['Hakan', 'Gökhan', 'Gürkan']), [
        'Gökhan',
        'Gürkan',
        'Hakan',
      ]);
    });

    test('büyük/küçük harf sırayı değiştirmez', () {
      expect(sorted(['deniz', 'Cem', 'çağrı']), ['Cem', 'çağrı', 'deniz']);
      expect(turkishCompare('İsmail', 'ismail'), isNot(0));
      expect(
        turkishCompare('ali', 'Ali').sign,
        -turkishCompare('Ali', 'ali').sign,
      );
    });

    test('kısa isim, onunla başlayan uzun isimden önce gelir', () {
      expect(sorted(['Ali Can', 'Ali']), ['Ali', 'Ali Can']);
    });
  });

  test(
    'aynı isim kontrolü büyük/küçük harf ve Türkçe harf farkını gözetmez',
    () {
      expect(isSameName('İsmail', 'ismail'), isTrue);
      expect(isSameName('IŞIK', 'ışık'), isTrue);
      expect(isSameName(' Ali ', 'ali'), isTrue);
      expect(isSameName('Isık', 'İsik'), isFalse);
    },
  );
}
