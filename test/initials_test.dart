import 'package:kickoff/utils/initials.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('birden fazla kelimede ilk ve son kelimenin baş harfi', () {
    expect(initials('Muhammed Nur Kaya'), 'MK');
    expect(initials('Ali Veli'), 'AV');
  });

  test('tek kelimede ilk iki harf', () {
    expect(initials('Emre'), 'EM');
    expect(initials('Ali'), 'AL');
  });

  test('Türkçe büyük harf: i → İ, ı → I', () {
    expect(initials('ismail yılmaz'), 'İY');
    expect(initials('ılgaz'), 'IL');
  });

  test('fazla boşluklar ve boş isim sorun çıkarmıyor', () {
    expect(initials('  ali   veli  '), 'AV');
    expect(initials(''), '');
    expect(initials('a'), 'A');
  });
}
