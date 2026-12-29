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
| Sürüm | 1.4.4 (59, mağazada yayında) | 1.4.4 (17, mağazada yayında) |
| Build | 59 (1.4.4 mağaza sürümü, 26.12 incelemeye gönderildi, onaylanınca otomatik yayın); 56 (1.4.3 mağaza sürümü, `DEV_TOOLS` kapalı; 22.12 incelemeye gönderildi, elle yayınla; YDS planı ve "Sınav listeleri" sayfası aynı gönderimde; 55 = aynı sürüm, inceleme düzeltmeleri öncesi, kullanılmadı; 54 = 1.4.3 test); 53 (1.4.2 mağaza sürümü, `DEV_TOOLS` kapalı; 15.12 yüklendi, onaylandı ve yayında (16.12'de görüldü), 7 özel ürün sayfası onaylı; 52 = 1.4.0 mağaza sürümü, `DEV_TOOLS` kapalı; 13.12 yayında; 51 = aynı kod, geliştirici bölümü açık, yüklenmedi; 50 = 1.4.0, yalnızca TestFlight: 49 ile aynı kod, `DEV_TOOLS` açık; IPA 12.12 kelime-ipa; 49 = 1.4.0: madde 12 test turu 1 düzeltmeleri + geliştirici gün atlatma; IPA 11.12 kelime-ipa, yüklenmedi; 48 = Kelime Avı düzeltmesi; IPA 09.12 kelime-ipa, yüklenmedi; 47 = bahçe cihaz testi düzeltmeleri + tanıtımda bahçe sayfası; IPA 08.12 kelime-ipa, yüklenmedi; 46 = 1.4.0 ilk TestFlight; IPA 08.12 kelime-ipa, yüklenmedi; ölçüm, bildirim izni, deneme bitiş teklifi, Bahçe + görseller, puan isteme; 45 = 1.3.1: liste içe aktar + seviye testi renkleri; IPA 05.12 kelime-ipa, yüklenmedi; 44 = kaynak kapanınca widget kelimesi hemen değişir; arşivlendi ama gönderilmedi, sonraki sürümle (1.3.1) çıkacak; 43 = 1.3.0 yayında, 22.11; iPad ödeme ekranı ortada kart; 42 = büyük sayfa, beğenilmedi; 41 = TestFlight'ta test edildi, iPhone sorunsuz; 40 = Keşfet düzeltmesi öncesi; 39 = iPad, TestFlight'ta; 36 = 1.2.0 yayında) | 17 (1.4.4, 26.12 incelemeye gönderildi, %100, onaylanınca otomatik yayın); versionCode 17 (1.4.4: widget noktası/köşeleri ve "TL" satırı; AAB 26.12, yüklenmedi); 16 ("Kar yağdı" kutusu; Play dahili testte 26.12); 15 (yüklenmedi, yerine 16); 14 (yalnız çökme düzeltmesi, kullanılmadı); 13 (1.4.3, onaylandı 22.12, 25.12'de yayına alındı); 12 (1.4.3, yüklenmedi, yerine 13); 11 (1.4.2, Play'de yayında, 14.12); 10 (1.4.1); 9 (1.4.0, Play'de yayında); 8 (1.3.1); 7 (1.3.0; kaynak kapanınca widget kelimesi hemen değişir, Play'e yüklendi 22.11; üretim erişimi onaylandı, 26.11'de üretimde incelemeye gönderildi, 177 ülke + dünyanın geri kalanı; 6 = Keşfet düzeltmesi, 5 öncesi) |
| Dal | `v1.1.1` | `v1.1.1` |
| Mağazada | **1.4.3 (56) 25.12'de yayına alındı** (herkese birden). Önceki: 1.4.2 (53) yayında (16 Aralık'ta "Ready for Distribution" görüldü), 7 özel ürün sayfası onaylı | **1.4.3 (13) 25.12'de yayına alındı**, yönetilen yayınlama 26.12'de kapatıldı. Önceki: 1.4.2 (11) yayında, %100 (Play üretim, 14 Aralık); 8 yeni telefon görseli de yayında; yönetilen yayınlama kapalı (15.12'de okundu): onaylanan değişiklik kendiliğinden yayınlanır |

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

### 2026-12-29 · 1.5 düzeltmeleri: fiyat yüklenmezse Pro sayfası, büyük widget (kullanıcı kararı)

1.5'in ilk işi; Almanca ve Pro paketleri ayrıca kararlaştırılacak. Sürüm ve build numarası, kullanıcı build isteyene kadar değişmez.

**1. Fiyat yüklenmediğinde ödeme düğmesi.** iOS [x] Android [x]
Neden: fiyat gelmeyince düğme mavi duruyor ama basılmıyor; iOS'ta kullanılan sayfada (`WidgetPaywall`) "Tekrar dene" hiç yok.
Pro sayfasında ve deneme bitiş sayfasındaki yıllık düğmesinde aynı üç durum:
- **Fiyat var:** bugünkü gibi, değişiklik yok.
- **Yükleniyor:** düğme basılamaz ve öyle görünür: zemin `surface2`, yazı `ink2`, içinde dönen gösterge + **"Fiyatlar yükleniyor"**.
- **Yüklenemedi:** düğme normal renginde ve basılabilir, yazısı **"Tekrar dene"**; hemen üstünde ortalı tek satır (büyük yazıda iki)
  **"Fiyatlar yüklenemedi. İnternetini kontrol et."** (`ink2`, 13). Dokununca "Yükleniyor" durumuna geçer. Eski
  "Fiyatlar yüklenemedi · Tekrar dene" yazısı kalkar.
- Yalnız seçili planın fiyatı eksikse (diğerleri geldiyse) düğme basılamaz görünür (`surface2` / `ink2`), yazısı bugünkü gibi.
- Yükleme 15 saniyede bitmezse "Yüklenemedi" sayılır. Sonuç sonradan gelirse sayfa kendiliğinden "Fiyat var" durumuna geçer.
- Düğmenin boyu ve yeri durumlar arasında oynamaz. Ekran okuyucu durumu okur; yüklenirken "devre dışı" der.
- Satın alma akışının kendisine (`purchase`, geri yükleme, kampanya metadata'sı) dokunulmaz.

**2. Yeni sinyal** `paywall.pricesFailed` {`source`: açılış sebebi, `reason`: network / timeout / empty / other}. iOS [x] Android [x]
Sayfa açıkken yükleme başarısız olursa, sayfa açılışı başına en çok bir kez. Uygulama açılışındaki arka plan yüklemesi göndermez;
o yükleme zaten başarısız olduysa sayfa açılınca yeniden denenir ve sonuç ona göre sayılır.

*iOS (29.12), 1-2:* kural `KelimeCore` `PriceLoad.swift` (`PriceLoadTests`), ortak düğme `App/Store/BuyButton.swift` (`WidgetPaywall` ve
diğer `PaywallFrame` tasarımları, `PaywallView`, deneme bitiş). Gece zeminli `PaywallView`'da satır koyu tema `ink2` ile okunuyor;
altlığı hata durumunda koyulaşır. Denemek için yalnız Debug'da `-devPrices fail|stuck|slow|nolifetime`.

**3. Android: Büyük widget'taki küçük bulmaca** 5×5 görünüyor, 8 sütun × 10 satır olmalı. iOS — Android [x]
Olası sebep: Glance `Row`/`Column` en çok 10 çocuk çizer; 8 hücre + 7 boşluk = 15. Boşluk ayrı öğe olmasın, hücrenin içinde olsun.
`Widgets.kt`'deki diğer `Row`/`Column`'larda da 10'u aşan var mı bakılır.

**4. Android: widget cevapları güncellemeden sonra geç yansıtıyor.** iOS — Android [x]
Önce yeniden üretilir ve sebep yazılır; sebep bulunmadan tahminle değişiklik yapılmaz.

Sebep (A70'te kayıtlarla görüldü): `provideGlance` veriyi `provideContent`'in dışında okuyordu. Widget'ın Glance oturumu
açıkken (yaklaşık bir dakika) `updateAll` `provideGlance`'i yeniden çalıştırmıyor, ekranda eski veri kalıyordu. Geç kalmaktan
kötüsü: güncellemeden hemen sonra verilen "Hangisi?" cevabının sonuç ekranı hiç görünmüyor, bir dakika sonra yeni soru
geliyordu. Çözüm: `Widgets.revision` her güncellemede artar, açık oturum veriyi `provideContent` içinde yeniden okur.

**Testler:** üç durum + eksik tek plan + 15 sn + geç gelen sonuç (saf kural olarak); sinyalin açılış başına bir kez gitmesi ve sebep eşlemesi.
Cihaz/simülatör: internetsiz aç → "Tekrar dene" → internet aç → fiyatlar gelir; açık/koyu, büyük yazı.

Android notu (29.12): kural `core/PriceLoad` (+ `PriceLoadTest`), düğme `ui/paywall/PriceButton.kt`. Düğmenin üstündeki
satır koyu temanın `ink2`'siyle yazılıyor; iki sayfa da her temada gece göğü olduğu için açık temanın `ink2`'si okunmuyordu
(iOS'ta da aynısına bakılmalı). A70, `.debug`: "Yüklenemedi" görünümü ve "Tekrar dene", 8×10 ızgara ve "Hangisi?" sonucu
görüldü. Denenemedi: internet kesme, fiyatlı ve "yükleniyor" durumları (`.debug` paketine mağaza ürün vermiyor, hata anında
dönüyor), deneme bitiş sayfası, büyük yazı, koyu tema.

### 2026-12-25 · 1.4.4 ekleri: kampanya kartı, widget hatırlatması ve ödülü, YDS fiyatı (kullanıcı kararı)

Çökme düzeltmeleriyle aynı sürümde çıkar. iOS build 58, Android versionCode 15 (57 ve 14 mağazaya gönderilmez).
Satın alma, metadata ve bildirim koduna dokunulmaz; alttaki maddeler dışında değişiklik yok.

**1. Kampanya kartı (Bugün).** Yalnız görünüm; ne zaman/kime göründüğü, × kuralı ve sinyaller aynı. iOS [x] Android [x]
- Zemin: `#123524` → `#1C4A33` (sol üstten sağ alta), açık ve koyu modda aynı. Üstünde 10-14 sabit beyaz nokta (kar,
  2-5 pt, %8-%16 opaklık), sağ yarıda, yazının arkasında; hareket yok, erişilebilirlikte gizli.
- Üst satır: **"Yılbaşına özel"** (`#F2C14E`, 14 yarı kalın), yanında hap etiket: altın çerçeve, altın yazı 12:
  **"Son {N} gün"**, N = bitiş günü − bugün + 1; son gün **"Bugün son gün"**. Sağ üstte × (`#C9D8C8`, dokunma alanı aynı).
- **"Ömür boyu Pro"** (`#FBF7EC`, 17 yarı kalın).
- Fiyat (`#FBF7EC`, 30 kalın), yanında eski fiyat üstü çizili (`#C9D8C8`, 16). İndirim yoksa ya da eski fiyat mağazanın
  para biriminde değilse eski fiyat yazılmaz. Fiyat metni bugünkü kaynaktan; sığmazsa eski fiyat alt satıra iner.
- Alt satır: **"{7 Ocak}'a kadar"** (`#C9D8C8`, 13). Düğme **"İncele"**: zemin `#F2C14E`, yazı `#1B1916`, tam genişlik, 48.
- Ekran okuyucu eski fiyatı "eski fiyat …" diye okur. Büyük yazı boyutunda hiçbir metin kesilmez.

**2. Widget hatırlatması (Bugün).** Var olan widget kartının (iOS `widgetBanner`, Android `LockBanner`) yerine geçer. iOS [x] Android [x]
- "Widget var": iOS `getCurrentConfigurations` boş değil; Android ana ekran widget'ı var YA DA kilit ekranı duvar kağıdı açık
  YA DA kilit ekranı bildirimi kullanıcı tarafından açık. Tespit, uygulama her öne geldiğinde yenilenir. Sonuç gelmeden kart çizilmez.
- Widget yoksa ve ilk kurulum bittiyse en çok 2 ayrı günde görünür: ilk uygun gün, sonra o günden en az 2 gün sonraki ilk
  açılış. × o günlük kapatır. "Ekledim" bir daha göstermez (tespit yanılabilir). Eski kapatma kaydı sayılmaz.
- Görünüm: sarı uyarı renkleri (`amberBackground` / `amberInk`), solda sarı "!" simgesi. Başlık **"Kelimeler kilit ekranına
  gelmiyor"**, metin **"Uygulamadan tam verim almak için widget'ı ekle. 30 saniye sürer, bahçene de özel bir çiçek
  gelir."**, düğme **"Ekle"** → iOS widget rehberi, Android kilit ekranı kurulumu ("Widget ekle" orada). × sağ üstte.
- Yer: kampanya kartının altında. Hiçbir özellik widget'a kilitlenmez.
- Profil/Ayarlar'daki widget satırında durum: **"Ekli"** ya da sarı nokta + **"Ekli değil"**; dokununca aynı rehber.

**3. Widget ödülü: Kilit çiçeği.** iOS [x] Android [x]
- Yukarıdaki "widget var" ilk kez doğru olunca (şimdiden widget'ı olanlar dahil) bir kez kazanılır, cihazda kalıcı saklanır;
  widget silinse de çiçek gitmez.
- Kutlama: Bugün ekranında bir kez alttan sayfa; başka bir sayfa/ödeme ekranı açıksa sonraki Bugün açılışına kalır. Çiçek görseli,
  başlık **"Bahçene Kilit çiçeği geldi"**, metin **"Widget'ı eklediğin için. Bu çiçek hiç susamaz."**, düğmeler
  **"Bahçeme git"** ve **"Kapat"**.
- Bahçe: görsel `design/bahce/garden_plant_lock.png` (316×482, Çiçek ile aynı boyut kuralı). Yerleşimde ilk yuva onundur,
  diğer bitkiler bir yuva kayar. "N bitki", aşama sayıları ve "susamış" sayısına girmez, sulanmaz. Dokununca kısa bildirim:
  **"Kilit çiçeği · Widget'ı eklediğin için"**. Bahçe boşsa da görünür. Paylaşım görselinde de ilk yuvada (toplam sınır
  aynı kalır). Bugün'deki "Bahçen" kartı değişmez.

**5. Karı süpür (kampanya kartı).** iOS [x] Android [x]
- Kartın üst kenarında (en çok 12 pt) ve "İncele" düğmesinin üst üçte birinde + köşelerinde birikmiş kar; dalgalı kenar, beyaz,
  altta hafif mavi gölge (`#DCE9F5`). Düğme yazısı ve fiyat hiçbir zaman kapanmaz, × açıkta kalır.
- Parmak karın üstünden geçince 22 pt yarıçapla silinir, küçük kar taneleri aşağı dökülür, hafif titreşim (saniyede en çok 6).
  Bir bölgenin %60'ı silinince kalanı kendiliğinden dökülür.
- **Geri dolma (kullanıcı kararı 26.12):** son silmeden 3 sn sonra kar yeniden birikmeye başlar, yaklaşık 20 sn'de eski kalınlığına
  gelir (silinen yerler alttan yukarı büyür, üstüne birkaç tane düşer). Dolarken yine süpürülebilir. Eski kalınlığı geçmez.
  Ekran görünmüyorken durur, geri dönünce dolu gelir.
- Dokunma her zaman düğmeye gider (tek dokunuş = İncele). Dikey kaydırma sayfayı kaydırır; yalnız yatay başlayan sürükleme süpürür.
  Ekran okuyucuya görünmez.
- Hareketi Azalt / animasyonlar kapalı: kar sabit durur, silinince dökülme olmadan kaybolur.
- Sinyal: `campaign.snow.swept` (günde bir kez).

**6. Hafif kış teması.** iOS [x] Android [x]
- 1 Aralık - 28 Şubat arası cihaz tarihine göre kendiliğinden açılır ve kapanır; kampanyaya bağlı değil, Pro'ya bağlı değil.
- Ana sekmelerin başlık alanında (ilk 220 pt) içeriğin arkasında yavaş yağan 18 kar tanesi (2-4 pt). Beyaz; %25-%50 opaklık. Dokunmayı engellemez; ekran görünmüyorken, uygulama arkadayken ve düşük güç modunda durur.
- **Bütün kartlarda kar (kullanıcı kararı 26.12):** ana sekmelerdeki ve onlardan açılan sayfalardaki (Profil, listeler, kelime
  detayı, seri, haftalık özet dahil) her kartın üst kenarında ince kar (en çok 8 pt), metne değmez. Kalınlık ve dalga karttan karta
  değişir (kart kimliğinden sabit), hepsi aynı durmaz. 5. maddedeki gibi süpürülür ve geri dolar; dokunma kartı açar.
  Ortak kart bileşenine tek yerden eklenir. Uzun listelerin tek tek satırlarına konmaz; yalnız listenin dış kartına.
- **Karın yeri (kullanıcı kararı 26.12; 5. madde dahil, önceki ölçülerin yerine geçer):** kar kartın ÜSTÜNE birikir. Kartın üst
  kenarından yukarı doğru 4-8 pt yükselir (indirim kartında 6-10), kartın içine en çok 2 pt girer. Aşağı sarkan damla, buz saçağı
  ya da yanlardan inen kar yok; alt kenarı kartın üst çizgisini ve köşe yuvarlağını izler, köşelerde incelerek biter. "İncele"
  düğmesinde de aynısı: düğmenin üstünde 4-6 pt, içine en çok 2 pt. Kartlar arası boşluk değişmez, kar üstteki karta değmez, kart
  kırpması karı kesmez. Süpürme alanı karın çevresinde 22 pt'lik görünmez şerittir.
- **Koyu görünüm (kullanıcı kararı 26.12):** kar yalnız koyu görünümde vardır (indirim kartının kendi zemini koyu, onda her zaman).
  "Kış teması" açıkken uygulama, telefon açık modda olsa da koyu görünür; kapatılınca telefonun görünümüne döner. Widget'lar,
  bildirimler ve paylaşım görselleri etkilenmez.
  - Anahtarın alt yazısı (öncekinin yerine): **"Karlı kartlar ve kar yağışı. Açıkken uygulama koyu görünür."**
  - Kullanıcı seçim yapmadıysa telefonun görünümüne uyar: koyuysa kış teması açıktır, açıksa kapalıdır; kimsenin ekranı kendiliğinden
    koyulaşmaz. Anahtar o anki durumu gösterir; dokununca seçim kalıcı olur.
  - Telefonu açık modda olana Bugün'de bir kez kart: başlık **"Kış teması geldi"**, metin **"Kartlara kar yağsın mı? Açınca
    uygulama koyu görünür, Profil'den kapatabilirsin."**, düğme **"Aç"**, sağ üstte ×. İkisi de kartı kalıcı kapatır. Widget
    hatırlatmasıyla aynı gün çıkmaz, önce hatırlatma çıkar. Sinyal: `winter.offer` {`action`: shown / on / dismissed}.
  - 1 Mart'ta zorlanan koyu görünüm de biter.
- **Akıcılık:** yalnız ekranda görünen kartlar çizilir; dokunulmayan ve dolmuş kar sabit görüntüdür, sürekli çalışan tek zamanlayıcı
  yağıştır. Kaydırmada kare düşerse önce kart karı sadeleştirilir.
- Kar yok: soru/oyun/tekrar ekranları, ödeme ekranı, ilk kurulum, widget'lar, bahçe sayfası, mağaza görüntüsü modu.
- Profil/Ayarlar'da görünüm bölümünde anahtar **"Kış teması"**, alt yazı **"Karlı kartlar ve kar yağışı. Açıkken uygulama koyu görünür."**, varsayılan açık; yalnız kış
  aylarında görünür. Hareketi Azalt açıksa yağış yok, kart üstündeki kar kalır; silinen kar
  3 sn sonra canlandırma olmadan geri gelir. Anahtar kapalıysa indirim kartı dışında hiçbir yerde kar yok.
- Sinyal: `winter.toggle` {`on`}.
- Testler: 30.11, 1.12, 28.2, 1.3 (artık yılda 29.2 kapalı), anahtar kapalı, süpürme eşiği, geri dolma süresi ve üst sınırı, dokunma ve kaydırma ayrımı.

**7. "Kar yağdı" karşılama ekranı (kullanıcı kararı 26.12).** iOS [x] Android [x]
- Kim görür: 1.4.4'e güncelleyenler, bir kez, var olan Yenilikler (1.4.0) kurallarıyla (ilk kurulumda, bağlantı/bildirimle açılışta ve
  başka tam ekran varken çıkmaz; ilk uygun açılışa kalır). 28 Şubat'tan sonra hiç çıkmaz. 1.4.0 ekranını görmemiş olan yalnız bunu görür.
- Tek sayfa, her zaman koyu; zemin kartın yeşili (`#123524` → `#0C2117`), yağan kar (18 tane). Üst yarıda bir örnek kelime kartı
  (**snowflake** / *kar tanesi*), üstünde kar; aynı süpürme ve geri dolma burada denenir.
- Başlık **"Kar yağdı"**, metin **"Kartların üstünde kar birikti. Parmağınla süpür, biraz bekle, yine yağar."**
- İndirime göz kırpma: metnin altında küçük, altın yazılı tek satır **"Yılbaşı hediyesi: ömür boyu Pro {eski} yerine {fiyat}"** ve
  **"İncele ›"**. Yalnız kampanya açık, kişi ömür boyu Pro değil ve fiyat yüklendiyse; indirim yoksa **"Yılbaşına özel: ömür boyu Pro
  {fiyat}"**. Fiyat sonradan gelirse yer oynamaz (yeri baştan ayrılır, kampanya kapalıysa ayrılmaz). Dokununca ekran kapanır,
  kapanma bitince paywall `newyear` açılır. Dolu düğme değildir, asıl düğmeyle yarışmaz.
- Asıl düğme: kış teması zaten açıksa (telefon koyu) **"Devam"**. Telefon açık moddaysa düğme
  **"Kış temasını aç"**, altında yazı düğmesi **"Şimdi değil"** ve küçük not **"Açınca uygulama koyu görünür. Profil'den
  kapatabilirsin."** Bu ekranı gören, Bugün'deki "Kış teması geldi" kartını görmez; o kart ekranı görmeyenler (yeni kuranlar) içindir.
- Hareketi Azalt: yağış ve dökülme yok. Büyük yazıda metin kayar, düğmeler hep görünür.
- Bu ekranın göründüğü açılışta widget hatırlatması ve ödül kutlaması kendiliğinden açılmaz.
- Sinyaller: `whatsnew.shown` / `whatsnew.closed` {`version`: 1.4.4, `action`: ok / winterOn / later / campaign}.
- Geliştirici'de önizleme düğmesi.

*Android (26.12), 5-7:* kar `ui/components/Snow.kt`'de, ortak kart bileşenine `snowCard` ile bağlı; koyu görünüm yalnız `Theme.kt`'de
zorlanır. Kar üstündeki dokunuş kartı (ya da "İncele"yi) açar. Karşılama ekranı `ui/whatsnew/WinterWelcomeScreen.kt`; "görüldü"
kaydı `whats_new_winter_seen`, ekran açılınca "Kış teması geldi" kartı da kapanır; 28.2.2027'den sonra eski 1.4.0 ekranı eskisi gibi.
**Yağış, sayfa kayarken durur** (bırakınca 200 ms sonra kaldığı yerden sürer). Sebep: A70'te sürekli yağış varken bazı kaydırmalarda
ortanca kare 5-6 ms'den 17-18 ms'ye çıkıyordu (kareler 16,7 ms arayla geliyor, atlanan yok, ama her kare bir kare geriden). Kart
karından değil: kart karı kapalıyken de oldu, yağış kapalı 18 ölçümde hiç olmadı. Değişiklikten sonra 22 ölçümün hepsi 5-6 ms.
A70'te (test paketi, sahte kampanya): süpürme/geri dolma, dokunma, dikey kaydırma, açık/koyu telefon, teklif kartı, 1 Mart,
karşılama ekranı (düğmeler, İncele, büyük yazı 2.0, animasyonsuz), 20 soğuk açılış ve ödeme ekranında 5 `am kill`: çökme 0.
Denenemedi: gerçek mağaza fiyatı/kampanyası, ömür boyu sahibi, düşük güç modu, titreşim hissi, ekran okuyucu. (Sayfalarda yana
kayan alan yok.) AAB 26.12 02:12, versionCode 15.
*Android (26.12), son görsel düzeltme:* açık modda indirim kartının üstündeki kar `#DCE9F5` gövde + 1 dp `#B9CDE0` üst çizgi
(koyuda ve düğmede beyaz); karlı bölümlerde başlık-kart arası 6 → 10 dp (ölçülen boşluk en az 6,5 dp); "Kış teması" satırına üstte
ve altta 4 dp pay. AAB yeniden üretildi (aynı ad).

*iOS (26.12), 5-7:* kar `App/Components/Snow.swift` (`surfaceCard`'a bağlı), kurallar `KelimeCore` `Winter.swift`; koyu görünüm
pencereden zorlanır. Karşılama ekranı `App/Onboarding/WinterWelcomeView.swift` (`WhatsNew.version` 1.4.4). Yağış burada da sayfa
kayarken durur, kaldığı yerden sürer. İki koyu yeşil arasındaki geçiş simülatörde gri çizildiği için zeminler düz renk + siyah
gölge (kart sol üstte `#143524`). Simülatör (iPhone 17, iOS 26.3; XCUITest): süpürme/geri dolma, dokunma, dikey kaydırma, kart ve
sekmeler, açık/koyu, anahtar, karşılama ekranı (İncele, Kış temasını aç, Devam, ikinci açılışta yok), büyük yazı, Hareketi Azalt,
kapalıyken bildirime dokunma, 20 soğuk açılış: çökme 0. Denenemedi: cihazda akıcılık ve titreşim, gerçek kampanya fiyatı, düşük güç
modu, VoiceOver, 1 Mart (yalnız birim testi). iOS build 58.

*iOS (26.12), son görsel düzeltme:* açık modda indirim kartının üstündeki kar `#DCE9F5` gövde + `#B9CDE0` çizgi (koyuda ve
düğmede beyaz); kar açıkken Ayarlar'da başlık-kart arası 6 → 14 pt; alt yazılı ayar satırı içeriğe göre büyür (üst-alt 10 pt).

**4. YDS planı fiyatı.** Para birimi TRY ise bugünkü "149,99 TL" biçimi, değilse mağazanın kendi fiyat metni
(`lifetimeCampaignPrice` kuralı). Fiyatın geçtiği her yerde. iOS [x] Android [x]

**Sinyaller:** `widget.prompt.shown`, `widget.prompt.tapped`, `widget.prompt.dismissed` {`source`: today / settings; settings için
yalnız tapped}, `widget.reward` (bir kez).

**Testler:** kart: 25.12, 6.1, 7.1, 8.1, ömür boyu sahibi, indirimsiz, yabancı para birimi. Hatırlatma: 1. gün, 2. gün (yok), 3. gün,
sonrası (yok), ×, "Ekledim", widget var. Ödül: bir kez, sayılara girmez, boş bahçe, paylaşım. YDS: TRY ve USD.

**Android notları (25.12, versionCode 15):**
- Kurallar `core` (`Campaign.daysLeftLine`, `WidgetPrompt`, `LockFlower`, `GardenLayout.slots`); tespit
  `lock/WidgetPresence` (kilit ekranı bildirimi varsayılan kapalı, yalnız kullanıcı açınca: sayılır). Kart günleri,
  "Ekledim" ve çiçek cihazda `LockPrefs`'te.
- "Ekledim": Android'de düğme yoktu; iOS rehberindeki gibi Kilit ekranı sayfasının altına eklendi (widget yokken görünür).
- "Widget satırı" = Profil › "Widget nasıl eklenir?"; `widget.prompt.tapped` {settings} her dokunuşta.
- Bahçede yalnız Kilit çiçeği varken paylaş düğmesi yok (bitki yokken eskisi gibi).
- YDS fiyatı Android'de zaten TRY biçimi / mağaza metniydi; kod değişmedi, TRY ve USD testi eklendi.
- Testler: 341 çekirdek (`V144Test`) + `CampaignPriceTest` geçti. Cihaz testi aşağıda.
- **Cihaz testi 25.12** (Galaxy A70, Android 11; R8 release, ayrı `.crashtest` kimliği; koyu mod, yazı 1,5/2,0, gün
  atlatma ve örnek kampanya yalnız test derlemesinde, telefon ayarı değişmedi): kart, hatırlatma (1. ve 3. gün var; 2., 4.,
  13. gün yok; ×; "Ekledim"), Widget ekle penceresi (iptal edildi), kutlama (bir kez), çiçek + sayılar, boş bahçe, paylaşım
  önizlemesi, Ekli / Ekli değil. 20 soğuk açılış 0 çökme; ödeme ekranı açıkken 20 `am kill` 0 çökme. Bulunan tek hata (büyük
  yazıda "!" daireden taşıyordu) düzeltildi. Denenmedi: gerçek mağaza kampanyası, ana ekrana widget koyma, duvar kâğıdı yolu.

### 2026-12-24 · 1.4.4 çökme düzeltmeleri (kullanıcı kararı: 1.4.3 25.12'de çıkar, 1.4.4 hemen ardından incelemeye gider)

Yalnızca düzeltme sürümü; yeni özellik ve metin yok. Widget işleri (`docs/V1_4_4_PLAN.md`) 1.4.5'e kaldı.

- **Kural:** RevenueCat (`Purchases`) kurulmadan hiçbir yol ona dokunmaz. Ödeme ekranı, YDS planı
  sayfası, öne gelme, bildirim ve hesap girişi uygulama açılışından önce çalışsa da çökmez;
  fiyatlar gecikirse var olan "yüklenemedi / tekrar dene" hâli görünür.
- **Android** (1.4.2'de 2 kullanıcı, 3 olay; `PurchaseManager.loadProducts` ← `PaywallScreen`):
  kurulum açılışta eşzamanlı yapılır ve `Purchases.sharedInstance` kullanan her yol önce `configure()` ister. [x]
  `loadProducts` beklenmeyen hatada "yüklenemedi" gösterir, iptalde yüklemeyi bırakır. Play vitals (60 gün): başka çökme/ANR yok.
  1.4.4 (14) AAB 24.12. Cihaz testi 24.12 (Galaxy A70, Android 11; R8 release, ayrı `.crashtest` kimliği),
  ödeme ekranı açıkken ana ekran → `am kill` → son uygulamalar: düzeltmesiz 20'de 1 çöktü (Play'deki iz), düzeltilmiş 0/20;
  yalnız test derlemesinde `purchases.start()` öncesi 5 sn gecikmeyle düzeltmesiz 8/8, düzeltilmiş 0/8. Geri yükle çalışıyor.
  YDS planı sayfası denenemedi (ayrı kimlikte ürün gelmiyor; sayfa süreç ölümünden sonra geri gelmiyor).
- **iOS** (1.4.3 (54) testte 1 olay; `becameActive` → `refreshEntitlement`, açılış yarışı): kurulum
  `phase = .ready`'den önce yapılır, `purchases.start` araya `await` girmeden çalışır. [x]
  Simülatör (pencere 8 sn'ye genişletildi): eski kod 2/2 çöktü, yeni kod 0/2.
- **iOS 1.4.0/1.4.2, 1.4.3'te de var** (4 kullanıcı, 8 olay, SIGABRT, `+0xf3594`): bildirime dokununca
  `userNotificationCenter(didReceive:) async` yanıtı arka iş parçacığında bitiriyordu. Artık
  `withCompletionHandler` biçimi, ana iş parçacığında. [x] Simülatör: eski kod 6 dokunuşta 2 çökme, yeni kod 0.
  `UNUserNotificationCenterDelegate`'te `async` biçim bir daha kullanılmaz.
- **iOS:** uygulama kapalıyken dokunulan kampanya bildirimi, uygulama hazır olunca kampanya sayfasını açar
  (önceden kayboluyordu). [x] Simülatör: uygulama kapalıyken 2 dokunuşta 2 kez açıldı.
  iPhone 11'de TestFlight 1.4.4 (57): 20 sıfırdan açılışta 0 çökme, telefonda çökme kaydı yok.
- **iOS kütüphane sürümleri** artık `Package.resolved` ile sabit (56'dakiler: RevenueCat 5.109.0).
- Sürüm: `MARKETING_VERSION` / `versionName` 1.4.4; iOS build 57, Android versionCode 14.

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
