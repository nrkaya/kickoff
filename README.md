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
- Maç günü gelen oyuncuları seçme, **Tümünü Seç / Seçimi Temizle**; **Son maçın kadrosu** ile son kaydedilen maçta oynayanlar tek dokunuşla seçilir. Seçim başka sekmeye gidip dönünce kaybolmaz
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
- **Kurulan takımlar kaybolmaz:** takımlar, diziliş, yerleşim, kaleci ve numaralar her değişiklikte telefona kaydedilir. Maç sürerken uygulama kapansa ya da Takımlar ekranından çıkılsa da Maç Kur'daki **Kurulu takımlar var** şeridine dokununca kaldığı yerden açılır. Maç kaydedilip çıkılınca şerit kalkar; kurulu takım varken yeniden kurmadan önce onay sorulur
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
  - **Yedekleme:** sağ üstteki menüden tüm oyuncular ve maçlar tek bir JSON dosyası (`kickoff_yedek_2026-10-31.json`) olarak paylaşılır; **Yedekten Geri Yükle** ile yalnızca JSON dosyaları seçilebilir, dosya doğrulanır ve onaydan sonra mevcut verilerin yerine yüklenir. Hiç veri yokken dışa aktarma yapılmaz
    - Kurala uymayan dosya, hangi kuralın bozulduğunu söyleyen mesajla reddedilir: isimler tek satır, kontrol karaktersiz ve en fazla 50 karakter; dizilişler en fazla 20 karakter; aynı kimlik ya da aynı isim tekrar etmez; sayılar 0–999 arasındadır
    - Geri yükleme ya tamamen olur ya hiç olmaz: yazma yarıda kalırsa eski veriler geri yazılır
- **Oyuncu kartı:** oyuncuya uzun basınca kariyer istatistikleri ve son 5 maçın sonucu (G / B / M)
- İstatistikler ayrıca saklanmaz, kayıtlı maçlardan her seferinde hesaplanır; maç düzenlenince ya da silinince toplamlar kendiliğinden düzelir
- Oyuncu silinince listeden ve istatistik tablolarından kalkar; maç geçmişinde maç anındaki ismiyle, soluk ve "(silindi)" etiketiyle görünmeye devam eder, maç düzenlenirken sayaçları kilitlidir
- Silinmiş bir oyuncuyla aynı isimde yeni oyuncu eklenirken **Birleştir** seçilirse eski istatistikleri ve maç geçmişi geri gelir
- **Veri güvenliği:**
  - Telefon bir kaydı yazamazsa (ör. depolama dolu) sessiz kalınmaz, mesaj çıkar; oyuncu listesi kayıttaki haline döner, maç kayıt ekranı girilenlerle açık kalır
  - Kayıtlardan biri bozulursa yalnızca o kayıt atlanır, diğerleri yüklenir; okunamayan kaydın ham hali ayrıca saklanır
  - Android'in kendi yedeklemesi açıktır ve yalnızca uygulamanın verisini (oyuncular, maçlar, kurulu takımlar) içerir
- Açılış ekranı uygulamanın koyu zemininde simgedeki topu gösterir; uygulama yalnızca dikey kullanılır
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

Kurallara uyan tüm dağılımlar içinde puan farkı **en küçük** olanlardan biri seçilir:

1. Takım boyutları belirlenir: aradaki fark en fazla 1 kişi olur (10 oyuncuda 5-5, 11 oyuncuda 6-5).
2. Oyuncular karıştırılır. Böylece eşit derecede dengeli dağılımlar arasından her seferinde başka biri çıkar.
3. 2 veya daha fazla kaleci varsa puanı en yüksek ikisi farklı takımlara düşer; fazlası normal oyuncu gibi dağıtılır. Tek kaleci varsa herhangi bir takıma gidebilir.
4. Bir takımın oyuncuları seçilir. Tüm dağılımları tek tek denemek yerine (14 oyuncuda binlerce olasılık) oyuncular sırayla ele alınır ve her adımda ulaşılabilen durumlar tutulur: takıma kaç oyuncu girdi, puanları toplamı kaç. Sonunda, takım boyutu ve kaleci kuralına uyan durumlardan farkı en küçük olan seçilir ve o duruma hangi oyuncularla gelindiği geriye doğru izlenir (dinamik programlama).
5. Hangi takımın Kırmızı olacağı rastgeledir; oyuncu sayısı tekse fazla oyuncu hep aynı takıma gitmez.
6. Algoritma birim testleriyle doğrulanmıştır: herkes tam bir kez yer alır, takım boyutları dengelidir, kaleciler ayrılır, aynı rastgelelik tohumu (seed) aynı sonucu verir ve 500 rastgele kadroda bulunan fark, tüm dağılımların tek tek denenmesiyle bulunan en küçük farka eşittir.

İlk sürümde oyuncular puan sırasıyla, toplamı düşük olan takıma eklenirdi (açgözlü yöntem). Bu yöntem rastgele kadroların yaklaşık dörtte birinde en dengeli dağılımı kaçırdığı için değiştirildi.

## Kullanılan teknolojiler ve paketler

- [Flutter](https://flutter.dev) (stable) ve Dart 3, Material 3
- State yönetimi: `setState`
- [`shared_preferences`](https://pub.dev/packages/shared_preferences): oyuncu listesini, maç kayıtlarını ve kurulu takımları JSON olarak saklamak için
- [`intl`](https://pub.dev/packages/intl): Türkçe tarih ve sayı biçimi ("31 Eki 2026, Cumartesi", "1,5")
- `flutter_localizations` (Flutter SDK): tarih seçici gibi hazır bileşenlerin Türkçe görünmesi için
- [`share_plus`](https://pub.dev/packages/share_plus): kadroyu metin ya da görsel olarak paylaşmak için
- [`path_provider`](https://pub.dev/packages/path_provider): paylaşılacak görseli ve yedek dosyasını geçici klasöre kaydetmek için
- [`file_picker`](https://pub.dev/packages/file_picker): yedekten geri yüklerken dosya seçmek için
- Yazı tipleri (Barlow Condensed ve Inter) uygulamaya gömülüdür (`assets/fonts/`, SIL Open Font License). Uygulama internet izni istemez
- [`flutter_animate`](https://pub.dev/packages/flutter_animate): listelerin sırayla belirmesi gibi kısa animasyonlar için
- [`animations`](https://pub.dev/packages/animations): sayfa ve sekme geçişleri, oyuncu kartının büyüyerek açılması için
- Saha çizimi `CustomPainter` ile, paket kullanılmadan yapılır
- `flutter_test`: birim testleri (dengeleme algoritması, dizilişler, kaleci değiştirme ve takas, kayıtlı maçın kadroya uyarlanması, forma numaraları, Türkçe sıralama, paylaşım metni, oyuncu ve maç modeli, örnek kadro, eşzamanlı kayıt, istatistik hesaplama, silinmiş oyuncu bulma, yedekleme ve yedek kuralları, kurulu takımların saklanması, bozuk kayıt) ve widget testleri (maç kaydı, oyuncu formu, Oyuncular, Takımlar, Maç Kur ve İstatistik ekranları, rozetlerin üst üste binmemesi, yazı ağırlıkları, kayıt hatası mesajları, uygulamanın açılışı, açık ve koyu tema)
- [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) (geliştirme bağımlılığı): uygulama ikonunu üretmek için
- [`flutter_native_splash`](https://pub.dev/packages/flutter_native_splash) (geliştirme bağımlılığı): açılış ekranını üretmek için (`dart run flutter_native_splash:create`)
- `shared_preferences_platform_interface` (geliştirme bağımlılığı): testlerde "telefon kaydı yazamadı" durumunu kurmak için

## Proje yapısı

```
lib/
  data/       örnek kadro
  models/     oyuncu, maç, diziliş ve takım kadrosu
  screens/    ekranlar (Oyuncular, Maç Kur, Takımlar, Maç Kaydı, İstatistik…)
  services/   dengeleme, kayıt, kurulu takımlar, istatistik, paylaşım metni, yedekleme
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

APK şu konumda oluşur: `build/app/outputs/flutter-apk/app-release.apk`. Dağıtılan sürüm `release/` klasörüne kopyalanır (bu klasör git'e eklenmez).

Bu komut üç işlemci mimarisini birden içeren büyük bir APK (yaklaşık 57 MB) üretir. Günümüz telefonlarının neredeyse tamamı arm64'tür; yalnızca onun için derlemek APK'yı yaklaşık 22 MB'a indirir:

```bash
flutter build apk --release --split-per-abi --target-platform android-arm64 -P force-version-code-ignoring-abi=true
```

APK şu konumda oluşur: `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`.

- `--split-per-abi` gerekli: yalnızca `--target-platform android-arm64` ile derlenirse bazı eklentilerin 32 bit kütüphaneleri APK'da kalır. APK 32 bit telefonlara da kurulur ama açılınca çöker; bölünmüş APK ise böyle bir telefonda hiç kurulmaz.
- `force-version-code-ignoring-abi` sürüm kodunu `pubspec.yaml`'daki gibi bırakır. Bu ayar olmadan bölünmüş APK'nın sürüm kodu 2000'den büyük olur ve sonraki tam APK onun üstüne kurulamaz.

Yeni bir sürüm dağıtmadan önce `pubspec.yaml`'daki `version` değerini artır (ör. `1.1.0+2` → `1.1.1+3`; `+`'dan sonraki sayı her sürümde artmalı).

Release APK şimdilik debug anahtarıyla imzalanır. Bu anahtar yalnızca derlemenin yapıldığı bilgisayarda durur; kaybolursa yeni sürüm eskisinin üstüne kurulamaz. Uygulamayı dağıtacaksan kalıcı bir imza anahtarı oluştur ([Flutter belgeleri](https://docs.flutter.dev/deployment/android#sign-the-app)); `key.properties`, `*.jks` ve `*.keystore` dosyaları `.gitignore`'dadır.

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
