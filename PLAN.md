# KickOff - Halı Saha Takım Dengeleyici

> Uygulamanın adı sonradan Denk'ten **KickOff**'a değişti. Aşama 11.0'dan itibaren paket adı da `kickoff`, applicationId `com.kickoff.app`. Aşağıdaki eski aşamalarda geçen "Denk", "denk" ve `com.denk` ifadeleri geçmişte kaldı. Yeni kodda her zaman KickOff kullan.

> Bu dosya projenin geliştirme planıdır.

## Çalışma kuralları

1. **Her seferinde yalnızca bir aşama yap.** Aşama bitince dur, ne yaptığını kısaca özetle ve kullanıcının onayını bekle. Kullanıcı "devam" demeden sonraki aşamaya geçme.
2. Her aşamanın sonunda şunları çalıştır ve hepsinin temiz geçtiğinden emin ol:
   - `flutter analyze` (hata veya uyarı kalmamalı)
   - `flutter test` (testler varsa hepsi geçmeli)
3. Her aşama bittiğinde git commit at. Mesaj formatı: `Aşama N: kısa açıklama`.
4. **Basit tut.** Bu bir ders projesi. Planda olmayan paket, mimari katman veya özellik ekleme. State yönetimi için `setState` kullan. Provider, Riverpod ya da Bloc kullanma.
5. Uygulamadaki tüm metinler Türkçe olacak. Kod içindeki isimler (sınıf, değişken) İngilizce olacak.
6. Paketleri her zaman `flutter pub add <paket>` ile ekle. Kodu, kurulan sürümün API'sine göre yaz. Bir paketin API'sinden emin değilsen `pubspec.lock`'taki sürüme bakıp ona göre yaz.
7. Bir adımda takılırsan ya da planla çelişen bir durum çıkarsa, tahmin yürütme. Dur ve kullanıcıya sor.

---

## Proje özeti

Halı saha maçı öncesi oyuncuları **puanlarına göre iki dengeli takıma** bölen bir mobil uygulama.

**Kullanıcı akışı:**
1. Oyuncuları bir kez kaydeder: isim, 1–5 yıldız puan ve kaleci olup olmadığı.
2. Maç günü gelen oyuncuları listeden seçer.
3. "Takımları Kur" butonuna basar. Uygulama iki dengeli takım oluşturur.
4. Beğenmezse "Yeniden Karıştır" ile denge bozulmadan farklı bir kadro alır.
5. "Paylaş" ile kadroyu WhatsApp grubuna gönderir.

## Teknik kararlar

| Konu | Karar |
|---|---|
| Framework | Flutter (stable), Dart 3, Material 3 |
| Platform | Android (öncelik). iOS ayrıca gerekmiyor. |
| Veri saklama | `shared_preferences` ile JSON olarak (oyuncu listesi) |
| Paylaşma | `share_plus` (metin ve görsel), `path_provider` (Aşama 6B'de görsel için) |
| Tarih formatı | `intl` (Aşama 8) |
| Tasarım | `google_fonts` (Barlow Condensed + Inter), `flutter_animate`, `animations` (Aşama 9) |
| Maç kayıtları | `shared_preferences`, `matches` anahtarı (Aşama 8) |
| State | `setState` |
| ID üretimi | `DateTime.now().microsecondsSinceEpoch.toString()` (ekstra paket gerekmez) |
| Uygulama adı | KickOff (paket adı: `kickoff`, applicationId: `com.kickoff.app`) |

## Klasör yapısı (hedef)

```
lib/
  main.dart
  models/
    player.dart
    team_result.dart
  services/
    player_storage.dart
    team_balancer.dart
  screens/
    home_shell.dart
    players_screen.dart
    player_form_sheet.dart
    match_setup_screen.dart
    teams_screen.dart
  models/formation.dart          (Aşama 6B)
  utils/initials.dart            (Aşama 6B)
  widgets/
    star_rating.dart
    pitch_painter.dart           (Aşama 6B)
    player_token.dart            (Aşama 6B)
test/
  player_test.dart
  team_balancer_test.dart
  initials_test.dart             (Aşama 6B)
  formation_test.dart            (Aşama 6B)
  match_test.dart                (Aşama 8)
  stats_service_test.dart        (Aşama 8)
```

---

## Aşama 0 - Hazırlık

- [ ] Flutter SDK kurulu olmalı. `flutter doctor` komutunda Android tarafı yeşil olmalı.
- [ ] Bir Android emülatörü açık olmalı ya da telefon USB hata ayıklama ile bağlı olmalı.
- [ ] Boş bir klasör aç ve bu `PLAN.md` dosyasını içine koy.

---

## Aşama 1 - Proje iskeleti

**Yapılacaklar:**
1. Mevcut klasörde Flutter projesi oluştur: `flutter create --org com.denk --project-name denk --platforms android .`
   (`PLAN.md` silinmemeli.)
2. `flutter pub add shared_preferences share_plus`
3. Varsayılan sayaç örneğini `main.dart`'tan tamamen sil. Varsayılan `test/widget_test.dart` dosyasını da sil.
4. `main.dart` içinde:
   - `MaterialApp` kullan. Başlık `Denk` olsun, `useMaterial3: true` açık olsun.
   - Tema rengi yeşil olsun (`ColorScheme.fromSeed(seedColor: Colors.green)`). Açık ve koyu tema desteklensin (`themeMode: ThemeMode.system`).
   - `debugShowCheckedModeBanner: false`
   - Ana ekran olarak `HomeShell` açılsın.
5. `screens/home_shell.dart`: Alt menüde iki sekme olsun (`NavigationBar`).
   - **Oyuncular** (ikon: `Icons.people`)
   - **Maç Kur** (ikon: `Icons.sports_soccer`)
   - Şimdilik her sekmede ortada başlık yazan boş bir ekran olsun.
6. Android uygulama adını `Denk` yap (`android/app/src/main/AndroidManifest.xml` içindeki `android:label`).
7. `git init`, `.gitignore`'un Flutter için doğru olduğunu kontrol et, ilk commit'i at.

**Bitti sayılır:** Uygulama açılıyor, iki sekme arasında geçiş yapılabiliyor, `flutter analyze` temiz geçiyor.

---

## Aşama 2 - Oyuncu modeli ve kayıt

**Yapılacaklar:**
1. `models/player.dart`:
   ```dart
   class Player {
     final String id;
     final String name;
     final int rating;        // 1–5 arası
     final bool isGoalkeeper;
   }
   ```
   - `const` constructor yaz.
   - `copyWith`, `toJson()` ve `factory Player.fromJson(Map<String, dynamic>)` ekle.
   - `rating` 1–5 dışındaysa `fromJson` değeri bu aralığa sıkıştırsın (`clamp`).
2. `services/player_storage.dart`:
   - `Future<List<Player>> loadPlayers()`: Oyuncuları `shared_preferences`'tan okur. Anahtar `players` olsun. Değer yoksa ya da bozuksa boş liste döner, uygulama çökmez.
   - `Future<void> savePlayers(List<Player> players)`: Listeyi JSON string olarak yazar.
3. `test/player_test.dart`:
   - `toJson` ve `fromJson` sonrası değerlerin aynı kaldığını test et.
   - Rating 0 ve 9 verildiğinde sırasıyla 1 ve 5'e sıkıştığını test et.

**Bitti sayılır:** `flutter test` geçiyor.

---

## Aşama 3 - Oyuncular ekranı

**Yapılacaklar:**
1. `widgets/star_rating.dart`: 5 yıldızlık bir widget.
   - `rating` ve isteğe bağlı `onChanged` alır.
   - `onChanged` verilmişse yıldıza dokununca puan değişir. Verilmemişse sadece gösterir.
   - Dolu yıldız `Icons.star`, boş yıldız `Icons.star_border` olsun. Renk amber.
2. `screens/players_screen.dart`:
   - Açılışta `PlayerStorage.loadPlayers()` ile listeyi yükle. Yüklenirken `CircularProgressIndicator` göster.
   - Liste isme göre alfabetik sıralı olsun (Türkçe karakterlerle sorun çıkmaması için `toLowerCase` ile karşılaştır).
   - Her satırda:
     - Solda isimin baş harfiyle bir `CircleAvatar`
     - Ortada isim, altında küçük yıldızlar
     - Kaleciyse sağda eldiven ya da kalkan ikonu ve "Kaleci" etiketi
   - Liste boşsa ortada şu mesaj görünsün: "Henüz oyuncu yok. + ile ilk oyuncuyu ekle."
   - Sağ altta `FloatingActionButton` (+) ile oyuncu ekleme formu açılsın.
   - Bir satıra dokununca aynı form düzenleme modunda açılsın.
   - Satır sola kaydırılınca silinsin (`Dismissible`). Ardından "X silindi" yazan ve **Geri Al** butonu olan bir `SnackBar` görünsün.
   - Her değişiklikten sonra `savePlayers` çağrılsın.
   - AppBar başlığında oyuncu sayısı yazsın: "Oyuncular (12)"
3. `screens/player_form_sheet.dart`: `showModalBottomSheet` ile açılan form.
   - İsim `TextField`: Boş bırakılamaz, en fazla 20 karakter, açılınca otomatik odaklanır.
   - Yıldız seçici: Varsayılan 3.
   - "Kaleci" `SwitchListTile`
   - **Kaydet** butonu: İsim boşsa hata gösterir. Aynı isimde başka bir oyuncu varsa "Bu isimde oyuncu zaten var" uyarısı verir.
   - Klavye açıldığında form klavyenin altında kalmamalı (`isScrollControlled: true` ve alt padding olarak `viewInsets` kullan).
   - Düzenleme modunda başlık "Oyuncuyu Düzenle", ekleme modunda "Yeni Oyuncu" olsun.

**Bitti sayılır:** Oyuncu ekleme, düzenleme ve silme (geri alma dahil) çalışıyor. Uygulama kapatılıp açıldığında liste duruyor.

---

## Aşama 4 - Dengeleme algoritması (en önemli kısım)

**Yapılacaklar:**
1. `models/team_result.dart`:
   ```dart
   class TeamResult {
     final List<Player> teamA;
     final List<Player> teamB;
     int get totalA;   // puan toplamı
     int get totalB;
     int get difference; // (totalA - totalB).abs()
   }
   ```
2. `services/team_balancer.dart`:
   `TeamResult balance(List<Player> players, {Random? random})` fonksiyonunu yaz.

   **Algoritma (tam olarak bu şekilde uygula):**
   1. Oyuncu sayısı 2'den azsa `ArgumentError` fırlat.
   2. Takım boyutlarını belirle: `sizeA = (n + 1) ~/ 2`, `sizeB = n ~/ 2`. Takımlar arasındaki fark en fazla 1 kişi olur.
   3. Kalecileri ayır, karıştır (`shuffle(random)`), sonra puana göre büyükten küçüğe sırala.
      - 2 veya daha fazla kaleci varsa: Birinci A takımına, ikinci B takımına gider. Fazla kaleciler normal oyuncu gibi işleme girer.
      - Tek kaleci varsa: A takımına gider.
   4. Kalan oyuncuları önce karıştır, ardından puana göre **stabil** sırala (büyükten küçüğe). Böylece aynı puanlı oyuncuların sırası her seferinde değişir. Dart'ın `sort`'u stabil değildir. Stabil sıralama için ya indeksle birlikte sırala ya da `package:collection` kullanmadan basit bir merge veya insertion sort yaz.
   5. Her oyuncuyu sırayla şu kurallarla yerleştir:
      - Bir takım dolduysa (`sizeA` veya `sizeB`'ye ulaştıysa) oyuncu diğer takıma gider.
      - Değilse puan toplamı **düşük olan** takıma gider.
      - Toplamlar eşitse oyuncusu az olan takıma gider.
      - O da eşitse `random` ile seçilir.
   6. `TeamResult` döndür. Her takım içinde oyuncular kaleci önce, sonra puana göre azalan sırada olsun.

   `random` parametresi testlerde sabit sonuç almak içindir (`Random(42)` gibi). Uygulamada boş bırakılır.

3. `test/team_balancer_test.dart` içinde en az şu testleri yaz:
   - **Herkes tam bir kez yer alıyor:** 10 oyuncuda, iki takımın birleşimi giriş listesine eşit, tekrar eden oyuncu yok.
   - **Takım boyutları dengeli:** 10 oyuncuda 5-5, 11 oyuncuda 6-5.
   - **Puan dengesi:** Puanları `[5,5,4,4,3,3,2,2,1,1]` olan oyuncularda fark ≤ 1.
   - **Kaleciler ayrılıyor:** 2 kaleci varsa her takımda bir kaleci var.
   - **Tek kaleci:** Hata yok, kaleci bir takımda.
   - **2'den az oyuncu:** `ArgumentError` fırlatıyor.
   - **Rastgelelik:** Farklı `Random` seed'leriyle en az bir kez farklı kadro çıkıyor, her durumda fark ≤ 1 kalıyor. Bu testte bütün oyuncular aynı puanda olsun.
   - **Tekrarlanabilirlik:** Aynı seed iki kez çalıştırılınca aynı sonuç çıkıyor.

**Bitti sayılır:** Tüm testler geçiyor. Bu aşamada arayüze dokunma.

---

## Aşama 5 - Maç Kur ekranı

**Yapılacaklar:**
1. `screens/match_setup_screen.dart`:
   - Sekmeye her geçildiğinde oyuncu listesini güncel olarak yükle. Oyuncular sekmesinde yapılan değişiklikler burada görünmeli. Bunun için `HomeShell` sekme değişince ekranı yenilesin ya da ekranlar `IndexedStack` yerine her seferinde yeniden oluşturulsun. Basit olan hangisiyse onu seç.
   - Oyuncular `CheckboxListTile` ile listelensin: isim, küçük yıldızlar ve kaleci ikonu.
   - Üstte iki şey olsun: "**12 oyuncu seçildi**" yazısı ve **Tümünü Seç / Seçimi Temizle** butonu.
   - Seçili kaleci sayısı 2'den azsa küçük ve turuncu bir bilgi satırı görünsün: "Kaleci sayısı 2'den az, takımlardan biri kalecisiz olabilir." Bu sadece bir uyarı, butonu kilitlemez.
   - Altta sabit, geniş bir **"Takımları Kur"** butonu olsun. 2'den az oyuncu seçiliyse pasif görünsün.
   - Hiç kayıtlı oyuncu yoksa şu mesaj görünsün: "Önce Oyuncular sekmesinden oyuncu ekle."
   - Seçimler sekme değişince sıfırlanabilir, bunları kalıcı saklamaya gerek yok.
2. Butona basılınca `TeamBalancer.balance(seçilenler)` çağrılsın ve sonuçla birlikte `TeamsScreen`'e geçilsin (`Navigator.push`). Seçili oyuncu listesi de `TeamsScreen`'e gönderilsin, yeniden karıştırma için gerekecek.

**Bitti sayılır:** Oyuncular seçilip butona basılınca bir sonraki ekrana geçiliyor. `TeamsScreen` şimdilik basit olabilir.

---

## Aşama 6 - Takımlar ekranı ve paylaşma

**Yapılacaklar:**
1. `screens/teams_screen.dart`:
   - AppBar başlığı "Takımlar" olsun.
   - Her takım için ayrı bir `Card` olsun: **Kırmızı Takım** ve **Mavi Takım**. Kartın üst şeridi takımın renginde olsun.
   - Kart başlığında takım adı, oyuncu sayısı ve **toplam puan** yazsın.
   - Kart içinde oyuncular listelensin: kaleci en üstte ikonla, ardından isim ve yıldızlar.
   - Ekran genişliği 600px'ten büyükse kartlar yan yana, küçükse alt alta dursun.
   - Kartların üstünde denge göstergesi olsun: "Puan farkı: 1". Fark 0 ise yeşil "Tam denk!" yazsın, 1–2 ise yeşil, 3 ve üzeri ise turuncu renk kullanılsın.
   - Altta iki buton olsun:
     - **Yeniden Karıştır** (`Icons.shuffle`): Aynı oyuncularla `balance`'ı tekrar çağırır ve ekranı günceller.
     - **Paylaş** (`Icons.share`): `share_plus` ile aşağıdaki formatta düz metin paylaşır.
2. Paylaşım metni formatı:
   ```
   ⚽ Bugünün Kadroları

   🔴 Kırmızı Takım (Toplam: 18)
   🧤 Ahmet
   - Mehmet
   - Ali
   ...

   🔵 Mavi Takım (Toplam: 17)
   🧤 Can
   - Emre
   ...

   KickOff ile oluşturuldu
   ```
   Puan yıldızları paylaşım metnine **eklenmesin**. Arkadaşlar birbirinin puanını görmesin.
3. Metni üreten fonksiyonu arayüzden ayrı ve saf bir fonksiyon olarak yaz: `String buildShareText(TeamResult r)`. Bunun için `test/` içine bir test ekle. Test, metnin iki takım adını ve tüm oyuncu isimlerini içerdiğini kontrol etsin.

**Bitti sayılır:** Tam akış (oyuncu ekle, seç, takım kur, karıştır, paylaş) gerçek cihazda ya da emülatörde çalışıyor.

---

## Aşama 6B - Saha görünümü (kadro ekranı)

FIFA ve PES'teki kadro ekranlarına benzer bir yapı. Takımlar ekranındaki kart görünümü kaldırılıyor, yerine saha üzerinde oyuncuların göründüğü 3 sekmeli bir ekran geliyor. Görsel tarz özgün olacak, FIFA veya PES'in logo, font ya da görselleri kullanılmayacak.

**Bu aşamayı sırayla, alt adımlar halinde yap. Her alt adımdan sonra uygulamayı çalıştırıp kontrol et.**

### 6B.1 - Saha çizimi
1. `widgets/pitch_painter.dart` içinde bir `CustomPainter` yaz:
   - Saha dikey (portre) olsun, oranı yaklaşık 2:3 (`AspectRatio(aspectRatio: 0.66)`).
   - Zemin yeşil olsun, açık ve koyu yeşil yatay şeritlerle (biçilmiş çim görünümü, 8–10 şerit).
   - Beyaz çizgiler: dış çizgi, orta çizgi, orta yuvarlak ve orta nokta, iki ceza sahası, iki kale alanı, iki kale (saha dışına hafif taşan küçük dikdörtgen).
   - Çizgi kalınlığı saha genişliğine orantılı olsun ki her ekranda düzgün görünsün.
   - `bool halfOnly` parametresi olsun. `true` ise sadece yarı saha çizilir: altta kale ve ceza sahası, üstte orta çizgi ve orta yuvarlağın yarısı. Yarı saha görünümünün oranı yaklaşık 1.3 (genişlik/yükseklik) olsun.
2. Kenarlarda ince bir koyu yeşil boşluk bırakılsın (saha dışı alan).

### 6B.2 - Oyuncu rozeti
1. `widgets/player_token.dart`:
   - Takım renginde dolu bir daire. Beyaz kenarlığı ve hafif gölgesi olsun. Tam sahada çap 38, yarı sahada 52 piksel olsun (parametre olarak alınsın).
   - Dairenin içinde beyaz ve kalın yazıyla ya da **forma numarası** ya da **baş harfler** yazsın.
   - Dairenin altında küçük beyaz yazıyla oyuncunun ilk adı olsun. Yazının arkasında okunabilirlik için yarı saydam koyu bir hap şeklinde zemin olsun. En fazla 10 karakter, sonra `…`.
   - Kaleci rozeti farklı renkte olsun (sarı zemin, siyah yazı), takım rengi ince kenarlık olarak görünsün.
2. `utils/initials.dart` içinde `String initials(String fullName)` fonksiyonunu yaz:
   - "Muhammed Nur Kaya" için "MK" döner (ilk kelimenin ve son kelimenin baş harfi).
   - Tek kelimelik isimde ilk iki harfi döner: "Emre" için "EM".
   - **Türkçe büyük harf dönüşümüne dikkat et.** Dart'ın `toUpperCase()` metodu "i" harfini "I" yapıyor, ama "İ" olmalı. "ı" harfi de "I" olmalı. Bunun için küçük bir yardımcı fonksiyon yaz.
   - Bunun için test yaz: "ismail yılmaz" için "İY", "ılgaz" için "IL", "Ali" için "AL".

### 6B.3 - Diziliş modeli
1. `models/formation.dart`:
   - Bir diziliş, savunmadan hücuma doğru sıra listesi olarak tutulur. Örneğin `[2, 3, 1]` "2-3-1" anlamına gelir. Kaleci bu listeye dahil değildir.
   - Saha oyuncusu sayısına göre hazır dizilişler:
     - 3: `1-1-1`, `2-1`, `1-2`
     - 4: `2-2`, `1-2-1`, `2-1-1`
     - 5: `2-2-1`, `1-2-2`, `2-1-2`, `3-2`
     - 6: `2-3-1`, `3-2-1`, `2-2-2`, `3-3`
     - 7: `3-3-1`, `2-3-2`, `3-2-2`, `2-4-1`
     - 8: `3-3-2`, `3-4-1`, `4-3-1`
     - 9 ve üzeri: `4-4-1`, `4-3-2`, `3-4-2`. Toplam tutmazsa son sıraya ekle veya çıkar.
     - Listede olmayan bir sayı gelirse oyuncuları 3 sıraya olabildiğince eşit böl.
   - `List<Offset> positions(Formation f)`: Yarı saha içinde normalize koordinatlar (0–1 arası) döner. `y = 0` kendi kalesi (alt), `y = 1` orta çizgi.
     - Kaleci `(0.5, 0.06)` konumunda.
     - Sıralar `y = 0.25` ile `y = 0.85` arasına eşit aralıkla yerleşir.
     - Her sıradaki oyuncular `x = 0.15` ile `x = 0.85` arasına eşit dağılır. Sırada tek oyuncu varsa ortada durur.
2. Kalecisi olmayan takımda (takımda kaleci işaretli oyuncu yoksa) puanı en düşük oyuncu kaleye konur. Rozetinin altında "(kaleci)" yazar.
3. Test yaz: Her dizilişte üretilen konum sayısı oyuncu sayısına eşit olmalı ve tüm koordinatlar 0–1 arasında kalmalı.

### 6B.4 - Kadro durumu
`TeamsScreen` içinde her takım için şunları tut (bellekte tutulur, kalıcı saklamaya gerek yok):
- Seçili diziliş
- `Map<String, Offset>`: Oyuncu ID'sine karşılık normalize konum
- `Map<String, int>`: Oyuncu ID'sine karşılık forma numarası. Varsayılan olarak kaleciye 1, diğerlerine puan sırasına göre 2, 3, 4… verilir.
- Rozet etiket modu: numara veya baş harf (iki takım için ortak)

**Yeniden Karıştır** butonuna basılınca önce "Diziliş ve yerleşim ayarları sıfırlanacak" onayı sorulsun, ardından her şey varsayılana dönsün.

### 6B.5 - Üç sekmeli Takımlar ekranı
`teams_screen.dart` dosyasını `DefaultTabController` ve `TabBar` (AppBar altında) ile yeniden düzenle. Sekmeler:

1. **Maç** (genel bakış)
   - Tam saha çizilir. **Kırmızı takım alt yarıda, Mavi takım üst yarıda** olur, karşılıklı dizilirler. Mavi takımın konumları dikeyde aynalanır: `y_tam = 1 - y_yarı/2` (Mavi), `y_tam = y_yarı/2` (Kırmızı) mantığıyla.
   - Bu sekmede oyuncular sürüklenemez, sadece gösterilir.
   - Sahanın üstünde ince bir skor tabelası şeridi olsun: `🔴 Kırmızı  18 — 17  Mavi 🔵` (toplam puanlar) ve altında küçük yazıyla iki takımın dizilişi, örneğin "2-3-1 vs 3-2-1".
2. **Kırmızı** ve 3. **Mavi** (takım detayı)
   - Sadece o takımın yarı sahası yakından gösterilir, kale aşağıda olur.
   - Üstte bir **Diziliş** seçici olsun (`DropdownMenu` veya yatay kaydırılabilir `ChoiceChip` listesi). Diziliş değişince oyuncular yeni konumlarına `AnimatedPositioned` ile kayarak geçer (300 ms).
   - **Oyuncu sürükleme:** Rozet parmakla sürüklenip istenen yere bırakılabilir. Konum yarı sahanın içinde kalacak şekilde sınırlandırılır. Bir rozet başka bir rozetin üstüne bırakılırsa iki oyuncu yer değiştirir (rozet merkezleri arasındaki mesafe, rozet çapından küçükse yer değiştirme sayılır).
   - **Rozete dokununca** bir alt sayfa açılır: oyuncu adı, yıldızlar ve forma numarası düzenleme alanı (1–99). Aynı takımda aynı numara varsa uyarı gösterilir.
   - Altta bir **"Dizilişe Sıfırla"** butonu, elle yapılan konum değişikliklerini geri alır.
   - Sahanın altında küçük bir yedek listesi gerekmez, herkes sahada.
3. AppBar sağında bir ikon butonu olsun: **numara / baş harf** geçişi (`Icons.tag` / `Icons.abc`). Seçim üç sekmede birden geçerli olur.
4. **Yeniden Karıştır** ve **Paylaş** butonları altta sabit kalsın ve üç sekmede de görünsün.
5. Takım detay sekmelerinde yapılan değişiklikler Maç sekmesine anında yansısın.

### 6B.6 - Kadroyu görsel olarak paylaş (bu aşamanın son adımı)
1. `flutter pub add path_provider`
2. Maç sekmesindeki saha ve skor tabelasını bir `RepaintBoundary` içine al.
3. Paylaş butonuna basınca iki seçenek sunan küçük bir menü açılsın: **"Görsel olarak paylaş"** ve **"Metin olarak paylaş"**.
   - Görsel seçilirse `RepaintBoundary` görüntüsü `toImage(pixelRatio: 3)` ile PNG olarak alınır, geçici klasöre kaydedilir ve `share_plus` ile resim olarak paylaşılır.
   - Metin seçilirse Aşama 6'daki mevcut metin paylaşımı kullanılır.
4. Görselde puanlar ve yıldızlar **görünmesin**, skor tabelasında toplam puan yerine sadece takım adları ve dizilişler yazsın. Bunun için `RepaintBoundary` içindeki tabelaya `forShare` modu ekle.

**Bitti sayılır:**
- Üç sekme çalışıyor.
- Diziliş değişince oyuncular animasyonla yer değiştiriyor.
- Sürükleme ve yer değiştirme çalışıyor ve Maç sekmesine yansıyor.
- Numara / baş harf geçişi çalışıyor.
- Görsel paylaşım WhatsApp'a resim gönderiyor.
- `flutter analyze` ve `flutter test` temiz geçiyor.

---

## Aşama 7 - Cilalama ve teslim

**Yapılacaklar:**
1. Uygulama ikonu: Yeşil zemin üzerinde beyaz bir futbol topu ya da terazi simgesi. `flutter_launcher_icons` paketini **dev dependency** olarak ekle. İkonu 1024x1024 PNG olarak `assets/icon.png`'e koy. İkon dosyasını kullanıcı sağlayacak. Dosya yoksa bu adımı atla ve kullanıcıya bildir.
2. Tüm ekranları koyu temada kontrol et. Okunmayan renk veya yazı kalmasın.
3. Uzun isimlerin (20 karakter) taşmadığını kontrol et (`overflow: TextOverflow.ellipsis`).
4. Klavye açıkken formun düzgün göründüğünü kontrol et.
5. `README.md` yaz:
   - Proje adı, tek cümlelik açıklama
   - Özellikler listesi
   - Dengeleme algoritmasının 4–5 maddelik açıklaması
   - Kullanılan teknolojiler ve paketler
   - Kurulum ve çalıştırma: `flutter pub get`, `flutter run`
   - Ekran görüntüleri için boş bir bölüm (kullanıcı ekleyecek)
6. Release APK üret: `flutter build apk --release`. APK'nın yolunu kullanıcıya söyle.
7. Son kontrol olarak `flutter analyze` ve `flutter test` temiz geçmeli. Son commit'i at.

---

## Aşama 8 - Maç kaydı ve oyuncu istatistikleri

Oynanan maçlar kaydedilir. Her oyuncunun istatistikleri tüm maçlar boyunca toplanır. Bir oyuncu silinmedikçe istatistikleri kalıcı olarak durur.

**Temel kural:** Kariyer istatistikleri ayrı bir sayaç olarak **saklanmaz**. Kayıtlı maçlardan her seferinde **hesaplanır**. Böylece bir maç düzenlendiğinde ya da silindiğinde toplamlar kendiliğinden doğru kalır.

**Bu aşamayı sırayla, alt adımlar halinde yap. Her alt adımdan sonra dur ve kullanıcının kontrol etmesini bekle.**

### 8.1 - Veri modeli ve kayıt
1. `models/match.dart`:
   ```dart
   class PlayerMatchStat {
     final String playerId;
     final String playerName;   // maç anındaki isim (geçmişte göstermek için)
     final String team;         // 'red' veya 'blue'
     final bool playedGoalkeeper;
     final int goals;           // saha oyuncusu
     final int assists;         // saha oyuncusu
     final int saves;           // kaleci
     final int goalsConceded;   // kaleci
   }

   class Match {
     final String id;
     final DateTime date;
     final int redScore;
     final int blueScore;
     final String redFormation;   // örn. "2-3-1"
     final String blueFormation;
     final List<PlayerMatchStat> stats;
   }
   ```
   - `toJson`, `fromJson` ve `copyWith` ekle. Eksik veya bozuk alanlarda varsayılan olarak 0 kullanılsın, uygulama çökmesin.
2. `services/match_storage.dart`: `loadMatches()`, `saveMatches(List<Match>)`. `shared_preferences`'ta `matches` anahtarı kullanılsın. Maçlar tarihe göre yeniden eskiye sıralı dönsün.
3. Test: JSON'a çevirip geri okuyunca değerlerin aynı kaldığını test et.

### 8.2 - İstatistik hesaplama (saf fonksiyonlar)
1. `services/stats_service.dart`:
   ```dart
   class PlayerCareer {
     final String playerId;
     int matches, wins, draws, losses;
     int goals, assists;                                // saha oyuncusu olarak
     int gkMatches, saves, goalsConceded, cleanSheets;  // kaleci olarak
     int get goalContributions => goals + assists;
   }
   PlayerCareer careerFor(String playerId, List<Match> matches);
   List<PlayerCareer> allCareers(List<Player> players, List<Match> matches);
   ```
   - Galibiyet, beraberlik ve mağlubiyet, oyuncunun takımının skoruna göre hesaplanır.
   - **Gol yemeden biten maç (clean sheet):** Oyuncu o maçta kaleciyse ve `goalsConceded == 0` ise sayılır.
   - `allCareers` sadece **şu an kayıtlı** oyuncular için sonuç döner. Silinmiş oyuncuların eski kayıtları toplamlara karışmaz.
2. `test/stats_service_test.dart` içinde şu durumları test et:
   - 3 maçlık örnek veride gol ve asist toplamları doğru çıkıyor.
   - Galibiyet, beraberlik ve mağlubiyet doğru sayılıyor.
   - Clean sheet sadece kalecide ve 0 gol yenen maçta sayılıyor.
   - Bir maç silinince toplamlar düşüyor.
   - Silinmiş bir oyuncu `allCareers` sonucunda yer almıyor.

### 8.3 - Maç kaydetme ekranı
1. Takımlar ekranının alt butonlarına **"Maçı Kaydet"** butonu ekle (`Icons.scoreboard`). Basınca `screens/match_record_screen.dart` açılsın. Bu ekrana şunlar gönderilsin: iki takımın oyuncuları, her takımın kalecisi (Aşama 6B'deki kaleci, kalecisi olmayan takımda kaleye konan oyuncu) ve dizilişler.
2. Ekran düzeni:
   - Üstte büyük bir skor tabelası: `Kırmızı 4 — 3 Mavi`. Skor **otomatik hesaplanır**: takımdaki oyuncuların gollerinin toplamı artı aşağıdaki "Kendi kalesine" sayısı.
   - Altında maç tarihi olsun. Varsayılan bugün, dokununca `showDatePicker` açılsın.
   - Ardından iki bölüm gelsin: **Kırmızı Takım** ve **Mavi Takım**. İsterlerse sekmeyle de ayrılabilir, telefonda hangisi daha rahatsa onu seç.
   - Her bölümde:
     - **Kaleci satırı** (sarı rozetle): **Kurtarış** ve **Yenen Gol** sayaçları. Yenen gol varsayılan olarak rakip takımın skoruna eşit olur ve skor değiştikçe kendini günceller. Kullanıcı elle değiştirirse otomatik güncelleme o maç için durur.
     - **Saha oyuncusu satırları:** İsim, ardından **Gol** ve **Asist** sayaçları.
     - Bölümün en altında **"Kendi kalesine (rakibe yazılır)"** sayacı olsun.
   - Sayaçlar `−` ve `+` butonları ve aradaki sayıdan oluşan küçük bir widget olsun (`widgets/counter.dart`). En düşük değer 0. Hızlı giriş için büyük dokunma alanı olsun (en az 40x40).
3. Doğrulama:
   - Bir takımın asist toplamı, o takımın oyuncularının gol toplamını geçemez. Geçerse asist `+` butonu pasif olsun ve kısa bir uyarı gösterilsin.
4. **Kaydet** butonu:
   - Skor 0-0 ise ve hiç istatistik girilmediyse "Boş maç kaydedilsin mi?" onayı sorulsun.
   - Kaydedilince `Match` oluşturulur ve `saveMatches` ile saklanır. "Maç kaydedildi" mesajı görünür ve önceki ekrana dönülür.
5. Kaydedilmeden geri tuşuna basılırsa ve veri girilmişse "Kaydedilmemiş değişiklikler kaybolacak" onayı sorulsun (`PopScope`).

### 8.4 - İstatistik sekmesi
1. `HomeShell` alt menüsüne üçüncü sekme ekle: **İstatistik** (`Icons.leaderboard`). Sekme her açıldığında veriler yeniden yüklensin.
2. Sekmenin üstünde `SegmentedButton` ile iki görünüm olsun: **Oyuncular** ve **Maçlar**.
3. **Oyuncular görünümü** (sıralama tablosu):
   - Üstte bir sıralama ölçütü seçilir (`ChoiceChip`): **Gol**, **Asist**, **Gol+Asist**, **Maç**, **Galibiyet**.
   - Liste: sıra numarası, isim, seçili ölçütün değeri büyük yazıyla, yanında küçük yazıyla "12 maç · 8G 2B 2M". İlk üç sırada altın, gümüş ve bronz renkli sıra rozeti olsun.
   - 0 maçı olan oyuncular listenin sonunda soluk renkte görünsün.
   - Listenin altında ayrı bir **Kaleciler** bölümü olsun. Kalecilik yapmış oyuncular listelenir: kaleci maç sayısı, kurtarış, yenen gol, gol yemeden biten maç ve maç başına yenen gol (bir ondalık basamak). Varsayılan sıralama kurtarışa göredir.
   - Hiç maç kaydı yoksa şu mesaj görünsün: "Henüz kayıtlı maç yok. Takımları kurup maç sonunda 'Maçı Kaydet'e bas."
4. **Maçlar görünümü** (geçmiş):
   - Her satırda tarih (örn. "31 Eki 2026, Cumartesi"), skor ve dizilişler görünür. Kazanan takımın skoru kalın yazılır.
   - Satıra dokununca **maç detayı** açılır: skor, iki takımın oyuncuları ve her birinin istatistikleri. Silinmiş oyuncular da maç anındaki isimleriyle görünür.
   - Detay ekranında **Düzenle** butonu olsun. Aynı kayıt ekranı mevcut verilerle açılır, kaydedince maç güncellenir. Böylece sonradan unutulan gol veya asist eklenebilir.
   - Detay ekranında **Sil** butonu da olsun (onay sorulur).
   - Tarih formatı için `flutter pub add intl` kullan ve Türkçe locale'i (`tr_TR`) ayarla.

### 8.5 - Oyuncu kartı ve silme davranışı
1. Oyuncular ekranındaki her satırın altına, maçı olan oyuncular için küçük bir özet ekle: `⚽ 12  🅰️ 5  🏟️ 9 maç`. Kalecilik yapmışsa `🧤 23 kurtarış` da eklenir.
2. Oyuncuya **uzun basınca** (normal dokunma düzenleme formunu açmaya devam eder) bir **oyuncu kartı** alt sayfası açılsın: büyük rozet, isim, yıldızlar ve kariyer istatistikleri (Maç, G-B-M, Gol, Asist, Gol+Asist). Kalecilik yaptıysa Kurtarış, Yenen gol ve Gol yemeden biten maç da gösterilir. Son 5 maçın sonucu küçük renkli dairelerle gösterilsin (G yeşil, B gri, M kırmızı).
3. **Oyuncu silme:**
   - Kaydırarak silerken, oyuncunun maç kaydı varsa önce şu onay sorulsun: "Ahmet'in 9 maçlık istatistikleri de silinecek. Emin misin?"
   - Silindikten sonra mevcut **Geri Al** SnackBar'ı çalışmaya devam etsin. Geri alınırsa istatistikler aynen geri gelir, çünkü toplamlar oyuncu ID'si üzerinden hesaplanıyor.
   - SnackBar geri alınmadan kapanırsa, o oyuncunun `PlayerMatchStat` kayıtları tüm maçlardan kaldırılsın. Maç skorları değişmez.
4. **Oyuncu düzenleme** (isim değişikliği) istatistikleri etkilemez, çünkü bağlantı ID üzerinden kuruluyor.

### 8.6 - Bitiş
1. Tüm ekranları koyu temada kontrol et.
2. README'ye maç kaydı ve istatistik özelliklerini ekle.
3. Release APK'yı yeniden üret ve commit at.

**Bitti sayılır:**
- Maç kaydedilebiliyor, düzenlenebiliyor ve silinebiliyor.
- Kariyer istatistikleri doğru toplanıyor.
- Uygulama kapatılıp açılınca her şey duruyor.
- Oyuncu silinince istatistikleri de gidiyor, geri al çalışıyor.
- `flutter analyze` ve `flutter test` temiz geçiyor.

---

## Aşama 9 - Modern tasarım yenilemesi ve forma numaraları

Şu anki görünüm varsayılan Material bileşenleriyle yapıldığı için eski ve sıradan duruyor. Bu aşamada uygulama modern, sportif ve akıcı animasyonlu bir görünüme kavuşacak. Hedef his: güncel bir spor veya fantezi lig uygulaması gibi. Koyu tema ön planda olacak, açık tema da düzgün çalışacak.

**Kurallar:**
- Bu aşamada uygulamanın **işlevini değiştirme**, sadece görünümü ve animasyonları değiştir. Tek işlevsel ekleme 9.3'teki forma numarası.
- Renkleri, yazı tiplerini ve köşe yuvarlaklıklarını **tek bir yerden** yönet. Ekran dosyalarına sabit renk kodu (`Color(0xFF...)`) yazma, temadan oku.
- Alt adımları sırayla yap. Her alt adımdan sonra `flutter analyze` ve `flutter test` çalıştır, temizse ayrı commit at.

### 9.1 - Tasarım sistemi (tema)
1. Paketler: `flutter pub add google_fonts flutter_animate animations`
2. `lib/theme/app_colors.dart` içinde renkleri `ThemeExtension` olarak tanımla:

   | Token | Koyu tema | Açık tema | Kullanım |
   |---|---|---|---|
   | background | `#0D1310` | `#F3F6F4` | Ekran zemini |
   | surface | `#161F1A` | `#FFFFFF` | Kartlar |
   | surfaceHigh | `#1F2A24` | `#E9EFEB` | Kart içi alanlar, sayaçlar |
   | outline | beyaz %7 | siyah %8 | İnce kart kenarlığı |
   | accent | `#2EE59D` | `#12B76A` | Ana buton, seçili sekme, vurgular |
   | onAccent | `#04130C` | `#FFFFFF` | Ana buton yazısı |
   | textPrimary | `#F2F5F3` | `#0D1310` | Ana metin |
   | textMuted | `#8A9A91` | `#5E6B64` | İkincil metin, `#10` numaraları |
   | red | `#FF4D5A` | `#E5384A` | Kırmızı takım |
   | blue | `#3D8BFF` | `#2563EB` | Mavi takım |
   | gold | `#FFC83D` | `#E0A800` | Kaleci, 1. sıra |
   | silver / bronze | `#C9D1D9` / `#D08B54` | aynı | 2. ve 3. sıra rozetleri |

3. `lib/theme/app_theme.dart` içinde `ThemeData light()` ve `ThemeData dark()` tanımla:
   - **Yazı tipleri:** Başlıklar, skorlar, sayılar ve buton yazıları için **Barlow Condensed** (kalın, 600–800). Gövde metinleri için **Inter**. Her ikisi de `google_fonts` ile yüklenecek. Sayılarda `FontFeature.tabularFigures()` kullan ki skorlar değişirken yazı titremesin.
   - **Köşe yuvarlaklığı:** Kartlar 20, butonlar 16, chip ve rozetler tam yuvarlak.
   - **Kartlar:** Gölge yok. `surface` zemin ve 1px `outline` kenarlık kullan.
   - **Ana buton** (`FilledButton`): Yükseklik 56, tam genişlik, `accent` zemin, büyük harf ve Barlow Condensed yazı, hafif harf aralığı.
   - **İkincil buton:** `surfaceHigh` zemin, `textPrimary` yazı.
   - **NavigationBar:** `surface` zemin, seçili sekmede `accent` renkli ve hap şeklinde bir gösterge.
   - **AppBar:** Zeminle aynı renkte olsun, gölgesiz. Başlık sola hizalı, büyük (28) ve Barlow Condensed ile yazılsın.
   - **Giriş alanları:** Dolgulu (`filled`), `surfaceHigh` zemin, kenarlıksız, 14 köşe yuvarlaklığı. Odaklanınca `accent` renginde ince bir kenarlık çıksın.
   - **SnackBar:** Yüzen (`floating`), 14 köşe yuvarlaklığı.
   - **Sayfa geçişleri:** `animations` paketinin `SharedAxisPageTransitionsBuilder`'ı ile (yatay eksen) yapılsın.
4. `main.dart`'ta varsayılan tema koyu olsun. Sistem temasını takip etmeye devam etsin, ama telefon açık temadaysa da uygulama düzgün görünsün.

### 9.2 - Ortak bileşenler (`lib/widgets/`)
1. `app_card.dart`: Standart kart. Temadaki renkleri, kenarlığı ve köşe yuvarlaklığını kullanır, iç boşluğu 16.
2. `press_scale.dart`: Basıldığında içeriği 0.96'ya küçültüp bırakınca geri büyüten sarmalayıcı (120 ms). Tüm ana butonlarda ve kartlarda kullanılacak.
3. `primary_button.dart`: Ana buton. `PressScale` içinde olur, isteğe bağlı ikon ve **yükleniyor** durumu alır (yazının yerine küçük bir dönen gösterge).
4. `number_tag.dart`: Forma numarası etiketi. `#10` şeklinde yazar, Barlow Condensed ve `textMuted` renk kullanır. Boyutu yanındaki metne göre ayarlanabilir.
5. `player_avatar.dart`: Yuvarlak avatar. İçinde baş harfler yazar. Zemin rengi isimden üretilen sabit bir renk tonu olsun (her oyuncunun hep aynı rengi olur, palet `accent`, `blue`, `gold`, `red` ve iki nötr tondan seçilir). Kaleciyse sağ altında küçük bir 🧤 rozeti çıkar.
6. `empty_state.dart`: Büyük yuvarlak bir zemin içinde ikon, başlık, açıklama ve isteğe bağlı bir buton. Tüm boş liste ekranlarında bu kullanılacak.
7. `section_header.dart`: Küçük, büyük harfli, `textMuted` renkli ve harf aralıklı bölüm başlığı. Örneğin "KALECİLER".
8. Aşama 8'deki `counter.dart`'ı yenile: `surfaceHigh` zeminli hap şeklinde olsun. `−` ve `+` butonları yuvarlak olsun, sayı değişince `AnimatedSwitcher` ile yukarı veya aşağı kayarak değişsin. Her basışta `HapticFeedback.selectionClick()` çağrılsın.

### 9.3 - Kalıcı forma numarası (`#10`)
1. `Player` modeline `int number` alanı ekle (1–99).
   - `fromJson`'da numara yoksa bu durum ele alınsın: Uygulama açılırken numarası olmayan oyunculara otomatik numara verilip kaydedilsin. Kalecilere boşsa 1 verilsin, diğerlerine 2'den başlayarak boş numaralar sırayla verilsin.
2. Oyuncu formuna **Forma No** alanı ekle (sadece sayı girilebilir, 1–99). Yeni oyuncuda varsayılan değer, kullanılmayan en küçük numaradır. Başka bir oyuncu aynı numarayı kullanıyorsa uyarı göster: "#10 Ahmet'te var." Ama kaydetmeyi engelleme, halı sahada aynı numara olabilir.
3. **Numara her yerde ismin yanında görünsün:** `Ahmet #10` şeklinde, numara `NumberTag` ile ve soluk renkte. Gösterilecek yerler:
   - Oyuncular listesi
   - Maç Kur listesi
   - Takım detay sekmelerindeki oyuncu alt sayfası
   - Maç kayıt ekranı
   - İstatistik tabloları
   - Maç detayı
   - Oyuncu kartı
   - Metin paylaşımı (`- Ahmet #10`)
4. **Saha rozetleri (6B):** Numara modunda rozetin içinde oyuncunun kendi forma numarası yazar. Aynı takımda iki oyuncunun numarası çakışırsa ikincisine o maç için geçici olarak boş bir numara verilir ve rozetin köşesinde küçük bir nokta işareti çıkar. Maç içi numara düzenleme özelliği aynen kalır.
5. Testler:
   - Eski formatta (numarasız) kayıtlı oyuncuların otomatik numara aldığını test et.
   - Aynı takımdaki numara çakışmasının çözüldüğünü test et.

### 9.4 - Ekranların yenilenmesi
1. **Oyuncular:**
   - Büyük başlık "Oyuncular" ve yanında soluk renkle sayı.
   - Altında bir arama alanı (isimle filtreleme).
   - Liste satırları `AppCard` olsun, aralarında 8 piksel boşluk bıraksın. Solda `PlayerAvatar`, ortada `Ahmet #10`, altında yıldızlar ve Aşama 8'deki istatistik özeti, sağda kaleci etiketi.
   - FAB, `accent` renkli ve geniş (`FloatingActionButton.extended`) olsun: "Oyuncu Ekle". Liste kaydırılınca sadece ikona küçülsün.
2. **Oyuncu formu (alt sayfa):**
   - Üstte tutamaç çizgisi olsun.
   - Büyük bir `PlayerAvatar` önizlemesi isim yazıldıkça canlı güncellensin.
   - Altında isim ve Forma No alanları yan yana dursun (isim geniş, numara dar).
   - Yıldızlar büyük olsun. Seçilen yıldız kısa bir "pop" animasyonu yapsın (ölçek 1.0 → 1.3 → 1.0).
   - Kaleci seçimi bir anahtar yerine iki seçenekli `SegmentedButton` olsun: "Saha Oyuncusu" ve "Kaleci".
3. **Maç Kur:**
   - Seçilebilir oyuncu kartları 2 sütunlu ızgara (grid) olsun. Seçili kartın kenarlığı `accent` renginde olsun, sağ üstünde bir onay işareti çıksın ve kart hafifçe büyüsün.
   - Üstte "12 oyuncu · 6v6" bilgisi olsun. Tek sayıda oyuncu seçiliyse "7v6" yazsın.
   - Alttaki sabit "Takımları Kur" butonu basıldığında yaklaşık 700 ms boyunca "Dengeleniyor…" yazsın ve dönen bir top ikonu göstersin. Ardından Takımlar ekranına geçilsin. Algoritma anlık çalışıyor, bu bekleme sadece görsel bir his yaratmak için.
4. **Takımlar (saha):**
   - Skor tabelası şeridi karta dönüşsün: Sol tarafta kırmızı, sağ tarafta mavi takım. Takım adı, diziliş ve toplam puan büyük yazılsın.
   - Toplam puanlar ekran açıldığında ve yeniden karıştırıldığında 0'dan sayarak artsın (`TweenAnimationBuilder`, 600 ms).
   - Rozetlerin gölgesi yumuşak olsun, tasarımın geri kalanıyla uyumlu.
   - "Yeniden Karıştır" butonuna basılınca ikon 360° dönsün ve `HapticFeedback.mediumImpact()` çalışsın.
5. **Maç kayıt ekranı:**
   - Üstte büyük bir skor yazısı (64 punto, Barlow Condensed). Gol eklendiğinde skor rakamı kısa bir ölçek animasyonu yapsın.
   - Kaleci satırları `gold` renginde ince bir kenarlıkla ayrılsın.
6. **İstatistik:**
   - Oyuncular görünümünde ilk 3 oyuncu **kürsü (podyum)** şeklinde gösterilsin: ortada 1. (en yüksek), solda 2., sağda 3. Rozet renkleri altın, gümüş ve bronz olsun.
   - Geri kalanlar normal liste olarak devam etsin.
   - Maçlar görünümünde her satır bir kart olsun: Solda tarih kutusu (gün büyük, ay küçük), ortada skor. Kazanan takımın rengi skorun yanında küçük bir şerit olarak görünsün.
7. **Boş ekranlar:** Tamamı `EmptyState` bileşenini kullansın.

### 9.5 - Animasyonlar
1. **Liste girişleri:** Listeler ilk yüklendiğinde satırlar sırayla belirsin (`flutter_animate`: `fadeIn` ve 12 piksel `slideY`, satırlar arası 35 ms gecikme, en fazla ilk 12 satıra uygulansın).
2. **Sekme geçişleri:** Alt menüde sekme değişince içerik `FadeThroughTransition` ile değişsin.
3. **Oyuncu kartı:** İstatistik listesinden açılan oyuncu kartı `OpenContainer` ile (kart büyüyerek tam ekrana açılır şekilde) açılsın.
4. **Silme:** Kaydırarak silmede arka planda kırmızı zemin üzerinde bir çöp kutusu ikonu görünsün. İkon, kaydırma ilerledikçe büyüsün.
5. **Erişilebilirlik:** `MediaQuery.of(context).disableAnimations` açıksa (telefonda animasyonlar kapalıysa) tüm dekoratif animasyonlar atlansın.
6. Animasyon süreleri 150–400 ms arasında kalsın. Uygulama hızlı hissettirmeli, yavaş değil.

### 9.6 - Kontrol ve teslim
1. Her ekranı **koyu ve açık temada**, ayrıca **küçük ekranda** kontrol et (emülatörde 360x640 boyutunda).
2. Uzun isim (20 karakter) ve iki basamaklı numara (`#99`) ile hiçbir satırın taşmadığını kontrol et.
3. README'yi güncelle. Ekran görüntüleri bölümünü yeni tasarıma göre yenilemesi için kullanıcıya hatırlat.
4. Release APK'yı yeniden üret ve commit at.

**Bitti sayılır:**
- Tüm ekranlar yeni tasarım sistemini kullanıyor.
- Kodda sabit renk kodu kalmadı.
- Forma numaraları her yerde görünüyor ve eski kayıtlar sorunsuz taşındı.
- Animasyonlar akıcı çalışıyor.
- `flutter analyze` ve `flutter test` temiz geçiyor.

---

## Aşama 10 - Kod incelemesi düzeltmeleri ve iyileştirmeler

Bir kod incelemesinde bulunan hatalar ve öneriler. Uygulamanın görünen adı artık **KickOff**. *(Paket adı Aşama 11.0'da değiştirildi.)*

**Kurallar:** Önce 10.1'deki hataları düzelt. Her maddeden sonra `flutter analyze` ve `flutter test` çalıştır, temizse ayrı commit at. Her hata için önce hatayı gösteren bir test yaz, sonra düzelt.

### 10.1 - Hatalar (öncelikli)

1. **Silinen oyuncunun golleri, maç düzenlenince "kendi kalesine" gol olarak görünüyor.**
   - Oyuncu silindiğinde maçlardan `PlayerMatchStat` kayıtlarını **artık silme**. `MatchStorage.removePlayerStats` fonksiyonunu ve onu çağıran SnackBar/`dispose` mantığını tamamen kaldır. Kariyer toplamlarında silinmiş oyuncular zaten görünmüyor, çünkü `allCareers` sadece kayıtlı oyuncuları hesaplıyor. Böylece maç geçmişi de doğru kalır. *(Bu madde Aşama 8.5.3'ün yerini alır.)*
   - Maç detayında ve düzenleme ekranında silinmiş oyuncular, maç anındaki isimleriyle ve soluk renkte "(silindi)" etiketiyle görünsün. Düzenleme ekranında silinmiş oyuncuların sayaçları kilitli olsun.
   - `Match` modeline `redOwnGoals` ve `blueOwnGoals` alanlarını ekle. Kendi kalesine goller artık hesaplanmasın, doğrudan saklansın. Eski kayıtları taşıma: Değer yoksa `skor − oyuncu golleri toplamı` olarak hesapla (0'dan küçükse 0 al) ve bir kez kaydet.
   - Oyuncu silme onay mesajını şöyle güncelle: "Oyuncu listeden ve istatistik tablolarından kaldırılacak. Maç geçmişinde ismi görünmeye devam edecek."
   - Test: Golü olan bir oyuncu silindikten sonra maç düzenleme ekranı açılınca kendi kalesine gol sayısının değişmediğini test et.

2. **Sahada kaleci değiştirilemiyor.**
   - Takım detay sekmesinde rozete dokununca açılan alt sayfaya **"Bu maçta kaleci yap"** butonu ekle. Basınca `Lineup.goalkeeper` o oyuncu olur. Eski kalecinin rozeti normal renge döner, yeni kalecinin rozeti sarı olur ve kale konumuna kayar. Eski kaleci de yeni kalecinin eski yerine geçer.
   - Kaleci rozeti başka bir oyuncunun üstüne sürüklenip bırakılırsa (yer değiştirme), kalecilik de yer değiştirsin: kalede kim duruyorsa o kaleci olur.
   - "Maçı Kaydet" ekranı her zaman güncel kaleciyi kullansın.
   - Test: Kaleci değiştirildikten sonra `Lineup.goalkeeper`'ın yeni oyuncu olduğunu test et.

3. **Türkçe harf karşılaştırma ve sıralama hataları.**
   - `utils/turkish.dart` içinde şunları topla: `turkishLowerCase`, `turkishUpperCase` ve `int turkishCompare(String a, String b)`. Sıralama `a b c ç d e f g ğ h ı i j k l m n o ö p r s ş t u ü v y z` harf sırasına göre yapılsın.
   - Projede `.toLowerCase()`, `.toUpperCase()` ve `compareTo` ile isim karşılaştırılan tüm yerleri bul ve bu fonksiyonlarla değiştir (oyuncu sıralama, Maç Kur listesi, aynı isim kontrolü, arama).
   - Test: Aynı isim kontrolünde "İsmail" ile "ismail"in eşleştiğini, "Çağrı"nın "Cem"den sonra ve "Deniz"den önce sıralandığını test et.

4. **Aynı maç iki kez kaydedilebiliyor.**
   - `TeamsScreen`, kaydedilen maçı tutsun (`Navigator.push<Match>` ile dönen sonuç). Maç kaydedildikten sonra buton **"Maçı Düzenle"** olsun ve aynı maçı düzenleme modunda açsın.
   - "Yeniden Karıştır" yapılınca bu bağlantı sıfırlansın, buton tekrar "Maçı Kaydet" olsun.

5. **PlayerStorage'da eşzamanlı yazma koruması yok.**
   - `MatchStorage`'daki `_queue` mekanizmasının aynısını `PlayerStorage`'a da ekle. Mümkünse ortak bir yardımcıya taşı ki iki yerde aynı kod durmasın.

6. **Türkçe ek hataları (Kemal'ın, Alp'ın gibi).**
   - `withGenitive` ve `withLocative` fonksiyonlarını tamamen kaldır. Tüm mesajları ek gerektirmeyecek şekilde yeniden yaz. Örneğin "#10 numara zaten Kemal tarafından kullanılıyor" ya da "Kemal · 9 maç". Böylece hiçbir isimde yanlış ek çıkmaz.

### 10.2 - Tasarım tutarlılığı
1. Maç içi forma numarası alt sayfası (`_JerseyNumberSheet`) uygulamanın geri kalanıyla aynı stilde olsun: temanın dolgulu giriş alanı kullanılsın, `OutlineInputBorder` kaldırılsın, `prefixText: '#'` ve `autofocus: true` eklensin.
2. İstatistik kürsüsündeki ilk 3 oyuncuya dokununca da oyuncu kartı açılsın (`OpenContainer`, diğer satırlarla aynı şekilde).
3. Uygulama adı her yerde **KickOff** olsun: `AndroidManifest` etiketi, paylaşım metni ("KickOff ile oluşturuldu"), README ve PLAN.md başlığı.

### 10.3 - Yeni özellikler
1. **Takımlar arası oyuncu takası:** Maç sekmesinde, bir oyuncunun alt sayfasına **"Takas et"** butonu ekle. Basınca diğer takımın oyuncuları listelenir, birine dokununca iki oyuncu takım değiştirir. Toplam puanlar ve puan farkı animasyonlu olarak güncellenir. Oyuncular, diğer takımda takas ettikleri kişinin saha konumuna geçer. Kaleci kaleciyle takas edilirse kalecilik de geçer.
2. **Maç Kur'da arama ve hızlı seçim:**
   - Üste bir arama alanı ekle (`turkishLowerCase` ile filtreleme).
   - **"Son maçın kadrosu"** butonu ekle. Basınca son kaydedilen maçta oynayan ve hâlâ kayıtlı olan oyuncular seçilir. Hiç maç kaydı yoksa buton görünmesin.
3. **Fontları uygulamaya göm:**
   - Barlow Condensed (600, 700, 800) ve Inter (400, 500, 600) dosyalarını `assets/fonts/` klasörüne koy ve `pubspec.yaml`'da tanımla. Fontlar Google Fonts'tan indirilecek, ikisi de OFL lisanslı.
   - `google_fonts` paketini kaldır.
   - Uygulama başka bir yerde internet kullanmıyorsa `AndroidManifest.xml`'deki **INTERNET** iznini release yapılandırmasından kaldır (debug için gerekiyorsa `debug` manifestinde kalsın).
   - Font dosyalarını indiremezsen dur ve kullanıcıdan indirmesini iste.
4. **Yedekleme (dışa ve içe aktarma):**
   - İstatistik sekmesinin sağ üstüne bir menü ekle: **"Yedeği Dışa Aktar"** ve **"Yedekten Geri Yükle"**.
   - Dışa aktarma: Tüm oyuncular ve maçlar tek bir JSON dosyası olarak (`kickoff_yedek_2026-10-31.json`) `share_plus` ile paylaşılır. JSON'da `version: 1` alanı olsun.
   - İçe aktarma: `file_picker` paketiyle bir JSON dosyası seçilir. Dosya doğrulanır, ardından "Mevcut tüm veriler silinip yedekteki veriler yüklenecek" onayı sorulur ve veriler yüklenir. Bozuk veya yanlış bir dosya seçilirse uygulama çökmez, anlaşılır bir hata mesajı gösterilir.
   - Test: Dışa aktarılan veri içe aktarılınca oyuncuların ve maçların birebir aynı geldiğini test et.

### 10.4 - Widget testleri
`testWidgets` ile şu testleri ekle:
1. Maç kayıt ekranında, takımın gol toplamı kadar asist girildiğinde asist `+` butonunun pasif olduğunu test et.
2. Oyuncu formunda boş isimle kaydetmeye çalışınca hata göründüğünü test et.
3. Oyuncu formunda aynı isimle kaydetmeye çalışınca uyarı göründüğünü test et (büyük/küçük harf ve Türkçe karakter farkıyla da).
4. Kaleci değiştirildikten sonra kayıt ekranında yeni kalecinin kurtarış sayaçlarını gösterdiğini test et.

### 10.5 - Bitiş
1. README'yi güncelle. Ekran görüntüleri bölümünün hâlâ boş olduğunu kullanıcıya hatırlat.
2. Release APK'yı yeniden üret ve commit at.

**Bitti sayılır:** 10.1'deki tüm hatalar testleriyle birlikte düzeltildi, 10.2 ve 10.3 çalışıyor, `flutter analyze` ve `flutter test` temiz geçiyor.

---

## Aşama 11 - Tam KickOff geçişi, örnek kadro ve ikinci inceleme düzeltmeleri

**Kurallar:** Alt adımları sırayla yap. Her alt adımdan sonra `flutter analyze` ve `flutter test` çalıştır, temizse ayrı commit at. Hatalar için önce hatayı gösteren testi yaz, sonra düzelt.

### 11.0 - Adı her yerde KickOff yap (paket adı dahil)
Kullanıcı onay verdi: Mevcut veriler geçici, kaybolmalarında sorun yok. Bu yüzden eski verileri taşımak için **kod yazma**.

1. `pubspec.yaml`'da `name: denk` değerini `name: kickoff` yap. Projedeki tüm `package:denk/` importlarını (`lib/` ve `test/`) `package:kickoff/` ile değiştir.
2. Android'de:
   - `android/app/build.gradle(.kts)` içindeki `namespace` ve `applicationId` değerlerini `com.kickoff.app` yap.
   - `MainActivity.kt` dosyasını yeni paket klasörüne taşı (`android/app/src/main/kotlin/com/kickoff/app/`), içindeki `package` satırını güncelle ve eski boş klasörleri sil.
   - `AndroidManifest.xml`'de `android:label="KickOff"` olduğundan emin ol.
3. Projede büyük/küçük harf duyarsız olarak `denk` ara (`git grep -i denk`). **Uygulamanın adı** olarak geçen her yeri KickOff veya kickoff yap: kod, yorumlar, testler, README, PLAN.md ve paylaşım metinleri.
   - **Dikkat:** Türkçe "denk" kelimesi "eşit" anlamında kullanılıyorsa (örneğin "Tam denk!" ya da "dengeleme") onlara **dokunma**. Sadece uygulama adı olan yerler değişecek.
4. Eski veri taşıma kodlarını (numarasız oyunculara numara verme, `ownGoals` hesaplama gibi) bozmadan bırak. Zararları yok, yeni kurulumda zaten çalışmayacaklar.
5. `flutter clean`, ardından `flutter pub get` çalıştır ve uygulamayı telefonda çalıştırarak açıldığını doğrula.
6. Kullanıcıya şunu söyle: "`applicationId` değiştiği için telefonda yeni bir uygulama olarak kuruldu. Eski 'Denk' uygulamasını telefondan kaldırabilirsin (`adb uninstall com.denk.denk`)." İstersen bu komutu kendin de çalıştırabilirsin.

### 11.1 - Örnek kadro (14 oyuncu: 2 kaleci, 12 saha oyuncusu)
1. `lib/data/sample_players.dart` dosyasında şu listeyi tanımla. İsimlerde Türkçe karakterler bilerek var, sıralama ve arama testi için:

   | İsim | No | Puan | Kaleci |
   |---|---|---|---|
   | Emre Yıldız | 1 | 4 | ✓ |
   | Burak Aydın | 23 | 3 | ✓ |
   | Mert Kaya | 10 | 5 | |
   | Can Öztürk | 7 | 5 | |
   | Oğuz Şahin | 9 | 4 | |
   | İsmail Çakır | 8 | 4 | |
   | Kerem Arslan | 11 | 4 | |
   | Şükrü Doğan | 6 | 3 | |
   | Ahmet Koç | 4 | 3 | |
   | Çağrı Kurt | 5 | 3 | |
   | Yusuf Polat | 14 | 2 | |
   | Gökhan Erdem | 3 | 2 | |
   | Ümit Aksoy | 17 | 2 | |
   | Barış Özdemir | 2 | 1 | |

2. Oyuncular ekranında:
   - Boş liste ekranındaki `EmptyState`'e ikinci bir buton ekle: **"Örnek Kadroyu Yükle (14 oyuncu)"**.
   - AppBar'a bir taşma menüsü (⋮) ekle, içinde **"Örnek oyuncuları ekle"** seçeneği olsun. Bu seçenek liste doluyken de çalışır, ama sadece listede **aynı isimde** (`turkishCompare` ile) oyuncu olmayanları ekler.
   - Eklemeden sonra bir SnackBar göster: "14 örnek oyuncu eklendi" (ya da eklenen sayı). İsimlerin tamamı zaten varsa "Örnek oyuncuların hepsi zaten listede" yazsın.
3. Test:
   - Listede 2 kaleci ve 12 saha oyuncusu olduğunu test et.
   - Numaraların ve isimlerin tekil olduğunu test et.
   - İkinci kez eklemeye çalışınca hiçbir oyuncunun tekrar eklenmediğini test et.
4. Bu aşama bittiğinde uygulamayı telefonda çalıştır. Kullanıcıya şunu söyle: "Oyuncular sekmesinde 'Örnek Kadroyu Yükle' butonuna basarak deneyebilirsin."

### 11.2 - Hatalar
1. **Maç kaydedildikten sonra yapılan kadro değişiklikleri maç kaydına yansımıyor.**
   - **Diziliş değişikliği:** `_savedMatch` varsa yeni diziliş kayıtlı maça da yazılsın ve sessizce kaydedilsin.
   - **Forma numarası değişikliği:** `Match` içinde saklanmadığı için bir şey yapmaya gerek yok.
   - **Takas veya kaleci değişikliği:** `_savedMatch` varsa önce şu onay sorulsun: "Bu maç kaydedildi. Kadroyu değiştirirsen maç kaydını da güncellemen gerekecek." Onaylanırsa değişiklik uygulanır ve "Maçı Düzenle" butonunun üzerinde küçük turuncu bir nokta görünür (kayıtla kadro farklı demek).
   - **"Maçı Düzenle"** her zaman **güncel kadroyla** açılsın. Kayıtlı istatistikler oyuncu ID'sine göre eşleşsin:
     - Takım değiştiren oyuncunun golleri ve asistleri onunla birlikte yeni takımına geçer.
     - Rolü değişen oyuncunun (kaleciden sahaya ya da sahadan kaleye) eski rolüne ait sayaçları sıfırlanır. Ekranın üstünde bilgi şeridi görünür: "Kaleci değiştiği için Emre Yıldız'ın kurtarış sayıları sıfırlandı." *(Mesajda isimden sonra ek kullanma, kural 10.1.6. Örneğin "Kaleci değişti: Emre Yıldız · kurtarışlar sıfırlandı" yaz.)*
     - Kaydet'e basılınca maç güncellenir ve turuncu nokta kaybolur.
   - Test: Kayıttan sonra takas yapılıp düzenleme ekranı açılınca, takas edilen oyuncunun gollerinin yeni takımın skoruna geçtiğini test et.

2. **Paylaşım metninde kaleci yanlış gösteriliyor.**
   - `buildShareText`, kaleci bilgisini oyuncunun kalıcı `isGoalkeeper` alanından değil, **o maçın aktif kadrosundan** almalı (`Lineup.goalkeeper`). Fonksiyon, iki takımın güncel oyuncu listesini ve kalecilerini parametre olarak alsın.
   - 🧤 sadece o maçın kalecisinin yanında çıksın. Kaleci listenin en üstünde olsun, diğerleri forma numarasına göre sıralansın.
   - Görsel paylaşımdaki rozetler zaten sahadan alındığı için doğru. Yine de kontrol et.
   - Test: Yedek kaleci, "Bu maçta kaleci yap" ile seçilen kaleci ve takas edilen kaleci için doğru oyuncunun yanında 🧤 çıktığını test et.

3. **Yedekleme sağlamlığı.**
   - `Backup.parse` oyuncu ID'lerinin ve maç ID'lerinin tekil olduğunu doğrulasın. Çakışma varsa "Yedek dosyası bozuk: aynı kimliğe sahip birden fazla kayıt var" hatası versin.
   - Dosya seçicide sadece JSON dosyaları görünsün (`type: FileType.custom`, `allowedExtensions: ['json']`).
   - Hiç oyuncu ve maç yokken dışa aktarma seçilirse paylaşım açılmasın, "Henüz yedeklenecek veri yok" mesajı gösterilsin.
   - Test: Mükerrer ID'li bir JSON'un reddedildiğini test et.

### 11.3 - Arayüz iyileştirmeleri
1. **Aramayı temizle butonu:** Oyuncular ve Maç Kur ekranlarındaki arama alanlarında, metin varken sağda bir ✕ butonu (`Icons.close_rounded`) görünsün. Basınca arama temizlensin ve klavye kapansın.
2. **Font ağırlıkları:** Kodda kullanılan tüm `FontWeight` değerlerini `pubspec.yaml`'da tanımlı olanlarla karşılaştır (Barlow Condensed: 600, 700, 800; Inter: 400, 500, 600). Tanımlı olmayan ağırlıkları en yakın tanımlı değere çevir. Örneğin maç kartında `w400` yerine `w600` kullan. Yeni font dosyası ekleme.
3. **Silinmiş oyuncuyu eski istatistikleriyle geri getirme:**
   - Yeni oyuncu kaydedilirken, maç geçmişinde **aynı isimde** (`turkishCompare`) ve ID'si artık kayıtlı oyuncular arasında olmayan bir oyuncu varsa bir seçim penceresi açılsın: "Geçmiş maçlarda bu isimde silinmiş bir oyuncu var (9 maç). Eski istatistikleriyle birleştirilsin mi?" İki buton olsun: **"Birleştir"** ve **"Yeni oyuncu olarak ekle"**.
   - **Birleştir** seçilirse yeni oyuncu eski ID ile kaydedilir. Böylece istatistikleri ve maç geçmişi kendiliğinden geri gelir.
   - Aynı isimde birden fazla silinmiş ID varsa en çok maçı olan seçilir.
   - Bu kontrolü saf bir fonksiyon olarak yaz: `String? findDeletedPlayerId(String name, List<Player> players, List<Match> matches)`. Bunun için test yaz.
   - Düzenleme modunda (mevcut oyuncunun ismini değiştirirken) bu pencere çıkmasın.

### 11.4 - README ekran görüntüleri ve teslim
1. `docs/screenshots/` klasörünü oluştur.
2. Telefon bağlıyken örnek kadroyu yükle ve kullanıcıyla birlikte ekran görüntüsü al. Kullanıcıdan sırayla her ekrana geçmesini iste. Kullanıcı "hazır" deyince şu komutla görüntüyü al:
   `adb exec-out screencap -p > docs/screenshots/<isim>.png`
   Alınacak ekranlar:
   - `01_oyuncular.png`
   - `02_mac_kur.png`
   - `03_saha_mac.png`
   - `04_saha_takim.png`
   - `05_mac_kayit.png`
   - `06_istatistik.png`
   - `07_oyuncu_karti.png`
   - `08_acik_tema.png` (açık temada herhangi bir ekran)
3. README'deki yorum satırını kaldır. Yerine ekran görüntülerini 2'li veya 3'lü tablo halinde, küçük boyutta (`width="250"`) ekle ve her birinin altına kısa bir açıklama yaz.
4. README'nin tamamını son durumu yansıtacak şekilde gözden geçir: özellikler, algoritma açıklaması, kullanılan paketler, kurulum.
5. Release APK'yı üret. Dosya adını `kickoff-v1.0.apk` olarak `build/` dışında bir `release/` klasörüne kopyala ve bu klasörü `.gitignore`'a ekle. Ardından son commit'i at.

**Bitti sayılır:**
- `git grep -i denk` sadece "eşit" anlamındaki Türkçe kelimeleri buluyor.
- Uygulama telefonda "KickOff" adıyla temiz kuruluyor.
- Örnek kadro yükleniyor.
- 11.2'deki hatalar testleriyle birlikte düzeltildi.
- README'de ekran görüntüleri var.
- `flutter analyze` ve `flutter test` temiz geçiyor.

---

## Aşama 12 - Son düzeltmeler ve yedek sağlamlığı (tamamlandı)

Plan dışı, kullanıcının sohbette verdiği maddeler. Her biri ayrı commit.

- **12.1** Kayıttan sonra forma numarası değişince kayıtlı maç sessizce güncellenir.
- **12.2** Örnek oyuncunun numarası listede kullanılıyorsa 1–99 arasındaki ilk boş numarayı alır.
- **12.3** Proje yalnızca Android'i hedefler (diğer platform klasörleri yok); README buna göre.
- **12.4** Uygulama dikey moda kilitli (`SystemChrome` ve AndroidManifest).
- **12.5** `flutter_native_splash` ile açılış ekranı: arka plan `#0D1310`, ortada `assets/icon_foreground.png`; Android 12 ve üzeri ayarları dahil. Paket manifesti yeniden yazdığı için dikey kilit `android_screen_orientation` ile de verilir.
- **12.6** `Backup.parse` kuralları: isimler tek satır, kontrol karaktersiz, en fazla 50 karakter; dizilişler en fazla 20 karakter; aynı isim ve aynı maçta aynı `playerId` tekrar etmez; `playerId`/`playerName` boş olmaz; sayılar 0–999. Her kural kendi hata mesajıyla.
- **12.7** Yedek `Isolate.run` ile arka planda ayrıştırılır; `restoreBackup` atomiktir (yazma yarıda kalırsa eski veri geri yazılır).
- **12.8** `android:allowBackup="true"`; `dataExtractionRules` (Android 12+) ve `fullBackupContent` (öncesi) yalnızca `FlutterSharedPreferences.xml` dosyasını içerir.
- **12.9** Dışa aktarmadan önce geçici klasördeki eski `kickoff_yedek_*.json` dosyaları silinir.
- **12.10** Kullanılmayan `cupertino_icons` kaldırıldı.
- **12.11** `key.properties`, `*.jks`, `*.keystore` kök `.gitignore`'da.

## Aşama 13 - Üçüncü inceleme: hatalar ve iyileştirmeler (tamamlandı)

Kod incelemesinde bulunanlar. Hatalar için önce hatayı gösteren test yazıldı.

- **13.1** "Takımları Kur" beklemesinde seçim değişince buton takılı kalıyordu: butona basıldığı andaki kadro kurulur, bekleme sırasında seçim değiştirilemez.
- **13.2** Bozuk tek oyuncu kaydı tüm listeyi boş gösteriyordu: bozuk kayıt atlanır, ham hali `players_corrupt` / `matches_corrupt` anahtarında saklanır.
- **13.3** Numarası 0 olan oyuncu okunurken #1 oluyordu: 0 "henüz verilmemiş" sayılır, yüklenirken boş numara verilir.
- **13.4** Kurulan takımlar kalıcı saklanır (`LineupStorage`, anahtar `lineup`). Maç Kur'da "Kurulu takımlar var" şeridi; maç kaydedilip çıkılınca silinir; yeniden kurmadan önce onay.
- **13.5** Maç Kur seçimi `HomeShell`'de tutulur, sekme değişince kaybolmaz.
- **13.6** Kayıt yazılamayınca (`StorageWriteException`) kullanıcıya mesaj (`trySave`); liste kayıttaki haline döner.
- **13.7** Dengeleme artık her zaman en küçük puan farkını bulur (dinamik programlama). **Bu, Aşama 4'teki açgözlü algoritmanın yerini aldı;** kurallar (takım boyutları, en iyi iki kalecinin ayrılması) aynı.
- **13.8** Hangi takımın Kırmızı olacağı rastgele: fazla oyuncu ve tek kaleci hep Kırmızı'ya gitmez.
- **13.9** `main()` ve açık tema testleri.
- **13.10** Sürüm `1.1.0+2`; README güncellendi.

**Açık kalanlar:** Release APK hâlâ debug anahtarıyla imzalanıyor; kalıcı imza anahtarını kullanıcı ekleyecek.

---

## Ekstra (yalnızca kullanıcı isterse, zaman kalırsa)

Bu bölümü kullanıcı açıkça istemedikçe **yapma**.

- **E1 - İstatistik destekli dengeleme:** Takım kurarken yıldız puanına ek olarak oyuncunun maç başı gol ve asist ortalaması da hafif bir ağırlıkla hesaba katılır.
- **E2 - Maçın oyuncusu:** Maç kaydederken bir "maçın oyuncusu" seçilir, istatistiklerde sayısı gösterilir.
- **E3 - Takım sayısı:** 2 yerine 3 veya 4 takım seçeneği. Algoritma, "puan toplamı en düşük ve dolu olmayan takıma ekle" mantığıyla genelleştirilir.
- **E4 - Oyuncu fotoğrafı:** `image_picker` ile avatar eklenir.

---

## Sunum için notlar (kullanıcıya)

Hocaya anlatırken şu noktaları vurgula:
- **Problem:** Halı sahada takımlar elle seçilince hep aynı kişiler bir arada oynuyor ve maçlar tek taraflı geçiyor.
- **Çözüm:** Puan tabanlı dengeleme. Takım boyutları en fazla 1 kişi farklı olur, en iyi iki kaleci ayrı takımlara düşer ve bu kurallara uyan dağılımlar içinde puan farkı en küçük olan seçilir (dinamik programlama; ayrıntısı README'de "Dengeleme algoritması").
- **Anlatılacak hikâye:** İlk sürüm açgözlü (greedy) yöntemdi: oyuncular puan sırasıyla, toplamı düşük takıma eklenirdi. Tüm dağılımlarla karşılaştırınca rastgele kadroların yaklaşık dörtte birinde en dengeli dağılımı kaçırdığı ölçüldü ve algoritma değiştirildi (Aşama 13.7). Testler 500 rastgele kadroda sonucun en iyi dağılıma eşit olduğunu doğrular.
- **Teknik konular:** Yerel veri saklama, form doğrulama, liste işlemleri (ekle, düzenle, kaydırarak sil, geri al), sayfa geçişi, platform paylaşımı ve **birim testleri** (algoritma test edilmiş durumda).
