# iOS ↔ Android eşitliği

İki uygulama aynı sürüm numarasıyla, aynı davranışla ilerler. iOS ve Android ayrı Claude
oturumlarında geliştirilir (Mac'te lead ve iOS, Windows'ta Android); bu dosya ikisinin ortak
defteridir. Kök dizindeki `CLAUDE.md` her oturumu buraya yönlendirir. Kapanan maddeler
`docs/SYNC_ARCHIVE.md` dosyasındadır; bu dosya kısa kalsın diye yalnızca açık maddeler burada durur.

## Her oturumun başında

1. `git fetch origin` ve çalışılan dalı güncelle: `git pull --rebase origin v1.1.1`.
2. Aşağıdaki **Sürümler** tablosunu kendi platformunla karşılaştır. Fark varsa önce onu düzelt.
3. **Değişiklik günlüğü**nde kendi platformunda `[ ]` olan maddeleri sırayla uygula; bitince
   `[x]` yap ve gerekirse "Not" ekle.
4. Kullanıcıya oturum başında tek satırla durumu söyle: "Bekleyen eşitleme: N madde" ya da
   "Eşit".

## Her değişiklikte

- Kullanıcıya görünen davranış, kural, metin, sinyal ya da veri değişiyorsa: aynı commit'te
  günlüğe yeni madde ekle (en yeni en üstte). Kendi platformunu `[x]`, diğerini `[ ]` yap.
- Madde şunları yazar: ne değişti ve neden, kurallar (sayılar, süreler, metinler aynen), taşınacak
  testler, ilgili dosyalar (iki tarafta biliniyorsa ikisi).
- Ortak plan `docs/V1_1_PLAN.md` ile çelişen bir değişiklikte planı da güncelle.
- Platforma özgü iş (Kontrol Merkezi, StandBy, duvar kâğıdı, Hızlı Ayarlar…) günlüğe yalnızca
  ortak bir şeyi etkiliyorsa girer; o zaman diğer platform `—` olur.
- Sürüm numarası (`MARKETING_VERSION` / `versionName`) yalnızca iki tarafta birlikte değişir; build
  numaraları (`CURRENT_PROJECT_VERSION` / `versionCode`) bağımsızdır.
- Bir madde iki tarafta da `[x]` olunca (ya da biri `[x]`, diğeri `—`), son kutuyu işaretleyen
  oturum maddeyi olduğu gibi `docs/SYNC_ARCHIVE.md` dosyasının başına taşır.
- Oturum sonunda `git pull --rebase` ve ardından push. iOS kodu `App/`, `Widget/`, `Packages/`;
  Android kodu `android/`; ortak dosyalar `docs/`, `Content/`, `Fonts/`.

## Sürümler

| | iOS | Android |
|---|---|---|
| Sürüm | 1.4.2 (kod 1.4.0 ile aynı; mağaza görselleri için) | 1.4.2 (kilit ekranı ölçümü; yalnızca Android) |
| Build | 53 (1.4.2 mağaza sürümü, `DEV_TOOLS` kapalı; 15.12 yüklendi, onaylandı ve yayında (16.12'de görüldü), 7 özel ürün sayfası onaylı; 52 = 1.4.0 mağaza sürümü, `DEV_TOOLS` kapalı; 13.12 yayında; 51 = aynı kod, geliştirici bölümü açık, yüklenmedi; 50 = 1.4.0, yalnızca TestFlight: 49 ile aynı kod, `DEV_TOOLS` açık; IPA 12.12 kelime-ipa; 49 = 1.4.0: madde 12 test turu 1 düzeltmeleri + geliştirici gün atlatma; IPA 11.12 kelime-ipa, yüklenmedi; 48 = Kelime Avı düzeltmesi; IPA 09.12 kelime-ipa, yüklenmedi; 47 = bahçe cihaz testi düzeltmeleri + tanıtımda bahçe sayfası; IPA 08.12 kelime-ipa, yüklenmedi; 46 = 1.4.0 ilk TestFlight; IPA 08.12 kelime-ipa, yüklenmedi; ölçüm, bildirim izni, deneme bitiş teklifi, Bahçe + görseller, puan isteme; 45 = 1.3.1: liste içe aktar + seviye testi renkleri; IPA 05.12 kelime-ipa, yüklenmedi; 44 = kaynak kapanınca widget kelimesi hemen değişir; arşivlendi ama gönderilmedi, sonraki sürümle (1.3.1) çıkacak; 43 = 1.3.0 yayında, 22.11; iPad ödeme ekranı ortada kart; 42 = büyük sayfa, beğenilmedi; 41 = TestFlight'ta test edildi, iPhone sorunsuz; 40 = Keşfet düzeltmesi öncesi; 39 = iPad, TestFlight'ta; 36 = 1.2.0 yayında) | versionCode 11 (1.4.2, Play'de yayında, 14.12); 10 (1.4.1); 9 (1.4.0, Play'de yayında); 8 (1.3.1); 7 (1.3.0; kaynak kapanınca widget kelimesi hemen değişir, Play'e yüklendi 22.11; üretim erişimi onaylandı, 26.11'de üretimde incelemeye gönderildi, 177 ülke + dünyanın geri kalanı; 6 = Keşfet düzeltmesi, 5 öncesi) |
| Dal | `v1.1.1` | `v1.1.1` |
| Mağazada | 1.4.2 (53) yayında (16 Aralık'ta "Ready for Distribution" görüldü), 7 özel ürün sayfası onaylı | 1.4.2 (11) yayında, %100 (Play üretim, 14 Aralık); 8 yeni telefon görseli de yayında; yönetilen yayınlama kapalı (15.12'de okundu): onaylanan değişiklik kendiliğinden yayınlanır |

**Android üretim erişimi:** Play kapalı testinde 12 test kullanıcısı 13 Kasım 2026 itibarıyla 1
gündür kayıtlı. 12 kişi kayıtlı kalırsa 14 gün koşulu en erken **26 Kasım 2026**'da doluyor;
o gün Kontrol paneli › "Üretime başvur". Testers Community kendi panosunda 16 gün sayıyor (~28 Kasım).

`main` App Store'daki 1.0'dır; reddedilirse düzeltme orada build 30+ ile yapılır. İş `v1.1.1`
dalında sürer (14 Kasım 2026'da `v1.1`'den ayrıldı). `v1.1` ve `main`'e yalnızca kullanıcı isterse
dokunulur.

## Bilinçli farklar

- Kelime Avı küçük ızgara eşiği: iOS 380 pt altı, Android 360 dp altı 9×9 (iki platformun
  yaygın dar ekranlarına göre).
- Gösterim kaydı tablosu: iOS `shown_log`, Android `widget_shown`. Veri cihazda kalır, ad farkı
  sorun değil.
- Paywall'da "Pro ile haftada 2 seri koruyucu" iki tarafta da yazmıyor; seri sayfasında yazıyor.
- Hızlı erişim platforma göre: iOS Kontrol Merkezi + StandBy, Android Hızlı Ayarlar kutucuğu +
  kilit ekranı duvar kâğıdı.
- Geliştirici bölümü: iOS'ta Debug ve TestFlight'ta; Android'de yalnızca debug build'de (release'de
  yok; 2026-11-05'te kaldırılmıştı, 2026-12-11'de debug için geri istendi).

## Değişiklik günlüğü

### 2026-12-22 · 1.4.3 metin denetimi · iOS [x] Android [ ]
Android: 1–5, "sınav bugün" ve "Geçen haftayla aynı" yapıldı (788cf54, a5336f1). Android'de kalan: aşağıdaki kampanya bildirimi ve YDS geri yükleme maddeleri.

Fiyata Türkçe ek getirilmez (mağaza fiyatı "₺499,99" biçiminde gelince "₺499,99'ye" yanlış okunur).

| # | Eski | Yeni |
|---|---|---|
| 1 | Kampanya son gün bildirimi: "Ömür boyu Pro'yu {fiyat}'ye almak için yarına kadar vaktin var." | **"Ömür boyu Pro'da yılbaşı fiyatı yarın bitiyor: {fiyat}."** |
| 2 | Paywall bağlantısı: "Yalnız YDS'ye mi hazırlanıyorsun? {fiyat}'lik plana bak" | **"Yalnız YDS'ye mi hazırlanıyorsun? YDS planına bak · {fiyat}"** |
| 3 | Mini deneme ilk sonuç: "İlk denemen, bundan sonrası kıyas" | **"İlk denemen. Sonraki haftalar bununla karşılaştırılır."** |
| 4 | Paywall alt satırı: "Kurs, sınav listeleri ve Hızlı Tekrar ücretsiz kalır; Pro yenilerini ekler." | **"Kurs, sınav listeleri ve Hızlı Tekrar ücretsiz kalır; Pro bunlara ek özellikler açar."** |
| 5 | Hedef sayfası "Tarih belli değil ✓" (iOS) | Metinde ✓ yok; seçili hali diğer seçenekler gibi görünür (Android ile aynı). |

iOS denetiminde eklenenler (Android'de de aynı olmalı):
- YDS bilgi satırı: sınav gününde "… · sınav bugün", sınav günü geçtiyse "… · sınav günü geçti" ("0 gün kaldı" yazılmaz).
- Mini deneme sonucu: fark 0 ise "Geçen haftayla aynı" ("+0 puan" ya da "0 puan" yazılmaz).
- Kampanya bildirimleri: mağaza fiyatı henüz yüklenmediyse ya da teklif listesi okunamadıysa (çevrimdışı) bekleyen bildirimler silinmez; yalnız kampanya gerçekten kapalıysa iptal edilir.
- YDS planı sayfasında "Satın alımları geri yükle" plan ya da Pro'yu bulursa sayfa kapanır ve "Planın geri yüklendi" / "Pro geri yüklendi" toast'ı görünür.
- Testler: `ExamGoalTests` (sınav bugün / geçti), `YDSPlanTests` (resultDelta aynı), `NewYearCampaignTests` (son gün metni).
- Dosyalar: `ExamGoal.swift`, `ExamQuiz.swift`, `NewYearCampaign.swift`, `YDSPlan.swift`, `GoalViews.swift`, `CampaignManager.swift`, `PurchaseManager.swift`, `YDSPlanView.swift`.

### 2026-12-08 · 1.4.0 (kurallar `docs/V1_4_PLAN.md`)

Sürüm adı iki tarafta 1.4.0 olur. Her alt madde planın aynı numaralı bölümüdür; sayılar, sinyal
adları ve metinler oradan aynen alınır. Yeni oyun yok; deneme 3 gün kalır.

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Ölçüm: yeni sinyaller, boş parametreler, `app.crashed` | [x] | [x] |
| 2 | Bildirim izni: tur sonunda sor, 3. ve 7. çalışma gününde yeniden, yeni metin | [x] | [x] |
| 3 | Deneme bitiş ekranı herkese gösterilsin (32'den 7'si görmüş) | — | [x] |
| 4 | Deneme bitiş ekranı: kendi sayılarıyla başlık, doğrudan satın alma düğmesi | [x] | [x] |
| 5 | Bahçe: kart + ekran, aşamalar, susama, sula, paylaş, Pro temalar | [x] | [x] |
| 6 | Puan isteme: 2. çalışma günü, yeni anlar; Android'de tetiklenmiyor | [x] | [x] |

**iOS notları (1.4.0):**
- 1 Ölçüm: `UsageSignal` (KelimeCore) tüm sinyalleri kurar; `Usage.paywallShown/purchase` her zaman `source`
  (+ `kind`, `product`), `paywall.moment` `moment=studyDays`, `Usage.widgetInstalled` `family` (WidgetKit adı),
  `Usage.listImported` `source` paste/file/discover. `PurchaseManager.purchase(_:source:)` started/cancelled/failed
  gönderir; `paywall.dismissed` ve `planSelected` `PaywallTracking.swift`. Çökme: MetricKit
  (`Settings/Diagnostics.swift`, `CrashReport` KelimeCore'da). Kaynaksız 12 `paywallShown`: 1.0/1.1 sürümleri
  parametresiz gönderiyordu (1.2'de `source` eklendi, dfb80e0); güncel kodda boş yol yok. Test: `V14Tests`, `UsageSignalTests`.
- 2 Bildirim izni: kural `ReminderAskRule` (1., 3., 7. çalışma günü, gün başına en çok bir, sistem izni cevaplandıysa
  yok); soru tur kapandıktan sonra bir sayfa olarak açılır. Bildirim metni `ReminderPlan.items(thirsty:)`.
- 4 Deneme bitiş: `TrialSummary.headline/primaryTitle/priceLine`, kutucuk "Bahçendeki bitki" ilk ikiden sonra.
- 5 Bahçe: kurallar `Garden` (KelimeCore, FNV-1a özeti ile çeşit); çizim `App/Garden/PlantArt.swift` (Canvas);
  kart Bugün'de kelime kartının altında. Temalar `Garden.Theme`; Pro temalar `source=garden`.
- 6 Puan isteme: `ReviewAskRule.studyDays = 2`, seri 3. ve 7. gün; eski `ReviewPrompt` kaldırıldı (iki sistem
  birlikte çalışıp sınırları deliyordu); "oturumda ödeme ekranı" 30 dakika.
