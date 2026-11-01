# KickOff

Halı saha maçı öncesi oyuncuları puanlarına göre iki dengeli takıma bölen, maç sonunda gol, asist ve kaleci istatistiklerini tutan bir Android uygulaması.

Paket adı `kickoff`, Android uygulama kimliği `com.kickoff.app`.

## Özellikler

- Oyuncu kaydı: isim, forma numarası, 1–5 yıldız puan ve kaleci bilgisi
- **Forma numaraları:** her oyuncunun 1–99 arası kalıcı numarası olur; listede, sahada, maç kaydında ve paylaşımda `#10` biçiminde görünür
  - Yeni oyuncuya boştaki en küçük numara önerilir (kaleciye 1); aynı numarayı kullanan oyuncu varsa uyarı çıkar
  - Aynı takımda iki oyuncunun numarası çakışırsa biri o maç için geçici numara alır, rozetinde küçük bir nokta görünür
  - Eski kayıtlardaki numarasız oyunculara ilk açılışta otomatik numara verilir
- Oyuncu listesinde ve Maç Kur'da isimle arama; listeler Türk alfabesine göre sıralı ("Cem, Çağrı, Deniz"), aramada ve aynı isim kontrolünde büyük/küçük harf ve Türkçe harf farkı gözetilmez ("IŞIK" = "ışık")
- Oyuncu ekleme, düzenleme, sola kaydırarak silme ve **Geri Al**
- **Örnek kadro:** boş listede **Örnek Kadroyu Yükle (14 oyuncu)** butonu, sağ üstteki menüde **Örnek oyuncuları ekle** (2 kaleci, 12 saha oyuncusu; listede aynı isimde olanlar tekrar eklenmez)
- Aramada metin varken ✕ ile arama temizlenir, klavye kapanır
- Liste telefonda kalıcı olarak saklanır, uygulama kapanınca kaybolmaz
- Maç günü gelen oyuncuları seçme, **Tümünü Seç / Seçimi Temizle**; **Son maçın kadrosu** ile son kaydedilen maçta oynayanlar tek dokunuşla seçilir
- Seçili kaleci sayısı 2'den azsa uyarı
- Tek dokunuşla iki dengeli takım: Kırmızı Takım ve Mavi Takım
- **Saha görünümü:** üç sekmeli kadro ekranı
  - **Maç:** iki takım tam sahada karşılıklı; üstte takım toplamlarını, puan farkını ve dizilişleri gösteren skor tabelası
  - **Takas:** Maç sekmesinde bir oyuncuya dokunup **Takas et** ile diğer takımdan biriyle yer değiştirilir; oyuncular birbirinin saha konumuna kayar, puanlar ve fark animasyonla güncellenir
  - **Kırmızı / Mavi:** takımın yarı sahası yakından
- Oyuncu sayısına göre hazır dizilişler (ör. 2-3-1, 3-2-1); diziliş değişince oyuncular animasyonla yerine kayar
- Oyuncuları sahada sürükleyip bırakma; bir oyuncu diğerinin üstüne bırakılınca ikisi yer değiştirir, **Dizilişe Sıfırla** ile geri alınır
- Maç için forma numarası düzenleme; rozetlerde numara ya da baş harf (Türkçe büyük harf kurallarıyla: "ismail" → "İ")
- Takımda kaleci yoksa puanı en düşük oyuncu kaleye geçer; rozete dokunup **Bu maçta kaleci yap** ile kaleci değiştirilebilir. Kaleci rozeti sürüklenip başka bir oyuncuyla yer değiştirirse kalecilik de geçer
- **Yeniden Karıştır** ile denge bozulmadan farklı kadro (önce onay sorar)
- **Paylaş** ile kadroyu WhatsApp grubuna **görsel** ya da **metin** olarak gönderme (puanlar ve yıldızlar paylaşılmaz). Metinde 🧤 o maçın kalecisinin yanında çıkar; kaleci en üstte, diğerleri forma numarasına göre sıralıdır
- **Maç kaydı:** maç sonunda **Maçı Kaydet** ile oyuncu başına gol ve asist, kaleci için kurtarış ve yenen gol, takım başına kendi kalesine gol girilir
  - Skor ve kalecinin yenen golü otomatik hesaplanır
  - Asist toplamı gol toplamını geçemez
  - Kayıtlı maçlar sonradan düzenlenebilir ve silinebilir
  - Aynı kadro iki kez kaydedilmez: kayıttan sonra buton **Maçı Düzenle** olur (yeniden karıştırınca sıfırlanır)
  - Kayıttan sonra diziliş değişirse kayıtlı maça kendiliğinden yazılır. Takas ya da kaleci değişikliğinden önce onay sorulur; onaylanırsa **Maçı Düzenle** butonunda turuncu bir nokta çıkar
  - **Maçı Düzenle** her zaman güncel kadroyla açılır: takım değiştiren oyuncunun golleri onunla gider, rolü değişen oyuncunun (kaleciden sahaya ya da tersi) eski rol sayaçları sıfırlanır ve üstte bilgi şeridinde yazar
- **İstatistik sekmesi:**
  - Gol, asist, gol+asist, maç ya da galibiyete göre sıralama tablosu; ilk üç kürsüde
  - Kaleciler tablosu: kurtarış, yenen gol, gol yemeden biten maç, maç başına yenen gol
  - Tarihli maç geçmişi ve maç detayı
  - Kürsüdeki ya da listedeki oyuncuya dokununca oyuncu kartı büyüyerek açılır
  - **Yedekleme:** sağ üstteki menüden tüm oyuncular ve maçlar tek bir JSON dosyası (`kickoff_yedek_2026-10-31.json`) olarak paylaşılır; **Yedekten Geri Yükle** ile yalnızca JSON dosyaları seçilebilir, dosya doğrulanır (bozuk dosya, aynı kimliğe sahip birden fazla kayıt) ve onaydan sonra mevcut verilerin yerine yüklenir. Hiç veri yokken dışa aktarma yapılmaz
- **Oyuncu kartı:** oyuncuya uzun basınca kariyer istatistikleri ve son 5 maçın sonucu (G / B / M)
- İstatistikler ayrıca saklanmaz, kayıtlı maçlardan her seferinde hesaplanır; maç düzenlenince ya da silinince toplamlar kendiliğinden düzelir
- Oyuncu silinince listeden ve istatistik tablolarından kalkar; maç geçmişinde maç anındaki ismiyle, soluk ve "(silindi)" etiketiyle görünmeye devam eder, maç düzenlenirken sayaçları kilitlidir
- Silinmiş bir oyuncuyla aynı isimde yeni oyuncu eklenirken **Birleştir** seçilirse eski istatistikleri ve maç geçmişi geri gelir
- Açık ve koyu tema telefonun ayarına göre seçilir, tüm metinler Türkçe

## Tasarım

- Spor uygulaması havasında tema: koyu zemin, yeşil vurgu rengi, kırmızı ve mavi takım renkleri (açık temada aynı renklerin açık zemine uygun tonları)
- Başlıklar ve rakamlar için **Barlow Condensed**, gövde metinleri için **Inter** yazı tipi
- Tüm renkler tema dosyalarında (`lib/theme/`); ekran dosyalarında sabit renk kodu yok
- Ortak bileşenler `lib/widgets/` altında: kart, büyük ana buton, sayaç, oyuncu avatarı, numara etiketi, boş durum ekranı
- **Animasyonlar:**
  - Sayfa ve sekme geçişleri kayarak ya da solup belirerek olur
  - Listeler sırayla belirir; kartlar basınca hafifçe küçülür
  - Takım toplamları sayarak artar, skor ve sayaçtaki rakamlar değişirken hareket eder
  - İstatistikte oyuncu satırından oyuncu kartı büyüyerek açılır
  - Silmek için kaydırırken çöp kutusu büyür
  - Telefonda "animasyonları kaldır" ayarı açıksa animasyonlar atlanır
- Küçük ekranlarda (360x640) taşma olmaz: aynı hizadaki saha rozetleri üst üste binmeyecek kadar küçülür, Maç sekmesi gerekirse kaydırılır; maç kaydında isimler sayaçların üstüne geçer
- Yalnızca gömülü yazı tipi ağırlıkları kullanılır (Barlow Condensed 600/700/800, Inter 400/500/600)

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
- [`path_provider`](https://pub.dev/packages/path_provider): paylaşılacak görseli ve yedek dosyasını geçici klasöre kaydetmek için
- [`file_picker`](https://pub.dev/packages/file_picker): yedekten geri yüklerken dosya seçmek için
- Yazı tipleri (Barlow Condensed ve Inter) uygulamaya gömülüdür (`assets/fonts/`, SIL Open Font License). Uygulama internet izni istemez
- [`flutter_animate`](https://pub.dev/packages/flutter_animate): listelerin sırayla belirmesi gibi kısa animasyonlar için
- [`animations`](https://pub.dev/packages/animations): sayfa ve sekme geçişleri, oyuncu kartının büyüyerek açılması için
- Saha çizimi `CustomPainter` ile, paket kullanılmadan yapılır
- `flutter_test`: birim testleri (dengeleme algoritması, dizilişler, kaleci değiştirme ve takas, kayıtlı maçın kadroya uyarlanması, forma numaraları, Türkçe sıralama, paylaşım metni, oyuncu ve maç modeli, örnek kadro, eşzamanlı kayıt, istatistik hesaplama, silinmiş oyuncu bulma, yedekleme) ve widget testleri (maç kaydı, oyuncu formu, Oyuncular, Takımlar, Maç Kur ve İstatistik ekranları, rozetlerin üst üste binmemesi, yazı ağırlıkları)
- [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) (geliştirme bağımlılığı): uygulama ikonunu üretmek için

## Proje yapısı

```
lib/
  data/       örnek kadro
  models/     oyuncu, maç, diziliş ve takım kadrosu
  screens/    ekranlar (Oyuncular, Maç Kur, Takımlar, Maç Kaydı, İstatistik…)
  services/   dengeleme, kayıt, istatistik, paylaşım metni, yedekleme
  theme/      renkler, yazı tipleri, animasyon süreleri
  utils/      Türkçe harf işlemleri, baş harfler, tarih biçimi
  widgets/    ortak bileşenler (kart, buton, sayaç, saha çizimi, rozet…)
test/         birim ve widget testleri
```

## Kurulum ve çalıştırma

Proje yalnızca Android'i hedefler; iOS, web ve masaüstü (Windows, Linux, macOS) klasörleri yoktur.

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

APK şu konumda oluşur: `build/app/outputs/flutter-apk/app-release.apk`. Dağıtılan sürüm `release/kickoff-v1.0.apk` olarak kopyalanır (bu klasör git'e eklenmez).

## Ekran görüntüleri

<table>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/01_oyuncular.png" width="250" alt="Oyuncular: forma numarası, puan ve kaleci bilgisi"><br><sub>Oyuncular: forma numarası, puan ve kaleci bilgisi</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/02_mac_kur.png" width="250" alt="Maç Kur: maça gelen oyuncuları seçme"><br><sub>Maç Kur: maça gelen oyuncuları seçme</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/03_saha_mac.png" width="250" alt="Maç sekmesi: iki takım tam sahada, puan farkı"><br><sub>Maç sekmesi: iki takım tam sahada, puan farkı</sub></td>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/04_saha_takim.png" width="250" alt="Takım sekmesi: diziliş seçimi, sürüklenebilir rozetler"><br><sub>Takım sekmesi: diziliş seçimi, sürüklenebilir rozetler</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/05_mac_kayit.png" width="250" alt="Maç kaydı: gol, asist ve kurtarış; skor otomatik"><br><sub>Maç kaydı: gol, asist ve kurtarış; skor otomatik</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/06_istatistik.png" width="250" alt="İstatistik: kürsü ve sıralama tablosu"><br><sub>İstatistik: kürsü ve sıralama tablosu</sub></td>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/07_oyuncu_karti.png" width="250" alt="Oyuncu kartı: kariyer ve son maçlar"><br><sub>Oyuncu kartı: kariyer ve son maçlar</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/08_acik_tema.png" width="250" alt="Açık tema"><br><sub>Açık tema</sub></td>
  </tr>
</table>
