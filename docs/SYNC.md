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

### 2026-12-21 · 1.4.3 Kampanya bildirimleri (kurallar `docs/V1_4_3_PLAN.md` §7.5) · iOS [ ] Android [x]

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Başlangıç bildirimi "Yeni yıla İngilizceyle girelim mi?" (iOS ilk açılış +3 saat; Android arka plan işi de gönderir, saat kuralları) | [ ] | [x] |
| 2 | Son gün bildirimi yeni metin "Yarın son gün" (önceki metnin yerine), en çok 2 bildirim, iptal kuralları | [ ] | [x] |
| 3 | Profil › "Kampanya bildirimleri" anahtarı (varsayılan açık), sinyaller | [ ] | [x] |

**Android notları (21.12, saat kuralları çekirdek testinde; cihazda denenmedi):** WorkManager işi 12
saatte bir ve her açılışta bakar; teklif o anda okunamazsa gönderilmez. 6 Ocak 12:00 için ayrı bir iş
kurulur (pil tasarrufu birkaç dakika-saat geciktirebilir). Kanal adı "Kampanya bildirimleri".

### 2026-12-21 · 1.4.3 Hedef metinleri, Yanlışlarım, yılbaşı kampanyası (kurallar `docs/V1_4_3_PLAN.md` §4, §6, §7) · iOS [x] Android [x]

Metinler, sayılar, sinyaller ve testler planın ilgili bölümünden aynen.

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Hedef sayfası ve eski kullanıcı kartı yeni metinler, "Benim için hazırla", YÖKDİL/IELTS'te tarih seçici kendiliğinden açılır, toast; kaynak sayfası yeni başlık ve alt metin (§4.1, §4.2, §5) | [x] | [x] |
| 2 | Yanlışlarım: giriş/çıkış, eski yanlışları içe alma, Bugün kartı, Oyna satırı, Kelimeler filtresi (§6.1, §6.2) | [x] | [x] |
| 3 | Yanlışlarım turu, ücretsiz sınır 10, paywall `mistakes`, sinyaller, 6 test (§6.3-§6.6) | [x] | [x] |
| 4 | Kampanya: RevenueCat offering metadata ile açma, yıllık ilk yıl paywall metinleri (§7.1, §7.2) | [x] | [x] |
| 5 | Kampanya: Bugün şeridi, paywall şeridi ve üstü çizili fiyat, 6 Ocak bildirimi, sinyaller ve testler (§7.3-§7.6) | [x] | [x] |

**iOS notları (Hedef metinleri, Yanlışlarım, yılbaşı kampanyası):**
- Hedef: sayfa başlığı "İlerlemeni sana göre ayarlayalım"; satır alt metinleri "Kendi hızında, her gün biraz" ve "Sınavına özel liste ve geri sayım"; tarih satırı "Sınavın ne zaman?"; YÖKDİL/IELTS seçilince tarih seçici (yarından sonrası) kendiliğinden açılır, "Tarih belli değil" kalır; düğme "Benim için hazırla". Eski kullanıcı kartı "Seni daha iyi tanıyalım" / "Hedefini seç, Bugün ekranını sana göre hazırlayalım."; kayıttan sonra toast "Hazır! Bugün ekranın {günlük İngilizce|YDS|YÖKDİL|IELTS} için ayarlandı." (`GoalChoice.readyToast`). Kaynak sayfası "Son bir soru: bizi nereden duydun?" + "Seni buraya getiren yolu bilmek, senin gibi daha çok kişiye ulaşmamızı sağlar."
- Yanlışlarım: tablo `mistake` (migration v8), kurallar `Mistakes` (KelimeCore). Giriş: Hızlı Tekrar/oyun/Cümle Kur/Boşluğu Doldur'da yanlış cevap, bulmacada ipucu kullanımı. Çıkış: son yanlıştan sonra iki ayrı günde doğru (yanlışın günü dahil; bir günde en çok bir sayım; araya yeni yanlış sayacı sıfırlar). İçe alma: `review_log` son 30 gün, aynı kurallarla tekrar oynatılır (tek sefer, v8). **Bulmaca ipuçları `review_log`'a yazılmadığı için geçmişten alınamaz; yalnızca yeni ipuçları girer.** Bugün kartı >= 3 kelimede (üstteki sıra: kampanya, hedef kartı, sınav kartı, Yanlışlarım); Oyna'da "Yanlışlarım · N" satırı (0 ise soluk); Kelimeler filtresi "Yanlışlarım".
- Tur: en çok 15 kelime, en yeni yanlış önce; ücretsiz yalnızca en eski 10 giriş (11. ve sonrası Kelimeler'de kilitli, "N kelimenin hepsini tekrar etmek için Pro" -> paywall `mistakes`). Tur sonu "{d}/{N} doğru · {k} kelime listeden çıktı" (k=0 ise ikinci kısım yok); liste 10'u geçince bir kez "{N} zayıf kelimen var, ilk 10'unu çalışıyorum." `streak.day` kaynağı `mistakes`. Sinyaller `mistakes.opened` {count, source today|play|words}, `mistakes.round.finished` {words, correct, removed}.
- Kampanya: `NewYearCampaign` (KelimeCore) RevenueCat `default` offering metadata'sını çözer: `campaign=newyear`, `ends` (ISO 8601, +03:00), `lifetime_was`, `yearly_after`; metadata yok ya da `ends` geçtiyse hiçbir şey görünmez. Bugün şeridi en üstte ("Yılbaşına özel" / "Ömür boyu Pro {fiyat} ({eski} yerine) · 7 Ocak'a kadar", son gün "... · bugün son gün", "İncele" -> paywall `newyear`, ömür boyu seçili); × 3 gün gizler, son 2 günde (6 Ocak) kapatılmış olsa bile bir kez daha çıkar; ömür boyu sahibine yok, aylık/yıllık abonelere var. Paywall üst şeridi "Yılbaşına özel · 7 Ocak'a kadar", ömür boyu kartında üstü çizili eski fiyat + "%N indirim" (aşağı yuvarlanır, 399,99/599,99 -> %33). Yıllık planda ilk yıl indirimi (peşin ödeme) varsa not "İlk yıl {fiyat}, sonra yılda {normal}", düğme "Yıllık Pro'yu al", yasal not "İlk yıl {fiyat} tek seferde alınır; sonra her yıl {normal} olarak yenilenir. İstediğin zaman iptal edebilirsin."; ücretsiz deneme ve hak yoksa eski metinler. 6 Ocak 12:00 yerel bildirim ("Yılbaşı fırsatı yarın bitiyor: Ömür boyu Pro {fiyat}."), yalnız Pro olmayan ve bildirim izni olan; kampanya kapanırsa iptal edilir; dokununca paywall `newyear`. Sinyaller `campaign.banner.shown|tapped|dismissed`, `campaign.notification.opened`, `Usage.purchase` + `campaign=newyear`.
- Testler: `MistakesTests` (giriş/çıkış, sıfırlama, ipucu, ücretsiz 10 / Pro 15, 30 gün içe alma, kart eşiği, metinler, filtre), `NewYearCampaignTests` (metadata yok, süre geçti, 3 gün gizleme + 6 Ocak, ömür boyu sahibi, indirim yüzdesi, bildirim kuralı, yıllık metinler), `GoalTests` (toast metni).
- Dosyalar: `Learning/Mistakes.swift`, `Models/NewYearCampaign.swift`, `Models/ExamGoal.swift`, `Database/Migrations.swift`; `App/Today/TodayView.swift`, `App/MainTabView.swift`, `App/Words/*`, `App/Review/QuickReviewView.swift`, `App/Store/CampaignManager.swift`, `PurchaseManager.swift`, `PaywallDesigns.swift`, `App/Onboarding/GoalViews.swift`, `OnboardingView.swift`.

**Android notları (iOS için; 21.12, derlendi ve çekirdek testleri (`MistakesTest`, `CampaignTest`) geçti;
cihazda ve gerçek mağaza metadata'sıyla denenmedi):**
- **Lead, mağaza:** Android'de "ilk yıl" metinleri yalnız RevenueCat'in varsayılan teklifinde ücretsiz
  dönem yoksa çıkar. RevenueCat ücretsiz denemeyi indirimli ilk yıla tercih eder: kampanya boyunca
  deneme teklifi kapatılmalı ya da `rc-ignore-offer` etiketi almalı.
- Yanlışlarım yeni tablo açmaz: `review_log` üzerinden hesaplanır (ipuçları `mistake_hints` ayarında,
  başlangıç günü `mistakes_since`). Widget quiz'inde yanlış, kelimeyi listeye sokmaz ama listedeyse
  sayacı sıfırlar.
- Paywall alt metinleri planda yoktu: `mistakes` "Zayıf kelimelerinin hepsini tekrar et.", `newyear`
  "Ömür boyu Pro yılbaşına özel fiyatla."
- Kampanya metinlerinde TL fiyatı metadata'daki gibi "399,99 TL" yazılır (mağaza "₺399,99" verir).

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
