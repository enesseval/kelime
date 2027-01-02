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
- `almanca.json` olmayan bir build, cihazdaki Almanca kartları siler ve Almanca destesini kapatır; ilerleme (`card_state`) kalır.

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
- Almanca kartlara "kelimeyi yaz" ya da harf kutulu soru gelmez; Hızlı Tekrar ve Yanlışlarım'da hep şıklı sorulur
  (ä/ö/ü/ß klavyede ve harf kutularında yok).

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

## 8. Yalnız Almanca öğrenen (kullanıcı kararı 29.12, 2., 4. ve 5. bölümün yerine geçen yerler dahil)

Neden: amacı Almanca olan kullanıcı İngilizce görmemeli. Almanca yalnız bir deste değil, **öğrenilen dil** seçimidir.

- **Ayar** `learningLanguage`: `en` / `de` / `both`. Güncelleyen herkes `en` kalır. Almanca dosyası yoksa ayar yok sayılır, hep `en`.
- **İlk açılış:** tanıtımdan sonraki ilk soru **"Hangi dili öğrenmek istiyorsun?"**: **"İngilizce"**, **"Almanca"** (altında "A1 ve A2"), **"İkisi de"**.
  `de` seçilince seviye sorusu, seviye testi ve sınav soruları atlanır; örnek kelimeler ve widget önizlemeleri Almanca olur. `en`: bugünkü akış. `both`: bugünkü akış, Almanca destesi de açılır.
- **Sonradan:** Profil › **"Öğrendiğim dil"**. Almanca sayfasındaki anahtar `en` ↔ `both` yapar; ilk açışta sorulan sorudaki "Yalnız Almanca" `de` yapar.
  Geçişte hiçbir ilerleme silinmez; geri dönünce eski desteler ve İngilizce ilerleme aynen gelir. Seri ortaktır.
- **`de` seçiliyken uygulamada tek İngilizce kelime görünmez.** Ekran ekran:
  - Bugün, günün kelimesi, sayaçlar, haftalık özet, bahçe, bildirim metinleri, widget'lar, Watch: yalnız Almanca kelimeler. Bahçe yalnız Almanca bitkileri gösterir; `both`'ta ikisini.
  - Kurs yerine **"Konular"**: bütün konular dosya sırasıyla (bugün 23; sayı dosyadan okunur), her birinde ilerleme; dokununca konunun kelimeleri ve **"Çalış"** (o konunun Hızlı Tekrar turu). Kilitli kelimeler 3. bölümdeki gibi.
  - Oyunlar Almanca kelimelerle oynanır (şık ve cümle Almanca). Kelime Avı ızgarasında Ä Ö Ü ß bulunabilir. Harf yazdıran oyunda yalnız A-Z harfli kelimeler sorulur.
  - Bulmacalar (günlük, arşiv, kişisel) Almanca: yalnız A-Z harfli, artikelsiz kelimeler; ipucu Türkçe anlam. Havuz kullanıcıya açık kelimelerdir (ücretsizde ilk 100). Havuz bir bulmacaya yetmezse o bulmaca kartı gizlenir; bozuk ya da yarım bulmaca çıkmaz. Almanca bulmacanın kaydı İngilizceninkinden ayrı tutulur.
  - Gizlenir: sınav listeleri ve sınav planı, YDS satışı, Mini Deneme, seviye testi, Keşfet, kendi listeler, liste davetleri. Gelen bir liste linki açılırsa: **"Bu liste İngilizce. Açmak için Profil'den İngilizceyi de aç."**
- **`both`:** Oyna'nın üstünde **"İngilizce | Almanca"** seçimi (son seçim hatırlanır); Bugün'de İngilizce kurs ve altında "Konular" satırı; kelimeler karışık gelir.
- **Pro sayfası `de`:** alt başlık **"İlk 100 kelime ücretsiz. Pro ile hepsi açılır."**; maddeler **"Almanca {N} kelimenin tamamı"**, **"Günde 24'e kadar yeni kelime"**, **"Bulmaca arşivinin tamamı"**.
- **Pro sayfasındaki kilit ekranı (5. bölümdeki iki kartın yerine), `design/pro-1-5/`:** telefonun üst yarısı, o platformun **gerçek** görünümüyle.
  - iPhone: tarih, saat, saatin altında **tek** dikdörtgen widget, gerçek ölçüsünde ve solda (saat altında tek sıra vardır; iki geniş widget alt alta olamaz). Uygulamadaki `RectangularWidgetView` aynen kullanılır, taklidi çizilmez.
  - Android: kelime, saatin altında duvar kâğıdına yazılı; uygulamanın kendi duvar kâğıdı çizimiyle aynı yazı, yer ve renk.
  - Bir seferde tek kelime, 2,5 sn'de bir değişir: `en`/`both` thrive → der Schlüssel → eager → die Reise; `de` der Schlüssel → die Reise → das Geschenk. Kelime altı satırı gerçek widget'taki gibi ("isim · anahtar").
  - Aynı kural bütün önizlemelerde (ilk açılış, ayarlar, Yenilikler): gerçekte olamayacak bir yerleşim gösterilmez.
- **Ölçüm:** `onboarding` bitiş sinyaline `language`; değişince `language.changed` {`to`}.
- **Test:** `de` seçiliyken her havuz ve ekran metninde İngilizce kart olmadığı; `en` ve dosyasız durumda her şeyin 1.4.4 ile aynı olduğu; en→de→en ilerleme ve desteler; ücretsiz `de` ile 30 günün bulmacaları üretilebiliyor.

## iOS notu

- Almancanın açık olup olmadığı desteden değil, `learning_language` ayarından okunur (8. bölüm): `enabled_decks` hiç
  değişmez, `de`'de İngilizce desteler ve kendi listeler yalnız devre dışı sayılır (liste anahtarları kapatılmaz),
  geri dönünce aynen gelir. `ALMANCA` `enabled_decks` içinde saklanmaz.
- `position` 0'dan sayılır; ücretsiz olan `position < freeCount`.
- `en`'de Bahçe, Yanlışlarım ve sayaçlar yalnız İngilizcedir (Almanca sayfasından bakılan kelime İngilizce ekranlara
  karışmaz). Kelimeler'de arama yazılınca Almancanın bütün listesi de aranır.
- Süresi dolacak deneme: widget sırasında deneme bitişinden sonraki saatlere kilitli kelime konmaz.
- Sabit yazılarda `de`'de "İngilizce" yerine "Almanca" (ekiyle: "Yeni yıla Almancayla girelim mi?"). Widget düzenleme
  ekranının sabit açıklamaları dile bakamadığı için her dilde "Kelime ve örnek cümlesi" / "Örnek cümle ve Türkçesi".
- Cümle Kur'da Almanca cümlenin yalnız küçük yazılan ilk sözcükleri (Ich, Der, Wo...) küçültülür; isimler büyük kalır.
- Kelime Avı: Almanca turda dolgu harflerine Ä Ö Ü ß de girer.
- Pro sayfası: metinler `PaywallText` (KelimeCore). Deneme varken düğme "7 gün ücretsiz dene", altında plan satırı,
  onun altında bugünkü yasal not. Yer yetmezse önce telefon küçülür, küçük ekranda (iPhone SE) başlık tek satıra iner,
  sonra içerik kayar; çok büyük yazıda plan kartları alt alta gelir ve düğme de kayar. Kilit ekranı kartı iOS duvar
  kâğıdıyla (görünümdeki mor), widget'ın durum noktasıyla birlikte.
- İlk açılış tanıtımı ve Yenilikler önizlemelerinde de widget saatin altında solda, tek sırada.

## 9. Çok dil: Almancanın yanına 4 dil (kullanıcı kararı 29.12)

Almancalı hâl `1.5-almanca-yedek` etiketinde durur; çok dilli iş yetişmezse 1.5 oradan çıkar. Hangi 4 dil olduğu kullanıcının onayıyla bu bölüme yazılır; kod dil sayısına ve adına bağlı olmamalı.

- **Tek kayıt yeri:** her dil bir satırdır: kod, Türkçe ad ("Almanca"), eklerle kullanılan biçimler ("Almancayla", "Almancası"), içerik dosyası, deste etiketi, seslendirme kodu, artikel listesi, arama eşlemeleri (ü→u/ue, ß→ss, é→e, ñ→n …), Kelime Avı harfleri, bulmaca var/yok. Kodda dağınık `"de"`, `German.` ve `hasGerman` koşulu kalmaz; hepsi bu kayıttan okur.
- **İçerik:** dil başına bir dosya, `almanca.json` ile aynı biçimde. Dosyası pakette olmayan dil hiç görünmez. Bir dilin içe aktarımı ötekilerin kartlarını silmez.
- **Ayar:** `learningLanguage` tek değer yerine dil kümesidir (en az bir dil). Eski değerler: `en` → {en}, `de` → {de}, `both` → {en, de}. Güncelleyen herkes {en} kalır, ilerleme ve desteler silinmez.
- **İlk açılış:** "Hangi dili öğrenmek istiyorsun?", altında "Birden fazla seçebilirsin." İngilizce ilk satır ve seçili gelir; en az bir seçim zorunlu. İngilizce seçiliyse bugünkü seviye ve sınav soruları, değilse kısa akış. "İkisi de" satırı kalkar.
- **Profil › Öğrendiğim diller:** her dil için anahtar; son açık dil kapatılamaz.
- **Oyna:** birden çok dil açıksa üstte yatay kayan dil seçimi, son seçim hatırlanır. Bulmaca ve özet kayıtları dile göre ayrı.
- **Bugün, widget, Hızlı Tekrar:** açık dillerin kelimeleri karışık. İngilizce açıksa kurs, altında her ek dil için "Konular · {dil}" satırı.
- **8. bölümdeki `de` kuralları** "İngilizce kapalı" olarak okunur: açık olmayan dilden tek kelime görünmez.
- **Ücretsiz / Pro:** her ek dilin ilk 100 kelimesi ücretsiz, kalanı Pro. İngilizce ücretsiz kalır.
- **Pro sayfası:** ilk madde dil sayısına göre: tek ek dilde bugünkü metin; birden çoksa **"{N} dil daha, her birinde ilk 100 kelime ücretsiz"**. Kelime ve dil sayısı içerikten okunur, elle yazılmaz.
- **Sorular:** İngilizce dışında "kelimeyi yaz" sorusu yok; şıklar hep aynı dilden; büyük-küçük harf ve artikel olduğu gibi.
- **Harf isteyen oyunlar:** yalnız A-Z harfli kelimeler. Kaydı "bulmaca yok" olan dilde bulmaca kartları gizlenir.
- **Netleşenler (iki platform aynı):**
  - Ayar metni virgülle ayrılmış kodlar, kayıt sırasıyla: `en,de`. Tanınmayan kod atlanır, küme boş kalırsa `en`.
  - Dil sayfasındaki anahtar o dili kümeye ekler/çıkarır. Bir ek dil ilk açıldığında İngilizce açıksa "İngilizce de kalsın mı?" bir kez sorulur: **"Evet, kalsın"** / **"Yalnız {dil}"** ("Yalnız" yalnız İngilizceyi kapatır, öteki ek dillere dokunmaz).
  - Paylaşım, davet ve kampanya metnindeki dil adı: İngilizce açıksa "İngilizce", değilse kayıt sırasındaki ilk açık dil.
  - Birden çok ek dil varken Pro alt başlığı: **"İngilizce ücretsiz. Pro ile diğer diller de tamamen açılır."**
  - Yenilikler sayfası tek sayfadır ve kayıttan yazılır: tek ek dilde bugünkü "Almanca geldi"; birden çoksa başlık **"Yeni diller geldi"**, altında dillerin adları, sonra **"Her birinde ilk 100 kelime ücretsiz."**, düğme **"Dil seç"** (Profil › Öğrendiğim diller). Bir kez çıkar.
  - `DeckID` sabit listesinde ek dil bulunmaz; dil desteleri kayıttan gelir, `ALMANCA` kimliği veritabanında aynen kalır.
- **Yeni içerik alanları (iki platform aynı):**
  - `reading` (isteğe bağlı metin): Latin harfi olmayan dillerde Türkçe harflerle okunuş. Kelimenin altında küçük ve ikincil renkte: kelime kartı, detay, Hızlı Tekrar, listeler ve yer varsa widget. Alan yoksa hiçbir şey çizilmez. Arama okunuşu da bulur ("spasibo"). Soru şıklarında okunuş gösterilmez.
  - Artikel `'` ile bitiyorsa kelimeyle arasına boşluk konmaz: `l'` + `eau` = "l'eau"; `la` + `rue` = "la rue".
  - Latin harfi olmayan dilde bulmaca ve harf isteyen oyunlar kapalıdır (kayıt satırı); bir dil sağdan sola yazılıyorsa bu da kayıt satırındadır ve yalnız o dilin kelimesi ve örneği sağdan sola çizilir, ekranın geri kalanı değişmez.
- **Kapalı dilin kelimeleri (kesinleşen kural, iki platform aynı):** Kelimelerim (Tümü, Favoriler, zorlanılanlar, bilinenler), arama ve sayılar yalnız açık dillerden gelir; kodda sabit `de` ya da `en` koşulu olmaz, açık dil kümesi kayıttan okunur. Kapalı dilin favorisi ve ilerlemesi silinmez, dil yeniden açılınca geri gelir.
- **Sağdan sola dilde Cümle Kur:** kurulan cümle sağdan sola dizilir: ilk seçilen sözcük en sağda, satır dolunca alt satırın sağından devam eder. Seçilecek sözcükler de sağdan başlar. Sözcük ve örnekte hareke silinmez; aramada harekesiz yazılan da bulur, `أ إ آ ٱ` ile `ا`, `ى` ile `ي`, `ة` ile `ه` aynı sayılır. Cevap karşılaştırması sözcüğün kendisiyle yapılır.
- **"Ses ve hız" satırı** açık dillerin adını yazar ("İngilizce, Almanca"), "en-US" gibi kod göstermez.
- **3. gün sayfasında** değeri 0 olan kutu (seri gibi) çizilmez.
- **Ölçüm:** `german.*` sinyalleri `lang.*` olur, `language` alanıyla; paywall sebebi `german` → `language`. Almanca için eski adlar yayına çıkmadığından taşıma gerekmez.
- **Test:** üç uydurma dilli içerikle bütün havuzlar (hiçbir ekranda kapalı dilden kelime yok), eski ayar değerlerinden geçiş, dosyası olmayan dil, bir dil kapanıp açılınca ilerleme. {en} iken her şey 1.4.4 gibi.

## 10. Denemeler kapanıyor (kullanıcı kararı 29.12)

Neden: bütün kelimeleri açıp birkaç gün sonra geri almak mantıksız. Tanıtım artık her ek dilin ücretsiz ilk 100 kelimesidir.

- **Uygulama içi 72 saatlik deneme** 1.5'te yeni kuruluşlarda başlamaz. 1.5'e güncellerken denemesi süren kişi süresini tamamlar; bitmiş olana bir şey olmaz.
- **Deneme bitiş ekranının yerine:** yeni kullanıcıya ilk açılıştan 72 saat sonraki ilk normal açılışta, bir kez, aynı kurallarla (ödeyene, widget/bildirim/bağlantıyla açılışa çıkmaz) Pro teklifi. Başlık **"3 günde N kelime çalıştın."** (N = 0 ise hiç çıkmaz). "Denemen bitti", "deneme" ve "kapandı" anlamına gelen metin olmaz. Sebep: `trialEnded` yerine `day3`.
- **1.4'ten süren deneme bitince** de aynı 3. gün sayfası çıkar (bir kez, `day3`); eski "Denemen bitti" metinleri kalkar.
- **Yıllık plandaki 7 gün ücretsiz teklif** iki mağazada da yayın gecesi kapatılır (kodla değil, mağazadan). Uygulama hakkı mağazadan okuduğu için metinler kendiliğinden "Abone ol"a döner; teklif yokken hiçbir ekranda (Pro sayfası, 3. gün, Yenilikler, bildirim, mağaza dışı metin) "ücretsiz dene" ve "deneme" geçmediği test edilir. Başlamış 7 günlük denemeler etkilenmez.
- **Öğrenilen kelime geri alınmaz:** ücretsiz kullanıcıya açık ek dil kelimeleri = dilin ilk 100'ü + daha önce gördüğü (`card_state` kaydı olan) kelimeler. Aboneliği biten kişi gördüklerini tekrar etmeye, oyunlarda ve widget'ta görmeye devam eder; yalnız yeni kelime Pro ister. Kilit sayısı buna göre hesaplanır.
- **Test:** yeni kurulum (deneme yok, 3. gün teklifi bir kez), süren deneme, bitmiş deneme, Pro bitince görülen kelimelerin açık kalması, teklifsiz mağaza yanıtında metinler.

## 11. Ücretsiz oyun hakkı (31 Aralık)

- **Kural:** Eşleştir, Kelime Avı, Cümle Kur ve Boşluğu Doldur ücretsizde **toplam günde 2 tur**. Dört oyunun ve bütün dillerin hakkı ortaktır. Pro'da (satın alma, ödül, davet, süren deneme dahil) sınırsız.
- **Haktan düşmeyenler:** Hızlı Tekrar, Konular'daki "Çalış", Zorlandıklarım, "Hangisi?", Günün Bulmacası, arşiv ve kişisel bulmaca. Onların kuralları değişmez.
- **Kimler (kullanıcı kararı 02.01.2027):** Pro olmayan herkes, 1.5'e güncelleyenler dahil. Eski/yeni kullanıcı ayrımı, saklanan karar ve cihazdaki deneme kaydına bakma kalkar. Güncelleyenin sayacı 0'dan başlar.
- **Sayma:** hak, tur **bitince** düşer (sonuç kaydedildiğinde). Yarım bırakılan tur düşmez. Başlamış tur gün değişse ya da hak bitse de kesilmez. Gün, uygulamanın öteki günlük kurallarıyla aynı gün sınırıdır; saat geri alınınca yeni hak doğmaz.
- **Hak varken:** Oyna'da oyun kartlarının üstünde küçük satır: **"Bugün 2 ücretsiz oyunun var"**, sonra **"Bugün 1 ücretsiz oyunun kaldı"**. Pro'da satır yok.
- **Hak bitince:** satır **"Bugünkü 2 oyununu bitirdin, yarın yenilenir."** olur, dört kartta PRO rozeti çıkar (kart silik olmaz). Karta, sonuç ekranındaki "Tekrar oyna"ya, widget'a ya da bağlantıya dokunmak oyunu açmaz, `games` sebebiyle Pro sayfasını açar. Pro alınca seçilen oyun hemen açılabilir. Kendiliğinden açılan Pro sayfası yoktur; ikinci tur bitince sonuç ekranı her zamanki gibi görünür.
- **Pro sayfası (`games`):** başlık **"Oynamaya devam et"**, alt başlık **"Ücretsizde günde 2 oyun var. Pro ile sınırsız oyna."**; ilk madde **"Sınırsız oyun"**, en çok dört madde kuralı geçerli. Öteki sebeplerde sayfa değişmez.
- **Metinler:** oyunların tamamen ücretsiz olduğunu söyleyen yer varsa (3. gün sayfası, Pro tablosu, Yenilikler) "Günde 2 oyun" yazar.
- **Başka kurallar:** seri, günlük hedef, bahçe ve ödüllerin hiçbiri ücretsiz kullanıcıdan 2'den fazla oyun turu isteyemez; isteyen varsa bildirilir.
- **Ölçüm:** `game.limitReached` (günde bir kez, ikinci tur bitince), Pro sayfası sebebi `games`.
- **Test:** yeni kurulum 0/1/2 tur; dört oyun ve iki dil ortak sayaç; yarım tur; gün dönümü ve saat geri alma; Pro alma ve bitme; 1.4.4 verisiyle güncelleme de 2 tur; ilerleme sıfırlanınca günün hakkı yenilenmez; "Tekrar oyna", bağlantı ve widget yolları; Hızlı Tekrar ile bulmacanın haktan düşmemesi. Geliştirici bölümündeki "yeni kullanıcı gibi davran" anahtarı kalkar.

## 12. Telefon testinden çıkan düzeltmeler (2 Ocak)

- **Konu başlıkları:** dil sayfasında "Aile ve insanlar", "Ev" gibi başlıklar kelimelerden ayrılır. 20 pt kalın, ana yazı renginde (ikincil gri değil); aynı satırın sağında "23 kelime" (13 pt, ikincil renk). Üst boşluk 32, alt boşluk 8; başlığın altında kelime satırlarınınkinden belirgin, tam genişlikte bir çizgi. Ekran okuyucuda başlık olarak kalır. Uygulamada kelime satırlarının arasında duran başka konu/grup başlığı varsa aynı görünümü alır.
- **Kapalı dil Listeler'de görünmez:** Kelimeler › Listeler'de yalnız açık dillerin satırı ve konuları durur. Kapalı diller için en altta tek satır: **"Başka dil ekle"**, altında kapalı dillerin adları (İngilizce kapalıysa o da), dokununca Profil › Öğrendiğim diller. Hepsi açıksa satır yok. Kapalı dilin sayfasına giden eski bağlantılar da oraya gider. Bir dil kapatılırken sayfası açıksa sayfa açık kalır, geri dönünce satırı yoktur.
  Yalnız bir dil açıkken öteki dillerin tek kelimesi bile hiçbir ekranda, aramada, oyunda, bildirimde ve widget'ta görünmez; bu, her dil için ayrı ayrı test edilir.
- **Okunuş her dilde:** `reading` artık İngilizce dahil her dilde olabilir; Türkçe harflerle yazılır, artikel içermez (`l'` gibi bitişik artikel içerir). Alan yoksa hiçbir şey çizilmez, yani veri sonradan gelebilir.
- **Okunuşun etiketi:** kelime kartı, kelime detayı ve Hızlı Tekrar'da **"Okunuşu: privet"** ("Okunuşu:" normal, okunuş yarı kalın, ikisi de ikincil renkte). Dar yerlerde (liste satırı, widget, saat) köşeli parantezle **"[privet]"**. Ekran okuyucu her yerde "Okunuşu, privet" der.
- **Okunuş aramayı bozmaz:** okunuşla arama yalnız Latin harfi olmayan dillerde çalışır. İngilizcede "tin" yazınca "think" çıkmaz.
- **Soru gizliliği:** şıklarda okunuş yok. Kelimenin kendisi cevapsa (boşluk doldurma, Cümle Kur, bulmaca, kelimeyi yazma) cevap verilmeden okunuş da gösterilmez.
