# Instagram 3. hafta: uygulama tanıtımı öncelikli, düşük yüklü yön

Süre: **30 Kasım (Pazartesi) – 6 Aralık (Pazar), 7 gün, günde 1 gönderi.** Bu belge yalnızca plan
ve ilk haftanın senaryolarıdır; kod ve render yok. Üretim sonraki adımda `marketing/instagram`
araçlarıyla yapılır.

## 0. Kararlar (Enes, 29.11.2026)

- Öncelik **uygulama tanıtımı**. Hesap bir hikâye kanalı değil; hikâye (Kilitli Kapı) yan format.
- Üretim yükü düşük olacak: kullanıcıdan istenen iş en aza iner, çoğu gönderi mevcut araçlarla çıkar.
- **Seçimli/dallanan hikâye yok.** Kilitli Kapı devam ederse bölüm sonu bir **tahmin sorusuyla**
  biter ("Kapı hangi kelimeyle açılır? OPEN mı UNLOCK mı?"); cevap **sonraki bölümün ilk saniyesinde**.
  Hikâye tek yönlü.
- Günde 1 gönderi.
- Metinlerde ve açıklamalarda yapay zekâdan söz edilmez; hashtag uydurulmaz (yalnızca daha önce
  kullandıklarımız: `#ingilizcekelime #ingilizceöğren #kilitkelime`); bölüm sayısı yazılmaz.

## 1. Neden bu yön (veriler)

| Veri | Okuma |
|---|---|
| 82 takipçi. Reklamla 9 → 82 (₺340, profil ziyareti hedefli) ama **kurulum getirmedi** | Profil ziyareti hedefi takipçi topladı, kurulum değil. Bırakılır (bkz. 6). |
| Kilitli Kapı, reklamsız bölümler 100–270 görüntülenme | Hikâye kanalı olarak büyümüyor; yan format olarak tutulur. |
| Android 26.11'de yayında; yeni kurulumların yarısından fazlası Android | Her tanıtım iOS **ve** Android'i anmalı; "Artık Android'de" kendi başına bir gönderi. |
| iOS deneme → satın alma çalışıyor (ASC, 6 IAP) | Kurulum getirmek yeterli; ürün tarafı çalışıyor. Darboğaz: izlenme → link dokunuşu. |
| Başka projeden kanıtlanmış kurgu (Firefly Grow, 28–29.11): ort. izlenme 5 → 16 sn, görüntülenme 334 → 1.200 | Aşağıdaki "kurgu kuralları" tüm gönderilere uygulanır. Oylama orada çalışmadı (1.200 görüntülenmede 2 oy): oy/anket istemeyiz, **tahmin** sorusu cevabı sonraki videoda verir. |

### Kurgu kuralları (her Reels için)

1. **"Sen" anlatımı**: izleyici kahraman ("Telefonunu açtın…"), "ben/biz" yok.
2. **İlk cümle bir olay**: somut nesne, somut an. Atmosfer cümlesi, "merhaba", logo yok.
3. **2–3 sn'de bir kesme**; 30–45 sn'lik videoda 12–16 sahne.
4. **Ortada, büyük, kelime kelime altyazı**; önemli kelime renkli (İngilizce kelime hep vurgu rengi).
5. **Aydınlık, sıcak görseller** (krem zemin, açık kilit ekranı). Koyu lacivert sahneler azaltılır.
6. **Üstte soru kartı** (ekranın üst bandında tek cümle soru).
7. Son 2–5 sn: tek net istek (tahmin ya da "profildeki linke dokun"). Tek istek.
8. Sessiz anlaşılır; sesli videolarda **tek anlatıcı** sesi.

## 2. İçerik karışımı (haftada 7 gönderi: 5 tanıtım, 2 Kilitli Kapı)

| Tür | Haftada | Amaç | Ölçüt (Insights) | Karar kuralı (bizim eşiğimiz) |
|---|---|---|---|---|
| **Tanıtım / fayda** (kilit ekranı, demo, Android, mini-quiz, YDS) | 5 | İzleyiciyi kuruluma götürmek: "bu uygulama ne yapıyor, neden indireyim" | **Profil ziyareti / erişim**, **link dokunuşu / profil ziyareti** (profil → mağaza), gönderme (DM) sayısı, ortalama izlenme | 72. saatte link dokunuşu ≥ 3 ya da gönderme ≥ 3: formatı tekrarla. 0 link ve ort. izlenme < 4 sn: bırak. |
| **Kilitli Kapı** (yan format) | 2 | Mevcut izleyiciyi tutmak, "kelime" ile uygulamayı ilişkilendirmek; ucuz paylaşım ve kaydetme | **Ortalama izlenme süresi** (hedef ≥ 16 sn; 5 sn'den 16 sn'ye çıkan Firefly eşiği), **gönderme**, bir sonraki bölümün izlenmesi | Ort. izlenme ≥ 16 sn ve görüntülenme ≥ 300: devam. İki bölüm üst üste < 150: sezon durur, hafta tamamen tanıtıma döner. |

Ortak: 24. saatte takipçi olmayan oranı (hedef %60+), 72. saatte erişim. Eşikler bizim iç eşiğimizdir,
Instagram'ın yayımladığı bir değer değildir; 1–2 hafta veriyle güncellenir.

## 3. Düşük yüklü, tekrar edilebilir tanıtım formatları

"Kullanıcıdan istek" sütunu: **Yok** = mevcut araçlarla (render.mjs + assets.js + words.js + `shots/`)
hiçbir şey istenmeden üretilir. **Kayıt** = ekran kaydı gerekir (bkz. bölüm 4).

| Kod | Format | Süre | Nasıl üretilir | Kullanıcıdan |
|---|---|---|---|---|
| **F1** | **Kilit ekranında bugünün kelimesi**: açık kilit ekranı, saat, kelime + anlam belirir | 8–12 sn | `shots/kilit-*.png` + `words.js` kelimesi, `assets.js`'te yeni giriş; kelime `Content/`'ten `make_words.py` ile | Yok |
| **F2** | **"Telefonunu açtın" demosu**: telefon her uyanışta başka kelime (3–4 kilit ekranı kesmesi) | 10–14 sn | F1 kesmeleri art arda, üstte soru kartı | Yok |
| **F3** | **Mini-quiz**: kelime + 2 anlam seçeneği, 3 sn geri sayım, cevap ekranı | 10–15 sn | `words.js` (anlam, örnek cümle, seviye aynen), mevcut p4/p8 yapısı | Yok |
| **F4** | **YDS/YÖKDİL kelime listesi** (reels ya da carousel; 6 kelime) | 15 sn / 6–8 slayt | `words.js` `decks` içinde `yds` olanlardan; mevcut `YDS` dizisi | Yok |
| **F5** | **"Artık Android'de"** | 10–15 sn | Hazır: `android_story.mjs` şablonu (1080×1920) kart olarak. Gerçek ekranla güçlenir | Yok (kart) / **Kayıt K1, K2** (güçlü sürüm) |
| **F6** | **Oyun mini-demo**: Kelime Avı ya da Günün Bulmacası'nda bir kelimeyi bulma | 10–15 sn | Ekran kaydı üstüne büyük altyazı + soru kartı | **Kayıt K3 / K4** |
| **F7** | **Hızlı Tekrar / Eşleştir tek tur** | 8–10 sn | `shots/tekrar-soru.png`, `eslestir.png` hazır; hareketli sürüm için kayıt | Yok (still) / **Kayıt K5** (hareketli) |

Kural: bir gönderi **tek kelime / tek fikir**; cümle başı kancası "sen" ile.

## 4. Kullanıcıdan istenen ekran kayıtları (tek liste)

Hepsi dikey, telefonun kendi ekran kaydı; sessiz; saat/bildirim çubuğu temiz (Rahatsız Etme açık).
Tüm kayıtlar `marketing/instagram/shots/yeni/` altına konur. **Kayıt gelmezse** ilgili gönderi planda
yazan yedekle çıkar; elle çizim yok.

| # | Cihaz | Ne çekilecek | Süre | Hangi gönderi |
|---|---|---|---|---|
| **K1** | Android | Kilit ekranı: ekran kapalı → güç tuşu → kilit ekranında kelime widget'ı görünür; kelimeyi 2 sn tut | 6 sn | Cum (Android) |
| **K2** | Android | Play Store'da Kilit Kelime sayfası, yukarıdan aşağı yavaş kaydır, "Yükle"ye basmadan dur | 5 sn | Cum (Android) |
| **K3** | iPhone | Kelime Avı: ızgarada bir kelimeyi parmakla sürükleyerek bul, bulunca vurgunun görünmesi | 10 sn | Pzr (oyun) |
| **K4** | iPhone | Günün Bulmacası: 1–2 harf gir, ipucuna bak, bir sözcüğü tamamla | 10 sn | Pzr (yedek / sonraki hafta) |
| **K5** | iPhone | Hızlı Tekrar: 3 kart, biri yanlış cevap, yanlışta ekran tepkisi | 8 sn | İsteğe bağlı, sonraki hafta |

Öncelik: **K1, K2** (Cuma), sonra **K3** (Pazar). K4, K5 bu hafta zorunlu değil.

## 5. Kilitli Kapı: 2. sezon

### Sezon kuralları (Firefly dersleri + tahmin sorusu)

- **"Sen" anlatımı, tek anlatıcı** (yaşlı, yorgun, sıcak Kapıcı sesi; tek ses dosyası). Elif artık
  "o" değil "sen"dir. Çok sesli kurgu yok (üretim yükü).
- İlk cümle olaydır; 2–3 sn kesme; ortada büyük kelime kelime altyazı; aydınlık görsel; üstte soru kartı.
- **Süre 30–45 sn** (sezon 1'in uzun bölümlerinden kısa).
- **Bölüm başına en fazla 2 yeni görsel**; geri kalanı mevcut karakter/mekân görsellerinden
  (`kilitli-kapi/ep*/R1, R3, R6, R7, R12, R14, R15`) yeniden kullanılır (kırpma, yakınlaşma, renk).
- **Bölüm sonu tahmin kartı**: son 4–5 sn'de üstte soru, ortada iki İngilizce kelime (örn. OPEN / UNLOCK).
  Oy düğmesi/anket yok; izleyici yorumda tahmin eder ya da kendi kendine. **Cevap sonraki
  bölümün ilk saniyesinde** ("Cevap: …") söylenir ve kelime anlamıyla gösterilir.
- Her bölümün tek bir İngilizce kelimesi vardır ve o kelime bölümde kilit ekranında görünür
  (uygulamanın işi tam budur). Kelime, anlam ve örnek cümle `Content/`'ten alınır.
- Açıklamada bölüm numarası yazılmaz.
- Kanca: bölüm 1 hem sezonu hem uygulamayı tanıtan "yeni izleyici" bölümüdür; önceki sezonu bilmek gerekmez.

### Sezon özeti (5–6 satır)

1. Sezon 1 sonunda eski anahtarın etiketinde senin adın yazıyordu: bu bina seni tanıyor, sen onu hatırlamıyorsun.
2. Sezon 2: Kapıcı sana binayı sırayla gezdirir; her kilit tek bir İngilizce kelimeyle açılır ve kilidin arkasında senden bir parça var.
3. Her bölümde bir kapı, bir kelime, bir tahmin: hangi kelime? Cevap sonraki bölümün ilk saniyesinde.
4. Pirinç (asma kilit) kapıların bekçisi; Kapıcı, senin eski halini bilir ama hepsini söylemez.
5. Her kelime, kilit ekranında gerçekten görünen, uygulamanın kelime kartlarından biridir; hikâye ile ürün aynı şey.
6. Sezonun sonu: etiketteki adın sahibi ortaya çıkar (tek yönlü, seçimsiz).

### Bölüm 1 (sezon 2) ayrıntılı senaryo

**Başlık kartı yok.** Süre ~38 sn, 14 sahne. Anlatıcı: Kapıcı (tek ses). Kelime: **curious** (meraklı;
örnek: "I was curious about their decision." / "Kararlarını merak ediyordum."; B1: `words.js`/`Content`
ile birebir). Tahmin kartı: **CURIOUS mu, CAUTIOUS mu?** (cautious = temkinli; yanlış seçenek, render
öncesi `Content/` ile doğrulanır).

| # | sn | Görsel | Ekranda ortada (kelime kelime) | Anlatıcı (Kapıcı, "sen") | Üst kart |
|---|---|---|---|---|---|
| 1 | 0–2.5 | R1 (kapı + asma kilit), yakın | **Anahtarda ADIN yazıyor.** | "Anahtarın etiketinde kendi adını okudun." | Bu kapıyı açar mısın? |
| 2 | 2.5–5 | N1 yeni: elin anahtarı tutuşu, sıcak ışık | Bu bina seni tanıyor. | "Ama bu bina seni tanıyor. Sen onu değil." | |
| 3 | 5–7.5 | R3 yakın (karakter), aydınlık ton | Kapıyı çaldın. | "Kapıyı çaldın. Kimse açmadı." | |
| 4 | 7.5–10 | R1 kilit yüzü yakınlaşma | Kilit gözünü açtı. | "Kilit gözünü açtı. Seni süzdü." | |
| 5 | 10–12.5 | R6 | "Anahtar yetmez." | "Pirinç dedi ki: anahtar yetmez." | |
| 6 | 12.5–15 | R12 | Bir kelime lazım. | "Bir kelime lazım. Ben söylemem." | |
| 7 | 15–17.5 | N2 yeni: kapının altından çıkan not, sıcak ışık | Bir not çıktı. | "Kapının altından bir not çıktı." | |
| 8 | 17.5–20 | N2 yakınlaşma, not metni okunur | **"Bu kapı, her şeyi MERAK EDENİ sever."** | "Üstünde şunu yazıyordu." | |
| 9 | 20–22.5 | R7 | Telefonuna baktın. | "Telefonunu açtın. Kilit ekranında bir kelime vardı." | |
| 10 | 22.5–25.5 | `shots/kilit-*.png` stili açık kilit ekranı, kelime **curious** | **curious** | "Curious." | |
| 11 | 25.5–28 | Aynı ekran, anlam gelir | **meraklı** | "Meraklı. Anlamını yeni öğrendin." | |
| 12 | 28–30.5 | R14 | Kilit sarsıldı. | "Kilit sarsıldı… ama açılmadı." | |
| 13 | 30.5–33 | R15 | Bir seçenek daha var. | "Çünkü bir kelime daha vardı elinde. Hangisi doğru?" | |
| 14 | 33–38 | Tahmin kartı (açık zemin, iki büyük kelime) | **CURIOUS · CAUTIOUS** | (sessiz, 1 sn tik sesi) | Kapı hangi kelimeyle açılır? |

Not: sahne 8'deki not "meraklı" cevabı Türkçe verir; tahmin, kelimeyi İngilizcesiyle eşleştirmektir
(izleyici öğrenir, tahmin eder). Cevap bölüm 2'nin ilk saniyesinde: "Cevap: CURIOUS. Meraklı."
**Yeni görsel (2):** N1 elin anahtarı tutması, N2 kapı altı not. Prompt (mevcut ışık/stile uyumlu,
R1 yüklenerek): N1 "Close-up of a hand holding an old brass key with a paper tag, warm morning light, same wooden door blurred behind it, vertical 9:16, no text"; N2 "Floor-level view of the bottom of the same wooden door, a folded paper note sliding out, warm light, vertical 9:16, no text". Ses: tek dosya, tek anlatıcı; kelime telaffuzu için "curious" satırı İngilizce okunur.

**Açıklama (bölüm 1):**
```
İngilizce kelime öğrenmenin hikâyeli yolu: bu kapı tek bir kelimeyle açılıyor. Sen hangisini seçersin?
Kilit ekranında gördüğün kelime burada işe yarıyor: curious = meraklı.
Cevap bir sonraki videonun ilk saniyesinde.
Bu kelimeyi kilit ekranında görmek için profildeki linke dokun.
#ingilizcekelime #ingilizceöğren #kilitkelime
```
**Sabit yorum:** `Tahminin? CURIOUS mu CAUTIOUS mu? Cevap sonraki videoda. (curious = meraklı)`

## 6. Trial Reels kullanımı

Hesapta "Deneme" seçeneği görünüyorsa (82 takipçide açık olmayabilir; önceki haftalarda görünmüyordu)
şu sıra ile **önce deneme**, public'e geçiş kararı 24 saat sonra (ortalama izlenme ve gönderme):

1. **F1 (Pzt 30.11)** — yeni kancayı ("Telefonunu açtın") test eder.
2. **F2 (Per 03.12)** — F1'in kanca varyantı; ikisinin kıyası.
3. **F5 Android (Cum 04.12)** — K1 ile güçlenmiş sürüm; ilk gün deneme, kazanırsa reklam adayı.
4. **Kilitli Kapı bölüm 1**: **deneme yok** (zaten kendi izleyicisine; ilk bölümde "yeni izleyici" kancası ayrı test edilemez); bölüm 2'den itibaren sezon kancası denenebilir.

Deneme görünmüyorsa hepsi normal paylaşılır; planı değiştirmez. Önce deneme olan her şey Insights
24. saat sonucuna göre public yapılır ya da bırakılır.

## 7. Reklam

- **Profil ziyareti hedefli reklam bırakılır** (₺340 → 73 takipçi, kurulum yok).
- Yalnızca **organik olarak tutan bir tanıtım Reels'ine**, hedef **"web sitesi ziyareti"** (trafik; mağaza
  linki). Hangi Reels? Aşağıdaki koşulu geçen tek video.
- **Ne zaman:** tanıtım Reels'i ilk 48 saatte (a) ortalama izlenme ≥ 8 sn **ve** (b) link dokunuşu ≥ 3
  ya da gönderme ≥ 3 (bizim eşiğimiz). Haftanın ilk adayı: Pzt F1 / Per F2 / Cum Android; en erken
  reklam **Cum 04.12** (Pzt–Çar sonuçlarına göre), tercihen hafta sonu.
- **Ne kadar:** toplam **₺200**, 2 gün (₺100/gün), yalnız Türkiye, Reels yerleşimi, 18–34. Kampanya
  bütçe limiti ₺200'ün üstüne çıkamaz. Önceki toplam harcamayla birlikte Apple Ads/IG sınırı
  aşılmaz (ana oturum kontrol eder).
- **Durdurma kuralı:** ilk ₺100'de link dokunuşu < 10 ise dur; kurulum (ASC / Play) tek başına
  karar için küçük, dokunuş sayısı ve maliyeti ile bak. Başarıda bir sonraki hafta ₺200'ü tekrarlama
  ancak yeni karar ile.
- Açık soru (lead): link tek; kullanıcının cihazına göre iOS/Android'e yönlendiren bir sayfa
  (`site/`) var mı? Yarı kurulum Android olduğundan reklam linki cihaza göre mağazaya gitmeli.
  Yoksa reklamdan önce kurulmalı; yoksa Android'liler iOS sayfasına düşer.

## 8. 7 günlük takvim (30.11 – 06.12)

Saatler: tanıtım **12:30**, Kilitli Kapı **19:30**. Her gönderide açıklamanın son satırı
"Bu kelimeyi kilit ekranında görmek için profildeki linke dokun." (açıklamaya link konmaz). Hashtag:
`#ingilizcekelime #ingilizceöğren #kilitkelime`. Yedek = kayıt gelmezse.

| Gün | Tür | Kod | Kanca (ilk 3 sn, ekran yazısı + söz) | Kullanıcıdan |
|---|---|---|---|---|
| **Pzt 30.11** | Tanıtım (deneme) | F1 | "Telefonunu açtın. Ekranda 'curious' yazıyor." | Yok |
| **Sal 01.12** | Tanıtım | F3 | "Bu kelimeyi biliyor musun? 3 saniyen var." | Yok |
| **Çar 02.12** | Kilitli Kapı | S2 bölüm 1 | "Anahtarında kendi adın yazıyor." | Ses + 2 görsel (bkz. son bölüm) |
| **Per 03.12** | Tanıtım (deneme) | F2 | "Telefonunu bugün kaç kez açtın? Her seferinde bir kelime görsen?" | Yok |
| **Cum 04.12** | Tanıtım (reklam adayı) | F5 | "Artık Android'de." / "Android telefonun kilit ekranı İngilizce öğretsin." | K1, K2 (yoksa kart) |
| **Cmt 05.12** | Kilitli Kapı | S2 bölüm 2 | "Cevap: CURIOUS. Ama kapı açılmadı." | Ses + 2 görsel |
| **Paz 06.12** | Tanıtım | F4 (carousel) ya da F6 | "YDS'de çıkan 6 kelime. Kaçını biliyorsun?" / F6: "Bu kelimeyi 10 saniyede bul." | F6 için K3 (yoksa F4) |

### Gün gün gönderi

**Pzt 30.11 (F1, 8–12 sn, Reels)**
- Kanca: "Telefonunu açtın. Ekranda 'curious' yazıyor."
- Sahneler (2–3 sn): kilit ekranı kararır → parmak ekrana değer → kelime belirir (**curious**, vurgu rengi) → "meraklı" → örnek cümle "I was curious about their decision." / "Kararlarını merak ediyordum." → son kart "Her açışta yeni kelime".
- Üst kart: "Bu kelimeyi biliyor muydun?"
- Açıklama: `İngilizce kelime öğren: telefonu her açtığında kilit ekranında bir kelime görürsün. Bugünün kelimesi: curious = meraklı. / Bu kelimeyi kilit ekranında görmek için profildeki linke dokun. / #ingilizcekelime #ingilizceöğren #kilitkelime`
- Sabit yorum: `Örnek cümle: I was curious about their decision. = Kararlarını merak ediyordum. Hangi kelimeyi istersin yarın?`

**Sal 01.12 (F3, 12–15 sn)**
- Kanca: "Bu kelimeyi biliyor musun? 3 saniyen var." Kelime: **reluctant** (B2). Seçenekler: "isteksiz" / "kararlı" (yanlış seçenek, anlam `Content`'ten teyit). 3-2-1 geri sayım, cevap: isteksiz; örnek: "He was reluctant to accept the offer." / "Teklifi kabul etmeye isteksizdi."
- Açıklama: `İngilizce kelime testi: reluctant ne demek? 3 saniyede seç. / Cevap videonun sonunda. / Bu kelimeyi kilit ekranında görmek için profildeki linke dokun. / hashtag`
- Sabit yorum: `Cevap: reluctant = isteksiz, gönülsüz. Yanlış bildiysen kilit ekranında bu hafta yeniden görürsün.` (Yeniden gösterme yalnız yanlış cevaplanan kelime için; yeni kelime davranışı için `docs/SYNC.md`'den teyit.)

**Çar 02.12 (Kilitli Kapı bölüm 1, 38 sn)**: bölüm 5'teki senaryo. Kanca: "Anahtarın etiketinde kendi adını okudun." Açıklama ve sabit yorum bölüm 5'te.

**Per 03.12 (F2, 10–14 sn, deneme)**
- Kanca: "Telefonunu bugün kaç kez açtın? Her seferinde bir kelime görsen?" ("günde 100 kez" gibi rakam kaynak doğrulanana kadar kullanılmaz.)
- 4 kesme: kilit ekranı 1 (**thirsty** = susamış), 2 (**abroad** = yurt dışında), 3 (**pretend** = gibi davranmak), 4 (**sensitive** = hassas); her biri 2.5 sn, üstte sayaç "1… 2… 3… 4…". Kelimeler `words.js`'ten.
- Açıklama: `İngilizce kelime ezberlemeden öğren: telefonu her açtığında yeni bir kelime. Bugün 4 kelime. / Bu kelimeyi kilit ekranında görmek için profildeki linke dokun. / hashtag`
- Sabit yorum: `Hangisini daha önce görmüştün? thirsty, abroad, pretend, sensitive.`

**Cum 04.12 (F5, 10–15 sn)**
- Kanca: "Android telefonun kilit ekranı İngilizce öğretsin." (ekran yazısı: "Artık Android'de").
- Sahneler: K1 (Android kilit ekranı kelimeyle) → K2 (Play Store sayfası) → son kart "iPhone ve Android'de". Yedek: `android_story` şablonu kart olarak.
- Açıklama: `Android'de İngilizce kelime: Kilit Kelime artık Android'de. Kilit ekranında kelime, bulmaca, oyunlar. / Android ve iPhone için profildeki linke dokun.` (Ek cümle yok; kurulum sayısı/puan yazılmaz.)
- Sabit yorum: `Android'de kilit ekranı widget'ı ekleme adımlarını merak edersen yaz, ayrı videoda gösterelim.`
- Reklam adayı (bölüm 7).

**Cmt 05.12 (Kilitli Kapı bölüm 2, 30–40 sn)**
- İlk saniye: üst kart "Cevap: CURIOUS" + "meraklı", sonra olay: kapı açılır, içeride yeni bir şey (yeni görsel 1–2). Bölüm sonu yeni tahmin (kelime: örn. **resilient** = dirençli, B2/C1; yanlış seçenek `Content` ile teyit). Senaryo bölüm 1 bittikten sonra yazılır (sonuca bağlı: eşik karşılanmazsa sezon durur).
- Kanca: "Cevap: CURIOUS. Ama kapı açılmadı."

**Paz 06.12 (F4 carousel; K3 gelirse F6)**
- F4 kanca (kapak): "YDS'de çıkan 6 kelime. Kaçını biliyorsun?" Kelimeler: significant, consequence, inevitable, comprehensive, substantial, plausible (`words.js` `YDS` dizisi; anlamlar `Content`'ten). Sabit yorum: anlam listesi. Not: "YDS'de çıkan" iddiası kelimelerin YDS destesinde (uygulama destesi) olduğuna dayanır; "sınavda kesin çıkar" denmez.
- F6 kanca: "Bu kelimeyi 10 saniyede bul." K3 kaydı + büyük altyazı, ızgaradaki kelime vurgulanır.

## 9. Üretim ve ölçüm özeti

- Çıkmadan üretilebilenler (kullanıcıdan hiçbir şey istemeden): **Pzt F1, Sal F3, Per F2, Paz F4**.
- Kullanıcıdan gerekenler: Cuma için **K1, K2** (yedek: kart), Pazar için **K3** (yedek: F4), Çar ve Cmt Kilitli Kapı için **2 görsel + tek anlatıcı ses** (bölüm 1: N1, N2).
- Her gönderi sonrası 24. ve 72. saat Insights ekran görüntüsü: izlenme, ort. izlenme, erişim, gönderme, profil ziyareti, link dokunuşu. Pazar akşamı bu hafta kıyası: hangi tür kazandı.
- Hafta sonu kararı: kazanan format haftada 3'e çıkar; eşik altı olanlar bırakılır.

## Doğrulanacak kaynaklar

- "Günde X kez telefon açıyorsun" gibi rakam: kaynak doğrulanmadı; kanca rakamsız kuruldu. Kullanılacaksa araştırmacıdan tarihli, yöntemi açık bir kaynak istenir.
- Kurgu dersi (5 → 16 sn, 334 → 1.200): `~/game/marketing/ANALYSIS.md` sonu ve `DECISIONS.md` 28–29.11 (kendi projemiz, Instagram Insights). Oylamanın işlememesi aynı kaynakta.
- Eşikler (≥ 16 sn, ≥ 8 sn, ≥ 3 link): bizim iç eşiğimiz; kaynağı yok.
- Deneme (Trial) Reels'in bu hesapta açık olup olmadığı: Instagram uygulamasında paylaşım ekranından görülür.
- Meta Ads Manager'da hedef adı ("Trafik" ve web sitesi ziyareti) ve mağaza linkinin bu hedefle kabulü: kurulum sırasında teyit.
- Android'in yayında oluşu (26.11): kullanıcı beyanı; `docs/SYNC.md` sürüm tablosu "kapalı test" gösteriyor olabilir, "yayında" yazmadan önce güncel tablo kontrol edilir.
- Yanlış seçenekler (cautious = temkinli; reluctant tuzağı "kararlı"): `Content/` ile doğrulanmadan render edilmez.
- Kelime, anlam ve örnek cümleler `marketing/instagram/words.js`'ten (= `Content/`): curious, reluctant, thirsty, abroad, pretend, sensitive, YDS kelimeleri.
