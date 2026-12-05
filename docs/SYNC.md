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
| Sürüm | 1.3.0 | 1.3.1 |
| Build | 44 (kaynak kapanınca widget kelimesi hemen değişir; arşivlendi ama gönderilmedi, sonraki sürümle (1.3.1) çıkacak; 43 = 1.3.0 yayında, 22.11; iPad ödeme ekranı ortada kart; 42 = büyük sayfa, beğenilmedi; 41 = TestFlight'ta test edildi, iPhone sorunsuz; 40 = Keşfet düzeltmesi öncesi; 39 = iPad, TestFlight'ta; 36 = 1.2.0 yayında) | versionCode 8 (1.3.1; henüz build alınmadı); 7 (1.3.0; kaynak kapanınca widget kelimesi hemen değişir, Play'e yüklendi 22.11; üretim erişimi onaylandı, 26.11'de üretimde incelemeye gönderildi, 177 ülke + dünyanın geri kalanı; 6 = Keşfet düzeltmesi, 5 öncesi) |
| Dal | `v1.1.1` | `v1.1.1` |
| Mağazada | 1.3.0 (43) yayında (22 Kasım; 1.2.0 (36) 16 Kasım; 1.0.0 `main` 10 Kasım) | 1.3.0 (7) yayında (Play üretim, 26–27 Kasım) |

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
- Android'de Profil › Geliştirici bölümü yok (kullanıcı kaldırttı, 2026-11-05); iOS'ta Debug ve
  TestFlight'ta duruyor.

## Değişiklik günlüğü

### 2026-12-05 · Listeler: "İçe aktar" (yapıştır ya da dosya seç) · 1.3.1
iOS [x] Android [x]
Android notu: ücretsiz sınır düğmede değil "Listeyi oluştur"da denetlenir (böylece `.kelimelist` her
zaman alınır); 200 satırı aşan satırlar da "Atlandı: Z" sayısına girer; UTF-8 olmayan dosya
Windows-1254 okunur. Kod: `core/.../ListImport.kt` (+ `ListImportTest`), `ui/lists/ImportListSheet.kt`.

Kullanıcı: "liste içeri aktarma buton/sayfası eklenmeli". Bugün liste yalnızca birinin paylaştığı
`.kelimelist` dosyası açılınca ekleniyor; uygulamanın içinden bir yol yok. YDS öğrencisinin
hocasından aldığı listeyi koyabilmesi için.

Kurallar:
- Kelimelerim › Listeler'de "Yeni liste"nin yanında **"İçe aktar"** düğmesi. Sayfa başlığı
  "Liste içe aktar".
- Alanlar: **Liste adı** (varsayılan "İçe aktarılan liste", en çok 40 karakter, mevcut kural) ve
  çok satırlı metin alanı. Yer tutucu: "Her satıra bir kelime yaz ya da yapıştır.\nAnlamını da
  ekleyebilirsin: abandon - terk etmek".
- Satır ayrıştırma: satır kırpılır, boşsa atlanır. Kelime ile anlam, satırdaki **ilk** şu
  ayraçtan bölünür: sekme, " - ", " – ", " — ", ":", "=", ";". Ayraç yoksa satırın tamamı kelime.
  Anlamdaki virgüller anlamları ayırır, en çok 3 (mevcut `addCustom` kuralı). Başta numara varsa
  ("1. ", "1) ", "- ", "• ") silinir.
- Eşleşme: kelime büyük/küçük harf duyarsız, kırpılmış hâliyle uygulamadaki kartların `word`'üne
  bakılır. Uygulamada varsa o kart bağlanır (yazılan anlam yok sayılır). Aynı kelimenin birden çok
  kartı varsa kullanıcının seviyesine en yakın olanı seçilir. Tekrarlar bir kez sayılır.
- Uygulamada olmayan kelime: anlam yazılmışsa kullanıcının kendi kelimesi olarak eklenir
  (`user-` kimliği, tür "phrase" değil; kelime boşluk içeriyorsa phrase). Anlam yoksa **atlanır**.
- Sınırlar: en çok 200 satır işlenir; kelime en çok 40 karakter, daha uzunsa atlanır. **Hiçbir
  atlama sessiz değildir** (kullanıcı 2026-12-05): atlanan her kelime önizlemede sebebiyle görünür.
- Canlı önizleme (yazdıkça): "**N kelime** · X uygulamada · Y yeni" ve atlananlar varsa
  "Atlandı: Z" ve altında sebebe göre gruplu liste: "Anlamı yok: …", "Çok uzun (40+ harf): …",
  200 satırı aşınca "İlk 200 satır alındı, K satır alınmadı". Tekrarlar "Tekrar: …" olarak gösterilir
  ama atlanan sayısına girmez. Liste oluşunca mesaj atlanan varsa: "{ad} eklendi · {N} kelime ·
  {Z} atlandı". N = 0 iken "Listeyi oluştur" pasif.
- **"Dosyadan seç"** düğmesi: `.txt`, `.csv`, `.kelimelist`. txt/csv metin alanına yüklenir
  (csv'de ilk sütun kelime, ikinci sütun anlam; ayraç virgül ya da noktalı virgül, tırnaklı alan
  desteklenir; ilk satır "word/kelime" başlığıysa atlanır). `.kelimelist` doğrudan mevcut içe
  aktarma yoluna gider.
- "Listeyi oluştur": kullanıcının **kendi** listesi olarak oluşur (düzenlenebilir, açık), widget
  havuzu yenilenir, liste sayfası açılır, mesaj: "{ad} eklendi · {N} kelime".
- Ücretsiz/Pro: yeni liste oluşturma kuralıyla aynı (ücretsizde 1 kendi listesi); sınır doluysa
  paywall (`paywall.moment` mevcut yol).
- Telemetri: `Usage.listImported` (mevcut) ve parametreler `count`, `matched`, `custom`,
  `source` = paste | txt | csv.

Testler: ayrıştırma (ayraçlar, numara silme, virgüllü anlam, tekrarlar, boş satır, 200 sınırı,
csv tırnak ve başlık), eşleşme (büyük harf, birden çok kart, anlamsız yeni kelime atlanır).

Dosyalar: iOS `App/Lists/UserListViews.swift`, `App/Lists/ImportListSheet.swift`, `Packages/KelimeCore/.../Learning/ListImport.swift` (ayrıştırma, csv, eşleşme, oluşturma; testler `ListImportTests.swift`), `UsageSignal.listImported`;
Android `ui/` listeler ekranı.

### 2026-12-05 · Seviye testi: doğru ve yanlış cevap net görünsün · 1.3.1
iOS [x] Android [x]

Kullanıcı: "seviye belirleme ekranında doğru ve yanlış cevap çok net değil". Şu an doğru şık
%55 opak yeşil, seçilen yanlış şık %55 opak amber; 650 ms sonra geçiyor, fark zor seçiliyor.

Kurallar (kırmızı yok, paletin "never red" kuralı geçerli):
- Cevaptan sonra **doğru şık**: tam opak `Palette.green` dolgu, beyaz metin, sağda
  `checkmark.circle.fill` simgesi.
- **Seçilen yanlış şık**: tam opak `Palette.amber` dolgu, koyu metin (`amberInk` değil siyah
  %85), sağda `xmark.circle.fill`.
- Diğer şıklar %35 opaklığa iner.
- "Bilmiyorum" seçilirse yalnız doğru şık yeşil yanar, diğerleri %35.
- Seçilen şık hafifçe büyür (1.03, yay animasyonu); haptik doğruda success, yanlışta warning.
- Sonraki soruya geçiş 650 ms → **1100 ms**.
- Erişilebilirlik: VoiceOver "Doğru" / "Yanlış, doğrusu {şık}" okur.

Dosyalar: iOS `App/Onboarding/PlacementTestView.swift`; Android seviye testi ekranı.

### 2026-12-05 · Sürüm 1.3.1
iOS [x] Android [x]

İki madde yukarıdakiyle 1.3.1 çıkar. iOS build 44 (arşivli, gönderilmedi) yerine yeni build;
Android versionCode 8. Build/archive yalnızca kullanıcı isteyince.

