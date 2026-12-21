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

### 2026-12-21 · 1.4.3 Arkadaşını davet et (kurallar `docs/V1_4_3_PLAN.md` §3) · iOS [x] Android [x]

Arkadaş kodu kullanınca ikisine 1 hafta Pro (RevenueCat promosyon, sunucu verir). Metinler, kod
biçimi, sınırlar, sinyaller ve testler planın §3'ünden aynen.

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Profil › "Arkadaşını davet et" sayfası (kod, kopyala, paylaş, durum); "Arkadaşına öner" kalkar (§3.2) | [x] | [x] |
| 2 | "Davet kodun var mı?" (onboarding son adım) + Profil › "Davet kodum var" (7 gün), sonuç metinleri (§3.2) | [x] | [x] |
| 3 | Android: Install Referrer `utm_content` ile otomatik claim (§3.2) | — | [x] |
| 4 | Davet edene şerit, 6 saatte bir durum (§3.2); paylaşım linklerine `r` (§2.6) | [x] | [x] |
| 5 | Sinyaller `invite.*` (§3.5) ve 6 test (§3.6) | [x] | [x] |

Sunucu (lead): `supabase/functions/referral/index.ts`, `supabase/migrations/20261221000000_referrals.sql`,
uç `https://elqtyiuvalanlsxuawar.supabase.co/functions/v1/referral` (publishable key ile, `apikey` ve
`Authorization: Bearer` başlıkları). `site/indir.html`: `r` varsa Play `utm_content={KOD}`, iPhone'da kod
sayfası + "Kodu kopyala ve App Store'a git". Henüz yayında değil (aşağıdaki not); istemci önce yazılabilir.

**Android notları (iOS için; 21.12, derlendi ve çekirdek testleri sahte sunucuyla geçti; cihazda ve
gerçek sunucuda denenmedi):**
- İstemci mantığı `core/review/Invites.kt` (`InviteRules`, `Invites`), testler `InviteTest`.
- Şeritteki N = son gösterimden beri **verilen hafta** sayısı (`weeks` farkı), `joined` farkı değil:
  sınır (10) aşılınca hafta eklenmediği için yanlış söz verilmesin. Hesap değişince eski haftalar
  şerit olarak gösterilmez.
- Referrer kodu sunucuya ulaşılamazsa saklanır, sonraki açılışta yeniden denenir; sunucu bir kez
  cevap verince bir daha denenmez.
- "Davet kodum var" süresi: kurulum anından 7×24 saat (sunucuyla aynı).
- Durum, açılışta ve öne gelince sorulur (6 saatte bir; RevenueCat kimliği değişince hemen), davet
  sayfası açılınca her zaman. Kod böylece ilk açılışta üretilir ve paylaşım linklerine `r` girer.
- "Arkadaşına öner" ile `share.app` sinyali ve `k=profile` kalktı.

**iOS notları (21.12, çekirdek testleri geçti, simülatör derlemesi başarılı; sunucu yayında olmadığı için yalnız sahte aktarımla denendi, cihazda denenmedi):**
- İstemci mantığı `KelimeCore/Share/Invite.swift` (`InviteCode`, `InviteClient` + `InviteTransport`, `InviteRules`), testler `InviteTests`; uygulama tarafı `App/Share/Invite.swift` (`InviteManager`, `InviteView`, `InviteCodeEntryView`, `InviteBanner`).
- Şerit N = son bakıştan beri verilen hafta farkı; RevenueCat kimliği değişince eski haftalar şerit olmaz. Durum açılışta/öne gelince en çok 6 saatte bir, davet sayfası açılınca her zaman; kod UserDefaults'ta önbellekte, paylaşım linklerine `r` oradan girer.
- `device` = `identifierForVendor`'ın SHA-256 hex'i; `installed_at` = kurulum gününün başlangıcı (ISO 8601). "Davet kodum var" kurulum gününden 7 takvim günü görünür (gün 0-6); `used` cevabı da satırı gizler. Kod kabul edilince RevenueCat bilgisi yenilenir.
- Onboarding'de son adımda "Davet kodun var mı?" metin düğmesi; Ayarlar'da "Arkadaşına öner" ve `share.app` kalktı, yerine "Arkadaşını davet et".


### 2026-12-21 · 1.4.3 Paylaşım anları (kurallar `docs/V1_4_3_PLAN.md` §2) · iOS [x] Android [x]

Sürüm adı iki tarafta 1.4.3 olur (build'i kullanıcı isteyince). Anlar, sınırlar, metinler, link,
sinyal adları ve testler planın §2'sinden aynen alınır. Paylaşıma ödül yok.

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | `ShareMomentPolicy` (§2.1, §2.2) + 8 test senaryosu (§2.9) | [x] | [x] |
| 2 | Sonuç ekranlarında satır içi paylaşım kartı (§2.3, §2.4) | [x] | [x] |
| 3 | Kilometre taşı kartı + bütün kartlarda "@kilitkelime" alt satırı (§2.5) | [x] | [x] |
| 4 | Kaynak etiketli link, elle paylaşımlar dahil (§2.6) | [x] | [x] |
| 5 | Sinyaller `share.prompt.*`, `share.completed`, `share.card.moment`; Android `install.referrer` (§2.7) | [x] | [x] |
| 6 | Liste paylaşımı ücretsiz (§2.8); Ayarlar › "Paylaşım önerileri" anahtarı (§2.2) | [x] | [x] |

Ortak (lead, yapıldı): `site/indir.html` `?k=` okur, `web.download` sinyali, App Store `ct=share_{k}`
(`pt=128410144`), Play `utm_campaign={k}`; `site/gizlilik.html` notu.
`main`'e 1.4.3 ile gider.

**iOS notları (21.12, çekirdek testleri 351 geçti, simülatör derlemesi başarılı, cihazda denenmedi):**
- Kurallar `KelimeCore/Share/ShareMomentPolicy.swift`; testler `ShareMomentPolicyTests.swift` (8 senaryo + ek). Durum UserDefaults'ta JSON.
- Eşik, ekran açılırken "ulaşılan en yüksek eşik" olarak bulunur; sorulan ya da sınır/öncelik yüzünden geçilen eşik tüketilir. Kurulum günü, ertesi gün, onboarding ve ayar kapalıyken hiçbir şey tüketilmez. Kurulum günü = ilk açılış günü ile veritabanındaki en eski çalışma/cevap gününün küçüğü; 1.4.2'den güncelleyen, çalışmışsa 2 gün beklemez.
- Sessizlik: `quietThrough = üçüncü ret günü + 14`, ancak bugün > quietThrough olunca sorulur (ilk soru D+15), Android ile aynı. 7 günlük tür sınırı ve haftada 3 sınırı "7 gün önce" serbest.
- İptal `share.prompt.dismissed` göndermez, yalnız sayaca eklenir. Ayar anahtarı "HATIRLATMA VE TELAFFUZ" bölümünde (ayrı Bildirimler bölümü yok).
- Liste: dosya ve link ücretsiz, Keşfet'te herkese açmak Pro; `share` paywall kaynağı duruyor.

**Android notları (iOS için; 21.12, derlendi ve çekirdek testleri geçti, cihazda denenmedi):**
- Eşik "o turda geçildi" ile bulunur: tur açılırken ve sonuçta sayılar karşılaştırılır
  (`ShareProgress.snapshot/candidates`). Güncelleyen eski kullanıcıya geçmiş eşik sorulmaz.
- Seçili sınav: geri sayım sınavı; yoksa YDS listesi açıksa YDS.
- `round`: Kelime Avı'nda ayrıca harf ipucu kullanılmamış olmalı. Hızlı Tekrar'ın kartı `Sonuç`
  ("HIZLI TEKRAR" / "N / N doğru" / "hatasız tur").
- Liste: link (`liste.html`) ve dosya ücretsiz; Keşfet'te herkese açmak Pro kaldı, bu yüzden `share`
  paywall kaynağı duruyor. Liste metni: liste linki + boş satır + davet cümlesi (`k=list`).
- Elle paylaşımda metin yalnız davet cümlesi; `k` = word, puzzle, round, weekly, streak, garden,
  profile, list.
- `share.completed` yalnız görsel kartlarda (Bahçe dahil) gönderilir.
- İptal: paylaşım sayfasından uygulama seçilmeden dönülürse red sayılır. Bazı Android sürümlerinde
  sistemin "Kopyala" düğmesi geri çağrı vermeyebilir; o zaman iptal sayılır.
- Bahçe kartında alt satır, bitkiler alt kenara indiği için üstte "Kilit Kelime" adının altında.
- `QueriesTest` YDS sayısı 355 → 1055 (içerik 37d0a0e ile büyüdü); iOS `QueriesTests.swift:154`
  hâlâ 355 bekliyor.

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
