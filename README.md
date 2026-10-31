# Denk

Halı saha maçı öncesi oyuncuları puanlarına göre iki dengeli takıma bölen bir Android uygulaması.

## Özellikler

- Oyuncu kaydı: isim, 1–5 yıldız puan ve kaleci bilgisi
- Oyuncu ekleme, düzenleme, sola kaydırarak silme ve **Geri Al**
- Liste telefonda kalıcı olarak saklanır, uygulama kapanınca kaybolmaz
- Maç günü gelen oyuncuları seçme, **Tümünü Seç / Seçimi Temizle**
- Seçili kaleci sayısı 2'den azsa uyarı
- Tek dokunuşla iki dengeli takım: Kırmızı Takım ve Mavi Takım
- Takım toplamları ve puan farkı göstergesi (fark 0 ise "Tam denk!")
- **Yeniden Karıştır** ile denge bozulmadan farklı kadro
- **Paylaş** ile kadroyu WhatsApp grubuna gönderme (puanlar paylaşılmaz)
- Açık ve koyu tema desteği

## Dengeleme algoritması

Puan tabanlı açgözlü (greedy) bir algoritma kullanılır:

1. Takım boyutları belirlenir: aradaki fark en fazla 1 kişi olur (10 oyuncuda 5-5, 11 oyuncuda 6-5).
2. Kaleciler ayrılır. 2 veya daha fazla kaleci varsa en iyi ikisi farklı takımlara gider; fazlası normal oyuncu gibi dağıtılır. Tek kaleci varsa bir takıma gider.
3. Kalan oyuncular önce karıştırılır, sonra puana göre büyükten küçüğe **stabil** sıralanır. Böylece aynı puanlı oyuncuların sırası her seferinde değişir.
4. Oyuncular sırayla, puan toplamı **düşük olan** takıma eklenir. Bir takım dolduysa oyuncu diğerine gider. Toplamlar eşitse oyuncusu az olan takım, o da eşitse rastgele bir takım seçilir.
5. Algoritma birim testleriyle doğrulanmıştır: herkes tam bir kez yer alır, takım boyutları dengelidir, kaleciler ayrılır, puan farkı küçük kalır ve aynı rastgelelik tohumu (seed) aynı sonucu verir.

## Kullanılan teknolojiler ve paketler

- [Flutter](https://flutter.dev) (stable) ve Dart 3, Material 3
- State yönetimi: `setState`
- [`shared_preferences`](https://pub.dev/packages/shared_preferences): oyuncu listesini JSON olarak saklamak için
- [`share_plus`](https://pub.dev/packages/share_plus): kadroyu paylaşmak için
- `flutter_test`: birim testleri

## Kurulum ve çalıştırma

Flutter SDK kurulu olmalı ve `flutter doctor` çıktısında Android tarafı sorunsuz görünmeli. Bir Android emülatörü açık ya da telefon USB hata ayıklama ile bağlı olmalı.

```bash
flutter pub get
flutter run
```

Testleri çalıştırmak için:

```bash
flutter test
```

Release APK üretmek için:

```bash
flutter build apk --release
```

APK şu konumda oluşur: `build/app/outputs/flutter-apk/app-release.apk`

## Ekran görüntüleri

<!-- Ekran görüntülerini buraya ekle. -->
