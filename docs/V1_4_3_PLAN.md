# 1.4.3 planı

Yön (karar 21.12): uygulama genel kalır; sınav, ikinci bir giriş kapısıdır. 1.4.3 büyüme sürümüdür:
1. Yılbaşı kampanyası (karar 21.12): ömür boyu 599,99 → **399,99 TL**, yıllık ilk yıl 249,99 →
   **179,99 TL**, aylık aynı. 1.4.3 mağazada yayına girdiği gün başlar, **7 Ocak** sonunda biter.
   Build "onaydan sonra elle yayınla" ile gönderilir; onay gelince indirim ve sürüm aynı anda açılır.
   Uygulama içi şerit kuralları yazılacak.
2. **Paylaşım anları** (bu belgede, §2).
3. **Arkadaşını davet et** (1 hafta Pro ikinize, §3).
4. Ölçüm: paylaşım hunisi (§2.7), kaynak etiketli indirme linki (§2.6), "Nereden duydun?".
5. Yanlışlarım (ilk 10 kelime ücretsiz).
6. Hedef seçici (Günlük / YDS / YÖKDİL / IELTS), tarih ve geri sayım.
7. YDS Hazırlık Planı (karar 21.12): ayrı ürün, **199 TL tek sefer, seçilen sınav gününe kadar**
   geçerli (2027 YDS/1: 28 Mart); sınav günü biter. Ömür boyu Pro'ya dahil. Kuralları yazılacak.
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
