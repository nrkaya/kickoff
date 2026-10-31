# Denk - Halı Saha Takım Dengeleyici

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
| Paylaşma | `share_plus` |
| State | `setState` |
| ID üretimi | `DateTime.now().microsecondsSinceEpoch.toString()` (ekstra paket gerekmez) |
| Uygulama adı | Denk (paket adı: `denk`) |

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
  widgets/
    star_rating.dart
test/
  player_test.dart
  team_balancer_test.dart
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

   Denk ile oluşturuldu
   ```
   Puan yıldızları paylaşım metnine **eklenmesin**. Arkadaşlar birbirinin puanını görmesin.
3. Metni üreten fonksiyonu arayüzden ayrı ve saf bir fonksiyon olarak yaz: `String buildShareText(TeamResult r)`. Bunun için `test/` içine bir test ekle. Test, metnin iki takım adını ve tüm oyuncu isimlerini içerdiğini kontrol etsin.

**Bitti sayılır:** Tam akış (oyuncu ekle, seç, takım kur, karıştır, paylaş) gerçek cihazda ya da emülatörde çalışıyor.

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

## Ekstra (yalnızca kullanıcı isterse, zaman kalırsa)

Bu bölümü kullanıcı açıkça istemedikçe **yapma**.

- **E1 - Maç skoru ve geçmiş:** Takımlar ekranında "Maçı Kaydet" butonu olur, iki takımın skoru girilir. Üçüncü bir **Geçmiş** sekmesi eklenir: tarih, skor ve kadrolar listelenir. Veriler `shared_preferences`'ta `matches` anahtarıyla saklanır.
- **E2 - Gol kralı:** Maç kaydederken golcüler seçilir. Geçmiş sekmesinde oyuncu başına gol sıralaması görünür.
- **E3 - Takım sayısı:** 2 yerine 3 veya 4 takım seçeneği. Algoritma, "puan toplamı en düşük ve dolu olmayan takıma ekle" mantığıyla genelleştirilir.
- **E4 - Oyuncu fotoğrafı:** `image_picker` ile avatar eklenir.

---

## Sunum için notlar (kullanıcıya)

Hocaya anlatırken şu noktaları vurgula:
- **Problem:** Halı sahada takımlar elle seçilince hep aynı kişiler bir arada oynuyor ve maçlar tek taraflı geçiyor.
- **Çözüm:** Puan tabanlı açgözlü (greedy) dengeleme. Kaleciler önce ayrılır, takım boyutları en fazla 1 kişi farklı olur.
- **Teknik konular:** Yerel veri saklama, form doğrulama, liste işlemleri (ekle, düzenle, kaydırarak sil, geri al), sayfa geçişi, platform paylaşımı ve **birim testleri** (algoritma test edilmiş durumda).
