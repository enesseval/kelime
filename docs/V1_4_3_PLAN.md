# 1.4.3 planı

Yön (karar 21.12): uygulama genel kalır; sınav, ikinci bir giriş kapısıdır. 1.4.3 büyüme sürümüdür:
1. Yılbaşı kampanyası (karar 21.12): ömür boyu 699,99 → **499,99 TL** (%28; karar 22.12, mağazadaki normal fiyat 699,99), yıllık ilk yıl 249,99 →
   **179,99 TL**, aylık aynı. 1.4.3 mağazada yayına girdiği gün başlar, **7 Ocak** sonunda biter.
   Build "onaydan sonra elle yayınla" ile gönderilir; onay gelince indirim ve sürüm aynı anda açılır.
   Uygulama içi şerit ve paywall: §7.
2. **Paylaşım anları** (bu belgede, §2).
3. **Arkadaşını davet et** (1 hafta Pro ikinize, §3).
4. Ölçüm: paylaşım hunisi (§2.7), kaynak etiketli indirme linki (§2.6), **"Nereden duydun?"** (§5).
5. **Yanlışlarım** (§6).
6. **Hedef seçici** (§4).
7. **YDS Hazırlık Planı** (§8): ayrı ürün, 149 TL tek sefer, 28 Mart 2027 YDS gününde biter. Yalnız bu
   sınav dönemi; sonraki YDS tutarsa yeniden değerlendirilir. 1.4.3'te çıkar (karar 21.12: 1.4.4'e iş kalmaz).
8. Mağaza: alt başlık, anahtar kelimeler, yeni ekran görüntüleri, 7 özel sayfa.

İçerik: YDS listesi 1.036 kelime (commit 37d0a0e), 1.4.3 ile `main`'e gider.

## 2. Paylaşım anları

**Amaç:** Kullanıcıyı, gurur duyduğu anda, tek dokunuşla paylaşmaya çağırmak. Her paylaşım
indirme linkini taşır, kaynak etiketiyle. Kim paylaşıyor, nereye paylaşıyor ve paylaşımdan kim
geliyor, ölçülür.

**Ödül yok.** Paylaşım karşılığında Pro, indirim ya da uygulama içi bir şey verilmez (App Store
kuralı). Ödül yalnızca arkadaş daveti (madde 3) ile verilir; davet, paylaşmaya değil arkadaşın
uygulamayı kurup açmasına bağlıdır.

### 2.1 Anlar

Kontrol, ilgili sonuç ekranı açılırken yapılır. Aynı ekranda birden çok an tutarsa en üstteki
seçilir (öncelik sırası tablodaki sıra).

| An (`moment`) | Ne zaman | Kart |
|---|---|---|
| `streak` | Seri 3, 7, 14, 30, 50, 100, 200, 365 güne ulaştı (o günün ilk sayılan çalışmasının sonunda) | Kilometre taşı |
| `listDone` | Kendi listesindeki (en az 10 kelime) bütün kelimeler öğrenildi | Kilometre taşı |
| `exam` | Seçili sınav listesinde öğrenilen kelime 50, 100, 250, 500, 750, 1000 oldu | Kilometre taşı |
| `words` | Toplam öğrenilen kelime 50, 100, 250, 500, 1000, 1500, 2000 oldu | Kilometre taşı |
| `weekly` | Haftalık özet açıldı; o hafta en az 3 çalışma günü ve en az 10 yeni kelime var | Haftalık özet |
| `puzzle` | Günün Bulmacası ipucusuz çözüldü | Bulmaca sonucu |
| `round` | Hızlı Tekrar ya da oyun turu: en az 10 kelime, hepsi doğru | Sonuç |

- Eşik anları (`streak`, `exam`, `words`) her eşik için **ömür boyu bir kez** sorulur. Bir eşik
  sorulmadan geçildiyse (ör. sınır yüzünden) sonradan sorulmaz; sıradaki eşik beklenir.
- `listDone` her liste için bir kez sorulur.
- `weekly`, `puzzle`, `round` aynı an türü için 7 günde en çok bir kez sorulur.
- `exam` yalnız seçili sınav listesi için sorulur (hedef seçici, madde 6; o gelmeden YDS listesi
  açıksa YDS).

### 2.2 Sınırlar

- Uygulamanın kurulduğu gün ve ertesi gün hiç sorulmaz. Onboarding'de hiç sorulmaz.
- Günde en çok 1, son 7 günde en çok 3 kez sorulur.
- O gün bir paywall ya da puanlama isteği gösterildiyse sorulmaz. Paylaşım sorulduysa o gün
  `moment` paywall'ı ve otomatik puanlama isteği gösterilmez.
- Üst üste 3 kez "Şimdi değil" (ya da paylaşım sayfasının iptali) → 14 gün hiç sorulmaz. Bir
  paylaşım tamamlanınca sayaç sıfırlanır.
- Ayarlar › Bildirimler'in altında "Paylaşım önerileri" anahtarı, varsayılan açık. Kapalıyken
  hiç sorulmaz; elle paylaşım düğmeleri çalışmaya devam eder.

### 2.3 Görünüm

Pencere değil: sonuç ekranının içinde, ana içeriğin altında bir kart.
- Başlık (an metni, §2.4), alt satır: "Bir arkadaşına göster, o da kilit ekranında öğrensin."
- Düğmeler: **Paylaş** (birincil) ve **Şimdi değil** (metin düğmesi).
- Paylaş: kartın görseli + paylaşım metni ile sistem paylaşım sayfası açılır (önizleme sayfası yok).
- Kart, o ekrandan çıkılınca kaybolur; aynı an tekrar sorulmaz.

### 2.4 Metinler (aynen)

| An | Kart başlığı | Paylaşım metni (özet) |
|---|---|---|
| `streak` | "{N} günlük seri!" | "{N} gündür her gün İngilizce çalışıyorum." |
| `listDone` | "{ad} listesini bitirdin" | "{ad} listemdeki {N} kelimenin hepsini öğrendim." |
| `exam` | "{sınav} listesinden {N} kelime" | "{sınav} listesinden {N} kelime öğrendim." |
| `words` | "{N} kelimeye ulaştın" | "{N} İngilizce kelime öğrendim." |
| `weekly` | "Bu hafta {N} kelime öğrendin" | "Bu hafta {N} yeni İngilizce kelime öğrendim." |
| `puzzle` | "İpucusuz çözdün · {süre}" | "Günün bulmacasını ipucusuz çözdüm." |
| `round` | "{N}/{N}, hepsi doğru" | "{N} kelimelik turu hatasız bitirdim." |

Paylaşım metni = özet + boşluk + "Kilit Kelime ile kilit ekranında her gün İngilizce: {link}"

Sınav adı: YDS, YÖKDİL, IELTS. Süre biçimi bulmaca sonucundakiyle aynı (3:12).

Elle paylaşımlar da aynı linki kullanır (§2.6): kelime kartı `k=word`, Profil › "Arkadaşını davet et"
`k=invite` (§3; eski "Arkadaşına öner" satırının yerine), liste paylaşımı `k=list`, elle açılan haftalık özet
`k=weekly`, bulmaca/oyun sonucu `k=puzzle` / `k=round`.

### 2.5 Kartlar

- **Kilometre taşı (yeni tür, mevcut Seri kartının düzeni):** üstte küçük etiket, ortada büyük
  sayı, altında bir satır. `streak`: "SERİ" / {N} / "gün üst üste". `words`: "KELİME" / {N} /
  "kelime öğrendim". `exam`: "{sınav}" / {N} / "{sınav} kelimesi öğrendim". `listDone`: "LİSTE" /
  {N} / "{ad} tamam" (ad 24 karakterden uzunsa "…" ile kısalır).
- Bütün paylaşım kartlarının alt satırı: "Kilit ekranında İngilizce · @kilitkelime".
- `share.card` sinyalinin `kind` değeri yeni kart için "Kilometre taşı".

### 2.6 Link

`https://enesseval.github.io/kelime/indir.html?k={kaynak}&p={ios|android}`
- `k`: an adı ya da elle paylaşım kaynağı (§2.4). Yalnız `[a-z]`, en çok 16 karakter.
- `p`: paylaşan cihazın platformu (bilgi için; yönlendirme açanın cihazına göre yapılır).
- `r`: kullanıcının davet kodu (§3). Kodu varsa bütün paylaşım linklerine eklenir.

`indir.html` (lead yapar, `site/`): `k` geçerliyse kimliksiz `web.download` sinyali gönderir
(`source` = k, `device` = ios/android/other), sonra yönlendirir:
- iPhone → App Store kampanya linki: `ct=share_{k}` (`pt=128410144`). Sonuç ASC › Edinme › Kampanyalar'da görünür.
- Android → Play linki + `referrer=utm_source=kilitkelime&utm_medium=share&utm_campaign={k}`.
  Sonuç Play Console › Edinme raporlarında görünür.
- TikTok/Instagram gibi dış kaynaklar da aynı linki kullanır: `k=tiktok`, `k=ig`.

### 2.7 Ölçüm (TelemetryDeck, iki platformda aynı ad ve değerler)

- `share.prompt.shown` {`moment`}
- `share.prompt.tapped` {`moment`}
- `share.prompt.dismissed` {`moment`}
- `share.card` (var olan; sayfa açıldığında) + yeni parametre `moment` (an adı ya da elle
  paylaşımda `manual`)
- `share.completed` {`kind`, `moment`, `target`}: paylaşım tamamlanınca. `target`: `instagram`,
  `whatsapp`, `x`, `telegram`, `messages`, `copy`, `save`, `other`. iOS `UIActivity.ActivityType`
  ile, Android seçilen paket adından (`IntentSender` geri çağrısı) eşlenir. İptal → gönderilmez,
  §2.2'deki "Şimdi değil" sayacına eklenir.
- Android: ilk açılışta Play Install Referrer okunur, `utm_campaign` varsa bir kez
  `install.referrer` {`source`, `campaign`} gönderilir.

### 2.8 Liste paylaşımı ücretsiz

Liste paylaşma (`.kelimelist` / `liste.html` linki) ücretsiz kullanıcıya da açılır; `share`
paywall kaynağı yalnız Pro'ya özel başka paylaşım kalmadıysa kaldırılır.

### 2.9 Testler (iki tarafta aynı senaryolar)

`ShareMomentPolicy` saf mantık (tarih, sayaçlar, ayar girdi; an çıktı):
1. Kurulum günü ve ertesi gün seri 3 → yok; 3. gün → `streak`.
2. Aynı gün ikinci an → yok. 7 günde 4. an → yok.
3. Aynı gün paywall gösterildi → yok; paylaşım sorulan gün `moment` paywall'ı → yok.
4. 3 kez "Şimdi değil" → 14 gün yok; 15. gün → var; paylaşım tamamlanınca sayaç 0.
5. Seri 7 ve kelime 100 aynı anda → `streak` (öncelik); kelime 100 bir daha sorulmaz.
6. `round` bugün soruldu → 6 gün sonra yok, 7 gün sonra var.
7. Ayar kapalı → hiçbiri.
8. Link: `k` ve `p` doğru, metin §2.4'teki gibi.

## 3. Arkadaşını davet et

**Kural:** Davet edilen arkadaş uygulamayı kurup davet kodunu kullanınca ikisine de 1 hafta Pro.
Ödül paylaşmaya değil, arkadaşın gelmesine bağlıdır. Pro RevenueCat "promotional" yetkisiyle
verilir (`kelime_widget_pro`, satın alma değil); iki platformda ve hesapla girişte aynı çalışır.

### 3.1 Kod

- Her kullanıcının 6 karakterlik bir davet kodu olur: `ABCDEFGHJKMNPQRSTUVWXYZ23456789`
  harflerinden (karışan 0/O, 1/I/L yok). Kod sunucuda, ilk istendiğinde RevenueCat kullanıcı
  kimliğine (`appUserID`) bağlanarak üretilir ve değişmez.
- Hesapla giriş yapınca RevenueCat kimliği değişirse kod yeniden istenir (yeni kimliğe yeni kod).

### 3.2 Akış

**Davet eden:** Profil › "Arkadaşını davet et" satırı (Uygulama bölümünde "Arkadaşına öner"in
yerine; o satır kalkar). Açılan sayfada:
- Başlık "Arkadaşını davet et", alt satır "Arkadaşın uygulamayı kurup kodunu girince ikinize de
  1 hafta Pro."
- Kod büyük harflerle, dokununca kopyalanır ("Kopyalandı").
- **Davet linkini paylaş** düğmesi: sistem paylaşım sayfası, metin aynen:
  "Kilit ekranında her gün İngilizce kelime öğreniyorum. Kilit Kelime'yi kur, {KOD} koduyla
  ikimiz de 1 hafta Pro kazanalım: {link}"; link `indir.html?k=invite&r={KOD}&p={ios|android}`.
- Altında durum: "{N} arkadaşın katıldı · {N} hafta Pro kazandın" (N=0 ise satır yok).
- Üst sınır 10 arkadaş (10 hafta). Sınıra gelince durum satırı: "10 arkadaş sınırına ulaştın,
  teşekkürler!"; kod ve paylaşım çalışmaya devam eder, yeni arkadaş yine 1 hafta alır.

**Davet edilen:**
- Android: Play Install Referrer'da `utm_content={KOD}` varsa ilk açılışta kod kendiliğinden
  kullanılır (soru yok).
- iOS ve elle: Onboarding'in son adımında küçük metin düğmesi "Davet kodun var mı?" ve Profil ›
  "Davet kodum var" satırı (kurulumdan sonraki ilk 7 gün görünür, kod kullanıldıysa görünmez).
  6 harflik alan, büyük harfe çevrilir, boşluklar atılır; düğme "Kullan".
- Sonuç metinleri (aynen):
  - Oldu (`granted` true; ardından RevenueCat bilgisi yenilenir): "1 hafta Pro'n açıldı. Arkadaşına da 1 hafta eklendi."
  - Oldu ama `granted` false: "Kodun kaydedildi, Pro'n birazdan açılacak." (sunucu sonraki `code` çağrısında yeniden dener)
  - Kod yok: "Bu kod bulunamadı."
  - Kendi kodu: "Kendi kodunu kullanamazsın."
  - Daha önce kod kullanılmış (bu cihaz ya da hesap): "Bu cihazda bir davet kodu zaten kullanıldı."
  - Süre geçti (kurulumdan 7 günden sonra): "Davet kodları kurulumdan sonraki 7 gün içinde kullanılır."
  - Bağlantı hatası ya da `error`: "Bağlanılamadı, birazdan tekrar dene."

**Davet edene haber:** Uygulama açılınca (en çok 6 saatte bir) durum sorulur; son bakıştan beri
yeni katılan varsa Bugün ekranında bir kez şerit: "{N} arkadaşın katıldı, {N} hafta Pro eklendi."

### 3.3 Süre

Her ödül, kişinin mevcut promosyon Pro bitişinin (yoksa şu anın) üstüne 7 gün ekler; birden çok
davet birikir. Ücretli Pro'su (abonelik ya da ömür boyu) olan davet edenin sayacı yine artar.
Pro süresi biten kullanıcıya deneme bitişi gibi davranılır (mevcut kurallar).

### 3.4 Sunucu (lead, `supabase/`)

Edge Function `referral` (JWT doğrulaması kapalı; uygulama publishable key ile çağırır), POST JSON:
- `{"action":"code","rc_id"}` → `{"code","joined","weeks","capped"}`
- `{"action":"claim","code","rc_id","device","platform","installed_at"}` → `{"ok":true,"granted":true|false}` ya da
  `{"ok":false,"reason": "not_found" | "self" | "used" | "expired"}`
- `device`: iOS `identifierForVendor`, Android `Settings.Secure.ANDROID_ID`; uygulama SHA-256'sını
  gönderir. `installed_at`: ilk açılış zamanı (ISO 8601).
- Bir `rc_id` ve bir `device` en çok bir kez kod kullanabilir. Davet eden 10'dan fazla ödül almaz.
- Ödül: RevenueCat REST `POST /v1/subscribers/{id}/entitlements/kelime_widget_pro/promotional`
  (`end_time_ms` ile birikir). Gizli anahtar yalnız sunucuda (`REVENUECAT_SECRET_KEY`).
- RevenueCat isteği başarısızsa kayıt "bekliyor" kalır, bir sonraki `code` çağrısında yeniden denenir.

### 3.5 Ölçüm

`invite.opened` (davet sayfası), `invite.shared` {`target`}, `invite.codeCopied`,
`invite.claim` {`result`: ok/not_found/self/used/expired/error, `auto`: true/false},
`invite.rewardSeen` {`count`}. Web: `web.download` `source=invite`.

### 3.6 Testler

1. Kod biçimi ve harf kümesi; girişte küçük harf ve boşluk temizlenir.
2. "Davet kodum var" satırı 7. günün sonunda kaybolur, kod kullanıldıysa hiç görünmez.
3. Android: referrer'da `utm_content` varsa ilk açılışta bir kez otomatik claim, ikinci açılışta yok.
4. Sonuç metinleri her `reason` için §3.2'deki gibi.
5. Paylaşım linkine `r` eklenir; kod yoksa eklenmez.
6. Şerit: yeni katılan yoksa görünmez, gösterildikten sonra aynı sayı için tekrar görünmez.

## 4. Hedef seçici

**Amaç:** Sınava hazırlananı ilk dakikada tanımak ve ona sınav listesini göstermek; uygulama genel
kalır (varsayılan "Günlük İngilizce"). Seçim, var olan sınav ayarlarını (Profil › SEVİYE VE SINAV:
Sınav geri sayımı anahtarı, Sınav, Sınav tarihi) yazar; yeni bir ayar deposu yok.

### 4.1 Tanıtım sayfası

Seviye sayfasından hemen sonra yeni sayfa; `onboarding.step` adı `goal`, sonraki sayfaların `step`
numarası kayar.
**Ton (karar 21.12):** soru sormuyoruz, kişiye özel hazırlık yapıyoruz. Kullanıcı önemli
olduğunu hissetmeli: "senin için", "sana göre" dili; sınav sorgusu gibi durmamalı.
- Başlık: **"İlerlemeni sana göre ayarlayalım"**
- Alt metin: **"Hedefini seç; kelime listeni, Bugün ekranını ve geri sayımını buna göre hazırlayalım."**
  (Android'in önceki alt metninin yerine.)
- Seçenekler (tek seçim, varsayılan seçili "Günlük İngilizce"):
  - "Günlük İngilizce", alt satır "Kendi hızında, her gün biraz"
  - "YDS", "YÖKDİL", "IELTS"; ortak alt satır "Sınavına özel liste ve geri sayım"
- Sınav seçilince altında **"Sınavın ne zaman?"** satırı açılır:
  - YDS: 28 Mart 2027 hazır seçili (değiştirilebilir).
  - YÖKDİL ve IELTS: seçilir seçilmez tarih seçici kendiliğinden açılır (bugünden sonraki günler);
    kullanıcıdan tarih istenir. Altında küçük metin düğmesi "Tarih belli değil" kalır (tarihsiz devam).
- Düğme: **"Benim için hazırla"** (bu sayfada "Devam" yerine).
- Yazdığı ayar: Günlük → geri sayım kapalı, sınav yok. Sınav → sınav = seçilen, tarih = seçilen
  (ya da yok), geri sayım anahtarı açık. Geri sayımın kilit ekranında görünmesi eskisi gibi Pro'dur.

### 4.2 Var olan kullanıcı

1.4.3'ten önce tanıtımı bitirmiş ve sınavı seçili olmayan kullanıcıya Bugün ekranının üstünde
**bir kez** kart: başlık **"Seni daha iyi tanıyalım"**, alt metin **"Hedefini seç, Bugün ekranını
sana göre hazırlayalım."**, aynı 4 seçenek yan yana küçük düğmeler; sınav seçilince "Sınavın ne
zaman?" satırı (§4.1 kuralları) kartın içinde açılır, "Kaydet". Kaydedince kısa bildirim (toast):
**"Hazır! Bugün ekranın {hedef} için ayarlandı."** ({hedef}: "günlük İngilizce", "YDS", "YÖKDİL",
"IELTS"). Sağ üstte kapat (×).
Seçim ya da kapatma sonrası bir daha çıkmaz. Paylaşım kartı (§2) ile aynı gün çıkmaz; ikisi
tutarsa bu kart önce.

### 4.3 Sınav seçilince Bugün

Var olan sınav planı kartı, hedef sınavsa **herkese** görünür:
- Başlık: "{sınav}'ye {N} gün" (YDS -ye, YÖKDİL ve IELTS -e; var olan `ExamCountdownLine` eki);
  tarih yoksa "{sınav} listesi".
- Satır: "Listede {toplam} kelime · öğrendiğin {n}".
- Düğme "Çalış": sınav listesiyle Hızlı Tekrar (sınav listeleri ücretsiz, değişmez).
- Pro'da (deneme dahil) kartın günlük hedef satırı eskisi gibi. Pro değilse günlük hedef satırının
  yerine kilitli satır "Günlük plan ve mini sınav" → hedef YDS ise YDS planı sayfası (§8.3),
  YÖKDİL/IELTS ise paywall `examPlan`.
- Profil › SEVİYE VE SINAV'da "Sınav geri sayımı" anahtarının yerine **"Hedef"** satırı: değeri
  "Günlük İngilizce" / "YDS" / …; dokununca §4.1'deki seçenekler ve tarih. Sınav ve Sınav tarihi
  satırları hedef sınavken görünür (eskisi gibi).

### 4.4 Ölçüm

`goal.selected` {`goal`: daily / yds / yokdil / ielts, `date`: set / none, `source`: onboarding /
today / profile}. Paylaşım anlarındaki `exam` anı (§2.1) seçili hedef sınava bakar.

### 4.5 Testler

1. Tanıtımda YDS → sınav YDS, tarih 28.03.2027, geri sayım açık; Günlük → kapalı.
2. YÖKDİL + "Tarih belli değil" → sınav YÖKDİL, tarih yok; Bugün başlığı "YÖKDİL listesi".
3. Eski kullanıcı kartı: sınav seçiliyse çıkmaz; bir kez kapatılınca bir daha çıkmaz.
4. Pro değilken Bugün kartı görünür, günlük hedef satırı kilitli.
5. Sınav günü geçince (var olan kural) kart ve geri sayım kapanır; hedef "Günlük İngilizce" olur.

## 5. Nereden duydun?

Tanıtımda hedef sayfasından hemen sonra, tek dokunuşluk sayfa; `onboarding.step` adı `source`.
- Başlık: **"Son bir soru: bizi nereden duydun?"**
- Alt metin: **"Seni buraya getiren yolu bilmek, senin gibi daha çok kişiye ulaşmamızı sağlar."**
- Seçenekler (bu sırayla, tek dokunuş seçip sonraki sayfaya geçer): "Instagram", "TikTok",
  iOS "App Store'da arama" / Android "Google Play'de arama", "Arkadaşım önerdi",
  "Öğretmen ya da kurs", "YouTube", "Diğer".
- Sağ üstte "Geç" (değer `skipped`).
- Davet kodu tanıtımdan önce otomatik kullanıldıysa (Android referrer, §3.2) sayfa gösterilmez,
  değer `invite`.
- Var olan kullanıcıya sorulmaz.

Değerler: `instagram`, `tiktok`, `store`, `friend`, `teacher`, `youtube`, `other`, `skipped`,
`invite`. Cihazda saklanır (`heard_from`) ve şu sinyallere `heardFrom` parametresi olarak eklenir:
`onboarding.source` {`heardFrom`} (seçimde bir kez), `Usage.purchase`, `goal.selected`,
`share.completed`, `invite.claim`. Böylece satın alma ve paylaşım kaynağa göre ayrılır.

Testler: seçim saklanır ve `Usage.purchase` parametresine eklenir; "Geç" → `skipped`; otomatik davet
→ sayfa yok, `invite`.

## 6. Yanlışlarım

**Amaç:** Kişinin zorlandığı kelimeleri kendiliğinden toplayıp ona özel bir tekrar sunmak ("senin
zayıf kelimelerin"). Ücretsizde ilk 10 kelime; Pro'da (deneme dahil) ve YDS Hazırlık Planı'nda sınırsız.

### 6.1 Listeye giriş ve çıkış

- **Girer:** Hızlı Tekrar'da ya da bir oyunda (Kelime Avı, Eşleştir, Hangisi, Cümle Kur, sınav listesi
  turu) kelimeye yanlış cevap verilince; Günün Bulmacası'nda kelime ipucuyla açılınca. Aynı kelime
  bir kez bulunur; her yeni yanlışta "son yanlış" tarihi güncellenir.
- **Çıkar:** Son yanlıştan sonra, **iki farklı günde** doğru cevaplanınca (herhangi bir modda). Araya
  yeni bir yanlış girerse sayaç sıfırlanır.
- Seviye testi (tanıtım) ve kelime kartına bakmak listeyi etkilemez.
- Var olan cevap kayıtlarından kurulur: 1.4.3'e güncelleyen kullanıcının son 30 gündeki yanlışları
  ilk açılışta listeye girer (aynı çıkış kuralıyla süzülmüş).

### 6.2 Nerede

- **Bugün:** listede en az 3 kelime varsa kart: başlık **"Senin zayıf kelimelerin"**, satır
  **"{N} kelime seni bekliyor"**, düğme **"Tekrar et"**. Hedef kartı (§4.2) ve paylaşım kartıyla
  (§2) aynı gün çıkabilir; sıra: hedef kartı, sınav kartı, Yanlışlarım, paylaşım.
- **Oyna:** Hızlı Tekrar'ın altında satır **"Yanlışlarım · {N}"** (N=0 iken soluk, alt yazı
  "Yanlış yaptığın kelimeler burada toplanır").
- **Kelimeler:** filtrelere **"Yanlışlarım"** eklenir.

### 6.3 Tur

- Yanlışlarım turu = Hızlı Tekrar biçimi, yalnız bu listeden; en çok 15 kelime, en son yanlış önce.
- Tur sonunda: **"{d}/{N} doğru · {k} kelime listeden çıktı"** ({k}=0 ise ikinci kısım yazılmaz).
- Seriye ve günlük hedefe sayılır (`streak.day` `source` = `mistakes`).

### 6.4 Ücretsiz sınır

- Pro değilse turlara yalnız listenin **en eski 10 kelimesi** girer (giriş tarihine göre); liste
  ekranı hepsini gösterir, 11. ve sonrası kilitli satır. Listenin altında: **"{N} kelimenin
  hepsini tekrar etmek için Pro"** → paywall `mistakes`.
- Liste 10'u geçtiği gün tur sonunda bir kez satır: **"{N} zayıf kelimen var, ilk 10'unu
  çalışıyorsun."** (paywall `moment` kuralına sayılmaz, düğme yok).

### 6.5 Ölçüm

`mistakes.opened` {`count`, `source`: today / play / words}, `mistakes.round.finished` {`words`,
`correct`, `removed`}, paywall `source` = `mistakes`.

### 6.6 Testler

1. Yanlış cevap → listeye girer; aynı gün doğru → çıkmaz; ertesi gün ikinci doğru → çıkar.
2. İki doğru arasında yanlış → sayaç sıfır.
3. Bulmacada ipucuyla açılan kelime girer.
4. Ücretsizde turda en çok 10 kelime (en eskiler); Pro'da 15'e kadar hepsi.
5. Güncelleme: son 30 günün yanlışları ilk açılışta bir kez içe alınır.
6. Bugün kartı 3 kelimenin altında görünmez.

## 7. Yılbaşı kampanyası (uygulama içi)

Fiyatlar (§1 madde 1): ömür boyu 499,99 TL (699,99 yerine, %28 indirim; karar 22.12), yıllık ilk yıl 179,99 TL (sonra 249,99).
Bitiş 7 Ocak 2027 23:59 (İstanbul).

**Uygulama durumu (25.12, yayın günü):** ömür boyu 499,99 TL iki mağazada da geçerli (Apple'da diğer ülkeler
de orantılı indi, ör. 9,99 $ → 7,99 $; Play'de yalnız Türkiye değişti). RevenueCat metadata ve App Store tanıtım
metni kampanya sürümünde. **Yıllık (karar 25.12, %30):** Türkiye'de 399,99 → 279,99 TL; bu
belgedeki 249,99 → 179,99 yanlış fiyata dayanıyordu, geçersiz. Play'de 25.12'de geçerli (yalnız yeni aboneler), Apple'da
26.12'de başlar (mevcut abonelerin yenilemesi de bu fiyattan). Kampanya sonunda dönülecek fiyatlar: 699,99 ve 399,99 TL.

### 7.1 Açma-kapama

- Kampanya **RevenueCat offering metadata** ile açılır (uygulama güncellemesi gerekmez); lead,
  mağaza fiyatları devreye girince `default` offering'e şunu yazar:
  `{"campaign":"newyear","ends":"2027-01-07T23:59:00+03:00","lifetime_was":"699,99 TL"}` (yearly_after yok, §7.2)
- Uygulama kampanyayı yalnız `campaign == "newyear"` ve şimdi < `ends` iken gösterir. Metadata yoksa
  ya da süre geçtiyse hiçbir kampanya öğesi görünmez.
- Fiyatlar her zaman mağazadan okunur; eski fiyat metni metadata'dan.

### 7.2 Yıllık ilk yıl

- Karar 22.12 (kullanıcı): giriş teklifi yerine **yıllık temel fiyat** kampanya süresince 249,99 → 179,99 TL
  olur, 7 gün deneme aynen kalır; kampanya bitince fiyat kullanıcı kararıyla yeniden yükseltilir. İki
  mağazada da aynı (ASC fiyat değişikliği, Play temel plan fiyatı). RevenueCat metadata'ya `yearly_after`
  yazılmaz; uygulama yıllık fiyatı mağazadan okur. Neden: deneme bitti ekranı giriş teklifi türünü
  bilmiyor; peşin ilk yıl teklifi orada yanlış metin gösterirdi (1.4.3 inceleme denetimi).
- (Eski plan, uygulanmadı: iOS giriş teklifi "1 yıl, peşin 179,99 TL", Play teklifi "ilk yıl 179,99".)
- Paywall yıllık plan metinleri teklifin türüne göre (mağazadan gelen giriş teklifi):
  - Deneme → mevcut metinler ("7 gün deneme, sonra yıllık · ayda …").
  - İlk yıl indirimli → plan notu **"İlk yıl {fiyat}, sonra yılda {normal}"**, düğme **"Yıllık Pro'yu
    al"**, yasal not **"İlk yıl {fiyat} tek seferde alınır; sonra her yıl {normal} olarak yenilenir.
    İstediğin zaman iptal edebilirsin."** ({normal} mağazadaki normal yıllık fiyat).
  - Kişi giriş teklifine uygun değilse (daha önce kullanmış) normal fiyat metinleri.

### 7.3 Şerit (Bugün)

- Kim görür: Pro'su olmayanlar ve deneme sürümündekiler. Ömür boyu Pro'su olan görmez. Aylık ya da
  yıllık aboneler de görür (ömür boyuna geçiş için).
- Yer: Bugün ekranının en üstü (hedef kartından önce).
- Metin: başlık **"Yılbaşına özel"**, satır **"Ömür boyu Pro {fiyat} ({eski} yerine) · 7 Ocak'a
  kadar"**, düğme **"İncele"** → paywall `newyear`, ömür boyu plan seçili açılır. Sağ üstte ×.
- × sonrası 3 gün görünmez; 6 Ocak'tan itibaren (son 2 gün) kapatılmış olsa da bir kez daha görünür.
- Son gün (7 Ocak) satır: **"Ömür boyu Pro {fiyat} · bugün son gün"**.

### 7.4 Paywall

- Kampanya açıkken her paywall'ın üstünde ince şerit: **"Yılbaşına özel · 7 Ocak'a kadar"**.
- Ömür boyu kartında eski fiyat üstü çizili ({eski}), yanında yeni fiyat; etiket **"%33 indirim"**
  (oran mağaza fiyatıyla eski fiyattan hesaplanır, aşağı yuvarlanır).

### 7.5 Hatırlatma

Kampanya boyunca kişi başı en çok 2 bildirim; yalnız Pro'su olmayan (ömür boyu Pro'su olmayan
aboneler dahil), bildirim izni olan ve "Kampanya bildirimleri" açık olanlara. Dokununca paywall
`newyear`, ömür boyu plan seçili. Kampanya kapalıysa (metadata yok ya da `ends` geçti) kurulmaz;
kurulduktan sonra kapanırsa ya da kişi Pro alırsa iptal edilir.

1. **Başlangıç bildirimi (karar 21.12):** başlık **"Yeni yıla İngilizceyle girelim mi?"**, metin
   **"Yılbaşına özel ömür boyu Pro {eski} yerine {fiyat}. Teklif 7 Ocak'ta bitiyor."**
   ({eski} = `lifetime_was`, {fiyat} = mağaza fiyatı.) Bir kez:
   - iOS: kampanya açıkken uygulamanın ilk açılışında (1.4.3 ile), 3 saat sonrasına kurulur;
     21:00-09:00 arasına düşerse ertesi gün 12:00. Kişi o arada paywall'ı açtıysa iptal.
   - Android: kampanya açıkken widget/arka plan işi (WorkManager) ya da uygulama, hangisi önce
     çalışırsa; saat 09:00-21:00 arasında hemen, değilse sonraki 12:00. Uygulama açılmadan da
     çalışabilmesi için metadata'yı arka planda okur (son okunan değer önbellekte). Okunamazsa
     gönderilmez.
2. **Son gün hatırlatması:** 6 Ocak 12:00, başlık **"Yarın son gün"**, metin **"Ömür boyu Pro'yu
   {fiyat}'ye almak için yarına kadar vaktin var."** (ek: "399,99 TL'ye"). Başlangıç bildirimi
   6 Ocak'ta gidecekse yalnız bu gider.

**Ayar:** Profil › HATIRLATMA VE TELAFFUZ altında **"Kampanya bildirimleri"** anahtarı, alt yazı
"İndirim ve özel tekliflerden haberdar ol". Varsayılan açık; kapatınca kurulmuş kampanya
bildirimleri iptal edilir. (Yerel bildirim; Apple 4.5.4 için kapatma yolu bu ayar.)

Sinyal: `campaign.notification.scheduled` {`kind`: start / lastday}, `campaign.notification.opened`
{`kind`}, `campaign.notifications.toggle` {`on`}.

### 7.6 Ölçüm ve testler

Sinyaller: `campaign.banner.shown`, `campaign.banner.tapped`, `campaign.banner.dismissed`,
`campaign.notification.opened`; paywall `source` = `newyear`; `Usage.purchase` + `campaign` =
`newyear` (kampanya açıkken).
Testler: metadata yok → hiçbir şey; `ends` geçti → hiçbir şey; × → 3 gün yok, 6 Ocak'ta bir kez;
ömür boyu Pro → yok; aylık abone → var; ilk yıl teklifi metinleri; bildirim kurma/iptal.

## 8. YDS Hazırlık Planı

**Amaç:** Yalnız YDS'ye hazırlanan, abonelik istemeyen kişiye sınava kadar yetecek, tek seferlik ve
ucuz bir paket. Dil kişiye özel: "senin planın".

### 8.1 Ürün

- iOS: tüketilemez (non-consumable) ürün `yds.plan.2027a`, **149,99 TL** (App Store'da 149,00 kademesi
  yok), yalnız Türkiye; ad "YDS Hazırlık Planı". Android: tek seferlik ürün `yds.plan.2027a`, satın alma
  seçeneği `buy` (geriye uyumlu), Türkiye 149,99 TL. **Kuruldu 21.12** (ASC: incelemeye 1.4.3 ile gider).
- RevenueCat (kuruldu 21.12): entitlement `yds_plan` (`yds.plan.2027a` iki mağaza + `pro.lifetime` iki
  mağaza), offering `ydsplan`, tek paket, özel kimlik `ydsplan`. `default` offering'e dokunulmadı.
- Geçerlilik: `yds_plan` aktif **ve** şimdi < **28 Mart 2027 23:59 (İstanbul)**. Sonrası plan yok sayılır.
  Tarih uygulamada sabit (`YDSPlan.ends`); ileride RevenueCat offering metadata `ends` varsa o kullanılır.
- Pro'su olan (aylık, yıllık, ömür boyu, deneme) planın her şeyine zaten sahiptir; ona plan satılmaz.

### 8.2 Plan neleri açar (yalnız bunları)

1. **Sınav planı:** YDS kartındaki günlük hedef satırı (var olan Pro sınav planı, YDS için).
2. **Kilit ekranında geri sayım** (var olan özellik, YDS için).
3. **Sınırsız Yanlışlarım** (§6.4 sınırı kalkar).
4. **Haftalık mini deneme** (yeni, §8.4).
Diğer Pro özellikleri (arşiv, sana özel bulmaca, sınırsız liste, …) açılmaz. Hedef YÖKDİL/IELTS
olsa da plan yalnız YDS listesi ve YDS tarihi için geçerlidir.

### 8.3 Satın alma sayfası (YDS planı)

Açıldığı yerler: hedef YDS iken Bugün YDS kartındaki kilitli satır (metni **"Günlük plan ve mini
deneme"**), Yanlışlarım kilitli satırı (hedef YDS ise), kilitli geri sayım anahtarı (hedef YDS ise),
ve her paywall'ın plan listesinin altında, hedef YDS iken metin düğmesi **"Yalnız YDS'ye mi
hazırlanıyorsun? 149 TL'lik plana bak"**. 28 Mart'tan sonra hiçbiri görünmez.

Sayfa (sheet), metinler aynen:
- Başlık: **"YDS'ye kadar senin planın"**
- Alt metin: **"Sınava {N} gün var. Her gün ne çalışacağını senin için ayarlayalım."** (N = 28 Mart'a gün;
  0 ise "Sınav bugün." — o gün sayfa açılmaz zaten, güvenlik için.)
- Maddeler (onay simgeli):
  - "Sınav tarihine göre günlük kelime planı"
  - "Kilit ekranında YDS geri sayımı"
  - "Her hafta 20 soruluk mini deneme"
  - "Yanlış yaptığın kelimelerin hepsini tekrar"
- Fiyat satırı: **"{fiyat} · tek seferlik · 28 Mart 2027'ye kadar"** (fiyat mağazadan, "149 TL" biçimi).
- Düğme: **"Planımı başlat"**
- Altında metin düğmesi: **"Tüm Pro özelliklerini gör"** → paywall (source `ydsplan`).
- Yasal not: **"Tek seferlik ödemedir, abonelik değildir. Plan 28 Mart 2027 YDS gününde sona erer."**
  + Satın alımları geri yükle, Kullanım koşulları, Gizlilik.
- Satın alınca: sayfa kapanır, toast **"Planın hazır! YDS'ye kadar seninleyiz."**, hedef YDS değilse
  hedef YDS yapılır (tarih 28.03.2027), geri sayım anahtarı açılır.

Profil › ÜYELİK: plan sahibine satır **"YDS Hazırlık Planı · 28 Mart 2027'ye kadar"**.

### 8.4 Haftalık mini deneme

- Kim: plan sahibi ya da Pro, hedef YDS (Pro'da YÖKDİL/IELTS için de kendi listesinden).
- Bugün YDS kartında satır **"Bu haftanın mini denemesi · 20 soru"** + düğme **"Başla"**; o hafta
  çözüldüyse **"Bu hafta %{oran} · geçen hafta %{önceki}"** (önceki yoksa yalnız ilk kısım).
- Hafta = pazartesi 00:00 - pazar 23:59. Haftada bir deneme sayılır (tekrar çözülebilir ama ilk sonuç
  kaydedilir).
- 20 soru: sınav listesinden; 10'u öğrenilmiş kelimelerden, 10'u henüz görülmemişlerden (yetmezse
  diğerinden tamamlanır); biçim Hangisi oyunu (İngilizce kelime → 4 Türkçe anlam). Süre yok.
- Sonuç ekranı: **"%{oran} doğru"**, alt satır geçen haftaya göre **"Geçen haftadan {+/-x} puan"**
  (önceki yoksa **"İlk denemen, bundan sonrası kıyas"**), yanlışlar listesi; yanlışlar Yanlışlarım'a
  girer (§6.1). Seriye sayılır (`streak.day` source `exam_quiz`).
- Paylaşım anı yok (gizli kalsın).

### 8.5 Sınav sonrası

29 Mart 2027'den sonra ilk açılışta plan sahibine (Pro değilse) bir kez Bugün kartı: başlık
**"Emeğine sağlık!"**, metin **"YDS bitti; öğrendiğin {n} kelime seninle. Kilit ekranında her gün
İngilizce için Pro'ya göz at."**, düğme **"Pro'ya bak"** (paywall `afterExam`), ×. Plan özellikleri
kapanır; öğrenilen kelimeler ve Yanlışlarım (ilk 10 sınırıyla) kalır.

### 8.6 Ölçüm

`ydsplan.shown` {`source`: today / mistakes / countdown / paywall}, `ydsplan.proTapped`,
`Usage.purchase` {`kind`: `ydsplan`, `product`: `yds.plan.2027a`, `source`}, `examquiz.finished`
{`score`, `week`}, paywall `source` `ydsplan` / `afterExam`.

### 8.7 Testler

1. `yds_plan` aktif, 27 Mart → plan açık; 29 Mart → kapalı.
2. Plan sahibi: Yanlışlarım sınırsız, YDS günlük planı ve geri sayım açık; arşiv bulmacası kilitli.
3. Pro'ya plan sayfası/düğmesi görünmez; hedef YÖKDİL iken paywall'da plan düğmesi yok.
4. Mini deneme: aynı hafta ikinci çözüm ilk sonucu değiştirmez; pazartesi yeni deneme; 10/10 dağılım.
5. Satın alınca hedef YDS'ye geçer, tarih 28.03.2027.
6. Sınav sonrası kart bir kez.

## Cihaz testi sonrası değişiklikler (22.12)

Bu bölüm önceki bölümlerle çelişirse bu bölüm geçerlidir.

**§4.1 YDS tarihi:** YDS seçilince "Sınavın ne zaman?" satırı ve tarih seçici gösterilmez. Yerine bilgi
satırı: **"YDS 2027/1 · 28 Mart 2027 · {N} gün kaldı"**, altında küçük metin düğmesi **"Farklı bir
tarihe gireceğim"** (dokununca tarih seçici). YÖKDİL/IELTS değişmez. Eski kullanıcı kartında ve
Profil › Hedef'te de aynı.

**§6 Yanlışlarım → Zorlandığın kelimeler (birleştirme):** Ayrı "Yanlışlarım" adı ve listesi kalkar;
mekanizma var olan "zorlanılan" kelimelerle birleşir.
- Tek liste: var olan zorlanılan kelimeler ∪ §6.1 kuralıyla giren kelimeler (yanlış cevap, ipuçlu
  bulmaca). Çıkış §6.1 kuralı (son yanlıştan sonra iki farklı günde doğru). Var olan "zorlanılan"
  sayacı (Bugün istatistiği "8 zorlanılan") bu listenin sayısıdır.
- Adlar: Bugün kartı **"Zorlandığın kelimeler"** / **"{N} kelime seni bekliyor"** / **"Tekrar et"**;
  Oyna satırı **"Zorlandıkların · {N}"** (boşken alt yazı "Zorlandığın kelimeler burada toplanır");
  Kelimeler filtresi var olan "Zorlanılan" filtresi (ayrı "Yanlışlarım" filtresi kalkar); tur sonu
  "{d}/{N} doğru · {k} kelime listeden çıktı"; sınır satırları "{N} kelimenin hepsini tekrar etmek
  için Pro" ve "{N} zorlandığın kelime var, ilk 10'unu çalışıyorsun.".
- YDS planı maddesi: **"Zorlandığın kelimelerin hepsini tekrar"** (§8.3). Android/Play ürün açıklaması lead'de.
- "yanlış" sözcüğü kullanıcıya görünen hiçbir metinde geçmez. Sinyal ve kod adları (`mistakes`) değişmez.

**§3 davet bekleme metni:** `granted:false` sonucu **"Kodun kaydedildi. Pro üyeliğin birkaç dakika
içinde hesabına tanımlanacak."** Kabulden sonra uygulama 10 sn, 60 sn ve 5 dk sonra
entitlement'ı yeniden çeker; Pro gelince toast **"Pro üyeliğin tanımlandı!"**. Davet eden tarafta
durum yenilemesi uygulama her öne geldiğinde (6 saat kuralı yerine en çok 10 dakikada bir).

**§7.3 şerit:** × kapatıldığı gün ve sonraki 3 gün görünmez, 4. gün döner (6 Ocak kuralı aynı).
Yerleşim: × kartın sağ üst köşesinde (kenardan 8 pt), "İncele" düğmesi kartın tam genişliğinde, metin
kesilmez (gerekirse satır kırılır).

**§8.3 YDS planı sayfası:** Alttan açılan yarım sayfa (iOS `.medium` + `.large` detent, Android
bottom sheet). Üstte büyük **"YDS'ye {N} gün"** (serif, ana paywall başlık stili), altında alt metin;
maddeler ana Pro paywall'ının özellik kartı stilinde; fiyat satırı ve "Planımı başlat" ana paywall
satın alma düğmesi stilinde. Metinler §8.3'teki gibi (madde 4 yukarıdaki yeni metin).

## 9. iOS otomatik test (yalnız DEV_TOOLS)

Profil › GELİŞTİRİCİ › **"Otomatik test"**: düğmeye basınca uygulama kendi kendine aşağıdaki
senaryoları çalıştırır ve sonuçları ekranda listeler (geçti / kaldı / atlandı + kısa açıklama),
ayrıca `Documents/autotest-{tarih}.log` dosyasına yazar ve "Kaydı paylaş" ile paylaşılır.

- Senaryolar gerçek kullanıcının verisini bozmaz: ayrı geçici veritabanı ve ayarlarla çalışır,
  sanal saatle gün ilerletir; sonunda temizler. Gerçek ağ/mağaza gereken adımlar canlı okur, satın alma yapmaz.
- Kapsam (test listesindeki maddeler): A tanıtım ayar yazımı (YDS/YÖKDİL/tarihsiz), B güncelleme
  içe alma, C zorlandıklar giriş/çıkış ve 10 sınırı, D paylaşım anları (kurulum günü, 3 an/7 gün,
  ret sessizliği, ayar), E davet: sunucudan kod çekme (gerçek), sonuç metinleri, kabul sonrası
  yenileme zamanlaması (sahte aktarım), F kampanya: canlı offering metadata okuma, şerit görünürlüğü
  ve × kuralı, fiyat biçimi (canlı mağaza fiyatıyla), bildirim kurma/iptal (gerçek bekleyen
  bildirim listesiyle, test kimlikleriyle), G YDS: canlı `ydsplan` offering ve ürün fiyatı okuma,
  plan yetkisi tarih sınırı, mini deneme dağılımı, H YDS liste sayısı.
- Her adım süreyle loglanır; çökmeden devam eder (bir adımın hatası diğerlerini durdurmaz).
- Lead ve Android oturumu bu kaydı okuyup test tablosunu doldurur.

## 10. Kelime puanı ve tur seçimi (karar 22.12)

Sorun: turlarda hep aynı kelimeler çıkıyor. Çözüm: her kelimenin 0–10 arası bir **puanı** olur, turlar puana göre seçilir.
Var olan durumlar (yeni / zorlanılan / öğrenildi) ve kuralları **değişmez**; puan yalnız seçimi belirler.

**10.1 Puan kuralları**
- Yeni kelime 1 puanla başlar.
- Doğru cevap +1 (en çok 10). Aynı kelime aynı gün en çok +2 kazanır (aralıklı tekrar için).
- Yanlış cevap ya da ipucu: puan 0–3 ise **0** olur; 4 ve üstüyse **3 düşer** (en az 1).
- "Biliyorum" → puan en az 7. "Zorlanıyorum" → 0.
- Mevcut kullanıcılar için ilk puan: yeni 1; zorlanılan 0 + doğru serisi; öğrenildi 5 + doğru serisi (en çok 10).

**10.2 Tur seçimi** (Hızlı Tekrar, oyunlar, Zorlandıkların turu, widget sırası)
- 10 kelimelik turda **7 kelime en düşük puanlılardan**, **3 kelime daha yüksek puanlılardan** (puanı 4+, öncelik en uzun süredir görülmeyen). Başka tur boyunda aynı oran (%70 / %30, yuvarla).
- Eşit puanda önce en uzun süredir gösterilmeyen, sonra rastgele.
- Son 2 turda çıkan kelimeler bir sonraki turda yer almaz (havuz yetmezse bu kural gevşer).
- Yüksek puanlı yoksa 10'un hepsi düşüklerden; düşük yoksa hepsi yüksekten.
- Zorlandıkların turu yalnız kendi listesinden seçer, en düşük puan önce.

**10.3** Kullanıcıya puan gösterilmez (bu sürümde). Mini deneme kendi dağılımını korur (10 öğrenilmiş + 10 yeni).
Testler: puan kuralları, ilk puan göçü, 7/3 dağılımı, son 2 tur dışlama, küçük havuz.

## 11. Metin düzeltmesi (22.12)

"Pro'n" hiçbir yerde geçmez:
- Davet başarı: **"1 haftalık Pro üyeliğin tanımlandı. Arkadaşına da 1 hafta eklendi."**
- Profil hesap açıklaması: "… Keşfet'te herkese açabilirsin. **Pro üyeliğin de hesabına bağlanır.**"
