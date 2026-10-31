import 'package:denk/utils/initials.dart';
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
    expect(turkishUpperCase('çiğdem ışık'), 'ÇİĞDEM IŞIK');
  });

  test('fazla boşluklar ve boş isim sorun çıkarmıyor', () {
    expect(initials('  ali   veli  '), 'AV');
    expect(initials(''), '');
    expect(initials('a'), 'A');
  });

  test('isme Türkçe -in eki ünlü uyumuna göre eklenir', () {
    expect(withGenitive('Ahmet'), "Ahmet'in");
    expect(withGenitive('Ali'), "Ali'nin");
    expect(withGenitive('Can'), "Can'ın");
    expect(withGenitive('Burak'), "Burak'ın");
    expect(withGenitive('Emre'), "Emre'nin");
    expect(withGenitive('Oğuz'), "Oğuz'un");
    expect(withGenitive('Tolga'), "Tolga'nın");
    expect(withGenitive('Ömür'), "Ömür'ün");
    expect(withGenitive('Muhammed Nur Kaya'), "Muhammed Nur Kaya'nın");
  });

  test('isme Türkçe -de/-da/-te/-ta eki', () {
    expect(withLocative('Ahmet'), "Ahmet'te");
    expect(withLocative('Ali'), "Ali'de");
    expect(withLocative('Can'), "Can'da");
    expect(withLocative('Burak'), "Burak'ta");
    expect(withLocative('Oğuz'), "Oğuz'da");
    expect(withLocative('Ömür'), "Ömür'de");
    expect(withLocative('Yusuf'), "Yusuf'ta");
    expect(withLocative('Tolga'), "Tolga'da");
  });
}
