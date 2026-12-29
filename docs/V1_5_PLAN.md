# Kilit Kelime 1.5: Almanca ve yeni Pro sayfası (iOS ve Android)

Kullanıcı kararı 29.12.2026. Hedef: test sürümleri 3 Ocak, incelemeye gönderim 4 Ocak, elle yayın.
Sürüm ve build numarası, kullanıcı build isteyene kadar değişmez. İş ve seyahat İngilizcesi paketleri 1.6'dadır.
Temel düşünce: Almanca ayrı bir uygulama hâli değil, YDS gibi **bir deste**dir. İngilizcedeki hiçbir davranış değişmez.

## 1. İçerik dosyası

- Dosya `almanca.json`. **Repoya ve GitHub Pages'e girmez** (repo herkese açık). iOS: `Content/almanca.json`, Android:
  derlemede aynı yerden asset'e kopyalanır; dosya iki makinede de git dışında tutulur (`.git/info/exclude`).
- Dosya yoksa derleme geçer, testler geçer ve uygulamada Almancanın hiçbir izi görünmez (giriş, deste, Pro satırı, Yenilikler).
  Testler kendi küçük örnek verisini kullanır; gerçek listeden kelime teste ya da commit mesajına yazılmaz.
- Biçim: `{"contentVersion":1,"freeCount":100,"cards":[…]}`. Kart: `id` ("de-a1-…"), `word` (isimde artikelsiz), `article`
  (der/die/das, yalnız isim), `plural` (artikelsiz, isteğe bağlı), `plural_only` (isteğe bağlı true), `pos`, `level` (A1/A2),
  `topic`, `tr`, `example_en` (**Almanca** örnek cümle; alan adı aynı kalsın diye), `example_tr`, `note` (isteğe bağlı).
- `pos` yeni değer: `pron` = "zamir".
- Kart tablosuna sütunlar: `lang` (varsayılan "en"), `article`, `plural`, `plural_only`, `topic`, `position` (dosyadaki sıra). Yeni migration;
  eski kullanıcının verisi olduğu gibi kalır.
- Almancanın kendi sürüm anahtarı vardır (`contentVersionDE`). **İngilizce içerik aktarımı `lang = 'de'` kartları silmez**, Almanca aktarımı da
  İngilizceye ve kullanıcının kendi kelimelerine dokunmaz. Bunun testi iki tarafta da şart (bugünkü kod dosyada olmayan kartı siliyor).
- 1.5'te Almanca uzaktan güncellenmez.

## 2. Deste ve dil ayrımı

- Yeni deste: `DeckTag` `almanca`, `DeckID` "ALMANCA", görünen ad **"Almanca"**. Kimse için kendiliğinden açılmaz.
- Seviye desteleri (A1, A2…), kurs, seviye testi, bulmacalar (günlük, kurs, kişisel, arşiv), Oyna'daki bütün oyunlar, sınav desteleri,
  "Günün kelimesi" ve İngilizce sayaçlar **yalnız `lang = 'en'`** kartlarla çalışır. Bunu tek yerde tanımlanan bir koşulla yapın ki sorgu atlanmasın.
- Almanca şuralarda çalışır: Kelimeler sekmesi, kelime ayrıntısı, arama, bütün widget'lar (Watch dahil), "Hangisi?" ve Hızlı Tekrar,
  Yanlışlarım, Bahçe, seri ve günlük hedef (Almanca cevap da sayılır).
- Şıklar (yanlış seçenekler) sorulan kartla **aynı dilden** gelir. İsimlerde soru ve ters yönde şıklar artikelle gösterilir; doğru şık
  artikelden belli olmasın (bütün şıklar aynı türden, isim ise hepsi artikelli).
- Almanca açıkken İngilizce desteler kapatılabilir: yalnız Almanca seçiliyse widget ve Hızlı Tekrar yalnız Almanca gösterir.
  Boş seçimde bugünkü İngilizce varsayılan geri gelir. İkisi açıksa karışık gelir.
- Almanca kelimeler 1.5'te kendi listelere eklenemez, paylaşılamaz ve dışa aktarılmaz (düğme görünmez).

## 3. Ücretsiz ve Pro

- Dosyadaki sırayla **ilk 100 kelime herkese ücretsiz**, 101'den sonrası Pro (3 günlük ücretsiz denemede de açık).
- Kilitli kelime widget'a, teste, tekrara girmez. Listede kelime ve kilit simgesi görünür, anlamı görünmez; dokununca Pro sayfası (`german`).
- Pro biterse kilitli kelimeler dönüşten çıkar, **ilerlemesi silinmez**, bahçedeki bitkisi kalır; Pro gelince kaldığı yerden sürer.
- Ücretsiz kullanıcı 100 kelimenin hepsini en az bir kez görünce Almanca sayfasının üstünde bir kart: **"İlk 100 kelime tamam"**,
  **"Kalan {N} kelime Pro'da."**, düğme **"Pro'ya bak"**. Bir kez ×'lenince geri gelmez. Bildirim ve tam ekran uyarı yok.

## 4. Ekranlar ve metinler

- **Kelimeler sekmesi:** sınav destelerinin üstünde satır **"Almanca"**, altında **"A1 ve A2 · {N} kelime"**, "Yeni" etiketi (28 Şubat 2027'ye kadar).
- **Almanca sayfası:** konu başlıklarıyla bütün liste (dosya sırası). Üstte anahtar **"Widget'ımda göster"**. İlk açışta, en az bir İngilizce deste açıksa
  bir kez sorulur: **"İngilizce de kalsın mı?"** → **"İkisi birlikte"** (varsayılan) / **"Yalnız Almanca"**. Sonra Ayarlar'daki desteler yerinden değişir.
- **Kelime gösterimi:** isimlerde artikel kelimeyle birlikte: "der Schlüssel". Artikel `accent` renginde (widget'ta tek renk olan yerde kelimeyle aynı renk).
  Ayrıntıda **"Çoğulu: die Schlüssel"**; `plural_only` ise **"Yalnız çoğul"**. Uzun kelime widget'ta küçülür, kesilmez.
- **Seslendirme:** Almanca kart `de-DE` sesiyle okunur (artikelle birlikte). Cihazda Almanca ses yoksa ses düğmesi gizlenir; İngilizce sesle asla okunmaz.
- **Arama:** ä/ö/ü/ß için a/o/u/ss ve ae/oe/ue yazınca da bulur. Sonuçta Almanca kartta küçük "DE" etiketi.
- **Yenilikler (bir kez, 1.5'e güncelleyenlere):** başlık **"Almanca geldi"**, metin **"Kilit ekranında artık Almanca kelimeler de görebilirsin. İlk 100 kelime
  ücretsiz."**, düğme **"Almancaya bak"** (sayfayı açar), ikinci düğme **"Sonra"**. Kurallar 1.4.4'teki "Kar yağdı" ile aynı; son gün 28 Şubat 2027. "Kar yağdı" kalkar.

## 5. Pro sayfası

Görünüm: `design/pro-1-5/` (`index.html`, `acik.png`, `koyu.png`). Bütün açılış sebeplerinde bu sayfa kullanılır; fiyatlar hep mağazadan gelir.

- Başlık: `base`, `moment`, `german`, `trialEnded` dışındaki sebeplerde bugünkü başlık kalır; `base`, `moment`, `german` için **"Telefonuna baktıkça öğren"**.
- Alt başlık: `base`, `moment`, `german` için **"İngilizce ücretsiz. Pro ile Almanca da açılır."**; diğerlerinde bugünkü alt başlık. Almanca dosyası yoksa bugünkü metinler.
- Kilit ekranı kartı (iki temada da gece mavisi zemin): tarih, 09:41, altta iki kelime kartı: İngilizce + Almanca. 3 çift sırayla değişir (2,5 sn); hareketi azalt açıksa sabit.
  Çiftler: thrive/gelişmek + der Schlüssel/anahtar; eager/istekli + die Reise/yolculuk; vivid/canlı + das Geschenk/hediye.
- Üç madde: **"Almanca {N} kelime (ilk 100 ücretsiz)"**, **"Günde 24'e kadar yeni kelime"**, **"Sınırsız kendi listen ve bulmaca arşivi"**.
  Sebep başka bir özellikse (ör. sınav planı, bahçe) o özelliğin maddesi birinci sıraya gelir, toplam en çok dört madde.
- Plan kartları ve seçili plan (yıllık; `newyear`de ömür boyu), kampanya şeridi ve üstü çizili fiyat kuralları aynen.
- **Düğmenin hemen altında okunaklı satır (`ink`, 13,5 yarı kalın), seçili plana göre:** yıllık, deneme varsa **"7 gün ücretsiz, sonra yılda {fiyat}"**; yıllık, deneme yoksa
  **"Yılda {fiyat}, istediğin zaman iptal"**; aylık **"Ayda {fiyat}, istediğin zaman iptal"**; ömür boyu **"Tek ödeme, abonelik değil"**. Altında küçük yasal not, sonra Geri yükle / Koşullar / Gizlilik.
  Deneme hakkı mağazadan okunur: hakkı olmayana "ücretsiz dene" yazılmaz.
- 1.5'in fiyat durumları (yükleniyor / tekrar dene / 15 sn) aynen bu sayfada çalışır.
- **Bilinen iki hata burada kapanır:** kampanya şeridi varken plan kartlarının alt yazısı düğmenin arkasında kalıyor; çok büyük yazıda yasal not ve bazı metinler kesiliyor.
  Alan yetmezse önce kilit ekranı kartı küçülür, sonra içerik kayar; hiçbir metin kesilmez. Küçük ekran (iPhone SE, 360×640 dp) da denenir.
- Satın alma, geri yükleme ve RevenueCat kodunun kendisine dokunulmaz. Deneme bitiş sayfası bugünkü gibi kalır, yalnız "Almanca {N} kelime" satırı eklenir.

## 6. Ölçüm

`german.opened` {`source`: words / whatsnew / search}, `german.enabled` {`mode`: both / only}, `german.disabled`, `german.limitCard` (bir kez), Pro sayfası sebebi `german`.
Kelime, liste adı gibi içerik gönderilmez.

## 7. Testler

- Eski sürüm veritabanı → migration → İngilizce ilerleme aynen; İngilizce güncelleme Almancayı silmez, tersi de; dosya yokken her şey 1.4.4 gibi.
- Her İngilizce havuzunda (seviye destesi, seviye testi, kurs, bulmacalar, oyunlar, günün kelimesi) Almanca kart çıkmadığı; şıkların aynı dilden geldiği.
- 100 sınırı: ücretsiz, denemede, Pro, Pro bitince; ilerleme korunur. Yalnız Almanca / ikisi / hiçbiri.
- Pro sayfası: 3 plan × deneme var/yok × fiyat durumları × açık/koyu × en büyük yazı × küçük ekran, kampanya şeritli ve şeritsiz.
- Cihazda: widget'ta uzun Almanca kelime, ses, ses olmayan cihaz.
