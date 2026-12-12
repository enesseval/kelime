# 1.4.0 planı

Karar: 2026-12-08. İki platformda aynı sürüm (1.4.0), aynı kurallar. Kaynak: 10.11–08.12 analizi
(TelemetryDeck, ASC, Play). Bulgular kısaca: ödeme ekranını gören 111 kullanıcıdan gerçek satın
alma yok ve ekranda yalnızca "açıldı" ölçülüyor; 7. günde iOS'ta %19 kalıyor; bildirim sorusuna
dörtte üçü "sonra" diyor; oyunlar kullanıcıların %14–22'sine ulaşıyor.

Bu sürümde yeni oyun yok. Deneme süresi 3 gün kalır. Haftalık lig yok (1.5'e bakılır). Yeni dil yok.

Her bölüm `docs/SYNC.md` içinde aynı numarayla bir maddedir.

## 1. Ölçüm

Yeni sinyaller (adlar ve parametreler iki platformda aynen):

| Sinyal | Parametre | Ne zaman |
|---|---|---|
| `onboarding.step` | `step` (1'den başlayan sıra), `name` (sayfanın kısa adı) | Tanıtımın her sayfası ilk göründüğünde |
| `placement.started` | — | Seviye testi başladığında |
| `placement.skipped` | `at` (kaçıncı soruda; 0 = başlamadan) | Test atlandığında ya da yarıda bırakıldığında |
| `game.match.started`, `game.gapfill.started`, `game.sentence.started`, `game.wordsearch.started` | — | Oyun turu başladığında |
| `paywall.planSelected` | `plan` (monthly / yearly / lifetime), `source` | Kullanıcı bir plana dokunduğunda |
| `paywall.purchaseStarted` | `product`, `source` | Satın al düğmesine basıldığında |
| `paywall.purchaseCancelled` | `product`, `source` | Mağaza penceresi iptal edildiğinde |
| `paywall.purchaseFailed` | `product`, `source`, `reason` (kısa hata adı) | Satın alma hata verdiğinde |
| `paywall.dismissed` | `source`, `seconds` (ekranda kalınan süre, tam sayı) | Ödeme ekranı satın almadan kapandığında |
| `reminder.permission` | `state` (granted / denied / notAsked) | Günde en çok bir kez, günün ilk açılışında |
| `app.crashed` | `version`, `build`, `exception`, `frame` (yığının bizim koddaki ilk satırı), `screen` (son açık ekran) | Çökmeden sonraki ilk açılışta |
| `garden.opened`, `garden.watered` (`count`), `garden.shared` | | Bölüm 5 |

`source` değerleri `PaywallTrigger` ile aynıdır (`base`, `lists`, `share`, `rotation`,
`personalPuzzle`, `archive`, `examPlan`, `discover`, `moment`, `trialEnded`, yeni: `garden`).

Düzeltilecek boş parametreler (analizde boş geldi):
- `Usage.paywallShown` → `source` hiçbir yoldan boş gitmez (iOS'ta 12, Android'de 32 olay boştu).
- `Usage.purchase` → her zaman `kind`, `product`, `source`.
- `Usage.listImported` → `source` (paste / file).
- `Usage.widgetInstalled` → `family`.
- `paywall.moment` → `moment`.

Parametre değerleri (08.12 netleştirme):
- `onboarding.step` → `step` ortak anahtardır (1'den başlar). `name` platforma özgüdür; Android:
  `intro`, `level`, `placement`, `lock`. iOS kendi sayfa adlarını kullanır.
- `paywall.moment` → `moment` = `studyDays` (teklifi açan kural; iki platformda aynı).
- `Usage.widgetInstalled` → `family` platforma özgüdür: Android `card` / `quiz` / `large`; iOS
  WidgetKit aile adı (ör. `accessoryRectangular`, `systemSmall`).
- `Usage.listImported` → `source`: dosya (txt, csv, .kelimelist) = `file`, yapıştırma = `paste`,
  Keşfet'ten ekleme = `discover`.
- Android'de sistem bildirim izni kilit ekranı adımında verilmiş olabilir; hatırlatma saati
  kurulmamışsa soru yine tur sonunda sorulur ve "Hatırlat" yalnızca hatırlatmayı kurar.

Çökme kaydı: iOS'ta MetricKit çökme tanısı, Android'de yakalanmamış hata yakalayıcısı. Kişisel
veri, kelime ya da liste içeriği gönderilmez; yalnızca tablodaki alanlar.

## 2. Bildirim izni

Amaç: "sonra" diyenleri geri kazanmak (iOS 28 sonra / 10 izin; Android 13 / 2).

- Soru tanıtımda sorulmaz. İlk tamamlanan Hızlı Tekrar ya da oyun turunun sonuç ekranında sorulur.
- Metin: başlık **"Yarın da hatırlatalım mı?"**, gövde **"Günde bir bildirim: tekrar zamanı gelen
  kelimelerin ve serin. İstediğin zaman kapatırsın."**, düğmeler **"Hatırlat"** ve **"Şimdi değil"**.
- "Şimdi değil" denirse: 3. çalışma gününde, sonra 7. çalışma gününde yine bir tur sonunda sorulur.
  Toplam en çok 3 soru.
- Sistem izni reddedildiyse bir daha sorulmaz; yalnızca Ayarlar satırı kalır.
- `reminder.ask` artık `ask` (1 / 2 / 3) parametresi de taşır; `result` değerleri aynı
  (granted / denied / later).
- Günlük bildirimin metni: tekrar zamanı gelen kelime varsa **"Bahçende N bitki susadı."**
  (N = susamış bitki sayısı, bölüm 5); yoksa mevcut metin.

## 3. Android: deneme bitiş ekranı

Yalnızca Android. Denemesi biten 32 kullanıcıdan 7'sinde `paywallShown source=trialEnded` var
(iOS'ta 50'den 47). Neden bulunur; ekran denemesi biten herkese bir kez gösterilir. iOS `—`.

## 4. Deneme bitiş ekranı: doğrudan teklif

Tek değişiklik, A/B yok; öncesi–sonrası `paywall.purchaseStarted source=trialEnded` ile ölçülür.

- Başlık kullanıcının sayısıyla: **"3 günde N kelime çalıştın."** (N = 0 ise **"Denemen bitti."**)
- Kutucuklar mevcut `TrialSummary.tiles` + yeni kutucuk **"Bahçendeki bitki"** (0 ise gösterilmez);
  ilk iki kutucuktan sonra gelir.
- Birincil düğme ödeme ekranını açmaz, satın almayı doğrudan başlatır: yıllık plan, mağazadaki
  7 günlük deneme uygunsa **"7 gün ücretsiz dene"**, değilse **"Yıllık Pro'ya geç"**.
  Altında tek satır: **"Sonra yıllık {fiyat} (ayda {fiyat/12}). İstediğin zaman iptal."**
- İkincil bağlantı: **"Diğer planlar"** → mevcut ödeme ekranı (`source=trialEnded`).
- Üçüncü: **"Ücretsiz devam et"** → kapatır (`paywall.dismissed`).
- `freeKept` ve `proUnlocks` listeleri kalır.

## 5. Bahçe

Yeni oyun değil; tekrarın görünen hali. Ücretsiz. Görseller dosyadır (`design/bahce/`); kurallar
aşağıda "Bahçe görselleri" başlığında. Kodla çizim kaldırılır.

**Bitki:** kullanıcının durumu `struggling` ya da `learned` olan her kartı bir bitkidir. Hiç
çalışılmamış kartlar bahçede yoktur.

| Durum | Aşama |
|---|---|
| `struggling` | Tohum |
| `learned`, `correctStreak` 1 | Filiz |
| `learned`, 2 | Fidan |
| `learned`, 3 | Çiçek |
| `learned`, 4 | Ağaç |
| `learned`, 5 ve üstü | Meyveli ağaç |

- **Susamış:** `learned` ve `SpacedReview.isDue` (tekrar günü gelmiş). Bitki eğik çizilir, yanında
  su damlası. Bitki solmaz, ölmez, geri küçülmez; yanlış cevapta kart `struggling` olursa mevcut
  kural gereği Tohum'a döner (ayrı ceza yok).
- **Renk:** bitki seviyeye göre boyanmaz (08.12'de kaldırıldı); seviye kelime detayında görünür.
  Çeşitlilik çizimle değil yerleşimle sağlanır (aşağıda).
- **Sıra:** önce susamışlar, sonra aşama büyükten küçüğe, sonra son cevap tarihi yeniye göre.
- **Yer:** ana ekranda günün kelimesi (hero) kartının hemen altında, bölüm (kurs) kartının
  üstünde **"Bahçen"** kartı (ayrı bir seri kartı yok; en alta konmaz, görünür olsun): "N bitki · M susamış" ve en
  büyük 5 bitkinin küçük çizimi. Dokununca Bahçe ekranı açılır.
- **Bahçe ekranı:** üstte "N bitki · M susamış" ve aşama sayıları; 5 sütunlu ızgara (tembel
  yükleme). Bitkiye dokununca kelime detayı açılır.
- **Sula:** M > 0 ise birincil düğme **"Sula (M)"** → tekrar günü gelen kelimelerle Hızlı Tekrar.
  Tur bitince `garden.watered count=doğru cevaplanan`. M = 0 ise **"Bugün hepsi sulandı."**
- **Boş durum:** **"İlk tohumun için bir kelime çalış."** + **"Hızlı Tekrar"** düğmesi.
- **Paylaş:** **"Bahçeni paylaş"** → 1080×1920 görsel: bahçe, "N bitki", uygulama adı.
  `share.card kind="Bahçe"` ve `garden.shared`.
- **Pro:** bahçe temaları. **Gündüz** ücretsiz; **Gece** ve **Sonbahar** Pro (ödeme ekranı
  `source=garden`). Tema yalnızca zemin ve gökyüzü renklerini değiştirir.

### Bahçe görselleri (08.12, kodla çizimin yerine)

Dosyalar `design/bahce/` içinde; her platform kendi kaynak klasörüne kopyalar, yeniden boyutlamaz.

| Dosya | Ne |
|---|---|
| `garden_plant_1.png` … `garden_plant_6.png` | Tohum, Filiz, Fidan, Çiçek, Ağaç, Meyveli ağaç (saydam zemin) |
| `garden_plant_2_thirsty.png` … `garden_plant_6_thirsty.png` | Aynı bitkinin susamış hali (Tohum susamaz) |
| `garden_bg_day.jpg`, `garden_bg_night.jpg`, `garden_bg_autumn.jpg` | Zemin, 1290×2395; alt kenarı düz renge erir |

**Bitki boyutu:** hücre = ekran genişliği / 5. Bitki, dosyadaki piksel boyutu × (hücre / 570) ölçüsünde
çizilir (en-boy oranı korunur; aşamalar birbirine göre doğru büyüklükte kalır). Taban çizgisine alttan
hizalanır.

**Yerleşim (ızgara yerine dağınık):** 5 sütun, satır aralığı = hücre. Tek sayılı satırlar (2., 4., …)
sağa hücre / 4 kayar. Her bitkiye kart kimliğinin özetinden (hash) sabit değerler: yatay kayma
±hücre × 0,09, dikey kayma ±hücre × 0,08, ölçek 0,92–1,08, yatay çevirme (yarısı). Aynı kart her açılışta
aynı yerde ve aynı görünür. Bitki ekran kenarından taşmaz (merkez, kenardan en az hücre × 0,45 içeride).
Arkadaki satır önce çizilir (öndeki bitki arkadakinin üstüne biner). Her bitkinin altında yumuşak oval
gölge: genişlik = bitki genişliği, yükseklik = hücre × 0,13, tema gölge rengi.

**Susamış:** `_thirsty` dosyası çizilir (eğme/soldurma kodu kalkar) ve bitkinin sağ üstünde su damlası
durur: yükseklik = hücre × 0,20, renk `#4AA3DF`. Damla dokunma alanını değiştirmez.

**Zemin:** görsel ekran genişliğine oturtulur ve içerikle birlikte kayar (sabit durmaz). Kırpılmaz
(08.12 düzeltme: %12 kırpma kaldırıldı; başlık ve aşama sayıları tepelerin üstüne biniyordu); ufuk
çizgisi görselin %37,5'indedir. Başlık ve aşama sayıları ufuk çizgisinin üstünde biter. İlk satırın taban çizgisi ufuktan
hücre × 0,95 aşağıdadır. Görsel bittikten sonra aşağısı temanın düz rengiyle devam eder.

| Tema | Düz zemin rengi | Yazı rengi | Gölge |
|---|---|---|---|
| Gündüz | `#C3D59D` | `#233C2D` | `#28461E` %24 |
| Gece | `#415847` | `#EBEEE1` | `#050F14` %35 |
| Sonbahar | `#CEBB73` | `#503723` | `#5A5014` %24 |

Başlık ("N bitki · M susamış", aşama sayıları) gökyüzünün üstünde, tema yazı rengiyle; arkasında kutu
ya da bulanıklık yok. Bulut, yıldız ve benzeri kodla çizilen süsler kaldırılır (görselde var).

**Düzeltmeler (08.12 ekran incelemesi):**
- M = 0 iken "· 0 susamış" yazılmaz; yalnızca "N bitki".
- **"Bahçeni paylaş"** üst çubukta paylaş simgesi olur (sayfanın altında kalmasın). "Sula (M)" altta
  sabit düğme olarak kalır.
- iOS: sol alttaki bulanık leke kaldırılır.
- Üst çubuk simgeleri (geri, paylaş) tema yazı rengiyle çizilir (Gece'de koyu simge görünmüyordu).
- Düz zemin rengi ekranın alt kenarına kadar iner; "Sula" düğmesinin altında başka renkte şerit kalmaz.
- Ana ekrandaki **"Bahçen"** kartı: Gündüz düz zemin renginde bir şerit üzerinde 5 bitki (aynı
  dosyalar, şerit yüksekliğine sığacak tek ölçekle, taban çizgisine hizalı). Seçim: susamış varsa önce
  bir susamış; sonra en büyük aşamadan küçüğe her aşamadan birer bitki; 5'e tamamlanmazsa sıralamadaki
  sonraki bitkilerle doldurulur (beş aynı ağaç yan yana durmasın). Kart temadan etkilenmez.
- Paylaşım görseli (1080×1920): seçili temanın zemini + aynı yerleşim (hücre = 216) + "N bitki" +
  uygulama adı, tema yazı rengiyle. En çok 5 sıra: sıralamadaki ilk 25 bitki çizilir, fazlası
  çizilmez; başlık toplam sayıyı yazar.
- Tema seçici küçük önizlemeleri zemin görselinin üst yarısından alınır.

### Bahçe: cihaz testi düzeltmeleri (08.12 gece)

- **Son sıralar görünmüyordu:** kaydırılan içeriğin altına "Sula" çubuğunun yüksekliği + 24 kadar boşluk
  eklenir; en alttaki sıra kaydırmayı bırakınca düğmenin üstünde, tam görünür durur. Çubuğun arkasındaki
  solma çubuğun üst kenarından en çok 16 yukarı çıkar (bitkiler yarı ekranda solmaz).
- **Üst çubuk:** kaydırınca bitkiler geri, tema ve paylaş düğmelerinin altından geçiyordu. Üst çubuğun
  arkasında (durum çubuğu dahil) temanın düz zemin renginden saydama inen bir geçiş durur; yalnızca
  içerik kaydırılmışken görünür (en üstteyken gökyüzü açık kalır).
- **"Sula" düğmesi:** uygulamanın birincil düğme rengi, tam opak, beyaz yazı ve simge (cihazda soluk
  mavi zemin, siyah yazı çıktı).

### Tanıtımda bahçe sayfası

Tanıtıma bir sayfa eklenir, ilk sayfadan hemen sonra (2. sayfa). `onboarding.step` adı `garden`;
sonraki sayfaların `step` numarası bir kayar (1.4 öncesiyle huni karşılaştırırken `name` kullanılır).

- Görsel: Gündüz zemininin ufuk görünen bir kesiti, üzerinde soldan sağa Filiz, Çiçek, Meyveli ağaç
  (`garden_plant_2`, `_4`, `_6`; aynı ölçek, taban çizgisine hizalı, altlarında gölge).
- Başlık: **"Her kelime bir bitki"**
- Gövde: **"Çalıştığın kelimeler bahçende büyür. Tekrar zamanı gelen bitki susar; sulamak için
  tekrar etmen yeter."**
- Düğme: sayfanın mevcut "Devam" düğmesi. Atlanamaz ayrı bir adım değildir; izin ya da seçim istemez.

## 6. Puan isteme

- `ReviewAskRule.studyDays` 3 → **2**. Diğer sınırlar aynı (doğruluk ≥ %80, oturumda ödeme ekranı
  gösterilmemiş, en çok 3 kez, 120 gün arayla, "Uygulamayı değerlendir"e dokunulmamış).
- Kuralın denendiği anlar: iyi biten tur sonu (mevcut), Günün Bulmacası bitişi, serinin 3. ve
  7. günü.
- Android: `review.prompted` hiç gelmemiş (0 olay). Uygulama içi puan isteğinin neden
  tetiklenmediği bulunur ve düzeltilir.

## 7. Kelime Avı: tekrar, kelime sayısı, yönler (09.12)

Cihaz testinden: art arda turlarda 6 kelimenin 4-5'i aynı; kelimeler hep yatay ya da dikey; sayı hep 6.
Kök neden: havuzdan 24 kart alınıp **en uzun 6'sı** yerleştiriliyor (her turda aynı uzun kelimeler), ve
konum ile yön birlikte rastgele seçildiği için uzun kelimede çapraz seçenek çok az kalıyor.

Kurallar (iki platform aynı; 4, 5 ve 6. kuralın yenisi bölüm 9'da):

1. **Kelime sayısı.** Her turda hedef 6, 7 ya da 8; eşit olasılıkla rastgele. Yerleşemeyen kelimenin
   yerine havuzdaki sıradaki denenir. Hedefe ulaşılamazsa yerleşenlerle oynanır (en az 3, eskisi gibi).
2. **Kelime seçimi.** Havuz eskisi gibi çalışma sırasından 24 uygun kart (tek kelime, 3 ile ızgara − 1
   harf). Hedef sayı kadar kart bu 24'ten **rastgele** seçilir; "en uzunlar" seçilmez. Seçilenler
   ızgaraya uzundan kısaya yerleştirilir (yalnızca yerleştirme sırası).
3. **Son tur hafızası.** Son 3 turun kelimeleri saklanır (ayarlarda `wordsearch_recent`, en çok 24 kart
   kimliği, uygulama kapanınca da kalır; tur **açılırken** yazılır, yarıda bırakılan tur da sayılır).
   Havuz kurulurken bu kartlar dışarıda bırakılır. Dışarıda bırakınca 6 uygun kart kalmıyorsa en eski
   turun kartlarından başlayarak geri alınır; tur boş kalmaz.
4. **Yönler.** 8 yön: soldan sağa, sağdan sola, yukarıdan aşağıya, aşağıdan yukarıya ve dört çapraz
   (sağ aşağı, sol yukarı, sağ yukarı, sol aşağı). Her kelime için **önce yön** seçilir: o ızgarada o
   ana kadar en az kullanılmış yönlerden, kelimenin sığdığı bir yeri olanlar arasından rastgele; sonra
   o yönde rastgele konum. Böylece 8 kelimelik ızgarada (hepsi sığıyorsa) her yön bir kez çıkar; düz
   yatay ve dikey toplamı kelimelerin yarısını geçmez.
5. Seçim iki yönde de kabul edilir (zaten öyle). "İlk harfi göster" kelimenin **ilk harfinin** hücresini
   gösterir (ters yazılmış kelimede bu, çizginin sağ ya da alt ucudur).
6. İpucu listesi 8 anlamla küçük ekranda da görünür kalır; sığmıyorsa liste kaydırılır, ızgara
   küçülmez.
7. Sinyal değişmez (`game.wordsearch.finished`). Skor ve "zorlanılan" kuralı aynı.

Testler: (a) 60 uygun kartlık havuzla sabit tohumlu 30 ızgara: kelime sayısı 6, 7 ve 8'in üçü de
görülür, hiçbiri 6'dan az değil; (b) en çok 6 harfli 8 kelimeyle 10×10 ızgara: 8 yönün hepsi birer kez;
(c) 30 ızgarada yatay + dikey kelime sayısı her ızgarada toplamın yarısını geçmez; (d) art arda 5 tur,
60 kartlık havuz: hiçbir tur önceki 3 turla ortak kelime içermez; (e) 8 kartlık havuz: her tur yine en
az 6 kelime üretir; (f) ters yerleştirilmiş kelime iki yönden de seçilince bulunur ve ipucu ilk harfi
gösterir.

## 8. Test turu 1 düzeltmeleri ve geliştirici bölümü (11.12)

Kullanıcının 1.4.0 (48) testinden. Testler `docs/TEST_1_4_0_2.md` dosyasında.

1. **Kelime Avı hep 6 kelime.** 5 turda hiç 7 ya da 8 çıkmadı. Sebep bulunur (havuz, ızgara,
   yerleştirme); kural değişmez: 6, 7, 8 eşit olasılıkla, sığmazsa en az 6. Test: gerçek veritabanı
   havuzuyla (`GamePool` / Android karşılığı) 30 tur: üç sayının her biri en az 5 kez.
2. **Bahçe paylaşımı Instagram'a gitmiyor** (Fotoğraflar'a kaydediyor). Paylaşıma yalnızca görsel
   (PNG) verilir, metin eklenmez. Android'de de aynı.
3. **Bildirim sorusu** sonuç ekranı kapandıktan sonra çıkıyordu. Sonuç ekranı açıkken, onun
   üstünde çıkar (bölüm 2). Kapanınca çıkmaz.
4. **Deneme bitiş ekranı (bölüm 4) ve bildirim sorusunun tekrarı (3. ve 7. çalışma günü)**
   cihaz tarihi ileri alınınca çıkmadı. Aşağıdaki gün atlatma ile denenir; mantıkta hata varsa
   düzeltilir. Uygulamanın tüm tarih hesapları (deneme, susama, çalışma günü, seri, tekrar zamanı,
   bildirim sorusu) tek saatten okur; gün atlatma o saati kaydırır.

### Geliştirici bölümü

iOS: yalnızca Debug ve TestFlight'ta (mevcut bölüm). Android: yalnızca debug build'de (Profil ya da
Ayarlar sonunda "Geliştirici"); release build'de kod yolu yok. Mağaza sürümünde görünmez.

- **Gün atlat:** "+1 gün", "+3 gün", "Sıfırla". Satırda o anki fark: "Uygulama günü: +N".
  Uygulamanın saati gerçek tarih + N gün. Kalıcı (yeniden açılışta korunur).
- **Denemeyi şimdi bitir:** uygulama içi denemenin bitişini şimdiye çeker; bir sonraki ön plana
  gelişte deneme bitiş ekranı kurallarına göre çıkar.
- **Ekranı aç:** "Deneme bitiş ekranı", "Ödeme ekranı", "Ödeme ekranı (Bahçe temaları)",
  "Bildirim sorusu". Veriye dokunmadan ekranı gösterir (tasarımı görmek için); satın alma düğmeleri
  normal çalışır.
- **Bildirimi 5 sn sonra gönder:** günlük bildirimin o anki metniyle (susamış varsa "Bahçende N
  bitki susadı.").
- **Bildirim sorusunu sıfırla:** soru sayacı ve "gösterildi" bilgileri silinir; sistem izni durumu
  değişmez.
- Geliştirici bölümünden gelen hiçbir işlem sinyal göndermez (Android debug zaten test modunda).

## 9. Test turu 2 notları (12.12)

Kullanıcının 1.4.0 (50) testinden. Bölüm 7'nin 4., 5. ve 6. kuralını bu bölüm değiştirir.

1. **Bulmaca kelimeleri tekrar etmesin.** Sebep: `CoursePuzzle` her gün aynı üniteden (yaklaşık 59
   kart) ve aynı ilk 4 zorlanılan kelimeden üretiyor, önceki günlere bakmıyor.
   - Günün Bulmacası: o günden önceki son 3 kayıtlı ızgaranın (`daily-…-grid`) kelimeleri hem
     zorlanılan (seed) hem dolgu listesinden çıkarılır. Izgara kurulamazsa önce başlanmış öteki
     üniteler eklenir, yine olmazsa en eski ızgaranın kelimelerinden başlanarak geri verilir.
     Bulmaca hiçbir zaman boş kalmaz. Saklanmış ızgara değişmez.
   - Geri verme az az olur (12.12 cihaz testi: 41 kelimelik tek ünitede 4. günün bulmacasına 1. günün 5
     kelimesi döndü). Kelime geri vermeden önce 40 yerine 400 deneme yapılır. Yine kurulamazsa en eski
     ızgaranın kelimeleri **ikişer ikişer** geri verilir ve her adımda yeniden denenir; ızgara kurulunca
     durulur. Test: gerçek içerikte b1-core tek başlanmış ünite, 10 gün: art arda iki gün ortak kelime
     yok, hiçbir gün önceki 3 günden 2'den fazla kelime almaz (tutmazsa gerçek sayı raporlanır).
   - Sana Özel Bulmaca: aynı kural, son 3 `personal-…-grid` ile.
   - Eşleştir, Cümle Kur, Boşluğu Doldur: son 3 turda **gösterilen** kartlar saklanır (tur açılırken
     ya da kart gösterilince, uygulama kapanınca da kalır). Yeni turda önce bu kartların dışındakiler
     kullanılır; yetmezse en eski turun kartlarından başlanır. Kelime Avı ve Hızlı Tekrar'da hafıza
     zaten var; çalıştığı doğrulanır.
   - Testler: gerçek içerikle tek ünite başlanmış, 4+ zorlanılan kelime varken art arda 10 gün: hiçbir
     bulmaca önceki 3 günle ortak kelime içermez; küçük havuzda (12 kelime) bulmaca yine çıkar; her
     oyunda art arda 5 tur, yeterli havuzda ilk gösterilen kartlar önceki turla ortak değil.
2. **Kelime Avı yönleri:** yalnızca dört yön: → (soldan sağa), ↓ (yukarıdan aşağıya), ↘ ve ↗. Sağdan
   sola ve aşağıdan yukarıya yazılan kelime yok. "Önce yön, en az kullanılandan" kuralı ve düz
   kelimelerin yarıyı geçmemesi kalır. Seçim iki yönden de kabul edilir.
3. **Kelime Avı ızgarası küçülmez.** iOS'ta ipucu listesi `ScrollView` olunca ızgarayla yüksekliği
   paylaşmaya başladı ve ızgara küçüldü. Izgara her telefonda tam genişlikte (kenar boşlukları hariç)
   kalır; kalan yükseklik listenindir, liste kayar. Harf ve hücre boyu 1.3.1'deki gibi.
4. **İpucu aynı kelimede ilerler.** İlk basış, bulunmamış sıradaki kelimenin ilk harfini gösterir.
   Sonraki her basış, o kelime bulunana kadar **aynı kelimenin** sıradaki harfini gösterir (2., 3.…).
   Kelime bulununca sıradaki kelimeye geçer. Kelimenin bütün harfleri gösterildiyse düğme, kelime
   bulunana kadar pasif olur. Düğme metni: "İlk harfi göster"; kelimenin en az bir harfi açıksa
   "Sıradaki harfi göster". Sonuçtaki ipucu sayısı eskisi gibi ipucu alınan kelime sayısıdır; puan ve
   sinyal değişmez.
5. **Titreşim.** Sistemin dokunsal ayarına uyar; ayrı ayar eklenmez.
   - Kelime Avı: parmak yeni bir harfe geçtikçe hafif seçim titreşimi; kelime bulununca başarı,
     yanlışta hata.
   - Bulmaca: harf tuşunda hafif; kelime doğru tamamlanınca başarı; "Kelimeyi kontrol et" yanlışsa
     hata; bulmaca bitince başarı.
   - Hızlı Tekrar, Eşleştir, Cümle Kur, Boşluğu Doldur, seviye testi: doğruda başarı, yanlışta hata;
     kart ya da kelime seçiminde hafif seçim.
   - Bahçe: tema değişince hafif seçim.
   - Gezinme ve kaydırmada titreşim yok. Mevcut titreşimlerin cihazda neden hissedilmediği araştırılır.
6. **Susamış bitki bildirimi.** Dört metin gün sırasıyla döner (`dayIndex mod 4`, bildirimin geleceği
   gün). Başlık / gövde; tek bitkide parantezdeki gövde:
   0. "Bahçen susadı 💧" / "N bitkin boynunu büktü. 2 dakikalık bir tur hepsini canlandırır."
      ("1 bitkin boynunu büktü. 2 dakikalık bir tur onu canlandırır.")
   1. "N bitki seni bekliyor 🌱" / "Kelimelerin solmadan bir uğra, küçük bir tekrar yeter."
      ("Kelimen solmadan bir uğra, küçük bir tekrar yeter.")
   2. "Bugün sulama günü 🪴" / "N kelimen unutulmak üzere. Sula, yeniden yeşersinler."
      ("1 kelimen unutulmak üzere. Sula, yeniden yeşersin.")
   3. "Bahçıvan aranıyor 👀" / "N susamış bitki var ve hepsinin gözü sende."
      ("1 susamış bitki var ve gözü sende.")
   Susamış bitki yoksa ve seri riskindeyse mevcut metinler kalır. Geliştirici'deki "Bildirimi 5 sn
   sonra gönder" her basışta sıradaki metni gönderir.

## 10. Yenilikler ekranı (12.12)

1.4.0'a güncelleyen kullanıcıya bir kez gösterilen üç sayfalık kısa tanıtım. Kullanıcı ekranı cihazda
onaylamadan 1.4.0 yayınlanmaz.

**Kime, ne zaman**
- Tanıtımı önceki bir sürümde bitirmiş herkese (1.3.1 ve öncesi), 1.4.0'ın ilk normal açılışında, ana
  ekran yüklendikten sonra. Yeni kurulumda çıkmaz: tanıtım bitince görülmüş sayılır.
- Kayıt: ayarlarda `whats_new_seen` = `1.4.0`. Ekran açılınca yazılır; yarıda kapatılsa da bir daha
  çıkmaz.
- Widget, bildirim ya da bağlantıyla açılışta ve başka bir tam ekran (deneme bitiş, ödeme, tur)
  varken çıkmaz; sonraki normal açılışa kalır. Deneme bitiş ekranı da bekliyorsa önce o çıkar,
  Yenilikler sonraki açılışta.

**Görünüm:** tam ekran, tanıtım sayfalarıyla aynı yazı, boşluk ve düğme dili; açık ve koyu mod. Üstte
görsel alanı (ekranın yarısına yakın), altında başlık, gövde, üç nokta, birincil düğme. Yana
kaydırılır. Sağ üstte **"Geç"** (son sayfada yok). Hareketi azalt açıksa animasyon yok, son kare durur.
Küçük ekran ve büyük yazıda gövde kaydırılır, düğme hep görünür.

| Sayfa | Görsel | Başlık | Gövde | Düğme |
|---|---|---|---|---|
| 1 | Gündüz zemini üzerinde **kullanıcının kendi bitkilerinden** 5 tanesi ("Bahçen" kartının seçimi, susamamış halleri); soldan sağa 0,12 sn arayla topraktan büyüyerek gelir | **"Artık bir bahçen var"** | **"Bugüne kadar çalıştığın N kelimenin her biri bir bitki oldu."** | **"Devam"** |
| 2 | Ortada tek ağaç (aşama 5): susamış hali ve su damlası; 0,8 sn sonra damla düşer, ağaç canlanır (susamış → normal, çapraz geçiş) | **"Susayan bitkini sula"** | **"Tekrar zamanı gelen kelime susar. Kısa bir Hızlı Tekrar onu canlandırır; doğru bildikçe tohumdan meyveli ağaca büyür."** | **"Devam"** |
| 3 | Küçük Kelime Avı ızgarası (6×6, oyundaki kart ve harf stili); çapraz (↘) GARDEN kelimesinin üstüne yeşil şerit çizilir | **"Oyunlar da yenilendi"** | **"Kelime Avı'nda kelimeler artık çapraz da saklanıyor, ipucu harf harf açılıyor. Bulmaca ve oyunlarda aynı kelimeler daha az tekrar ediyor."** | **"Bahçeme git"** |

- N = bahçedeki bitki sayısı. N = 1: "Bugüne kadar çalıştığın kelime ilk bitkin oldu." N = 0: görselde
  tanıtımdaki üç bitki, başlık **"Her kelime bir bitki"**, gövde **"Çalıştığın kelimeler bahçende
  büyür. İlk tohumun için bir kelime çalışman yeter."**
- 5'ten az bitki varsa olanlar çizilir, ortalanır.
- "Bahçeme git" ekranı kapatır ve Bahçe'yi açar. "Geç" kapatır, ana ekranda kalınır.
- Pro, fiyat ve satın alma bu ekranda geçmez.
- Sinyaller: `whatsnew.shown` ve `whatsnew.closed` (`page` 1–3, `action` = garden / skip).
- Geliştirici › Ekranı aç: **"Yenilikler (1.4.0)"**; kayıt yazmaz, sinyal göndermez.

Testler: güncelleyen kullanıcıya çıkar; yeni kurulumda çıkmaz; görüldükten sonra çıkmaz; deneme bitiş
ekranı beklerken ertelenir; N = 0, 1 ve çok için metin.

## Uygulama notları (08.12, iki platformda aynı)

- Puan isteme: serinin 3. ve 7. günü anında (tur kapanınca) doğruluk şartı aranmaz; diğer
  sınırlar geçerlidir. "Oturumda ödeme ekranı gösterildi" bilgisi 30 dakika aradan sonra sıfırlanır.
- Bahçe temaları ödeme ekranı (`source=garden`): başlık **"Bahçe temaları"**, alt metin **"Gece ve
  Sonbahar temaları Pro ile açılır; bahçen ve Gündüz teması ücretsiz."**
- `placement.skipped at=0`: testi açmadan "Devam" denmesi.
- Deneme bitiş ekranı: denemesi bitip satın almamış herkes yeni ekranı bir kez görür (Android'de
  eski hatadan dolayı görmüş sayılanlar da).

## Sürüm dışı (lead yürütür)

- App Store sayfa testi (simge, ilk ekran görüntüleri) ve reklamlar için oyun odaklı özel ürün
  sayfası.
- Play Console başlık, kısa açıklama, anahtar kelimeler.
