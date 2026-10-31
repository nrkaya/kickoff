# KickOff

Halı saha maçı öncesi oyuncuları puanlarına göre iki dengeli takıma bölen bir Android uygulaması.

## Özellikler

- Oyuncu kaydı: isim, 1–5 yıldız puan ve kaleci bilgisi
- Oyuncu ekleme, düzenleme, sola kaydırarak silme ve **Geri Al**
- Liste telefonda kalıcı olarak saklanır, uygulama kapanınca kaybolmaz
- Maç günü gelen oyuncuları seçme, **Tümünü Seç / Seçimi Temizle**
- Seçili kaleci sayısı 2'den azsa uyarı
- Tek dokunuşla iki dengeli takım: Kırmızı Takım ve Mavi Takım
- **Saha görünümü:** üç sekmeli kadro ekranı
  - **Maç:** iki takım tam sahada karşılıklı; üstte takım toplamları ve dizilişleri gösteren skor tabelası
  - **Kırmızı / Mavi:** takımın yarı sahası yakından
- Oyuncu sayısına göre hazır dizilişler (ör. 2-3-1, 3-2-1); diziliş değişince oyuncular animasyonla yerine kayar
- Oyuncuları sahada sürükleyip bırakma; bir oyuncu diğerinin üstüne bırakılınca ikisi yer değiştirir, **Dizilişe Sıfırla** ile geri alınır
- Forma numarası düzenleme; rozetlerde numara ya da baş harf (Türkçe büyük harf kurallarıyla: "ismail" → "İ")
- Takımda kaleci yoksa puanı en düşük oyuncu kaleye geçer
- **Yeniden Karıştır** ile denge bozulmadan farklı kadro (önce onay sorar)
- **Paylaş** ile kadroyu WhatsApp grubuna **görsel** ya da **metin** olarak gönderme (puanlar ve yıldızlar paylaşılmaz)
- **Maç kaydı:** maç sonunda **Maçı Kaydet** ile oyuncu başına gol ve asist, kaleci için kurtarış ve yenen gol, takım başına kendi kalesine gol girilir
  - Skor ve kalecinin yenen golü otomatik hesaplanır
  - Asist toplamı gol toplamını geçemez
  - Kayıtlı maçlar sonradan düzenlenebilir ve silinebilir
- **İstatistik sekmesi:**
  - Gol, asist, gol+asist, maç ya da galibiyete göre sıralama tablosu; ilk üçe madalya
  - Kaleciler tablosu: kurtarış, yenen gol, gol yemeden biten maç, maç başına yenen gol
  - Tarihli maç geçmişi ve maç detayı
- **Oyuncu kartı:** oyuncuya uzun basınca kariyer istatistikleri ve son 5 maçın sonucu (G / B / M)
- İstatistikler ayrıca saklanmaz, kayıtlı maçlardan her seferinde hesaplanır; maç düzenlenince ya da silinince toplamlar kendiliğinden düzelir
- Oyuncu silinirse istatistikleri de silinir (önce onay sorulur, **Geri Al** ile geri gelir)
- Açık ve koyu tema desteği, tüm metinler Türkçe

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
- [`shared_preferences`](https://pub.dev/packages/shared_preferences): oyuncu listesini ve maç kayıtlarını JSON olarak saklamak için
- [`intl`](https://pub.dev/packages/intl): Türkçe tarih ve sayı biçimi ("31 Eki 2026, Cumartesi", "1,5")
- `flutter_localizations` (Flutter SDK): tarih seçici gibi hazır bileşenlerin Türkçe görünmesi için
- [`share_plus`](https://pub.dev/packages/share_plus): kadroyu metin ya da görsel olarak paylaşmak için
- [`path_provider`](https://pub.dev/packages/path_provider): paylaşılacak görseli geçici klasöre kaydetmek için
- Saha çizimi `CustomPainter` ile, paket kullanılmadan yapılır
- `flutter_test`: birim testleri (dengeleme algoritması, dizilişler, baş harfler, paylaşım metni, oyuncu ve maç modeli, istatistik hesaplama)
- [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) (geliştirme bağımlılığı): uygulama ikonunu üretmek için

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
