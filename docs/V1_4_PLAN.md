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

Yeni oyun değil; tekrarın görünen hali. Ücretsiz. Görseller kodla çizilir (dosya yok).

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
- **Renk:** seviyeye göre altı ton (A1, A2, B1, B2, C1, C2); seviyesi olmayan kart (kullanıcının
  eklediği) nötr ton. Aynı aşamada 3 çizim çeşidi, kart kimliğinin özetinden (hash) seçilir; aynı
  kart her zaman aynı çeşittir.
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

## 6. Puan isteme

- `ReviewAskRule.studyDays` 3 → **2**. Diğer sınırlar aynı (doğruluk ≥ %80, oturumda ödeme ekranı
  gösterilmemiş, en çok 3 kez, 120 gün arayla, "Uygulamayı değerlendir"e dokunulmamış).
- Kuralın denendiği anlar: iyi biten tur sonu (mevcut), Günün Bulmacası bitişi, serinin 3. ve
  7. günü.
- Android: `review.prompted` hiç gelmemiş (0 olay). Uygulama içi puan isteğinin neden
  tetiklenmediği bulunur ve düzeltilir.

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
