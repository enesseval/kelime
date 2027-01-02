# iOS ↔ Android eşitliği: arşiv

İki platformda da `[x]` olan, yani kapanmış maddeler. En yeni en üstte. `docs/SYNC.md` yalnızca
açık maddeleri tutar; bir kuralın ayrıntısı (sayılar, metinler, taşınan testler) gerektiğinde burada
tarihle ya da başlıkla ara. Kod yorumlarındaki `docs/SYNC.md <tarih>` atıfları buradaki maddelerdir.

### 2027-01-02 · Kapatılan dilin sıradaki kelimesi hemen çıkar

Widget kuyruğu yenilenirken öğrenilmeyen dile ait kartlar, şu an ekranda olan dahil, silinip yerine yenisi seçilir.
iOS [x] Android [x]

Taşınacak test: `ClosedLanguageTests.aQueuedWordOfAClosedLanguageLeavesTheScreen`. Dosya: `WidgetQueue.refill`.

Not (Android 02.01): dil anahtarı sırayı zaten yeniden kuruyordu; `refill` artık kapalı dilin kaydını kendisi de siliyor (test `OneLanguageOnlyTest.aQueuedWordOfAClosedLanguageLeavesTheScreen`). Kilit ekranı, bildirim, Hızlı Ayarlar ve halka aynı sıradan okuyor; kapalı dilin bağlantısı açılmıyor; widget galerisinde örnek kelime yok; ödeme ekranı örneği İngilizce kapalıyken yalnız açık dilleri gösteriyor.

### 2027-01-02 · 1.5 telefon testi düzeltmeleri (kullanıcı kararı; kurallar `docs/V1_5_PLAN.md` §11 ve §12)

63 ve 21 mağazaya gönderilmez; bu maddeler yeni mağaza derlemesine girer.

1. **Oyun sınırı herkese:** Pro olmayan herkes günde 2 tur, güncelleyenler dahil (§11). iOS [x] Android [x]
2. **Konu başlıkları** kelimelerden ayrılır: 20 pt kalın, yanında kelime sayısı, altında çizgi (§12). iOS [x] Android [x]
3. **Kapalı diller Listeler'de görünmez**, yerine "Başka dil ekle" satırı (§12). iOS [x] Android [x]
4. **Okunuş etiketi:** "Okunuşu: privet", dar yerde "[privet]"; alan her dilde olabilir, okunuşla arama yalnız Latin harfi olmayan dillerde (§12). iOS [x] Android [x]
5. **Okunuş verisi:** Almanca, İspanyolca, Fransızca ve İngilizce listelere `reading` eklenir (lead hazırlıyor; kod veriyi beklemez). iOS [x] Android [x]

iOS notu (02.01): 2. madde Bölüm (unit) sayfasındaki "Kalıplar"/"Kelimeler" başlıklarına da uygulandı ("12 kalıp", "23 kelime").
3. maddede bulunan ek sızıntılar düzeltildi: widget galerisi/yer tutucu örnekleri İngilizce kalıyordu (artık öğrenilen dilin
örnekleri), halka widget'ının kartı ilk İngilizce karttı, sınav destesiyle açılan tekrar İngilizce kapalıyken İngilizce soruyordu.
Taşınacak testler: `ClosedLanguageTests`, `GameQuotaTests`. Dosyalar: `GameQuota`, `WordQueries`, `QuickReview`,
`WidgetTimelineBuilder`, `SampleContent`, `Card.readingText`, `Language.latinScript`, `LanguageDeck.closedNames`.

Not (Android, 02.01): 3 için ayrıca İngilizce kapalıyken sınav kartı ve haftalık quiz görünmez; widget'ın "önceki kelime"si ve eski `kelime://word` bağlantısı kapalı dilin kelimesini açmaz.

### 2027-01-01 · Arapça: Boşluğu Doldur cümlesi ve widget satırları sağdan sola · iOS [x] Android [x]

A70 denemesinde bulundu; iOS'ta aynı sorun var mı bakılsın, yoksa yalnız kutu işaretlensin.
- Boşluğu Doldur: Arapça cümle soldan sağa diziliyor, boşluk yanlış uçta duruyordu. Cümle sağdan sola yazılır.
- Widget'lar: örnek cümlenin noktası cümlenin başında (sağda) duruyordu; satırın sonuna sağdan sola işareti (U+200F) eklenir.
- Widget'larda Arapça cümle italik yazılmaz (italik ilk harfin üstündeki işareti kırpıyordu).
- Android: `SentenceScreens.kt`, `widget/Widgets.kt`, `Card.closed`; test `ClosedLineTest`. A70'te `.debug` ile görüldü (commit 07a5f92, 9b1a66a).
- iOS notu: hata yok, kod değişmedi. iPhone 11, 1.5 (62) görüntülerinde Boşluğu Doldur (boşluk cümle başındayken de), Bugün ve orta widget doğru yönde; metin yönü iOS'ta kendiliğinden doğru.

### 2026-12-31 · 1.5: büyük widget'taki küçük bulmaca yazıyla hizalı · iOS [x] Android [x]

Kısa ya da dar bulmacada (ör. 4 satır) harfler 8 × 10'luk alanın üst köşesinde kalıyor, yandaki "Günün Bulmacası" yazısından yukarıda duruyordu.
- Dolu karelerin kapladığı kutu (en küçük ve en büyük satır/sütun) 8 × 10 alanın ortasına çizilir. Kare boyu, boşluk, renkler ve alanın boyu aynı.
- Bulmaca açılmadan çizilen örnek şekil değişmez.
- iOS: `HomeScreenWidgetViews.swift` `MiniGrid`; görüntü testi `large-short-puzzle`. Android: `widget/Widgets.kt` `MiniGrid`.
- Android: yarım kare kayması üst/sol boşluğa dp olarak verildi (yuvarlama yok). Yalnız test ve debug derlemesi; widget cihazda görülmedi.

### 2026-12-31 · Oyna: Günün Bulmacası simgesi ortalı

- Kartın mavi karesindeki bulmaca şekli harf karelerinin kendi kutusuna kırpılıp ortalanır; uzun kenarı 44'lük karede 28 (kare başı en çok 5, aralık 0,6). Android'de aynı sorun varsa düzelt, yoksa işaretle. iOS [x] Android [x]
  - Test: geniş, uzun, küçük ve boş şekil (`PuzzleThumbnailShapeTests`). Dosyalar: `PuzzleStore.swift` (`trimmed`), `TodayView.swift` (`PuzzleThumbnail.fitted`), `MainTabView.swift`.
  - Android: aynı sorun vardı; `Puzzles.kt` (`trimmed`, `ThumbnailShape`), `PlayScreen.kt` (`PuzzleIcon`), test `PuzzleThumbnailShapeTest`.

### 2026-12-31 · 1.5 ek: ücretsiz oyun hakkı günde 2 tur (kullanıcı kararı)

Kurallar, metinler ve testler: `docs/V1_5_PLAN.md` §11. Yalnız 1.5'i ilk kez kuranlarda geçerli; güncelleyen kullanıcıda hiçbir şey değişmez.

- 15. Eşleştir, Kelime Avı, Cümle Kur, Boşluğu Doldur toplam günde 2 ücretsiz tur; hak bitince `games` sebebiyle Pro sayfası; Hızlı Tekrar ve bulmacalar dışarıda. iOS [x] Android [x]

### 2026-12-29 · 1.5: Almanca destesi ve yeni Pro sayfası (kullanıcı kararı)

Kuralların tamamı `docs/V1_5_PLAN.md`; burada yalnız durum tutulur. Kelime dosyası `almanca.json` repoya girmez.

- 1. İçerik dosyası, migration, aktarım (plan 1). iOS [x] Android [x]
- 2. Deste ve dil ayrımı (plan 2). iOS [x] Android [x]
- 3. İlk 100 ücretsiz, kalan Pro (plan 3). iOS [x] Android [x]
- 4. Ekranlar, seslendirme, arama, Yenilikler (plan 4). iOS [x] Android [x]
- 5. Pro sayfası (plan 5). iOS [x] Android [x]
- 6. Ölçüm (plan 6). iOS [x] Android [x]
- 7. Yalnız Almanca: öğrenilen dil seçimi, ilk açılış, Konular, Almanca oyun ve bulmacalar (plan 8). iOS [x] Android [x]
- 8. Pro sayfasında gerçek kilit ekranı görünümü (plan 8). iOS [x] Android [x]
- 9. Çok dil: dil kaydı, dil kümesi ayarı, çoklu seçim (plan 9). iOS [x] Android [x]
- 10. Denemeler kapanır, 3. gün teklifi, görülen kelime açık kalır (plan 10). iOS [x] Android [x]
- 11. Kapalı dilin kelimeleri Kelimelerim, Favoriler, arama ve sayılarda görünmez (sabit `de` koşulu kalmaz); sağdan sola dilde Cümle Kur dizilişi ve harekesiz arama (plan 9, "Kapalı dilin kelimeleri" ve "Sağdan sola dilde Cümle Kur"). iOS [x] Android [x]
- 12. Bulmacası olmayan öğrenciye (yalnız Rusça ve/ya Arapça) bulmaca vaat edilmez. Pro sayfasında üçüncü madde "Bulmaca arşivinin tamamı" yerine "Gece ve Sonbahar bahçe temaları" (bahçe tetikleyicisinde iki kez yazılmaz). 3. gün sayfasında "Ücretsiz olan"dan "Günün Bulmacası" ve "Arşivden haftada 2 bulmaca" çıkar; "Pro ile açılan": tüm kelimeler, "Günde 24'e kadar yeni kelime", "Gece ve Sonbahar bahçe temaları". Profil'deki Pro satırı "… kelimelerin tamamı ve daha fazlası". Test: `PaywallWithoutPuzzleTests` (ru, ar, ru+ar için hiçbir satırda "bulmaca" yok; es, ru+fr, en+ar aynı kalır). Dosyalar: `LearningLanguage`, `PaywallText`, `TrialSummary`. iOS [x] Android [x]
- 13. Büyük ana ekran widget'ındaki "Günün Bulmacası" satırı, bulmacası olmayan öğrenciye (yalnız Rusça ve/ya Arapça) çıkmaz. Yerinde "Oyunlar", altında "öğrendiğin kelimelerle"; bulmaca ızgarası çizilmez, dokununca Oyna sekmesi açılır. Aynı öğrencide `kelime://puzzle` bağlantısı nereden gelirse gelsin bulmaca ekranını açmaz, Oyna'da kalır ("Bulmaca hazırlanamadı" görünmez). Dil sonradan değişince widget yenilenir. Diğer öğrencilerde hiçbir şey değişmez. Test: ru, ar, ru+ar → oyun satırı; en, es, ru+fr → bulmaca satırı. iOS [x] Android [x]
- 14. İngilizce öğrenmeyenin Pro sayfasında maddelerin sırası iki platformda aynı: `rotation`'da "Günde 24'e kadar yeni kelime" başa gelir; `archive`'da üçüncü madde başa gelir; `mistakes`'te başa "Zorlandığın kelimelerin hepsini tekrar et" eklenir (dört madde); `garden`'da bahçe başta. Diğer tetikleyicilerde sıra değişmez. Kaynak: `PaywallText.bullets` (iOS). iOS [x] Android [x]

Android notu (29.12):
- Gerçek `almanca.json` cihazda denendi (575 kart, 23 konu). Uzun kelimelerin widget görünümü henüz denenmedi.
- `de` ile baştan sona denendi (30.12'ye kadar düzeltilenler): ilk açılışın son adımındaki önizleme dil cevabından
  sonra yeniden kurulur; Eşleştir açıklaması, paylaşım/davet/kampanya metinleri yalnız Almanca öğrenene "Almanca"
  der; `en`'de Bahçe, Zorlandıklarım ve sayaçlar yalnız İngilizce (Almanca kelime aramada ve favorilerde kalır).
- Hızlı Tekrar'da Almanca kartlara "kelimeyi yaz" sorusu gelmez, hep şıklı.
- "İngilizce de kalsın mı?" anahtar ilk açıldığında sorulur. "Yalnız Almanca" kendi listeleri de kapatır.
- Plan metninde olmayan, iOS'un aynısını kullanması istenen yazılar:
  - kilitli kelime ayrıntısı: "Bu kelime Pro'da." + "Pro'ya bak"
  - `german` sebebinin alt başlığı, dosya yoksa: "Almanca kelimelerin tamamı Pro ile açılır."
  - Pro sayfasında sebebe göre ilk madde: paylaşım "Listeni linkle paylaş", keşfet "Keşfet'ten hazır listeler", kişisel
    bulmaca "Sana özel bulmaca", sınav planı "Sınav planı: güne göre kelime hedefi", bahçe "Gece ve Sonbahar bahçe
    temaları", yanlışlar "Zorlandığın kelimelerin hepsini tekrar et"; liste ve arşiv "Sınırsız…" maddesini, sıklık
    "Günde 24'e…" maddesini başa alır.
  - küçük yasal notlar Play'e göre (`PaywallText.legal`).
- `trialEnded` sebebinde başlık ve alt başlık bugünkü gibi.
- (7) Plan metninde olmayan yazılar: dil sorusunun alt satırı "Sonra Profil'den değiştirebilirsin."; `de` modunda
  Profil'de hesap metni "Pro üyeliğin hesabına bağlanır; cihazlarında da açılır.", Pro satırı "Almanca kelimelerin
  tamamı, sana özel bulmaca ve daha fazlası"; deneme bitiş sayfasında Pro listesi "Almanca N kelimenin tamamı",
  "Bulmaca arşivi sınırsız", "Sana Özel Bulmaca" ("İlk listen" ücretsiz listesinde yok).
- (7) İlk açılışta adım sayısı: `en`/`both` 6, `de` 4. `onboarding.step` sinyalinde dil adımı `step`=8, `name`=language
  (diğer adımların numarası değişmesin diye). Sınav geri sayımı bildirimi `de` modunda çıkmaz, anahtar kapanmaz.
- (8) Android önizlemesinde kelime ekranın 0,30'unda (saatin altında; kullanıcı da seçebilir). Uygulamanın varsayılan
  yeri 0,72 olduğu için ekranın üst yarısında görünmezdi. İlk açılış tanıtımında kelime artık kartsız, duvar kâğıdına yazılı.
- Dosyasız bir build, cihazdaki Almanca kartları siler ve Almanca destesini kapatır; ilerleme (`card_state`) kalır.
- Cihazda denenmedi: widget'ta uzun Almanca kelime, Almanca ses ve sessiz cihaz, deneme hakkı olan fiyatlar.
- Sürüm öncesi denetimde (versionCode 18) düzeltilenler; iOS'ta da bakılmalı: Almanca isim oyun ve bulmaca sonu
  listelerinde, haftanın kelimesinde, büyük widget'taki zorlananlarda, bahçede ve sonuç kartında artikelle yazılır; Almanca
  şıkların büyük-küçük harfi değiştirilmez (Android widget testi ve Hızlı Tekrar); Almanca cevaba harf ipucu verilmez;
  700 dp'den kısa ekranda Pro sayfasındaki telefon 120 dp'ye iner, fiyatlar kaydırmadan görünür.
- iOS öz denetimi (29.12) bunları uyguladı; Android'de de bakılmalı: widget testinde ve saatte doğru cevap artikelli
  şıkla karşılaştırılır (iOS'ta "der …" doğru seçilince yanlış sayılıyordu); Eşleştir kutuları Almanca ismi artikelle
  ve büyük-küçük harfe dokunmadan gösterir. Test: `germanNounsAreAnsweredAndShownWithTheirArticle`. Kilit ekranı
  önizlemelerinde tarih gerçek iPhone'daki gibi virgülsüz ("29 Aralık Salı"; yalnız iOS).
  - Android: ikisi de doğru (A70'te widget testinde "das Salz" doğru sayıldı, Eşleştir artikelli).
- Android cihaz testi (29.12, A70, Play'den 1.5 (18)): aşağıdakiler düzeltildi, telefonda henüz görülmedi. **iOS'ta da
  bakılmalı:** günlük bulmaca özeti dile göre ayrı tutulur (Almanca bulmaca çözülünce İngilizce büyük widget "7/7"
  diyordu; iOS'ta da tek `.dailyPuzzleSummary` anahtarı var); test `theWidgetsPuzzleSummaryIsKeptPerLanguage`.
  Büyük sistem yazısında widget'ta Almanca kelime ve "Hangisi?" şıkları küçülür, kırpılmaz; sonuç kartında uzun kelime ve
  anlamı birlikte küçülür; Oyna kart başlıkları büyük yazıda küçülür.
  - iOS (29.12): bulmaca özeti dile göre ayrı (`daily_puzzle_summary_de`; dil değişince artık silinmiyor), Oyna
    başlıkları büyük yazıda 0.5'e kadar küçülür, paylaşım kartı ve liste/kurs satırlarında Almanca isim artikelle.
    iOS widget yazıları sabit boyutlu, büyük sistem yazısından etkilenmez.

Android notu (madde 9, 29.12): kurallar plan 9 ve "Netleşenler". Test `ManyLanguagesTest` (üç uydurma dil).
- Kayıt `core/model/Language.kt`; dosya listesi ayrıca `app/build.gradle.kts`'te. Dil başına ayar anahtarları
  `freeCount_{kod}`, `contentVersion_{kod}`, `asked_{kod}`, `limitDismissed_{kod}`, `limitShown_{kod}`; bulmaca kayıtları
  `{kod}-daily-…`, `{kod}-personal-…`, özet `daily_puzzle_summary_{kod}`.
- Plan metninde olmayan yazılar (iOS aynısını kullansın):
  - İngilizce kapalı ve birden çok dil: Pro ilk maddesi "{N} dilde {toplam} kelimenin tamamı" (deneme bitiş sayfasında da);
    Profil'de Pro satırı "Dillerindeki kelimelerin tamamı, sana özel bulmaca ve daha fazlası".
  - Deneme bitiş sayfasında İngilizce açık ve birden çok dil: "{N} dil daha".
  - Ek dil kilitli kelimelerinde paywall alt başlığı (dosya yoksa): "Kelimelerin tamamı Pro ile açılır."
  - İngilizce kapalıyken Listeler'de dil başlıkları "KONULAR · {DİL}" (tek dilde "KONULAR"); Bugün satırı "Konular".
  - Profil bölüm başlığı "ÖĞRENDİĞİM DİLLER"; Geliştirici satırı "Yeni dil sayfası (1.5)".
- Telefonda denenmedi (build ve kurulum istenmedi).

iOS eki (madde 9, 29.12), Android'e de: Kelimelerim > Tümü'nde arama ve filtre yokken liste boşsa
"Çalıştığın kelimeler burada görünecek."; arama ya da filtre varken "Aramana ya da filtrelerine uyan kelime yok."
Her yeni dil satırında `samples` zorunlu (boşsa test düşer).

Android notu (madde 9 eki: okunuş, artikel, sağdan sola; plan e427696): test `ReadingTest`.
- İçerik alanı `reading`, veritabanı sütunu `card.reading` (v10). Okunuş Bugün kartı, detay, Hızlı Tekrar cevap
  şeridi, listeler, haftanın kelimesi ve orta/büyük widget'ta; şıklarda yok. Arama okunuşu da bulur.
- Artikel `'` veya `’` ile bitiyorsa boşluksuz birleşir. Kayıt alanı `rtl`: yalnız kelime ve örnek sağdan sola.
- "Ses ve hız" alt satırı: "İngilizce, Almanca · 0,9×". 3. gün sayfasında değeri 0 olan hiçbir kutu çizilmez.
- Kelimelerim > Tümü boşken arama/filtre yoksa "Çalıştığın kelimeler burada görünecek." (test `EmptyAndSamplesTest`,
  kayıttaki her dilin Pro önizleme örnekleri de orada denetlenir).

iOS notu (madde 11): testler `MultiLanguageTests`, `LearningLanguageTests`. Haftalık özetin zorlanılan, widget
kelimesi ve Hızlı Tekrar sayıları da kapalı dili saymaz. Aramada `ئ` = `ي`, `ؤ` = `و`. Cümle Kur dizilişine
simülatörde uydurma dille bakıldı.

Android notu (madde 11): testler `ClosedAndRtlTest`. Paylaşım kartındaki "öğrenilen" sayısı da artık yalnız açık
dillerden. NFD yüzünden `ئ` = `ي`, `ؤ` = `و` de sayılır. Sağdan sola diziliş ekranda henüz gözle denenmedi.

Android notu (dört dil: es, fr, ru, ar; testler `RealLanguageFilesTest`, dosya yoksa atlanır):
- Kayıt satırına iki alan eklendi (iOS aynısını yapsın): `names` (cümle başında da büyük kalan özel adlar; es, fr, ru
  listeleri `Language.kt` içinde) ve `pluralArticles` (çoğul satırının artikeli: el→los, la→las, le/la/l'→les,
  der/die/das→die; Arapçada yok). Test, cümle içinde büyük harfli olup `names`te olmayan sözcük bırakmıyor.
- Cümle Kur: tek başına duran işaret ("?", "!", "—") önceki sözcüğe yapışır; küçültme ve büyütme ilk harfe bakar
  ("¿quieres" → "¿Quieres"). Boşluğu Doldur'da yabancı dilde kesme işareti sözcüğü ayırır ("l'eau"), hareke sözcüktendir.
- Kelime Avı, bulmacası olmayan dilde (ru, ar) Oyna'da görünmez.
- Sağdan sola kelime duvar kâğıdında bloğun geri kalanıyla aynı tarafta durur. Ses: satırdaki yerel yoksa aynı
  dilin başka sesi kullanılır. A70'te (29.12) es, fr, ru sesi var, Arapça sesi yok; "Dinle" o zaman görünmüyor.
- Yalnız Android: telefonun ses motoru bir dili okuyamıyorsa (A70'te Samsung, Arapça) o dil Google motoruyla okunur;
  Google da okuyamıyorsa "Dinle" görünmez.
  Kural (29.12): kullanıcıdan ek indirme istenmez; Google motoru yalnız telefonda inmiş, internetsiz bir sesi varsa.

iOS notu (dört dil, 29.12): Android'in `names` ve `pluralArticles` listeleri aynen alındı; testler
`LanguageFilesTests`. Fransızca œ/æ katlama, Boşluğu Doldur'da kesme/hareke kuralı Android'le aynı. Seste satırdaki yerel
yoksa aynı dilin başka sesi, o da yoksa "Dinle" görünmez (Android 09cb4ea ile aynı).

Android notu (madde 10): test `TrialEndsTest`. Yeni kurulum ilk açılışı `first_open` anahtarında; sebep `day3`.
- 1.4'ten süren deneme bittiğinde de aynı 3. gün sayfası çıkar (eski "Denemen bitti" metinleri kalktı). N, ilk 72 saatte
  cevaplanan farklı kelimedir. Süren denemede Profil'deki "Deneme: N gün kaldı" kalır.
- Metinler (iOS aynısını kullansın): liste başlıkları "Ücretsiz olan" / "Pro ile açılan"; "DENEME BİTTİ" etiketi ve
  "Verilerin yerinde, hiçbir şey silinmedi." kalktı; teklifsiz fiyat satırı "Yıllık {fiyat} (ayda {aylık}). İstediğin
  zaman iptal.", düğme "Yıllık Pro'ya geç"; planlar sayfasında alt başlık "Ücretsiz olan her şey öyle kalır; Pro
  hepsini açar.", başlık "Kilit Kelime Pro". "Mini deneme" (sınav) aynen kalır: ücretsiz deneme değil.

iOS notu (madde 9 ek kuralları, e427696): `reading` (v11 sütunu), `'` ile biten artikel, `rightToLeft` kayıt satırı
(Unicode RLI/PDI ile yalnız kelime ve örnek), "Ses ve hız" dil adları, 3. gün sayfasında 0 kutu yok. Latin olmayan
dilde Kelime Avı kartı da gizlenir (`hasPuzzle`).

iOS notu (madde 9 ve 10): testler `MultiLanguageTests`, `TrialEndsTests`. Kayıt `Models/Language.swift`; metinler Android
notlarıyla aynı. Yeni kurulum: Keychain kaydı denemesiz açılır (`noTrial`), 3. gün bundan sayılır. Mağazada ücretsiz teklif
yoksa (fiyat henüz yüklenmediyse de) "7 gün" metinleri artık hiç çıkmaz. İkiden fazla dilde Oyna'daki seçim kayan haplar,
iki dilde bugünkü ikili seçici.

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

### 2026-12-26 · Android: widget'ta yuvarlak nokta ve köşeler, "Kar yağdı" fiyat satırı

iOS — Android [x]

- Kullanıcıya görünen: Android 11 ve altında widget'taki kelime durum noktası kare, kart/düğme köşeleri düzdü
  (Glance `cornerRadius` yalnız Android 12+; 1.4.3'te de böyle). Artık nokta her sürümde daire; 11 ve altında köşeler
  şekil görseli + renk verme ile yuvarlak. Android 12+ köşeleri değişmedi. Renkler ve anlamları aynı.
- "Kar yağdı" indirim satırında tutar ile "TL" bölünmez (U+00A0); metin aynı.
- Android versionCode 17. Dosyalar: `widget/Widgets.kt`, `res/drawable/widget_dot_*.xml`, `widget_round_*.xml`,
  `ui/whatsnew/WinterWelcomeScreen.kt`.

### 2026-12-26 · "Kar yağdı" ekranında indirim öne çıkar (kullanıcı kararı)

iOS [x] Android [x]

- "1.4.4 ekleri" 7. maddedeki küçük tek satır + "İncele ›" yazısının ve "Dolu düğme değildir" kuralının yerine geçer.
- Metnin altında 20 pt boşlukla tam genişlik bir kutu: 1,5 pt altın (`#F2C14E`) çerçeve, altın %10 dolgu, köşe 18, iç boşluk 16.
- İçinde indirim satırı (metin aynı; `#F4F1EA`, 16 yarı kalın, ortalı), 12 pt boşluk, altında **altın dolgulu düğme "İncele ›"**
  (en az 48 yükseklik, köşe 12, yazı `#1B1916` 17 kalın, tam genişlik). Kutunun tamamı dokunulur.
- Görünme koşulları, yerin baştan ayrılması ve dokununca olanlar aynı. Alttaki asıl düğme ("Devam" / "Kış temasını aç") değişmez.
- Android versionCode 16 (15 yayınlanmadan değişti). iOS build 59 (58 TestFlight'a yüklendi, incelemeye gönderilmez).

### 2026-12-22 · 1.4.3 inceleme öncesi: deneme bitti ekranı bağlantıları, Geri yükle mesajı

Neden: App Review (3.1.2) satın alma olan her ekranda koşullar, gizlilik ve geri yükleme ister;
deneme süresi geri yüklemede "Pro geri yüklendi" yazdırıyordu.

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Deneme bitti ekranı: satın alma düğmesinin altında paywall'daki gibi "Geri yükle · Kullanım Koşulları · Gizlilik" satırı (aynı adresler, aynı küçük yazı) | [x] | [x] |
| 2 | Geri yükle: yalnız mağazadan gerçek bir Pro (abonelik, ömür boyu ya da YDS planı) gelirse "Pro geri yüklendi". Uygulama denemesi, davet haftası ya da teklif kodu sayılmaz. Bulunamazsa: iOS "Bu Apple Kimliği ile alınmış bir Pro bulunamadı.", Android "Bu Google hesabıyla alınmış bir Pro bulunamadı." | [x] | [x] |

Test: deneme sürerken Geri yükle → "bulunamadı" mesajı; deneme bitti ekranında üç bağlantı açılır.

**iOS notları:** kural `RestoreOutcome` (KelimeCore; test `RestoreOutcomeTests`): yalnız mağaza kaynaklı aktif
ürünler sayılır (davet haftası `promotional`, teklif kodu dönemi StoreKit `offer.type == .code`; ücretliye dönünce
sayılır). YDS planı tek başına "Planın geri yüklendi". YDS sayfası artık deneme Pro'suyla kapanmaz. Satır
`LegalLinksRow`; deneme bitti ekranında gerçek Pro gelirse ekran kapanır, mesaj alttaki ekranda görünür.

### 2026-12-22 · Deneme bitti ekranı: sınav kutucuğu · iOS [x] Android [x]
Deneme bitti ekranındaki "%{N} · Sınav planı" kutucuğu ne anlattığını söylemiyordu. Etiket **"Sınav listesi tamamlandı"** olur (değer aynı: "%{N}").
iOS: `TrialSummary.swift`, test `ReverseTrialTests`.
Android: `FreeTrial.kt` kutucuğu, test `FreeTrialTest`; debug "Kampanya: indirimli" önizlemesi 499,99.

### 2026-12-22 · 1.4.3 metin denetimi · iOS [x] Android [x]
Android: tamam (788cf54, a5336f1). Kampanya bildirimi: teklif ya da fiyat okunamazsa `CampaignNotifier.tick` bekleyenleri silmeden döner; yalnız teklif okunup kampanya kapalıysa ya da sahip/ayar kapalıysa iptal eder. YDS planı sayfasında geri yükleme plan ya da Pro bulunca sayfayı kapatır ve "Planın geri yüklendi" / "Pro geri yüklendi" der.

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

### 2026-12-22 · 1.4.3 istatistik kartı etiketi · iOS [x] Android [x]
Bugün'deki istatistik kartında haftalık sayının etiketi "öğrenildi" yerine **"bu hafta öğrenildi"** (sayı aynı: son 7 günde öğrenilen). Toplamla karışmasın diye. Dar ekranda iki satıra kırılabilir, kesilmez.

**iOS notu:** `WeekStatsRow` etiketi "bu hafta öğrenildi", `fixedSize(vertical)` ile iki satıra kırılır. Etiket koddan düz metin olduğu için `Localizable.xcstrings`'te karşılığı yok.

### 2026-12-22 · 1.4.3 kelime puanı ve "Pro'n" metinleri (kurallar `docs/V1_4_3_PLAN.md` §10, §11) · iOS [x] Android [x]

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Kelime puanı 0–10 (§10.1) ve ilk puan göçü | [x] | [x] |
| 2 | Tur seçimi 7 düşük / 3 yüksek, son 2 tur dışlama (§10.2) | [x] | [x] |
| 3 | "Pro'n" metinleri (§11) | [x] | [x] |

**Android notları:** Puan `card_state.score` (+ `score_day`, `score_gain`; göç v8). Tur: `RoundPicker` (7/3 sırası, en düşük puan + en uzun süredir görülmeyen, son 2 tur sona); Hızlı Tekrar `REVIEW_LAST_ROUND` + `REVIEW_PREV_ROUND`, oyunlar kendi son 2 turu, Zorlandıkların turu en düşük puan önce (15), widget her yuvada %70 düşük / %30 yüksek grup. Zorlanıyorum/yanlış/ipucu kuralları aynı. DevTools indirimsiz önizleme 699,99.

**iOS notları:** Puan `card_state.score` (+ `gain_day`, `gain_count`; göç v9: yeni 1, zorlanılan min(10, seri), öğrenildi min(10, 5+seri)). Kurallar `WordScore`/`LearningRules` (KelimeCore), seçim `RoundSelection` (7/3 blokları, eşitlikte en uzun süredir görülmeyen, sonra rastgele). Hızlı Tekrar `QuickReview.pickRound` (son 2 tur dışarıda, havuz yetmezse önce eski tur geri gelir; `last_review_round` + `previous_review_round`); oyunlar `GamePool` aynı sırayı kullanır, kendi son 3 tur belleği (`GameRecent`) durur; Zorlandıkların turu en düşük puan önce (15, `Mistakes.roundCardIDs`); widget `WidgetScheduler.pick` her yuvada %70 en düşük / %30 yüksek (4+, en uzun süredir gösterilmeyen), 14 gün dinlenme filtresi durur, eski 3/2/1 ağırlıkları kalktı. "Pro'n" metinleri `Invite.swift` ve Profil açıklaması. Testler: `WordScoreTests`, `QuickReviewTests`, `WidgetSchedulerTests`, `MistakesTests`; DEV_TOOLS Otomatik test grup "I Kelime puanı". YDS planı yarım sayfada fiyat satırı düğmenin üstüne, yasal satırlar kaydırmanın sonuna alındı.

### 2026-12-22 · 1.4.3 cihaz testi sonrası (kurallar `docs/V1_4_3_PLAN.md` "Cihaz testi sonrası değişiklikler") · iOS [x] Android [x]

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | YDS seçilince bilgi satırı "YDS 2027/1 · 28 Mart 2027 · N gün kaldı" + "Farklı bir tarihe gireceğim" | [x] | [x] |
| 2 | Yanlışlarım → "Zorlandığın kelimeler" birleştirmesi, tüm metinler, ayrı filtre kalkar | [x] | [x] |
| 3 | Davet bekleme metni, kabul sonrası 10 sn/60 sn/5 dk yenileme, "Pro üyeliğin tanımlandı!", davet eden 10 dk | [x] | [x] |
| 4 | Yılbaşı şeridi: × sağ üst, "İncele" tam genişlik; × sonrası 3 gün + dönüş 4. gün | [x] | [x] |
| 5 | YDS planı sayfası alttan yarım sayfa, ana paywall stili | [x] | [x] |
| 6 | iOS otomatik test (§9) | [x] | — |

### 2026-12-22 · Paylaşım görseli alt metni, kampanya fiyat biçimi (1.4.3)

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Hızlı Tekrar sonu paylaşım görselinin alt metni yalnızca tüm cevaplar doğruysa "hepsi doğru"; değilse "{d}/{N} doğru" (başlık "{d} / {N}") | [x] | [x] |
| 2 | Kampanya paywall'ında ömür boyu kartında üstü çizili eski fiyat, yeni fiyatla aynı para biçiminde (mağaza biçimi: "₺399,99" yanında "₺599,99"); Android'de eski fiyatın sayısı mağaza dizesine yerleştirilir | [x] | [x] |

iOS: `ReviewSession.shareDetail(score:total:)` (KelimeCore, testler `ShareDetailTests`) yazar alt metni; kampanya eski fiyatı `PurchaseManager.lifetimeWasStoreText` ile mağazanın fiyat biçiminde ("₺599,99"); banner ve bildirim metinleri "399,99 TL" kalır. Dosyalar: `App/Review/QuickReviewView.swift`, `App/Store/PaywallDesigns.swift`, `App/Store/PurchaseManager.swift`.

### 2026-12-21 · Cihaz testi düzeltmeleri (1.4.3)

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Kelimeler'de başka filtreye geçince liste baştan açılır. Android'de "Yanlışlarım" eski ilk kelimenin yerinde açılıyor, Pro olmayana yalnız kilitli satırlar görünüyordu; iOS'ta aynı durum kontrol edilsin. | [x] | [x] |
| 2 | Paylaşım ekranında kart görselinin önizlemesi (`ClipData` izni). | — | [x] |
| 3 | Kampanya: eski fiyat (üstü çizili, "… yerine", "%N indirim") yalnız mağaza fiyatı `lifetime_was`'tan düşükse ve para birimi TL ise yazılır; şerit, paywall ve başlangıç bildirimi. İndirim yokken: "Ömür boyu Pro 599,99 TL · 7 Ocak'a kadar", "Yılbaşına özel ömür boyu Pro 599,99 TL. Teklif 7 Ocak'ta bitiyor." Testler: `CampaignTest.noOldPriceWithoutARealDiscount`. | [x] | [x] |

**iOS notları:** 1 `WordsView`: filtre, segment ya da sıralama değişince `ScrollViewReader` ile başa kayar. 3 İndirim yokken (mağaza fiyatı `lifetime_was`'tan düşük değil ya da para birimi TL değil) üstü çizili eski fiyat, "%N indirim", Bugün şeridi ve bildirimde "yerine" yazılmaz; testler `NewYearCampaignTests.noOldPriceWithoutADiscount`, `discountIsComputedAndRoundedDown`.

### 2026-12-21 · 1.4.3 YDS Hazırlık Planı (kurallar `docs/V1_4_3_PLAN.md` §8) · iOS [x] Android [x]

Ürün `yds.plan.2027a` (149 TL, tek seferlik), RevenueCat entitlement `yds_plan`, offering `ydsplan`.
Mağaza ürünleri henüz yok: sahte/StoreKit yapılandırmasıyla geliştirin; lead kurunca gerçek denenir.

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Plan yetkisi: `yds_plan` + 28 Mart 2027 sınırı, plan neleri açar (§8.1, §8.2) | [x] | [x] |
| 2 | YDS planı satın alma sayfası, açıldığı yerler, satın alma sonrası, Profil satırı (§8.3) | [x] | [x] |
| 3 | Haftalık mini deneme (§8.4) | [x] | [x] |
| 4 | Sınav sonrası kartı, sinyaller, testler (§8.5-§8.7) | [x] | [x] |

**Android notları (21.12, derlendi, çekirdek testleri `YDSPlanTest` geçti; cihazda denenmedi):**
- **Lead, mağaza:** ürün RevenueCat'te tüketilemez (non-consumable) olmalı; `yds_plan` entitlement'ı ve
  `ydsplan` offering'i gelene kadar satın alma noktaları görünmez (kilitli satır paywall açar).
- Profil'de geri yükleme sonrası toast planda yoktu: "Planın geri yüklendi".
- Kartta "geçen hafta" ve "Geçen haftadan" en son çözülen **önceki** haftayı kullanır (arada hafta
  atlansa da). Aynı haftada tekrar çözmek için satıra dokunulur. `examquiz.finished`: `score` yüzde,
  `week` pazartesinin tarihi.
- `ydsplan` / `afterExam` paywall'ları BASE alt metnini kullanır. Deneme cevaplarının kaynağı
  `review_log`'da `examQuiz`.

**iOS notları (YDS Hazırlık Planı):**
- Çekirdek: `YDSPlan` (sabitler, `isActive`, açma kuralları, metinler, sınav sonrası kuralı), `ExamQuiz` (hafta, 10 öğrenilmiş + 10 görülmemiş, ilk sonuç, önceki en son çözülen hafta), ayarlar `yds_plan` / `yds_plan_ends` (önbellek; Live Activity okur), `StreakSource.examQuiz` (`exam_quiz`), `ReviewSource.examQuiz` (yanlışlar Yanlışlarım'a girer), `PaywallTrigger.ydsplan` / `afterExam`.
- Uygulama: `PurchaseManager` offering `ydsplan`'ın ilk paketini okur (yoksa tüm giriş noktaları gizli, kilitli satır normal paywall'ı açar); `yds.plan.2027a` ömür boyu sayılmaz; satın alınca hedef YDS + 28.03.2027 + geri sayım açık + toast; geri yükleme toast "Planın geri yüklendi". Sayfa `YDSPlanView`, paywall altındaki düğme `YDSPlanLink` (mağaza fiyatı), mini deneme `ExamQuizView`. Pro'ya (ömür boyu dahil) plan sayfası, düğmesi, Profil satırı ve sınav sonrası kartı gösterilmez. Sinyaller `ydsplan.shown` {source}, `ydsplan.proTapped`, `examquiz.finished` {score=yüzde, week=pazartesi}, `Usage.purchase` kind `ydsplan`.
- Yerel StoreKit dosyasına (`Config/KelimeWidget.storekit`) `yds.plan.2027a` 149.99 eklendi. Testler `YDSPlanTests`.

### 2026-12-21 · 1.4.3 Kampanya bildirimleri (kurallar `docs/V1_4_3_PLAN.md` §7.5) · iOS [x] Android [x]

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Başlangıç bildirimi "Yeni yıla İngilizceyle girelim mi?" (iOS ilk açılış +3 saat; Android arka plan işi de gönderir, saat kuralları) | [x] | [x] |
| 2 | Son gün bildirimi yeni metin "Yarın son gün" (önceki metnin yerine), en çok 2 bildirim, iptal kuralları | [x] | [x] |
| 3 | Profil › "Kampanya bildirimleri" anahtarı (varsayılan açık), sinyaller | [x] | [x] |

**Android notları (21.12, saat kuralları çekirdek testinde; cihazda denenmedi):** WorkManager işi 12
saatte bir ve her açılışta bakar; teklif o anda okunamazsa gönderilmez. 6 Ocak 12:00 için ayrı bir iş
kurulur (pil tasarrufu birkaç dakika-saat geciktirebilir). Kanal adı "Kampanya bildirimleri".

**iOS notları (Kampanya bildirimleri):** kurallar `NewYearCampaign.notifications(...)` (KelimeCore, testli); iOS'ta başlangıç bildirimi ilk senkronda (kampanya açık, fiyat yüklü) +3 saat, 21:00-09:00'a düşerse sonraki 12:00 (gece yarısından sonrası aynı günün 12:00'si), bir kez, paywall açılırsa bekleyen iptal; son gün 6 Ocak 12:00; başlangıç 6 Ocak'a düşerse yalnız son gün. Ayar `campaign.notifications` (varsayılan açık). Android eşitlemesi: paywall alt metinleri, "399,99 TL" biçimi (`NewYearCampaign.tl`, yalnız TRY), widget yanlışı listedeki kelimenin sayacını sıfırlar. Dosyalar: `Models/NewYearCampaign.swift`, `App/Store/CampaignManager.swift`, `App/Settings/SettingsView.swift`, `App/Notifications/Reminder.swift`.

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

### 2026-12-21 · 1.4.3 Hedef seçici ve "Nereden duydun?" (kurallar `docs/V1_4_3_PLAN.md` §4, §5) · iOS [x] Android [x]

Metinler, sıra, değerler, sinyaller ve testler planın §4 ve §5'inden aynen.

| # | Madde | iOS | Android |
|---|---|---|---|
| 1 | Tanıtımda `goal` sayfası (seviyeden sonra), sınav tarihi kuralları (§4.1) | [x] | [x] |
| 2 | Var olan kullanıcıya Bugün'de bir kez hedef kartı (§4.2) | [x] | [x] |
| 3 | Sınav hedefinde Bugün kartı herkese, Pro olmayana kilitli günlük plan satırı; Profil › "Hedef" satırı (§4.3) | [x] | [x] |
| 4 | Tanıtımda `source` sayfası (§5), `heard_from` saklama ve `heardFrom` parametresi | [x] | [x] |
| 5 | Sinyaller `goal.selected`, `onboarding.source` ve testler (§4.5, §5) | [x] | [x] |

**Android notları (iOS için; 21.12, derlendi ve çekirdek testleri (`GoalTest`) geçti; cihazda denenmedi):**
- Yeni ayar yok: tarihsiz sınav = `exam` dolu, `exam_date` boş. Sınav günü geçince hedef okurken
  "Günlük İngilizce" sayılır (ayar silinmez). Yeni anahtarlar: `goal_asked`, `goal_card_day`, `heard_from`.
- `goal` sayfasının alt metni (planda yok): "Sınava hazırlanıyorsan listesini ve geri sayımını Bugün'de görürsün."
- Adım sayacı "/ 5": seviye 2, hedef 3, kaynak 4, kilit ekranı 5. `onboarding.step` 5 `goal`, 6 `source`, 7 `lock`.
- "Tarih belli değil" dokununca tarihsiz devam eder / kaydeder; "Devam" tarih seçilmeden de açık.
- Eski kullanıcı kartında "Günlük İngilizce"ye dokunmak hemen kaydeder. O gün paylaşım kartı çıkmaz;
  o gün paylaşım kartı önce çıktıysa hedef kartı ertesi güne kalır.
- Sınav günü Bugün kartının başlığı "{sınav} bugün".
- Davet referrer'ı kabul edilirse ve tanıtım bitmemişse `heard_from = invite`; `onboarding.source`
  yine bir kez gönderilir.

**iOS notları (22.12, çekirdek testleri 365 geçti, simülatör derlemesi başarılı; cihazda denenmedi):**
- Kurallar `KelimeCore/Models/ExamGoal.swift` (`ExamGoal`, `GoalChoice`, `GoalCardRule`, `HeardFrom`), testler `GoalTests`; arayüz `App/Onboarding/GoalViews.swift`, `OnboardingView`, `TodayView` (`ExamPlanCard`), `SettingsView` (Hedef satırı + sheet).
- Android notlarıyla aynı: tarihsiz sınav = `exam` dolu, `exam_date` boş; sınav günü geçince hedef Günlük okunur, ayar silinmez; "Tarih belli değil" hemen devam eder/kaydeder; eski kullanıcı kartında "Günlük İngilizce" hemen kaydeder; paylaşım kartı o gün çıktıysa hedef kartı ertesi güne kalır, hedef kartı çıktıysa o gün paylaşım sorulmaz; kabul edilen davet tanıtım bitmeden `heard_from = invite`, `onboarding.source` bir kez.
- iOS'a özgü: Bugün kartı tarih varsa Pro'da günlük hedefi (`ExamPlanStatus`) gösterir, tarihsizde yalnız liste satırı ve "Çalış". Pro olmayanda kilitli "Günlük plan ve mini sınav" paywall `examPlan`'a gider. `exam` paylaşım anı hedef sınava bakar; hedef Günlük ise YDS listesi açıksa YDS.
- Yeni UserDefaults anahtarları: `goal.cardSeen`, `goal.cardDay`, `heard_from`, `onboarding.sourceSent`. `onboarding.step` adları `goal` (4) ve `source` (5); ilerleme noktaları iOS'ta kendi sayfa sayısıyla.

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

### 2026-12-14 · Android kilit ekranı ölçümü (1.4.2 adayı) · iOS — Android [x]
Yalnızca Android; kullanıcıya görünen hiçbir şey değişmez. Neden: yeni kuranların 70/104'ü duvar
kâğıdını açıyor, ama kapatan, yazılamayan ve hâlâ açık olan görünmüyor. Sürüm ve versionCode
kullanıcı paket isteyince artırılır.
- `wallpaper.enabled`: anahtar açıldıktan sonra duvar kâğıdı **ilk kez başarıyla yazılınca** gider
  (eskiden anahtar açılınca, yazma sonucuna bakmadan). Her açışta bir kez.
- `wallpaper.disabled`: anahtar kapatılınca.
- `wallpaper.failed`: yazma başarısız olunca, yerel günde en çok bir kez. `reason` = `unsupported` /
  `notAllowed` / `error`. Hata metni ya da kelime gönderilmez.
- `lock.state`: uygulama öne gelince, yerel günde bir kez. `wallpaper` = `on` / `off` / `unsupported`;
  `lastWrite` = `ok` / `failed` / `none`; `notification`, `widget`, `tile` = `on` / `off` (kutucuğun
  durumu okunamıyorsa `unknown`).
- `Usage.tileAdded`: yalnızca sistem "eklendi" ya da "zaten ekli" dönerse (eskiden reddedilince de gidiyordu).
- Panoda Android için "kilit ekranını kuran" = duvar kâğıdı, bildirim ya da widget'tan en az biri.
- Android notları: kurallar `core/review/LockMetrics.kt` (testi `LockMetricsTest`), bağlantı
  `lock/LockSignals.kt`. `notification` = `on` yalnız ayar açık ve bildirim izni varsa. Kutucuk hiç
  görülmediyse `unknown`. Bu sürümden önce yazılmış duvar kâğıdı için `lastWrite` = `ok`. Kurulum günü
  `lock.state` tanıtımdaki seçimden önce gidebilir (`wallpaper` = `off`).

### 2026-12-13 · Android: bulmacada ipucu çubuğu ilk ipucunda takılı kalıyordu

- [x] Android · iOS — (yalnızca Android hatası; 1.4.0 (9) yayınında var, 1.4.1 (10) ile çıkar)
- Başka kelime seçilince (dokunma, oklar, otomatik geçiş, yatay/dikey) alttaki ipucu ve harf sayısı
  değişmiyordu: `ClueBar` değişebilen oyun nesnesini alıyordu, Compose bileşeni atlıyordu. Artık
  seçili kelimeyi doğrudan alıyor (`ui/puzzle/CrosswordScreen.kt`). Diğer oyun ekranlarında aynı
  kalıp yok.

### 2026-12-12 · 1.4.0 Yenilikler ekranı (madde 14, kurallar `docs/V1_4_PLAN.md` bölüm 10)

- iOS [x] · Android [x]
- 1.4.0'a güncelleyen kullanıcıya bir kez gösterilen üç sayfa: bahçen, sulama, oyunlar.
- Yeni kurulumda çıkmaz. `whats_new_seen`; `whatsnew.shown`, `whatsnew.closed`.
- Geliştirici › Ekranı aç: "Yenilikler (1.4.0)".

**iOS notları (madde 14):**
- Kural `WhatsNew` (KelimeCore): `isDue` = tanıtım bitmiş, `whats_new_seen` boş, bekleyen deneme bitiş ekranı yok, başka tam ekran/sayfa yok, açılış bağlantı/widget/bildirimle değil. `OnboardingChoices.save` yeni kurulumda `whats_new_seen=1.4.0` yazar. Ekran açılırken yazılır. Sayfa metinleri `WhatsNew.page(_:plants:)` (N = 0, 1, çok).
- Açılış: `AppModel.presentWhatsNewIfDue()`, `becameActive` sonunda, deneme bitiş özetinden sonra; bağlantı/bildirim işareti (`openedByLink`) için 1,5 sn beklenir, işaretliyse o açılış atlanır (kayıt yazılmaz).
- Görünüm `App/Onboarding/WhatsNewView.swift`: tam ekran, sistemin açık/koyu hali, yana kaydırma (TabView sayfa), "Geç" ilk iki sayfada, görsel ekranın yarısı (büyük yazıda %30), gövde kaydırılır, düğme sabit. Sayfa 1: Bahçen kartının 5 bitkisi (`Garden.preview`, susamamış), 0,12 sn arayla büyür; sayfa 2: meyveli ağaç, 0,8 sn sonra damla düşer ve ağaç canlanır; sayfa 3: 6×6 ızgara, GARDEN ↘ yeşil şerit. Hareketi azalt: son kare.
- "Bahçeme git": kapatır, Bugün > Bahçe. Sinyaller `whatsnew.shown`, `whatsnew.closed` (`page`, `action` = garden/skip). Geliştirici "Yenilikler (1.4.0)" kayıt yazmaz, sinyal göndermez.
- Test (taşınacak): `WhatsNewTests`. Dosyalar: `Models/WhatsNew.swift`, `Models/Onboarding.swift`, `App/Onboarding/WhatsNewView.swift`, `App/AppModel.swift`, `App/MainTabView.swift`, `App/AppRouter.swift`.

### 2026-12-12 · 1.4.0 test turu 2 notları (madde 13, kurallar `docs/V1_4_PLAN.md` bölüm 9)

- iOS [x] · Android [x]
- Bulmaca ve oyunlarda kelime tekrarı: son 3 bulmaca / son 3 tur hafızası.
- Kelime Avı: dört yön (→ ↓ ↘ ↗), ızgara tam genişlikte, ipucu aynı kelimenin sıradaki harfini açar.
- Titreşim: Kelime Avı'nda harf harf, bulmaca, oyunlar, Hızlı Tekrar.
- Susamış bitki bildirimi: dört dönüşümlü metin.

**iOS notları (madde 13):**
- Bulmaca tekrarı, sıkılaştırma (12.12, Android cihaz testi: b1-core tek ünite, 41 kelime, 4. gün 1. günün 5 kelimesi): son 3 ızgaranın kelimeleri tek liste (yeni ızgara önce). Kelime geri vermeden önce 40 yerine **400 deneme** (`PuzzleMemory.strictTries`, `CrosswordGenerator.generate(tries:)`); kurulamazsa en eski ızgaranın kelimeleri **ikişer ikişer** geri verilir (`releaseSteps`), her adımda önce güncel ünite sonra başlanmış üniteler 400 denemeyle yeniden denenir, kurulunca durulur. Sana Özel aynı. Test `b1CoreTenDaysRealContent`: gerçek içerik, b1-core, 10 gün; her gün 6-7 kelime, önceki 3 günle ortak kelime 0 (art arda iki gün ortak yok, 3 günden en çok 2 şartı tutuyor). En kötü durum (son 3 ızgara birimin tüm kelimelerini içeriyor): 6 kelimelik bulmaca, 0,58 sn (Mac, debug test); normal günde 0,01-0,06 sn. `keepToday` widget yenilemesinde bu yolla çalışır.
- Bulmaca tekrarı: `PuzzleMemory.recent` o günden eski, saklı son 3 ızgaranın (`daily-<SEVİYE>-<gün>-grid`, `personal-<gün>-grid`) kart kimliklerini verir; `CoursePuzzle.make` ve `PersonalPuzzle.make` bunları seed ve dolgu listesinden çıkarır. Kurulamazsa sırayla: önce başlanmış öteki üniteler eklenir, olmazsa en eski ızgaranın kelimeleri geri verilir (3, 2, 1, 0 ızgara dışarıda). Bulmaca boş kalmaz, saklı ızgara değişmez. Bugünün ve gelecek günlerin ızgaraları "önceki" sayılmaz (gün atlatılıp sıfırlanınca kalabilir).
- Oyun hafızası: `GameRecent` (ayar anahtarları `match_recent`, `sentence_recent`, `gapfill_recent`, biçim `wordsearch_recent` ile aynı: tur `;`, kart `,`; en çok 3 tur, tur başına en çok 80 kimlik). Tur açılırken boş tur eklenir, kartlar **gösterilince** eklenir (Eşleştir: tahtaya her yeni kart gelince; Cümle Kur: tur açılırken 5 cümle; Boşluğu Doldur: her soru gösterilince). Havuz son 3 turun kartları dışarıda kurulur; kalan kart sayısı gereken sayının altındaysa (Eşleştir 15, Cümle Kur 8, Boşluğu Doldur 15) en eski turun kartları sırayla geri gelir.
- Kelime Avı yönleri: yalnızca → ↓ ↘ ↗ (`WordSearch.Direction` 4 durum). "Önce yön, en az kullanılandan" ve düz kelimeler yarıyı geçmez kuralları aynı; 8 kelimede her yön 2 kez. İpucu: `WordSearchHints`; ilk basış ilk bulunmamış kelimenin 1. harfi, sonrakiler aynı kelimenin 2., 3. harfi; tüm harfler açıksa düğme pasif; bulununca sıradaki kelime. Düğme metni "İlk harfi göster" / "Sıradaki harfi göster". Izgara `GeometryReader` ile tam genişlikte (kenar boşluğu 12 pt), liste kalan yükseklikte kayar.
- Titreşim: `App/Components/Haptics.swift` (UIKit geri bildirim üreteçleri; sistem ayarına uyar, ayrı ayar yok). Kelime Avı sürüklemede yeni harfe geçince seçim, bulununca başarı, yanlışta hata; bulmaca harfte hafif, kelime tamamlanınca ve bitince başarı, "Kelimeyi kontrol et" yanlışsa hata; Hızlı Tekrar, Eşleştir, Cümle Kur, Boşluğu Doldur, seviye testi doğruda başarı, yanlışta hata; Eşleştir'de seçimde, Cümle Kur'da kart taşımada seçim; Bahçe tema değişince seçim. Gezinmede ve kaydırmada yok.
- Bildirim: `ReminderPlan.thirstyText(count:variant:)`, `variant = bildirimin günü.dayIndex mod 4` (`ReminderPlan.items(..., today:)`). Geliştirici "Bildirimi 5 sn sonra gönder" her basışta sıradaki metni gönderir (UserDefaults sayacı).
- Testler (taşınacak): `NoRepeatTests` (10 gün art arda Günün Bulmacası önceki 3 günle ortak kelime içermez; küçük havuzda bulmaca çıkar; Sana Özel aynı; her oyunda art arda 5 tur, ilk gösterilen kartlar önceki 3 turla ortak değil), `WordSearchRoundTests` (4 yön, 8 kelimede her yön 2 kez, ipucu `hintStaysOnOneWordUntilItIsFound`), `ReminderPlanTests.thirstyTextsRotateWithTheDay`.
- Dosyalar: `Crossword/PuzzleMemory.swift`, `CoursePuzzle.swift`, `DailyPuzzle.swift`, `Games/GameRecent.swift`, `Games/WordSearch.swift`, `Learning/ReminderPlan.swift`, `App/Games/*`, `App/Puzzle/PuzzleModel.swift`, `App/Components/Haptics.swift`.

### 2026-12-11 · 1.4.0 test turu 1 düzeltmeleri + geliştirici bölümü (madde 12, kurallar `docs/V1_4_PLAN.md` bölüm 8)

- iOS [x] · Android [x]
- Kelime Avı hep 6 kelime → 6/7/8 gerçekten değişsin; gerçek havuzla 30 turluk test.
  iOS sebebi: tur kurulurken son 3 turun kelimeleri havuzdan çıkarılıyordu ve havuz 6 kelimeye
  ulaşır ulaşmaz duruyordu (hedef 7/8 olsa bile); az kelimeli kaynakta (başlanmış tek ünite, kısa
  liste) tur hep 6 çıkıyordu. Kural: hedef 6/7/8 seçilir, havuz hedefe ulaşana kadar en eski
  turun kelimeleri geri verilir; yetmezse hedef havuza göre düşer, en az 6. Android'de aynı
  döngüyü (havuz < 6 değil, havuz < hedef) kontrol et.
  Testler: `WordSearchRoundTests` (`realPoolGivesSixSevenAndEightWords`, `smallSourceStillGivesSevenAndEight`).
- Bahçe paylaşımı: yalnızca PNG görsel, metin yok (Instagram almıyordu).
- Bildirim sorusu sonuç ekranı açıkken çıkar, kapanınca değil.
- Deneme bitiş ekranı ve bildirim sorusu tekrarı gün atlatma ile doğrulanır, hata varsa düzeltilir.
- Geliştirici bölümü (iOS TestFlight/Debug, Android yalnızca debug): Gün atlat (+1, +3, Sıfırla;
  "Uygulama günü: +N"), Denemeyi şimdi bitir, Ekranı aç (Deneme bitiş ekranı / Ödeme ekranı /
  Ödeme ekranı (Bahçe temaları) / Bildirim sorusu), Bildirimi 5 sn sonra gönder, Bildirim sorusunu
  sıfırla. Tüm tarih hesapları tek saatten. Sinyal gönderilmez.
- iOS notları: saat `AppClock.system` (+ `DevClock.dayOffset`, UserDefaults); gün atlatınca
  deneme `lastSeen` ileri gider, "Sıfırla" onu gerçek güne çeker; atlatılmış günde `trial.ended`
  sinyali gitmez. Bildirim sorusu turun sonuç ekranının üstünde (`reminderAskSheet`) 0,6 sn
  sonra açılır; tur kapandıysa hiç açılmaz. Yeni bir geliştirici testi: `DayShiftTests`.
- Dosyalar: `Packages/KelimeCore/.../Games/WordSearch.swift`, `Dates/AppClock.swift`,
  `Models/ReverseTrial.swift`, `App/Settings/DevTools+App.swift`, `App/Garden/GardenViews.swift`,
  `App/Notifications/ReminderAsk.swift`, `App/AppModel.swift`.
- Android notu: 2026-11-05'te kaldırılan Geliştirici bölümü yalnızca debug build'de geri gelir
  (kullanıcı 11.12'de istedi); release'de yok.
- Android yapıldı (11.12): Kelime Avı gerçek havuzla 30 turda 6/7/8'in her biri ≥5 (test
  `realPoolGivesSixSevenAndEightWords`; Android'de sorun yoktu). Bahçe paylaşımı zaten yalnız PNG.
  Bildirim sorusu: sonuç kapanmışsa gösterilmez, bekleyen düşer. Tüm "şimdi"ler `AppClock.system`
  (+ `debugOffsetDays`); `DayShiftTest`: 3 gün sonra deneme biter ve bitiş ekranı due, soru 3. ve 7.
  çalışma günü geri gelir. Geliştirici bölümü `dev/DevTools.kt` (BuildConfig.DEBUG).

### 2026-12-09 · 1.4.0 Kelime Avı: tekrar eden kelimeler, 6-8 kelime, 8 yön

Cihaz testinden (kullanıcı): art arda turlarda aynı kelimeler, hep yatay/dikey, hep 6 kelime. Kurallar ve
testler `docs/V1_4_PLAN.md` bölüm 7'de; sayılar ve ayar adı (`wordsearch_recent`) oradan aynen alınır.
1.4.0'a yetişecek.

**iOS notu:** kurallar `WordSearch.make` (8 `Direction`, önce yön sonra konum, düz yatay+dikey her adımda o ana kadar
yerleşenlerin yarısını geçmez (ilk, en uzun kelime çapraz; çapraz yer yoksa sınır esner), uzundan kısaya yalnızca
yerleştirme sırası, yerleşmeyen kelimenin yerine sıradaki kart) ve `WordSearchRound` (6/7/8 eşit olasılık, 24'lük havuz,
`wordsearch_recent` biçimi `a,b;c,d;...` en eski tur başta, en çok 3 tur; boşta kalırsa en eski turdan serbest bırakır).
Ayar tur açılırken yazılır. İpucu listesi kaydırılır (`ScrollView`), ızgara küçülmez; "İlk harfi göster" `start`
hücresini (kelimenin ilk harfi) gösterir. Testler `WordSearchRoundTests` (plandaki a-f + ayar gidiş-dönüş).
Dosyalar: `Packages/KelimeCore/Sources/KelimeCore/Games/WordSearch.swift`, `Models/Settings.swift`, `App/Games/GameViews.swift`.

| # | Madde | iOS | Android |
|---|---|---|---|
| 11 | Kelime Avı: rastgele 6-8 kelime, havuzdan rastgele seçim, son 3 tur hafızası, 8 yön (önce yön seçilir) | [x] | [x] |

### 2026-12-08 · 1.4.0 Bahçe cihaz testi düzeltmeleri ve tanıtım sayfası (kurallar `docs/V1_4_PLAN.md` § 5)

Cihazda (iOS 1.4.0-46) görülenler ve kullanıcı isteği; planda "Bahçe: cihaz testi düzeltmeleri" ve
"Tanıtımda bahçe sayfası" başlıkları, metinler ve sayılar oradan aynen.

| # | Madde | iOS | Android |
|---|---|---|---|
| 9 | Bahçe: son sıra "Sula"nın üstünde görünür, üst çubuk geçişi, "Sula" düğme rengi | [x] | [x] |
| 10 | Tanıtımda 2. sayfa: "Her kelime bir bitki" (`onboarding.step name=garden`) | [x] | [x] |

iOS notları (9, 10): 9 `GardenView`: içerik altına çubuk yüksekliği + 24 pt (+ güvenli alan); çubuk arkası: üstte 16 pt solma, altı düz zemin;
üst çubuk geçişi `scrolled` iken (iOS 18+ `onScrollGeometryChange`) zemin rengi → saydam, yükseklik güvenli alan üstü + 14; "Sula" ve boş durumun "Hızlı Tekrar"ı sabit
#335AA6 + beyaz yazı (koyu modda sistem rengi soluk maviye dönüyordu). 10 `OnboardingView.Step` = welcome, garden, level, widget (`onboarding.step` numaraları +1
kayar, `name` aynı); sayfa `OnboardingGardenArt`: bg_day kesiti (ufuk üçte birde), Filiz/Çiçek/Meyveli ağaç tek ölçek (hücre = genişlik/3, k = hücre/480), gölge %24.

### 2026-12-08 · 1.4.0 Bahçe görselleri, düzeltme turu (kurallar `docs/V1_4_PLAN.md` § 5 "Bahçe görselleri")

iOS ekran görüntülerinde görülenler; plan güncellendi, iki tarafta aynen:
- Zemin görseli artık kırpılmaz (%12 kırpma kalktı); başlık ve aşama sayıları ufuk çizgisinin üstünde biter.
- Üst çubuk simgeleri (geri, paylaş) tema yazı rengiyle.
- Düz zemin rengi ekranın alt kenarına kadar iner ("Sula" altında başka renk şerit yok).
- "Bahçen" kartı: önce bir susamış (varsa), sonra en büyük aşamadan küçüğe her aşamadan birer bitki, 5'e
  tamamlanmazsa sıralamadaki sonrakiler.

| # | Madde | iOS | Android |
|---|---|---|---|
| 8 | Bahçe görselleri düzeltme turu | [x] | [x] |

iOS notları (8): `GardenLayout.backgroundCrop = 0` (görsel yüksekliği = genişlik×2395/1290, ufuk = bunun %37,5'i, ilk taban = ufuk + 0,95×hücre);
testler `GardenLayoutTests`. Kart seçimi `Garden.preview(sıralı bitkiler)`: susamış varsa ilki; sonra aşamalar büyükten küçüğe (susamışın aşaması
atlanır), her aşamadan sıradaki bir bitki; 5'e tamamlanmazsa sıralamadaki seçilmemişler; test `GardenPreviewTests`. Kartta susamış bitki `_thirsty`
dosyasıyla çizilir. `Plant.tint/variant`, `PlantTint`, `Garden.tint/variant` ve testleri kaldırıldı. Üst çubuk: geri ve paylaş simgeleri tema yazı
rengi (geri düğmesi özel, kenardan kaydırma geri açık). Alttaki şerit: iOS 26'nın kenar solması kapatıldı, "Sula" çubuğu `safeAreaInset` değil overlay,
zemin rengi alt kenara kadar. Paylaşım görselinde "Kilit Kelime" gökyüzünde "N bitki"nin altında. Dosyalar: `Garden.swift`, `GardenLayout.swift`, `GardenViews.swift`.

### 2026-12-08 · 1.4.0 Bahçe görselleri (kurallar `docs/V1_4_PLAN.md` § 5 "Bahçe görselleri")

Kodla çizilen bahçe zayıf kaldı (tekdüze ızgara, bulut ve yıldız yazının üstünde, "0 susamış"). Bitkiler ve
zeminler artık dosya: `design/bahce/` (11 bitki PNG, 3 zemin JPG). Boyut, dağınık yerleşim, susamış
görseli + damla, zemin kırpma, tema renkleri ve düzeltmeler planda sayılarıyla yazılı; aynen uygulanır.
Seviyeye göre bitki rengi kaldırıldı.

| # | Madde | iOS | Android |
|---|---|---|---|
| 7 | Bahçe görselleri: dosyadan bitki ve zemin, dağınık yerleşim, düzeltmeler | [x] | [x] |

iOS notları (7): özet `h` = FNV-1a 64 (UTF-8 bayt, offset 0xcbf29ce484222325, çarpan 0x100000001b3) ardından splitmix64
bitişi (`h ^= h>>30; h*=0xbf58476d1ce4e5b9; h ^= h>>27; h*=0x94d049bb133111eb; h ^= h>>31`, 64 bit taşma). Değerler:
`u(k)` = `(h >> k) & 0xFFFF` / 65535; yatay kayma = `(u(0)*2-1)*hücre*0,09`; dikey = `(u(16)*2-1)*hücre*0,08`;
ölçek = `0,92 + 0,16*u(32)`; yatay çevirme = `(h>>48)&1 == 1`. Merkez x = `(sütun+0,5)*hücre + (satır tek ? hücre/4 : 0) + kayma`,
sonra `[0,45*hücre, genişlik-0,45*hücre]` aralığına kısılır. Taban = `satır*hücre + dikey kayma` (ilk satır tabanına göre).
Dosya piksel boyutları (g×y): 1: 283×155; 2: 286×247 (susamış 286×227); 3: 330×421 (330×342); 4: 316×482 (324×370);
5: 394×508 (377×472); 6: 438×550 (412×495). Ufuk (kırpılmış görselin tepesinden) = `genişlik*2395/1290*(0,375-0,12)`;
ilk taban = ufuk + 0,95*hücre. Paylaşım görseli en çok 5 sıra: sıralamadaki ilk 25 bitki, başlık toplam sayı.
Ana ekran kartı: şerit 96 pt, tek ölçek `min((96-22)/en uzun, (genişlik/5-4)/en geniş)`. Bahçe ekranında sekme çubuğu gizlenir
(sol alttaki bulanık leke oydu). Debug: `-seedGarden 0` boş bahçe, `-openGardenShare YES -saveGardenShare YES`.
Taşınacak testler: `GardenLayoutTests` (hücre/zemin sayıları, bitki boyutu, kararlı ve sınır içi yerleşim, tema renkleri,
"N bitki" / "· M susamış" metni). Dosyalar: `Packages/KelimeCore/Sources/KelimeCore/Learning/GardenLayout.swift`,
`App/Garden/GardenViews.swift`, `App/Assets.xcassets/garden_*.imageset`; `App/Garden/PlantArt.swift` silindi.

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

### 2026-11-29 · Android: notificationOn telemetrisi düzeltildi + Kilit ekranı sayfasına Widget ekle düğmesi (requestPinAppWidget; iOS'ta karşılığı yok)
iOS [x] (iOS: n/a) Android [x]

`Usage.notificationOn`: bildirim izni Kilit ekranı sayfasında yeni verilince de gider; iki yolda da
kurulum başına bir kez (anahtar `usage.notificationOn`).

Kilit ekranı › 2 · Widget'lar satırında "Widget ekle" düğmesi Kart widget'ını sabitlemeyi ister
(`requestPinAppWidget`). Başlatıcı desteklemiyorsa (`isRequestPinAppWidgetSupported` false) düğme
gizlenir, "uzun bas" satırı kalır. Android arayüzü yalnız Türkçe olduğu için İngilizce metin yok.
Cihazda denenmedi; 1.3.1 ile çıkacak.

Dosyalar: Android `analytics/Analytics.kt`, `ui/profile/LockSetupScreen.kt`.

### 2026-11-21 · Kaynak açılıp kapanınca widget'taki kelime hemen değişir
iOS [x] Android [x]

Kurs kartı kapatılınca widget ekrandaki kurs kelimesini bir sonraki değişime kadar tutuyordu;
seviye değişince ise hemen değişiyordu. Kullanıcı "kursu kapattım, hâlâ kurs kelimesi var" dedi.

Kural: Kelimelerim › Listeler'de şunlardan biri olunca widget yalnız sıradaki slotları değil,
**ekrandaki kelimeyi de** yeni havuzdan hemen yeniden seçer (seviye değişimiyle aynı yol):
kurs kartı açma/kapama, sınav listesi açma/kapama, kendi listesini açma/kapama, kendi listesini
silme, kendi listesinden kelime çıkarma. Listeye kelime eklemek, liste adı değiştirmek, görünürlük
değiştirmek ekrandaki kelimeye dokunmaz (sıradaki slotlar yine yeniden seçilir).

Dosyalar: iOS `App/AppModel.swift` (`write(rebuildQueue:replaceCurrent:)`, `editList(replaceCurrent:)`,
`setCourse`, `setDeck`), `App/Lists/UserListViews.swift`; `WidgetRefresher.rebuild(includingCurrent: true)`.

### 2026-11-21 · iPad: ödeme ekranı ortada telefon boyunda kart (yalnız iOS)
iOS [x] Android —

Önceki "büyük sayfa" iPad'de yatayda tüm ekranı kaplıyor, dikeyde boşluklu duruyordu; widget
önizlemesi yarım ekran boş kutu oluyordu. Yalnız iPad; iPhone aynı.

Kural: iPad'de (iOS 17 ve 18 aynı) paywall, şeffaf arka planlı `fullScreenCover` içinde ortada
kart olarak açılır: genişlik en çok 520 pt, yükseklik min(ekranın %88'i, 860 pt), köşe 28 pt,
her kenarda en az 24 pt boşluk. Arka plan: ultraThinMaterial bulanıklığı + %50 siyah; dim katmanı
fade-in, kart 24 pt aşağıdan yükselir. Dim alanına dokunmak bir şey yapmaz; ×  kapatır. İçerik
kart genişliğinde iPhone düzeniyle yerleşir (widget önizlemesi kalan yüksekliği alır, kart
860 pt ile sınırlı olduğundan iPhone oranlarında kalır). Önceki `presentationSizing(.page)` ve
700 pt okunur genişlik düzeni iPad'de artık kullanılmaz.

Ek: sistem kaydırma animasyonu kapalı (binding animasyonsuz Transaction ile set edilir); dim
fade-in + kart yükselmesini kart kendisi yapar, kapanışta önce ters animasyon (0,22 sn), sonra
animasyonsuz dismiss (`paywallClose`). Kart içeriğe göre küçülür (en çok min(%88, 860)); iPad'de
widget önizlemesi sabit 230 pt yüksekliktedir (iPhone 6,1" düzeninde kalan yükseklik civarı),
sayfa kaydırmalı düzene geçer.

Dosya: `App/Store/PaywallDesigns.swift` (`PaywallCardCover`, `paywallPresentation`).

### 2026-11-20 · iPad: ödeme ekranı büyük sayfa olarak açılır (yalnız iOS)
iOS [x] Android —

iPad testinde paywall ortada küçük bir form olarak açılıyor, arkadaki içerik yeterince
kararmıyordu. Yalnız iPad; iPhone aynı.

Kural: iPad'de paywall iOS 18+ için `.presentationSizing(.page)` ile büyük sayfa, iOS 17 iPad'de
tam ekran (`fullScreenCover`); arka plan opak (`presentationBackground`). İçerik, planlar ve alt
düğmeler en çok 700 pt okunur genişlikte ortalanır. Tüm paywall açılışları tek değiştiriciden
geçer (`paywallPresentation`). Android'de karşılığı yok (tablet düzeni ayrı konu).

Dosyalar: `App/Store/PaywallDesigns.swift` (`PaywallFrame`, `paywallPresentation`),
`App/MainTabView.swift`, `App/Store/TrialSummaryView.swift`.

### 2026-11-19 · Keşfet: aşağı çekip yenileyince "Keşfet'e ulaşılamadı" (hata düzeltmesi)
iOS [x] Android [x]

Kullanıcı bildirdi: Keşfet'te aşağı çekip yenileyince liste kayboluyor, "İnternet bağlantını
kontrol edip tekrar dene" çıkıyor; "Tekrar dene" ile listeler geri geliyor.

Neden (iOS): yenileme görevi, yükleme sırasında görünüm güncellenince iptal ediliyor; ağ isteği
`URLError.cancelled` ile bitiyor, kod bunu bağlantı hatası sayıp listeyi boşaltıyordu.

Kural: iptal edilen bir istek (dil düzeyinde ya da ağ katmanında) hata değildir: liste olduğu gibi
kalır, hata ekranı çıkmaz. Yalnız gerçek ağ/sunucu hatası "Keşfet'e ulaşılamadı" gösterir.
Yenileme isteği görünüm güncellemesiyle iptal edilmemeli (iOS'ta yükleme ayrı bir `Task` içinde).
Android: pull-to-refresh varsa aynı durumu dene; `CancellationException` hata ekranına düşüyorsa
aynı kural.

Dosyalar: iOS `App/Account/DiscoverViews.swift` (`DiscoverView.load`, `.refreshable`).

Not (Android, 1fd4da3): Android'de pull-to-refresh yok; arama/sıralama değişince yarım kalan
istek iptal edilince `CancellationException` hata ekranına düşebiliyordu (`DiscoverScreens.kt`,
2 yer). İptal artık yeniden fırlatılıyor. versionCode 6 ile gider.

### 2026-11-18 · Uygulamayı değerlendir ve Arkadaşına öner (1.3.0)
iOS [x] Android [x]

Testers Community raporu ve büyüme için. Puan/yorum sayısı mağaza sıralamasını etkiler; şu an
neredeyse yok.

**Profil › Uygulama bölümü** ("Öneri gönder"in hemen üstüne iki satır):
- "Uygulamayı değerlendir" (yıldız simgesi): iOS'ta
  `https://apps.apple.com/app/id6823302964?action=write-review` açılır; Android'de Play In-App
  Review akışı, olmazsa Play mağaza sayfası.
- "Arkadaşına öner" (paylaş simgesi): sistem paylaşım sayfası, metin aynen:
  "Kilit ekranında her gün İngilizce kelime öğreniyorum: Kilit Kelime. Ücretsiz indir: <link>"
  Link: iOS `https://apps.apple.com/tr/app/id6823302964`, Android
  `https://play.google.com/store/apps/details?id=com.enesseval.kilitkelime`.

**Otomatik puanlama isteği** (iOS `requestReview`, Android In-App Review API; metin yok, sistem
penceresi):
- Yalnız iyi bir anın sonunda: Hızlı Tekrar ya da bir oyun turu biter ve doğru oranı en az %80'dir
  (Günün Bulmacası tamamlanınca da sayılır).
- En erken farklı **3. çalışma gününde** (seri günü sayısı değil, çalışılan gün sayısı).
- Aynı oturumda paywall ya da deneme özeti açıldıysa gösterilmez; onboarding'de asla.
- Kendi sınırımız: iki istek arası en az **120 gün**, toplamda en fazla 3 (Apple da yılda 3 ile
  sınırlar). Kullanıcı "Uygulamayı değerlendir" satırına dokunduysa otomatik istek bir daha sorulmaz.
- Sonuç ekranı açıldıktan ~1 sn sonra, kullanıcı bir şeye dokunmadan önce.

Sinyaller: `review.prompted` (otomatik istek gösterildi), `review.opened` (satır), `share.app`.

Testler: kural fonksiyonu için birim testleri: 2. gün hayır, 3. gün ve %80 evet, %79 hayır,
paywall aynı oturumda hayır, 119. gün hayır, 120. gün evet, 3 istekten sonra hayır, satıra
dokunduktan sonra hayır.

Not (Android): Kural `ReviewPrompt` (core, `ReviewPromptTest`); sayaç/tarih/satır bayrağı ayarlarda
(`review_prompt_count`, `review_prompt_last`, `review_row_tapped`) ve "İlerlemeyi sıfırla" bunları
silmez. "Çalışılan gün" = `streak_day` satır sayısı. Otomatik istek `AppReview.afterGoodMoment`:
Hızlı Tekrar, Kelime Avı, Eşleştir, Cümle Kur, Boşluğu Doldur turu biterken (doğru/cevap) ve bugünün
Günün Bulmacası tamamlanınca (1/1; arşiv ve kişisel bulmaca sayılmaz); 1 sn sonra, paywall açıldıysa
(deneme özeti de `showPaywall`'dan açılır) hayır. Play In-App Review (`review-ktx` 2.0.2); satırda
pencere açılamazsa mağaza sayfası. Play kotası pencereyi sessizce göstermeyebilir, satırda bu
durumda ekranda bir şey olmaz (API bildirmiyor).

iOS uygulaması (build 40): kural `ReviewAskRule.shouldAsk` (KelimeCore, testler
`ReviewAskRuleTests`); sayaç/tarih/"satıra dokundu" bayrağı UserDefaults'ta (`ReviewAsk`:
`reviewAsk.count`, `.last`, `.tapped`), "aynı oturum" = uygulama açılışı (herhangi bir paywall
`PaywallMoment.noteShown` ile işaretler). `AppModel.recordStudy(_:accuracy:)` Hızlı Tekrar, dört
oyun ve tamamlanan bulmaca sonuçlarında çağrılır; çalışılan gün sayısı `streak_day` satırları;
1 sn bekleyip `router.reviewAskToken` artırır, `MainTabView` `requestReview` ortam eylemini çağırır.
Dosyalar: `App/Settings/ReviewAsk.swift`, `App/Settings/SettingsView.swift`, `App/AppModel.swift`,
`App/MainTabView.swift`, `Packages/KelimeCore/.../Models/ReviewAskRule.swift`.

### 2026-11-18 · Hızlı Tekrar: her tur aynı kelimeler, aynı sırayla (1.3.0)
iOS [x] Android [x]

Kullanıcı geri bildirimi: Hızlı Tekrar'da sürekli aynı kelimeler çıkıyor ve sıraları değişmiyor;
yeni turun ilk 3-4 sorusu bir önceki turun kelimeleri.

Neden (iOS'ta bulundu, `QuickReview.orderedCardIDs`): "zorlanılan" ve "tekrarı gelen" kelimeler
`last_answered_on` (yalnız GÜN) ile sıralanıyor. Aynı gün cevaplananların hepsi eşit, sıra her
seferinde veritabanı sırası. Turda yanlış yapılan kelime zorlanılan kalıp bir sonraki turun başına
dönüyor. Android'de aynı mantık varsa aynı hata vardır; kontrol et.

Kural (iki platform aynı):
1. Seçim önceliği aynı kalır (zorlanılan → tekrarı gelen → widget'ın gösterdiği yeni → diğer yeni →
   öğrenilmiş). Her grubun içinde eşitler (aynı gün) **karıştırılır**, sonra gün sırasına konur.
2. Son tur hafızası: biten turun 10 kart kimliği saklanır (ayarlarda, uygulama kapanınca da kalır).
   Bir sonraki turda bu kartlar **en fazla 3** tane olabilir ve **ilk 4 soruda yer almaz**. Boşalan
   yerler önceliğe göre sonraki kartlarla dolar. Önceki turdan gelecek 3 kart, o turda yanlış
   cevaplananlardan seçilir (doğru cevaplananlar bir sonraki turda hiç çıkmaz).
3. Tur seçildikten sonra 10 sorunun **sırası karıştırılır** (yukarıdaki "ilk 4'te değil" kuralı
   korunarak).
4. Havuz 10'dan küçükse (ör. tek liste, az kelime) kurallar uygulanabildiği kadar uygulanır; tur boş
   ya da 10'dan kısa kalmaz, gerekirse önceki turun kartları da girer.
5. Sınav planı turu (`deck` ile) da aynı kurallar.
6. Oyunlar (`GamePool`) bu sıralamayı kullanıyorsa 1. kural onlara da yansır; 2-3 yalnız Hızlı Tekrar.

Testler: aynı veritabanıyla art arda 5 tur: (a) hiçbir turun ilk 4 sorusu önceki turdan değil,
(b) önceki turdan en fazla 3 kart, ve bunlar önceki turda yanlış cevaplananlar, (c) aynı gün
cevaplanmış 20 zorlanılan kelimeyle iki tur aynı sırayı vermez (sabit tohumlu rng ile), (d) 6
kelimelik havuzda tur yine 6 soru üretir.

Not (Android): Kök neden aynıydı (`QuickReview.makeQuestions`: zorlanılan/tekrarı gelen/öğrenilmiş
grupları `sortedBy { gün }`, eşitler veritabanı sırasında; tur sonunda karıştırma yok). Düzeltme
`QuickReview.orderedIds` (eşitler karıştırılıp sonra gün sırası) + `pickRound` (son turdan en fazla 3
yanlış cevaplı kart, ilk 4'te yok, sonra sıra karıştırılır, küçük havuzda önceki turun kartları
doldurur). Son tur ayarlarda: `review_last_round`, `review_last_wrong`; ekran turu
`QuickReview.start` ile açar, her cevapta `noteAnswer` çağırır. Oyunlar (`GameWords.pick`) bu
sıralamayı kullanmıyor, değişmedi. Testler: `QuickReviewRotationTest` (a, b, c, d + hafıza).

iOS uygulaması (build 40): sıralama `QuickReview.orderedCardIDs` (eşitlerde önce karıştır, sonra
gün sırası; indeks ikinci anahtar), tur seçimi/karıştırma
`QuickReview.pickRound`. Hafıza `settings` tablosunda iki anahtar: `last_review_round` (10 kart
kimliği, virgülle) ve `last_review_wrong` (bunlardan yanlış cevaplananlar). Tur kurulunca ve her
cevaptan sonra yazılır (tur yarıda bırakılsa da hafıza kalır); `makeQuestions` okur. Geri gelen
kartlar yalnız `last_review_wrong` içinden, en fazla 3, öncelik sırasıyla; kalan yerler sıradaki
kartlarla dolar. Karıştırma: taze kartlar karıştırılır, geri gelenler 5-10. sıralardan rastgele
yerlere konur. Havuz 10'dan küçükse eksik kalan yerler önceki tur kartlarıyla (önce yanlışlar)
tamamlanır; 4'ten az yer varsa geri gelenler öne de girebilir. GamePool `orderedCardIDs`'i
kullanıyor: yalnız eşit gün karıştırması ona yansır, hafıza yok. Kök neden doğrulandı:
`makeQuestions` `orderedCardIDs` sırasını olduğu gibi alıyordu, ek karıştırma yoktu.
Dosyalar: `Packages/KelimeCore/.../Review/QuickReview.swift`, `Models/Settings.swift`,
`App/Review/QuickReviewView.swift`, `App/AppModel.swift`, testler `QuickReviewTests.swift`
(`QuickReviewRotationTests`).

### 2026-11-17 · iPad desteği (1.3.0, yalnız iOS)
iOS [x] Android —

iOS uygulaması ve widget uzantısı evrensel oldu (`TARGETED_DEVICE_FAMILY = 1,2`; Watch aynı).
Dört iPad yönü ve Split View / Slide Over açık (`UIRequiresFullScreen` yok). Sekme çubuğu
iPadOS 18'de kenar çubuğuna açılabilir (`.sidebarAdaptable`), iOS 17'de düz sekmeler. İçerik
sütunları 700 pt (onboarding 600, oyunlar 640-700) ile ortalanır (`readableWidth`,
`ReadableScrollView`); bulmaca hücreleri geniş ekranda 40 yerine 62 pt. Davranış, kural ve metin
değişmedi; iPhone aynı. Android tablet düzeni ayrı bir iş, bu madde onu gerektirmez.
Dosyalar: `Config/Shared.xcconfig`, `Config/App-Info.plist`, `App/Components/Components.swift`,
`App/MainTabView.swift` ve ekran dosyaları.

### 2026-11-17 · Hızlı Tekrar: noktalama cevabı ele vermesin (1.3.0)
iOS [x] Android [x]

Kullanıcı bildirdi: Hızlı Tekrar'da üstte soru işaretiyle biten Türkçe cümle çıktı; 4 seçenekten
yalnız birinin sonunda "?" vardı, diğer üçünde başka noktalama. Cevap noktalamadan bilinebiliyor.
Aynı açık ifade/kalıp/cümle seçenekli her oyunda olabilir (Hızlı Tekrar, Eşleştir, Kelime Avı ipucu
değil; Boşluğu Doldur tek kelime olduğu için etkilenmez).

Kural:
- Seçenekler aynı "cümle türünden" seçilir: doğru cevabın son karakteri `?` ise çeldiriciler de
  `?` ile biten adaylardan; `!` ise `!`; `.` ya da noktalamasız ise onlardan. Tür = son anlamlı
  karakter (sondaki boşluk, tırnak, parantez atlanır).
- Aynı türden yeterli aday yoksa (3'ten az): dört seçeneğin hepsinin **sonundaki** noktalama
  (`. , ! ? ; : …` ve tekrarları) kaldırılır ve hepsi öyle gösterilir. Ortadaki noktalama kalır.
- Büyük harf de ipucu olmasın: seçenekler cümle ise hepsi aynı kuralla (ilk harf büyük) ya da
  kelime/kalıp ise hepsi küçük gösterilir. ("I" ve özel isimler korunur, Cümle Kur kuralı gibi.)
- Tek kelime seçeneklerde değişiklik yok.
- Kural tüm seçenekli üreticilere uygulanır; hangileri olduğunu iki taraf kendi kodunda tarar ve
  "Not"a yazar.

Testler: `cards.json` üzerinden her seçenekli soru üretilir; hiçbir soruda doğru cevap sondaki
noktalama ya da büyük harfle diğer üç seçenekten ayrılamaz (dört seçeneğin "son karakter türü" ve
"ilk harf büyük mü" değerleri aynı).

Not (Android): Etkilenen üreticiler: `CardQueries.quizOptions` (Hızlı Tekrar anlam sorusu + Quiz
widget, 4 ve 2 seçenek) ve Eşleştir tahtası; Yerleştirme testi Türkçe tek kelime anlamı
seçenekleri olduğu için değişmedi, Boşluğu Doldur tek kelime, Kelime Avı seçenek değil. Çeldirici
önce cevapla aynı son karakter türünden seçilir (`?` / `!` / diğer: `.` ya da noktalamasız);
3 aday yoksa havuz açılır ve gösterimde (`OptionStyle.display`) dört seçeneğin sonundaki
noktalama silinir. Seçenek değerleri gerçek kelime olarak kalır (cevap karşılaştırması
değişmez), yalnızca ekranda yazılışı eşitlenir. Büyük harf: yalnızca birden çok sözcüklü
seçeneklerde eşitlenir (cümleyse hepsi büyük, ifadeyse hepsi küçük; "I", TV gibi kısaltmalar
korunur); tek kelimeler (Monday gibi özel isimler) olduğu gibi kalır. Eşleştir'de tur başında
tüm kartlar için bir kez aynı kural uygulanır. Test: `OptionStyleTest` (tüm cards.json).

Not (iOS): Aynı kapsam: `CardQueries.quizOptions` (Hızlı Tekrar, orta Test widget'ı, Watch; 4 ve 2
seçenek) ve Eşleştir tahtası (`MatchGame.Tile.text`, tur başında tüm kartlar için bir kez).
Çeldirici seçimi üç kademe: aynı tür ve aynı "cümle mi" → yalnız aynı tür → herhangi. Seçenek
değerleri gerçek kelime kalır; ekranda yazılış `OptionStyle.display` (Games/OptionStyle.swift) ile
eşitlenir (Hızlı Tekrar, Test widget'ı ve Watch görünümleri). Yerleştirme testi, Boşluğu Doldur ve
Kelime Avı değişmedi. Not: Boşluğu Doldur'da kalıp kartları da seçenek olarak çıkabiliyor (47 soru
cümlesi `?` ile bitiyor); kapsam dışı bırakıldı. Test: `OptionLeakTests` (QuickReviewTests.swift,
tüm cards.json, 4 ve 2 seçenek + Eşleştir tahtası).

### 2026-11-14 · 1.2 cihaz testi: deneme özeti, Cümle Kur düzeni, Boşluğu Doldur animasyonu · iOS [x] Android [x]

Kullanıcının TestFlight 1.2.0 (34) testinden üç düzeltme. Üçü de görsel; kurallar, sinyaller ve
cevap kayıtları değişmez.

**A. Deneme bitti özeti daha zengin.** Şu an tek satır ("2 kendi listen") ve boş bir sayfa.
- Üstte uygulamanın vurgu renginde büyük bir simge (mühür/yıldız), "DENEME BİTTİ" etiketi ve
  "3 günde şunları denedin" başlığı kalır.
- Altında 2 sütunlu sayı kutuları (her kutu: büyük sayı + kısa etiket, kart zemini, yuvarlak köşe).
  Sırasıyla, değeri 0 olan kutu gösterilmez:
  "Çalışılan kelime", "Gün seri", "Arşivden bulmaca", "Sana Özel Bulmaca", "Kendi listen",
  "Sınav planı %N". En az ilk iki kutu her zaman var (0 olsa da), sayfa hiç boş kalmaz.
- Ardından iki küçük bölüm, her satır onay ya da kilit simgeli:
  - "Ücretsiz devam eden": "Kilit ekranı widget'ı", "Günün Bulmacası", "Sınırsız oyunlar",
    "Arşivden haftada 2 bulmaca", "İlk listen".
  - "Pro ile açılan": "Bulmaca arşivi sınırsız", "Sana Özel Bulmaca", "Sınav planı ve geri sayım",
    "Sınırsız liste".
- En altta "Verilerin yerinde, hiçbir şey silinmedi." notu küçük ve soluk.
- İçerik kaydırılabilir; "Pro'ya geç" ve "Ücretsiz devam et" altta sabit kalır.
- Açılışta kutular kısa bir gecikmeyle sırayla belirir (0,05 sn arayla, sistemde hareketi azalt
  açıksa animasyonsuz).

**B. Cümle Kur düzeni.**
- Hata: alttaki kartlar ikinci satıra taşınca "Kontrol et" düğmesi kartların üstüne biniyor.
  Düğme ekranın altına sabitlenir (güvenli alanın üstünde), kartlar hiçbir zaman altında kalmaz.
- Alttaki havuzda bir kart yukarı gidince yerindeki boşluk kalır: aynı boyutta, kesikli çizgili
  (1 pt, soluk) boş bir yer tutucu. Diğer kartlar kaymaz. Kart geri dönünce kendi yerine oturur.
- Üstteki cevap satırı eskisi gibi soldan dolar (orada kayma doğal).

**C. Boşluğu Doldur animasyonu.**
- Seçenek seçilince kelime boşluğa harf harf yazılır (daktilo, toplam en fazla 0,4 sn, harf başı
  eşit süre), sonra renk geri bildirimi (doğru yeşil / yanlış amber, doğrusu yeşil) gelir ve 1 sn
  sonra sıradaki soru. Yanlışta boşlukta seçilen kelime amber kalır, doğru seçenek yeşil yanar.
- Yazılırken seçenekler kilitli (çift dokunma yok). 60 sn sayaç yazılma sırasında da işler.
- Hareketi azalt açıksa kelime tek seferde, solarak gelir.

Testler: mevcut testler geçer; Boşluğu Doldur'da cevap kaydı yazılma bitmeden alınır, oyundan
çıkılırsa cevap kaybolmaz.

iOS: sayılar `TrialSummary.tiles` (KelimeCore, test `summaryTilesHideZerosExceptFirstTwo`); "Çalışılan kelime" = `review_log`
içinde farklı kart sayısı, "Gün seri" = güncel seri. Dosyalar: `App/Store/TrialSummaryView.swift`, `App/Games/SentenceGameViews.swift`,
`App/AppModel.swift`. Boşluğu Doldur'da doğru cevap sonrası sıradaki soru 350 ms, yanlışta 1 sn (eskisi gibi).


### 2026-11-14 · 1.2 §4 inceleme düzeltmeleri · iOS [x] Android [x]
iOS'un §4 kod incelemesinden; Android'de de kontrol edildi, hepsi test edildi (`SentenceGamesTest`, `FreeTrialTest`):
- Tur ortasında kapatma: Android'de kapatınca kayıt zaten yoktu (kayıt yalnız turun gerçek bitişinde). Eklenen kural: hiç cevap yoksa (süre dolsa bile) çalışma, oyun sonucu, seri günü ve sinyal kaydedilmez (Eşleştir, Boşluğu Doldur, Cümle Kur). Süre sayacı yalnız 60 sn gerçekten dolunca bitirir.
- Cümle Kur ilk kelime: yalnızca kelimenin geri kalanında büyük harf yoksa ilk harf küçülür (`TV`, `DNA`, `McDonald's` olduğu gibi kalır; `I`, `I'm` zaten kalıyordu).
- Aynı örnek cümleyi paylaşan iki kart aynı Cümle Kur turuna girmez (küçük harfe çevrilmiş cümleye göre).
- "Yeni rekor!" yalnızca skor > en iyi (eşitlikte yok; Eşleştir dahil, Android'de `>=` idi, düzeltildi).
- Göç: 1.1'den gelen kullanıcıda `PURCHASED` yoksa eski Pro önbelleğinden dolar; ağ gerekmez (Android'de zaten öyleydi, çıkarılıp test edildi).
- Deneme bitince kilit ekranı kuyruğu: Android'de kurulmuyordu (yalnız tercihler okunuyordu); düzeltildi: deneme bitiş slotunda Pro önbelleği temizlenir, gelecek kuyruk silinip yeniden kurulur, uygulama bayrakları (`trial.ended`, özet) arkadan yetişir.

### 2026-11-14 · 1.2 §5 Sınav geri sayımı · iOS [x] Android [x]
Kurallar `docs/V1_2_PLAN.md` §5. iOS Live Activity, Android kalıcı bildirim. Testler: plan "Test".
Metin kuralı (iOS aynısını yazsın; `ExamCountdownLine`): "YDS'ye 23 gün · bugün 12 kelime" (YDS -ye, YÖKDİL ve IELTS -e); 12 = günlük hedef. Bugünkü hedef tamamsa "bugünkü hedef tamam", listedeki her kelime öğrenildiyse "hepsini öğrendin", sınav günü "YDS bugün · …". Pro (deneme dahil) ve sınav tarihi şart; tarih yoksa öneri çıkmaz; sınav günü geçince kendiliğinden kapanır; Pro biterse kapanır.
Android: Profil › Seviye ve sınav altında "Kilit ekranında geri sayım" anahtarı (tarih varken görünür, Pro değilse paywall `examPlan`), Bugün'deki sınav planı kartında "Kilit ekranında geri sayım göster" önerisi (Pro, kapalıyken). Varsayılan kapalı. Bildirim sessiz, kalıcı, "Kapat" düğmesi ya da kaydırma anahtarı kapatır. Android 13+ bildirim izni ister. Testler: `ExamCountdownLineTest`.
iOS (metin ve kurallar aynı, fark yok): `KelimeCore/Models/ExamCountdownLine.swift` (`ExamCountdownLine.text/available/shouldRun/current(db:clock:now:)`, `ExamCountdownState`, `ExamCountdownLifetime`); ayar anahtarı `exam_countdown_on` (varsayılan kapalı). Pro denetimi `ProEntitlement.isPro(db:now:)` (deneme dahil, deneme bitince kapanır). Live Activity: `Widget/ExamCountdownActivity.swift` (kilit ekranı + Dynamic Island), yönetim `App/ExamLiveActivity.swift`; `WidgetRefresher.refresh` her değişiklikte ve uygulama öne gelince eşitler, "bugün N kelime" çalışınca güncellenir. Live Activity ömrü 8-12 saat: 7 saati dolan kapatılıp yeniden başlatılır. Kullanıcı kaydırıp kapatırsa anahtar kapanır (7 saatten önce kaybolduysa). Profil › Seviye ve sınav: "Kilit ekranında geri sayım" anahtarı (Pro değilse paywall `examPlan`), Bugün sınav planı kartında "Kilit ekranında geri sayım göster" önerisi (Pro, kapalıyken). Testler: `ExamCountdownLineTests`.

### 2026-11-14 · 1.2 §4 düzeltme: Cümle Kur büyük harf · iOS [x] Android [x]
Kartlarda her kelime cümledeki yazımıyla gösterilir (I, I'm, I'll, özel isimler, ikinci cümlenin
başı büyük kalır). Yalnızca cümlenin ilk kelimesi küçük harfe çevrilir, çünkü büyük ilk harf
cevabı ele verir; ilk kelime "I" ya da "I'" ile başlayan bir kısaltmaysa o da olduğu gibi
kalır. Neden: `cards.json`'da 228 cümlede ilk kelimeden sonra büyük harf var, 287 cümle "I"
ile başlıyor; hepsini küçültmek "can i ask you" gibi yanlış yazım gösteriyordu.
Test: "Can I ask you something?" → kartlar "can", "I", "ask", "you", "something?";
"I think this is a good idea." → "I" büyük kalır; "Try this cake. It's very good." → "It's"
büyük kalır.
Android: kural zaten böyleydi (yalnız ilk kelime küçülür), üç örnek test olarak eklendi (`SentenceGamesTest`).
Android'de ilgili üç kontrol (iOS incelemesinden):
- Salt okunur liste açığı: seçilen yol "dosya olarak gönder" kapalı. Ücretsizde dışa aktarma zaten Pro; `UserLists.canExport` salt okunur listeyi Pro olmadan vermez, menü `share` paywall'ını açar. Kalan boşluk: deneme sırasında dışa aktarılan liste, deneme bitince içe aktarılırsa `imported` olarak düzenlenebilir gelir (içe aktarılan listeler tasarım gereği sınır dışı); bunu kapatmak için dosyanın kaynağını tanımak gerekir, yapılmadı.
- Deneme bitince uygulama hiç açılmazsa: Android'de de kalıyordu. Düzeltildi: `Preferences.load` önbellekteki Pro'yu deneme bitişine göre kendisi süzer (`FreeTrial.lapsed`, saat geri alınmasına karşı son görülen zamanı da kullanır), böylece widget ve kilit ekranı Pro hızı/temasını bırakır; bitiş anı ayrı bir slot olarak zamanlanır. Sınav bildirimi de aynı süzgeci okur.
- Satın alan, çevrimdışı, RevenueCat okunamıyor, deneme bitmiş: Android'de Pro kaybolmuyor. `PURCHASED` kaydı veritabanında kalır, RevenueCat hata verirse hiçbir şey değişmez; özet satın alana gösterilmez. Test eklendi.
Testler: `FreeTrialTest` (lapsed, offline satın alma, dışa aktarma).

### 2026-11-14 · 1.2 inceleme düzeltmeleri (§1–§3) · iOS [x] Android [x]
Android kendi düzeltmelerini e910748'de yaptı; iOS karşılığı:
- Deneme bitişi önbelleğe yazılır (`trial_end`), `is_pro` yalnızca satın alma/geliştirici anahtarıdır; widget, tercihler, seri hakları ve liste kuralları `ProEntitlement.isPro(db:now:)` ile "satın alma || şimdi < deneme bitişi" hesaplar. Uygulama hiç açılmasa da 72. saatte Pro biter. `Preferences.save` denemeyi kalıcı Pro'ya çevirmez.
- Son bilinen satın alma saklanır (`is_purchased`); çevrimdışı açılışta ya da RevenueCat okunamazsa alıcı Pro'sunu ve özetsizliğini korur.
- Satın alma `kind`: yetki yoksa abonelik `periodType`'ına, sonra ücretsiz deneme tanıtım teklifine bakılır.
- Deneme Keychain'e her `refresh`te yazılmaz: bellekte tutulur, bayrak değişince ya da `lastSeen` 1 saatten fazla ilerleyince yazılır.
- "Dosya olarak gönder": `UserLists.canExport` (Pro ve salt okunur değil); içe aktarılan liste salt okunur yapılmadı (Android ile aynı; deneme sırasında dışa aktarma boşluğu ikisinde de açık).
- "Devam et" yarım saniye sonra sayfa (deneme özeti) açıksa oyunu açmaz, öneriyi bırakır. Deneme özeti `await`ten sonra yeniden denetlenir, ancak gerçekten sunulurken işaretlenir.
Testler: `ReviewFixTests`. Dosyalar: `Models/ProEntitlement.swift`, `ReverseTrial.swift`, `Preferences.swift`, `UserLists.swift`, `App/Store/PurchaseManager.swift`, `App/AppModel.swift`, `App/Puzzle/CrosswordView.swift`.

### 2026-11-14 · 1.2 §4 Cümle Kur ve Boşluğu Doldur · iOS [x] Android [x]
Kurallar `docs/V1_2_PLAN.md` §4. Sinyaller `game.sentence.finished`, `game.gapfill.finished`.
Testler: plan "Test" (uygunluk taraması dahil).
Android'de plana eklenen ayrıntılar (iOS aynısını yapsın):
- Adlar: `streak.day` kaynağı `sentence` / `gapFill`; öğrenme kaydı (`review_log.source`) `sentence` / `gapFill`; oyun kaydı `game_result.game` `sentence` / `gapFill`. Sinyallerin parametreleri `score` ve `seconds` (Boşluğu Doldur'da `seconds` 60'a kadar geçen süre).
- Cümle Kur kelimeleri: İngilizce cümle boşlukla bölünür (4–10 kelime, Türkçe çevirisi var, en az iki farklı kelime). Noktalama bulunduğu kelimede kalır; yalnızca ilk kelimenin baş harfi küçültülür (`I`, `I'm`, kısaltmalar kalır), satırda 1. yerdeki kart büyük harfle gösterilir. Karıştırma doğru sırayı vermez (metne göre karşılaştırılır; aynı kelimeden ikisi varsa yer değiştirmeleri hata sayılmaz). Doğruluk metne göre: aynı iki kelime birbirinin yerine geçebilir.
- Yanlış kontrolde yanlış yerdeki kartlar sallanır ve yerinde kalır, ikinci yanlışta doğru cümle "Doğrusu" olarak gösterilir. İkinci denemede doğru yapmak da `answered(correct: false)` sayılır (ilk denemede doğru değil). Kayıt tur sonunda.
- Boşluğu Doldur: kelime cümlede aynen (büyük/küçük harf fark etmez, harfle komşu olmadan, kesme işaretinden önce/sonra değil: `can't` içinde `can` sayılmaz) geçmeli; her geçtiği yer boşaltılır. Çeldirici: aynı `pos` ve seviyeden, kullanıcı kartı olmayan, cümlede görünmeyen, hepsi farklı üç kelime; üçü bulunamazsa kart girmez. Doğru: 0,35 sn yeşil, yanlış: seçilen amber + doğrusu yeşil, 1 sn sonra sıradaki (kırmızı yerine amber: uygulamada "asla kırmızı" kuralı, Eşleştir ile aynı). Cevaplanmayan sorular kaydedilmez.
- Oyna sekmesi: iki yeni kart (altı oyun kartı), ikisinde de "Sınırsız" etiketi. Bulmaca sonu önerisi sırası: Kelime Avı, Eşleştir, Cümle Kur, Boşluğu Doldur.
- Testler: `SentenceGamesTest` (uygunluk taraması tüm `cards.json` kartlarında: Cümle Kur ≥ 2100, Boşluğu Doldur ≥ 1700 kart kalmalı).
iOS (yukarıdakilerin aynısı, fark yok): kurallar KelimeCore'da `Games/SentenceGames.swift` (`SentenceTokens`, `SentenceGame`, `GapFill`, `GapFillGame`); kaynak adları `StreakSource` / `ReviewSource` `.sentence` / `.gapFill`; `game_result.game` aynı adlar; `FreeGame` sırası wordSearch, match, sentence, gapFill; `GamePool.cards(where:)` uygunluk süzgeci, `GamePool.best` oyun en iyisi (Boşluğu Doldur). iOS'ta Cümle Kur'da `shown(_:position:)` satırda 1. yerdeki kartı büyük harfle gösterir. Görünüm: `App/Games/SentenceGameViews.swift` (`SentenceView`, `GapFillView`), sonuç ekranı `GameResultView` (Cümle Kur'da cümle listesi). Testler: `SentenceGamesTests` (taramada Cümle Kur ≥ 2100, Boşluğu Doldur ≥ 1700), `FreeGameOrderTests`.

### 2026-11-14 · 1.2 §2–§3 Ters deneme (3 gün), arşivde haftada 2, ücretsiz oyunlar görünür · iOS [x] Android [x]
Kurallar `docs/V1_2_PLAN.md` §2 ve §3. Testler: plan "Test".
Android'de uygulanan ayrıntılar (iOS aynısını yapsın):
- Deneme: ilk açılışta başlar (uygulama güncelleyen mevcut kullanıcılar da ilk 1.2 açılışında 3 gün alır), 72 saat. En son görülen zaman saklanır, saat geri alınınca süre uzamaz. `isPro = satın alma || deneme`; ayrı `PURCHASED` kaydı. Paywall yalnızca satın almayla kapanır, deneme sırasında Profil'den açılabilir. İlerleme sıfırlaması denemeyi ve satın almayı silmez.
- `trial.started` ilk açılışta, `trial.ended` bitiş ilk fark edildiğinde (bir kez). Özet sayfası bitişten sonra bir kez, uygulama açıkken başka tam ekran sayfa yokken (`source: trialEnded`); satın alan görmez.
- Özet satırları (sıfırlar yazılmaz): "Arşivden N bulmaca", "Sana özel N bulmaca", "N kendi listen" (1'den çoksa), "Sınav planın %X" (sınav listesinde öğrenilen kelime oranı).
- Arşiv (ücretsiz): haftada 2 hak, pazartesi yenilenir. Bir bulmacayı açmak hakkı harcar; bu hafta açılmış ya da daha önce oynanmış (çözülmüş kelimesi olan) bulmaca hak harcamadan açılır. Hak bitince arşiv satırı `archive` paywall'ı açar. Arşiv satırı herkes için açık, alt yazı "Haftada 2 bulmaca · bu hafta N hakkın var".
- Kendi listeleri: ücretsizde ikinci ve sonraki liste salt okunur (kelime ekle/çıkar, ad değiştirme kapalı; "Pro ile düzenle"); silme açık, hiçbir şey silinmez. İçe aktarılan listeler etkilenmez.
- "Sınırsız" etiketi: Hızlı Tekrar, Kelime Avı, Eşleştir kartlarında; Günün Bulmacası'nda yok (günde bir tane, sınırsız değil).
- Bulmaca sonu: yalnızca Günün Bulmacası'nda "Devam et: <oyun>"; sıra Kelime Avı, Eşleştir, (yeni oyunlar); o gün oynanmamış ilk oyun önerilir, hepsi oynandıysa ilki.
- Paywall sıklığı incelemesi: Android'in `moment` kuralı iOS ile aynı (3 çalışma günü, en çok 2 teklif, 14 gün arayla, herhangi bir paywall'dan sonra 48 saat sessizlik, tur bitince, onboarding'de hiç). Fark yok. 27 gösterim kilitli satırlara dokunuştan geliyor (Oyna'da arşiv ve Sana Özel, Bugün'de sınav planı, Profil kartı, liste/paylaş/döndürme); artık arşivde kilit yok, deneme sırasında hiçbiri açılmaz.
- Testler: `FreeTrialTest` (deneme, saat geri alma, özet bir kez, kota, salt okunur liste, sıradaki oyun).
iOS (yukarıdakilerin aynısı): deneme durumu Keychain'de (`ReverseTrial`, `KeychainTrialStore`; yeniden yüklemede ve ilerleme sıfırlamasında silinmez, okunamazsa yeni deneme başlatmaz); `PurchaseManager.isPro = satın alma || deneme`; kota `settings` tablosunda (`ArchiveQuota`, `archive_week`/`archive_opened`, ilerleme sıfırlaması dokunmaz); salt okunur liste `UserLists.isReadOnly` (ilk kendi listesi açık, `.readOnly` hatası); özet `TrialSummary.lines`; sıradaki oyun `FreeGame.next`; `moment` kuralı `PaywallMomentRule`. Testler: `ReverseTrialTests`, `ArchiveQuotaTests` (kota, salt okunur liste, oyun sırası), `UsageSignalTests`. Dosyalar: `Models/ReverseTrial.swift`, `ArchiveQuota.swift`, `TrialSummary.swift`, `PaywallMomentRule.swift`, `App/Store/TrialSummaryView.swift`, `PurchaseManager.swift`, `MainTabView.swift`, `PuzzleArchiveView.swift`, `PuzzleCompletionView.swift`.

### 2026-11-14 · 1.2 §1 Ölçüm: paywall `source`, satın alma `kind` / `product` · iOS [x] Android [x]
Kurallar `docs/V1_2_PLAN.md` §1. Değerler iki platformda aynı yazılır.
Android: `PaywallSignals` (core), `trialEnded` tetikleyicisi enum'da hazır; `kind` RevenueCat `periodType == TRIAL`'dan, `product` Play taban plan ekisiz (`pro.yearly`). Test: `PaywallSignalsTest`.
iOS: `UsageSignal` (KelimeCore) kurar; `Usage.paywallShown` → `source`, `Usage.purchase` → `kind` (RevenueCat `periodType == .trial`) + `product` (store ürün kimliği); `trialEnded` tetikleyicisi hazır. Test: `UsageSignalTests`. Dosyalar: `Models/UsageSignal.swift`, `PaywallTrigger.swift`, `App/Settings/Analytics.swift`, `AppRouter.swift`, `PurchaseManager.swift`.

<!-- Yeni maddeler buraya, en yeni en üstte. Kapananlar docs/SYNC_ARCHIVE.md dosyasının başına taşınır. -->

### 2026-11-13 · RevenueCat yetki kimliği `kelime_widget_pro` · iOS [x] Android [x]
**Sorun:** iki uygulama da RevenueCat'te `pro` adlı yetkiyi arıyor; projedeki tek yetkinin kimliği
`kelime_widget_pro` ("Kelime Widget Pro"). Aynı platformdaki satın alma ürün kimliğinden yine
tanınıyordu, ama hesapla giriş yapınca diğer platformda alınan Pro yetkiden gelmiyordu.
- Android: `ProEntitlement.ENTITLEMENT = "kelime_widget_pro"` (`core/model/Pro.kt`).
- iOS: `App/Store/PurchaseManager.swift` `entitlement = "kelime_widget_pro"`.
- RevenueCat'te Play ürünleri (`pro.monthly:monthly`, `pro.yearly:yearly`, `pro.lifetime`) bu
  yetkiye ve `default` teklifinin `$rc_monthly` / `$rc_annual` / `$rc_lifetime` paketlerine bağlı.

### 2026-11-13 · Paywall: "ücretsiz" yerine "deneme" · iOS [x] Android [x]
Yıllık plandaki deneme metinlerinde "ücretsiz" kelimesi kalktı, yerine "deneme" geldi.
Metinler aynen:
- Plan notu: "7 gün deneme, sonra yıllık · ayda …" (eski: "7 gün ücretsiz, sonra yıllık")
- Buton: "7 gün denemeyi başlat" (eski: "7 gün ücretsiz dene")
- Yasal not: "7 gün deneme, sonra yılda …. Deneme bitmeden …" (eski: "7 gün ücretsiz, sonra …")

Dosyalar: iOS `App/Store/PaywallView.swift`, `App/Store/PaywallDesigns.swift`; Android
`ui/paywall/PaywallScreen.kt` (199, 201, 208. satırlar).
### 2026-11-13 · 1.1.0 yayın öncesi plan kontrolü · iOS [x] Android [x]
`docs/V1_1_PLAN.md` Android'de madde madde kontrol edildi. İki fark çıktı:
- **`share.card` parametresi:** iOS `kind` = paylaşım sayfasının başlığı ("Kartı paylaş",
  "Bulmaca sonucu", "Sonuç", "Haftalık özet", "Seri") gönderiyor; Android `type` = word/puzzle/…
  gönderiyordu. Android iOS'a uyduruldu (`kind`, aynı başlıklar). iOS'ta iş yok.
- **Hatırlatma metni (iOS'ta eksik):** plan §1 "seri risk altındaysa metni değişir: '12 günlük
  serin bu akşam bitiyor. 2 dakikalık bir tur yeter.'" diyor. Android böyle yapıyor ve o gün
  seri günü sayıldıysa hatırlatmayı hiç göndermiyor. iOS `Reminder.swift` sabit, her gün tekrar
  eden tek bir bildirim kuruyor ("Tekrar zamanı" / "Günde bir hatırlatma: …"); risk metni ve
  "çalıştıysan gelme" yok. iOS: 1.1.1'de ya da şimdi, planı uygula ya da planı değiştir.
- Android dosyası: `ui/word/ShareCard.kt`.

**Not (iOS):** hatırlatma plana uyduruldu. iOS bildirim anında kod çalıştıramadığı için
`Reminder.swift` artık tekrar eden tek bildirim yerine önümüzdeki 14 günün her biri için ayrı
bildirim kuruyor (`daily-reminder-YYYY-MM-DD`; 1.0'ın `daily-reminder` kaydı da siliniyor) ve
plan uygulama açıldığında, günün ilk çalışmasında, saat değişince yeniden kuruluyor. Kurallar
`KelimeCore/Learning/ReminderPlan.swift`: bugün çalışıldıysa bugün bildirim yok, yarın risk
metni; seri risk altındaysa bugün "Serin bu akşam bitiyor" / "N günlük serin bu akşam bitiyor.
2 dakikalık bir tur yeter."; diğer günler eski metin. Test: `ReminderPlanTests`. Android'de iş yok.

### 2026-11-11 · Kendini sına: soru ve cevap dönüşümlü · iOS [x] Android [x]
**Sorun:** Kendini sına görünümünde soru yalnızca dilimin ilk 30 dakikasında görünüyor, sonra
dilim bitene kadar cevap kalıyordu. 3 saatlik dilimde bu, sürenin 6'da 5'inde cevabın
görünmesi demek; kullanıcı neredeyse hiç soru görmüyordu.

**Yeni kural:** bir dilimin içinde soru ve cevap dönüşümlü gösterilir.
- 30 dakikalık döngü: **20 dakika soru, 10 dakika cevap**, sonra yine soru (aynı kelime).
- Dilim başından dakika olarak: soru 0, cevap 20, soru 30, cevap 50, soru 60… 3 saatlik
  dilimde 6 döngü, 1 saatlikte 2, 30 dakikalıkta 1.
- Zaman çizelgesi çok büyümesin diye yalnızca 24 saat içinde başlayan dilimler döngülü kurulur;
  daha sonraki dilimlerde tek soru (0) ve tek cevap (20) olur.
- Eski sabitler (`maxRevealDelay` 30 dk, dilimin yarısı) kalktı. Yeni sabitler:
  `selfTestQuestion` 20 dk, `selfTestAnswer` 10 dk, `selfTestCycleHorizon` 24 saat.
- Android'de `core/widgets/WidgetTimeline.kt` içindeki `revealDelay` aynı şekilde değişir;
  kilit ekranı duvar kâğıdı da aynı anlarda yenilenmelidir.

**Test:** `selfTestCyclesQuestionAndAnswerInsideASlot`: ilk dilimde 12 kayıt, dakikalar
0, 20, 30, 50, …, 170; dilim başından 95 dakika sonra görünen kayıt soru; bir günden uzak
dilimde yalnızca soru + cevap; 30 dakikalık dilimde soru 0, cevap 20.

**Not (Android):** kilit ekranı duvar kâğıdı artık evreye göre çizilir: soru evresinde anlam +
`k _ _ _` kalıbı + küçük "Önceki: …" satırı, cevap evresinde kalıbın yerinde kelimenin kendisi.
Yenileme zamanı bir sonraki dilim ya da dilim içindeki bir sonraki soru/cevap değişimidir
(`WidgetTimelineBuilder.nextSelfTestChange`).


### 2026-11-05 · Android paywall ve bulmaca sonu iOS ile aynı · iOS [x] Android [x]
iOS'ta zaten böyleydi.
- **Paywall:** gece gökyüzü zemin (yıldızlar, ay), ✦ parıltı, "KİLİT KELİME PRO", başlık ve neden
  metni; altı özellik iki sütun kutucuk (açılma nedeni önde ve mavi); planlar alt alta satır
  (Aylık "Her ay yenilenir, istediğin zaman iptal et", Yıllık "7 gün ücretsiz, sonra yıllık · ayda …"
  ya da "Yıllık yenilenir", rozet "%N tasarruf" / "En avantajlı", Ömür boyu "Tek seferlik ödeme,
  abonelik yok"); "Fiyatlar yüklenemedi · Tekrar dene"; altta düğme, iki satır yasal metin (mağazaya
  göre), Geri yükle · Koşullar · Gizlilik; sağ üstte buzlu ✕. Bekleyen ödeme: "Satın alma onay bekliyor".
- **Bulmaca sonu:** "BULMACA TAMAM", "6 kelime,\n4 dakika." (serif 52), süre / ipucu, "Widget'ına
  eklenen kelimeler" amber baloncuklar, spoilersız ızgara, "Sonucu paylaş", "Yeniden çöz" · "Kapat",
  günlükte "Yarın yeni bulmaca seni bekliyor."
- Android dosyaları: `ui/paywall/PaywallScreen.kt`, `ui/puzzle/CrosswordScreen.kt`.

### 2026-11-05 · Android Kelimelerim satırları, Listeler ve liste sayfası iOS ile aynı · iOS [x] Android [x]
iOS'ta zaten böyleydi.
- **Kelime satırı:** serif 22 kelime, altında anlam; sağda durum ve seviye çipi; 66 pt, 20 pt içeriden
  ince çizgi. Boş liste: küçük halka, ortalı metin, "Hızlı Tekrar" (Favoriler hariç).
- **Listeler:** KENDİ LİSTELERİM (kartlar: serif başlık + ok, "N / M kelime öğrenildi" ya da
  "Henüz kelime yok", ilerleme, "Widget'ta" anahtarı; kesik çizgili "İlk listeni oluştur" / "Yeni
  liste", Pro etiketi), KURS (kurs kartı, not satırı, bölümler listesi; şu anki bölüm mavi
  çerçeveli), SINAV LİSTELERİ iki sütun ("Bu listeyi bitirdin 🎉", "Yakında"). Silme onayı iOS
  metinleriyle; Android'de listeye uzun basınca açılır (iOS'ta sola kaydırma).
- **Liste sayfası:** serif 34 başlık, "N kelime · widget'ta" ya da boş liste metni, "Kelime ekle"
  ana düğmesi, kelime satırları (sola kaydır: "Listeden çıkar"), alt not. Menü sırası: Paylaşım,
  Dosya olarak gönder, Adını değiştir, Listeyi sil.
- Android dosyaları: `ui/words/WordsScreen.kt`, `ui/lists/UserListScreen.kt`, `ui/course/CourseScreens.kt`.

### 2026-11-05 · Android Hızlı Tekrar, Oyna ve Arşiv iOS ile aynı · iOS [x] Android [x]
iOS'ta zaten böyleydi.
- **Hızlı Tekrar:** üst çubuk ✕ · ilerleme · "3/10"; soru: üst yazı + 30 pt anlam (tür yazmaz).
  Seçenekler 60 pt, serif 24, cevaptan sonra doğru yeşil ✓, seçilen yanlış amber, diğerleri
  soluk; altta "Bilmiyorum". Yazma: cümle, harf kutuları (ilk harf verili, imleç kutusu mavi,
  cevaptan sonra yeşil/amber; yanlışta doğru harfler), klavyenin üstünde "Bilmiyorum" (çerçeveli) ve
  "Kontrol et". Cevap paneli alttan: "Doğru" / "Doğru cevap: …", "wom[e]n → woman" gösterimi ya
  da "Seçtiğin: …" (üstü çizili), örnek cümle, "Bu kelimeyi widget'ında daha sık göreceksin",
  koyu "Devam". Özet: "TUR BİTTİ", büyük skor "/ 10", Öğrenildi / Zorlanılan baloncukları,
  "Bitti" ve "Bir tur daha". Soru yoksa ekran kapanır.
- **Oyna:** Günün Bulmacası alt yazısı bulmaca yokken "İpuçları Türkçe"; Pro satırları başlık
  üstte, açıklama altta.
- **Arşiv:** son 30 günün günlük bulmacası: tarih, "B1 · 3/6 kelime", bittiyse ✓.
- Android dosyaları: `ui/review/QuickReviewScreen.kt`, `ui/play/PlayScreen.kt`.

### 2026-11-05 · Android Kelime Avı ve Eşleştir ekranları iOS ile aynı · iOS [x] Android [x]
iOS'ta zaten böyleydi; Android'de çerçeve, ipucu ve sonuç ekranı farklıydı.
- **Çerçeve:** üstte ✕, ortada oyun adı, sağda süre (Kelime Avı "0:42") ya da kalan saniye
  (Eşleştir, son 10'da amber).
- **Kelime Avı:** "N / M kelime", ızgara, iki sütun ipucu (anlam; altında "N harf" ya da
  bulununca kelime yeşil, anlam üstü çizili), altta "İlk harfi göster" (sıradaki bulunmamış
  kelimeye). Üç harften kısa seçim cevap sayılmaz; ipucu dairesi açık amber zemin.
- **Eşleştir:** giriş ekranı "60 saniye", açıklama, "En iyi skorun: N" (yeşil), Başla; oyunda
  "N eşleşme"; iki taraftan da önce dokunulabilir.
- **Sonuç (ortak):** "KELİME AVI TAMAM" / "YENİ REKOR!" / "SÜRE DOLDU", büyük başlık ("6 kelime",
  "12 eşleşme"), iki değer (süre, ipucu / en iyi, zorlandığın), kelime baloncukları ("Bu turun
  kelimeleri" / "Widget'ında daha sık görünecek"), "Sonucu paylaş", "Bir tur daha" · "Kapat".
- Yetersiz kelime: "Yeterli kelime yok" / "Widget'ında açık bir liste ya da kurs olmalı."
- Android dosyası: `ui/games/GameScreens.kt`.

### 2026-11-05 · Android seri sayfası, haftalık özet, Bugün ve paylaşım kartları iOS ile aynı · iOS [x] Android [x]
iOS'ta zaten böyleydi; Android'de metin ve düzen farklıydı.
- **Bugün:** seri rozeti kilit simgesi + "N gün" (amber: bugün açık), seri ya da en uzun seri
  varsa görünür. Pazartesi kartı "Geçen haftan hazır · N kelime öğrendin · N kelime kilit
  ekranında". Şu anki bölüm kartı: başlık yanında ok, hedef 2 satır, "N/N kart öğrenildi";
  yarısı öğrenilince "Hikâye oku: …"; sonraki seviye düğmesi ana düğme. Kahraman kelime tek satır.
- **Seri sayfası:** büyük sayı, "günlük seri" (0 ise "Bugün bir tur yap, serin başlasın."), alt
  satır (risk / en uzun / "Bu senin en uzun serin."), 5 haftalık takvim kartı (30 dp nokta,
  bugün mavi halka, koruyucu kesik çizgi), üç kural satırı, "Serini paylaş".
- **Haftalık özet ("Geçen hafta"):** tarih aralığı, büyük sayı + "kelime öğrendin", 2×2 kutu
  (kilit ekranında göründü, seri, Hızlı Tekrar doğruluğu, kelimede zorlandın), haftanın kelimesi
  ("Önce zorlandın, sonunda öğrendin."), "Haftanı paylaş".
- **Paylaşım kartları:** iOS `ShareFrame` ölçüleri (360×640 pt, 3×; 36 pt kenar), sola yaslı;
  alt satır "Kilit Kelime · Kilit ekranında İngilizce". Seri (takvimli), Geçen haftam, Bulmaca
  (N kelime, süre · ipucu, ızgara: yardımlı kelimeler amber), Oyun (başlık, tarih, sonuç, ilk 6
  kelime), Kelime kartı. Mavi zemin `#21386B`, Koyu `#12110F`, Açık `#FBF9F5`.
- Android dosyaları: `ui/today/TodayScreen.kt`, `ui/today/StreakScreens.kt`, `ui/word/ShareCard.kt`,
  `ui/share/ShareSheet.kt`; `core/games/Games.kt` (`firstTryCards`, `missedCards`).

### 2026-11-05 · Kelimelerim üst kısmı iOS düzeninde · iOS [x] Android [x]
iOS'ta zaten böyleydi; Android'de sıra ve görünüm farklıydı.
- Sıra: "Bu hafta N öğrenildi · şu an N zorlanılan" satırı (yeşil / amber kalın), arama kutusu,
  yanında 44 pt kare Sırala (ve yalnızca Tümü'nde Filtrele, filtre açıkken mavi) düğmesi, altında
  bütün genişliği kaplayan Zorlanılan / Öğrenildi / Favoriler / Tümü seçici.
- Filtreler yalnızca Tümü'nde uygulanır.
- Android dosyası: `ui/words/WordsScreen.kt`.

### 2026-11-05 · Android Profil iOS ile aynı; uygulama ikonu · iOS [x] Android [x]
iOS'ta zaten böyleydi; Android geride kalmıştı. Bundan sonra Profil iki tarafta aynı ilerler.
- **Sıra:** HESAP (profil, Listelerim eşitleme, Çıkış yap, Hesabı sil), Pro kartı / ÜYELİK,
  SEVİYE VE SINAV (Seviye; Sınav geri sayımı anahtarı; açıkken Sınav ve Sınav tarihi), WIDGET
  (Değişim sıklığı, Kilit ekranı görünümü, Gösterilecekler, Widget nasıl eklenir?), HATIRLATMA VE
  TELAFFUZ (Günlük hatırlatma 20:30 varsayılan, Saat, Ses ve hız 0,8/0,9/1,0× ve "reluctant"
  dinletir), BAŞTAN BAŞLA, UYGULAMA (Uygulama ikonu, Öneri gönder, Gizlilik politikası,
  Kullanım koşulları, Satın alımları geri yükle), GELİŞTİRİCİ (yalnızca debug), alt bilgi.
- **Uygulama ikonu:** Krem, Mavi, Turuncu (iOS `AppIcon`, `AppIcon-Blue`, `AppIcon-Orange` ile
  aynı renkler). Android'de üç launcher `activity-alias`'ı; biri açık.
- **Geliştirici:** Android'de kaldırıldı (bkz. Bilinçli farklar).
- Android'e özgü: WIDGET bölümünde "Kilit ekranı kelimesi" (duvar kâğıdı / bildirim) satırı.
- Android dosyaları: `ui/profile/ProfileScreen.kt`, `ui/profile/AppIcon.kt`,
  `AndroidManifest.xml`, `tools/make_android_icon.py`.

### 2026-11-05 · Profil'de sabit Pro girişi · iOS [x] Android [x]
App Review 1.0'ı 2.1(b) ile durdurdu: inceleyen kişi uygulama içi satın almaları bulamadı,
çünkü Pro ekranı yalnızca kilitli bir özelliğe dokununca açılıyordu. Artık her zaman bulunan
bir giriş var. Google Play incelemesi için de aynısı gerekli.
- **Pro değilse:** Profil'de hesap kartının hemen altında açık mavi bir kart.
  - Solda mavi kutuda ✦ simgesi.
  - Başlık: "Kilit Kelime Pro".
  - Alt yazı: "Sınırsız liste, sınav planı, sana özel bulmaca ve daha fazlası".
  - Sağda ok. Dokununca paywall `base` tetikleyicisiyle açılır.
- **Pro ise:** "ÜYELİK" bölümü.
  - "Kilit Kelime Pro" satırı, sağında yeşil onay ve plan adı.
  - "Aboneliği yönet" satırı: iOS'ta `https://apps.apple.com/account/subscriptions`, Android'de
    Play abonelik sayfası (`https://play.google.com/store/account/subscriptions`).
- iOS dosyası: `App/Settings/SettingsView.swift` (`proSection`).
- Android dosyası: `ui/profile/ProfileScreen.kt`. Plan adı iOS'taki gibi "Pro".


### 2026-11-04 · İnceleme düzeltmeleri · iOS [x] Android [x]
Kod incelemesinde bulunan hatalar. Android'de aynı kod yolu varsa aynı düzeltme yapılmalı.
- **Kelime Avı seçimi:** "yanlış" durumu ile hata titreşimi ayrı değişkenlerde tutuluyor.
  - Yanlış seçim 0,35 sn amber kalır, sonra temizlenir. Bu süre içinde yeni bir sürükleme
    başladıysa yalnızca yanlış olan temizlenir.
  - Doğru seçim hemen temizlenir.
  - Önceden tek bir değişken açılıp kapanıyordu. Bu yüzden bir yanlıştan sonra seçim hep amber
    kalıyor ve bulunan kelimenin üstünde seçim izi duruyordu.
- **Kelime Avı dolgu harfleri:** dolgu harfleri A–Z'nin 26 harfinin tamamından seçilir.
  Q, W, X eksikti; bu harfleri içeren kelime tek başına göze batıyordu.
- **En uzun seri:** kullanıcının kendi planıyla hesaplanır (ücretsizde haftada 1 koruyucu).
  Önceden herkes için 2 koruyucuyla hesaplanıyordu. Bir güne ikinci kaynak eklenmesi seriyi
  uzatamaz, o yüzden o durumda en uzun seri yeniden hesaplanmaz.
  - Test: `longestStreakUsesTheFreePlanFreezes` (Pzt, Çrş, Cum çalışıldı → en uzun 2).
- **Eşleştir:** her eşleşmenin 0,42 sn'lik bekleme sayacı yalnızca kendi eşleşmesini uygular.
  Önceden ikinci bir eşleşme hızlı gelince ilkinin sayacı onu erken uyguluyordu.
- **Bildirim kartı ve Pro teklifi:**
  - Yalnızca tur ekranı açıkken "sorulacak" diye işaretlenir. Tur kapandıktan sonra
    işaretlenip alakasız bir sonraki turda çıkmaz.
  - Başka bir sayfa açıksa (haftalık özet, paywall) gösterilmez ve bir sonraki tura kalır.
    Önceden reddediliyor ama gösterilmiş sayılıyordu.
- **`recordStudy`:** seri durumu yalnızca günün ilk çalışmasında yeniden okunur. Bulmacada her
  kelimede gereksiz hesap yapılmıyor.
- **v7 taşıma (iOS'a özel):** bir güne ait bütün kaynaklar `group_concat` ile saklanır.
- Android: dolgu harfleri 26 harf (`core/games/Games.kt`); `longestStreakUsesTheFreePlanFreezes`
  `StreakTest`'e taşındı (Android en uzun seriyi zaten kullanıcının planıyla hesaplıyordu); Eşleştir
  her doğru eşleşmeye bir sayaç numarası verir, 0,42 sn sonra yalnızca kendi numarası hâlâ
  geçerliyse uygular (aynı yerlere gelen yeni bir eşleşmeyi erken uygulamaz); `AppModel.studied`
  yalnızca tur ekranı açıkken (`roundOpen`) işaretler ve günün ilk çalışması değilse seri
  durumunu okumaz; `MainScaffold` 0,6 sn sonra başka bir tam ekran sayfa açıksa göstermez,
  işaret bir sonraki tura kalır. Kelime Avı'nda yanlış seçim zaten ayrı değişkendeydi
  (`miss`, 0,35 sn amber; doğru seçim hemen temizleniyor); değişiklik gerekmedi.

### 2026-11-03 · Pro teklifi uygulama sevildikten sonra · iOS [x] Android [x]
- **Kendiliğinden açılan tek Pro ekranı bu.** Onboarding sonunda paywall yok. Kilitli bir
  özelliğe dokununca açılan paywall'lar aynen kalır.
- **Şartların hepsi gerekir:**
  - Pro değil.
  - `streak_day` tablosunda en az **3 farklı gün** var.
  - Bu teklif en çok **2 kez** gösterilmiş ve son teklifin üstünden **14 gün** geçmiş.
  - Herhangi bir paywall'un açılmasının üstünden **48 saat** geçmiş.
- **Ne zaman açılır:** seri günü sayıldığında (`recordStudy`) şartlar tutuyorsa "teklif
  edilecek" diye işaretlenir. Tam ekran tur kapanınca 0,6 sn sonra paywall açılır.
- **Bildirim kartıyla çakışmaz:** aynı turda bildirim kartı da bekliyorsa önce o gösterilir;
  Pro teklifi bir sonraki iyi ana kalır. Bir turdan sonra en çok bir soru çıkar.
- **Yeni tetikleyici `moment`:**
  - Başlık: "Güzel gidiyorsun".
  - Alt yazı: "Birkaç gündür buradasın. Ücretsiz olan her şey öyle kalır; Pro daha fazlasını
    açar."
  - Öne çıkan özellik yok; liste sırası `base` ile aynı.
- **Sinyal:** `paywall.moment`.
- iOS dosyaları: `App/Store/PaywallMoment.swift`, `App/MainTabView.swift`, `App/AppModel.swift`,
  `App/AppRouter.swift`, `PaywallTrigger.swift` (core).
- Android dosyaları: `core/model/Pro.kt` (`PaywallTrigger.MOMENT`, `PaywallMoment` kuralları,
  `PaywallMomentTest`), `data/PaywallMomentStore.kt` (sayaçlar `LockPrefs`'te), `data/AppModel.kt`
  (`studied`), `ui/Navigation.kt` (tur kapanınca 0,6 sn; her `showPaywall` saati kaydeder),
  `ui/paywall/PaywallScreen.kt`.


### 2026-11-02 · Bildirim izni ilk iyi andan sonra soruluyor · iOS [x] Android [x]
- **Onboarding üç adım** oldu: karşılama, seviye, widget. Hatırlatma adımı kaldırıldı. Widget
  adımındaki "Sonra" ve "Ekledim" onboarding'i bitirir.
- **İyi an:** bir Hızlı Tekrar turunu bitirmek, bulmacada bir kelime çözmek ya da bir oyunu
  bitirmek. Yani seri gününün sayıldığı her yer (`recordStudy`).
- **Soru şu şartlarda sorulur:**
  - Sistem izni hiç sorulmamış (iOS `notDetermined`; Android 13+ `POST_NOTIFICATIONS`
    verilmemiş ve kalıcı reddedilmemiş).
  - Kartımız en çok 2 kez gösterilmiş ve son gösterimin üstünden en az 3 gün geçmiş.
  - Bu durumda "sorulacak" diye işaretlenir.
- **Soru tam ekran tur kapanınca gelir.** Tur ekranı (tekrar, bulmaca, oyun) kapandıktan
  0,6 sn sonra alttan bir kart açılır:
  - Zil simgesi.
  - Başlık "Güzel bir tur oldu".
  - Metin "Yarın da aynı saatte 2 dakikalık bir tur hatırlatalım mı? Günde bir bildirim,
    başka bir şey yok."
  - Saat seçici (varsayılan 20:30).
  - **Hatırlat** düğmesi: sistem izni ancak bu düğmeyle istenir. İzin gelirse hatırlatma o
    saate kurulur ve ayar kaydedilir.
  - **Şimdi değil** düğmesi.
- **Sinyal:** `reminder.ask` ile `result` = `granted` / `denied` / `later`.
- **Oyunların bitişi de iyi an sayılıyor.** Kelime Avı ve Eşleştir bitince de `recordStudy`
  çağrılıyor. Önceden çağrılmıyordu, bu yüzden oyunlar `streak.day` göndermiyordu.
- iOS dosyaları: `App/Notifications/ReminderAsk.swift`, `App/Onboarding/OnboardingView.swift`,
  `App/MainTabView.swift`, `App/AppModel.swift`.
- Android dosyaları: `notifications/ReminderAsk.kt` (kural + kart), `ui/onboarding/Onboarding.kt`,
  `ui/Navigation.kt` (tur kapanınca 0,6 sn), `data/AppModel.kt` (`studied`), `data/LockPrefs.kt`.
  Android "hiç sorulmadı" bilgisini vermediği için uygulama izni istediğini kendisi saklar; daha önce
  istenmiş ve gerekçe gösterilmiyorsa kalıcı reddedilmiş sayılır. Android 12 ve altında sistem izni
  yok: hatırlatma kurulmamışsa kart çıkar, Hatırlat doğrudan kurar.

### 2026-11-02 · Kelime Avı: 10×10 tabla, kelimeler şeritle işaretlenir · iOS [x] Android [x]
- Izgara **10×10**; dar ekranda (iOS 380 pt, Android 360 dp altı) **9×9**. Kelime uzunluğu
  3 ile (boyut − 1) harf arası, yani 9 ya da 8 harfe kadar. Kelime sayısı 6.
- Görünüm sadeleşti:
  - Harfler artık tek tek kutularda değil, tek beyaz kart üzerinde duruyor (köşe 20, ince
    çerçeve, 8'lik iç boşluk).
  - Bulunan kelime harflerin altında yuvarlak uçlu bir şeritle gösteriliyor: yeşil, %32
    opaklık, kalınlık hücrenin %80'i. Harfleri koyu yeşil ve kalın.
  - Sürüklerken seçim aynı şekilde mavi şerit (%35); yanlışta kısa süre amber.
  - İpucu, ilk harfin altında amber bir daire.
  - Şeritler 0,25 sn'de belirir.
- Android'de Canvas'ta `drawLine(cap = StrokeCap.Round)` ile aynısı yapılır.
- Android: `WordHunt.SIZE = 10`, `SMALL_SIZE = 9`, `maxLength(size) = size − 1`; sürüklenen çizgi
  iOS'taki gibi kelimeyi her iki yönde de heceliyorsa sayılır (`WordHunt.spelled`). Görünüm
  `GameScreens.kt` › `Board` (Canvas `drawLine`, `StrokeCap.Round`). Test: `GamesTest`.

### 2026-11-02 · Eşleştir: doğru ve yanlış belirgin · iOS [x] Android [x]
- **Doğru çift:**
  - İki kart da yeşil olur (zemin yeşil, 2'lik yeşil çerçeve, yazı koyu yeşil).
  - Yazının önüne ✓ gelir ve kart %5 büyür (yaylanarak).
  - **0,42 sn** öyle kalır, sonra kaybolur ve tahta güncellenir.
  - Bu sırada başka bir karta dokunulursa beklemeden güncellenir. Yeşil kartlara dokunmak hiçbir
    şey yapmaz.
- **Yanlış çift:**
  - İki kart da amber olur (zemin amber, 2'lik amber çerçeve, yazı koyu amber) ve önüne ✕
    gelir.
  - İkisi birlikte iki kez sağa sola sallanır: 7 pt, 0,4 sn.
  - 0,65 sn sonra normale döner. Hata titreşimi verilir.
- Süre dolarken bekleyen eşleşme varsa önce o sayılır.
- Android: `MatchGame.isMatch` doğru çifti oynamadan sınar; ekran 0,42 sn sonra (ya da sonraki
  dokunuşta, ya da süre bitince) `pair` ile işler. Titreşim: doğruda `Confirm`, yanlışta `Reject`.

### 2026-11-02 · Oyunlar Bugün'den çıktı, Oyna'da 4 eşit kart · iOS [x] Android [x]
- **Bugün:** Hızlı Tekrar ve Günün Bulmacası kartları kaldırıldı; Bugün'de hiçbir oyun yok.
  Kalanlar: seri rozeti, haftalık özet kartı, widget'taki kelime, kaynak satırı, bölüm kartı,
  sınav planı, hafta istatistikleri.
- **Oyna:** üstte 2×2 ızgarada dört oyun aynı boyda kart olarak durur. Her kartta 44'lük mavi
  kutuda simge, başlık (serif, 23) ve en çok iki satır alt yazı var; kartın en az yüksekliği 150.
  - Hızlı Tekrar (şimşek): zorlanılan kelime varsa "N zorlandığın kelime seni bekliyor" (amber,
    kalın), yoksa "10 kelime · 2 dakika".
  - Günün Bulmacası (küçük bulmaca ızgarası, çözülmemiş hücreler mavi): "x/y kelime çözüldü" ya
    da "Tamamlandı · yarın yenisi".
  - Kelime Avı: "Anlamından bul".
  - Eşleştir: "60 saniye", en iyi skor varsa "60 saniye · en iyi N".
- Altında tek kartta iki satır (Pro): "Bulmaca arşivi · Geçmiş günlerin bulmacaları" ve "Sana Özel
  Bulmaca · Zorlandığın ve öğrendiğin kelimelerden". Pro değilse sağda PRO rozeti, değilse ok.
- iOS: `App/MainTabView.swift` (PlayView, PlayData), `App/Today/TodayView.swift`.
- Android: `ui/play/PlayScreen.kt` (`PlayData`, `GameCard`), `ui/today/TodayScreen.kt`.

### 2026-11-02 · Profil sekmesi simgesi açılışta değişmiyor · iOS [x] Android [x]
Profil sunucudan gelene kadar sekmede düz kişi simgesi görünüp sonra avatara dönüyordu. Profil
artık cihazda da saklanıyor ve açılışta hemen o gösteriliyor. Çevrimdışıyken ya da oturum
yenilenirken saklanan profil silinmiyor; yalnızca çıkış yapınca siliniyor. Android'de sekme ya
da üst çubukta avatar varsa aynısı (DataStore'da profil).
Android: `AccountManager` profili DataStore'da (`account` / `profile`) saklar; açılışta onu
gösterir; çevrimdışı ve oturum yenilemede tutar, yalnızca çıkışta (`isSignOut`) siler.

### 2026-11-02 · Haftalık özet kutuları eşit boyda · iOS [x] Android [x]
Özetteki 2×2 istatistik kutuları aynı satırda aynı yükseklikte; uzun etiket ("kelime kilit
ekranında göründü") komşusunu kısa bırakmıyor.
Android: `WeeklyScreen` satırları `IntrinsicSize.Min`, kutular `fillMaxHeight`; etiket iOS ile
aynı: "kelime kilit ekranında göründü".

### 2026-11-02 · Sürüm numaraları eşit · iOS [x] Android [x]
Android ilk sürümü 1.0 değil **1.1.0** olarak çıkar: `versionName = "1.1.0"`, `versionCode = 1`
kalır. `docs/ANDROID_NOTES.md`, `docs/ANDROID_PLAY.md` ve planda "Android 1.0" geçen yerler
1.1.0 olur.

### 2026-11-02 · Bugün'deki hafta noktaları seri günlerini gösterir · iOS [x] Android [x]
Bugün ekranındaki 7 noktalı hafta satırı "o gün herhangi bir cevap verildi mi"yi değil, seri
gününü (`streak_day`) gösterir; seri rozetiyle çelişmesin. Koruyucuyla kurtarılan gün boş
görünür (kesik çizgi yalnızca seri sayfasında). iOS: `StatsQueries` hafta noktaları
`streak_day`'den okur. Android: `StatsQueries.week` noktaları `Streak.studiedDays`'ten okur
(`QueriesTest.weekStatsCountThisWeekOnly`).

### 2026-11-02 · Ölçüm sinyalleri iki tarafta aynı · iOS [x] Android [x]
- `streak.day` günde **bir kez**, o gün ilk sayıldığında gider; parametre `source` = `quickReview`,
  `puzzle`, `wordSearch`, `match`. Android `streak_day.source` değerinde `wordHunt` yerine
  `wordSearch` kullanır (yayımlanmadığı için veri taşıması gerekmez).
- `streak.freezeUsed`: kayıttan sonra koruyucuyla kurtarılan gün sayısı arttıysa.
- `weekly.shared`: haftalık özetteki Paylaş düğmesine basılınca.
- iOS'a eklenenler: `streak.freezeUsed`, `weekly.shared`, `control.quickReview` (Kontrol Merkezi
  düğmesi `kelime://review?from=control` açar). Android'deki `tile.quickReview` ve
  `wallpaper.enabled` bunların karşılığı.
- Not (Android): `AppModel.studied(reason, source)` `streak.day`'i `source` ile gönderir;
  `weekly.shared` haftalık özetteki Paylaş'a basılınca gider; `share.card` (`type`) paylaşım
  yapılınca. `GamesTest` `streak_day.source = 'wordSearch'` kontrol eder.

### 2026-11-02 · Seri: koruyucu takvim sırasıyla harcanır · iOS [x] Android [x]
Android'in kuralı esas alındı (Streak.kt / StreakTest). Not: iOS'ta iki fark vardı, düzeltildi.
- Günler eskiden yeniye yürünür; bir haftanın koruyucusu o haftanın **ilk** boşluğuna gider.
  Pzt çalışıldı, Salı boş, Çrş çalışıldı, Prş boş, Cuma çalışıldı → ücretsizde seri 1 (Perşembe
  bozar), Pro'da 3.
- Dün boş ve bugün henüz çalışılmadıysa dün koruyucuyla kurtarılır: seri sıfır değil, risk
  altında görünür.
- Tek boş gün kurtarılabilir; arka arkaya iki boş gün seriyi bitirir. Koruyucu her pazartesi
  yenilenir (haftada 1, Pro'da 2).
- Testler: `yesterdayMissedIsFrozenWhileTodayIsOpen`, `freezesRenewEveryMonday`,
  `oneMissedDayIsFrozenOncePerWeek` (iOS `V11Tests`), Android `StreakTest`.

### 2026-11-02 · Eşleştir: boşalan yerler üçer üçer dolar · iOS [x] Android [x]
**Hata (iOS build 29):** Eşleşen çiftin yerine hemen yeni kart geliyordu ve iki yeni kart çoğu
zaman birbirinin eşiydi. Aynı iki satıra (ör. Türkçe 2, İngilizce 4) basarak sürekli doğru
yapılabiliyordu. Android'deki "doğru çift kaybolur, yerine yenisi gelir" davranışı da bu yüzden
değişir.

**Yeni davranış:**
1. Solda 5 İngilizce, sağda 5 Türkçe yer. Başta iki sütun ayrı karıştırılır ve **hiçbir kelimenin
   iki yarısı aynı satırda olmaz**.
2. Doğru çift yavaşça kaybolur ve yerleri **boş kalır**.
3. Her tarafta **3 yer** boşalınca (`refillAt = 3`) sıradaki 3 kelime aynı anda gelir:
   İngilizceleri soldaki boş yerlere, Türkçeleri sağdaki boş yerlere rastgele. Yine hiçbir yeni
   kelimenin iki yarısı aynı satıra düşmez (en çok 20 kez yeniden karıştır).
4. Tahta tamamen boşalırsa da doldurulur. Kuyrukta boş yerden az kart varsa kalan kadar gelir.
   Kuyruk bitince doldurma olmaz; tur, tahta boşalınca ya da süre dolunca biter.
5. Eş anlamlı eşleşme (iki farklı kart, aynı Türkçe anlam): eşleşen İngilizce ve Türkçe kart
   gider. İki kartın kalan yarıları da aynı anlamı taşıdığı için birbiriyle eşleşir; ek kayıt
   gerekmez.
6. Rastgelelik tohumlu üreteçten gelir; testler deterministik olur.
7. Başlangıç ekranı metni: "İngilizce kelimeyi Türkçe anlamıyla eşleştir. Doğru çift gider; üç
   çift gidince yenileri gelir."

**Animasyon:** Eşleşen kart 0,3 sn'de kaybolur (ease-out). Yeni kart 0,25 sn bekleyip 0,45 sn'de
belirir (ease-in). Yerlerin yüksekliği sabittir (68), boş yer boş görünür. Compose:
`AnimatedVisibility`/`AnimatedContent`, anahtar karo kimliği (`cardId + "-en"` / `"-tr"`),
`fadeOut(tween(300))`, `fadeIn(tween(450, delayMillis = 250))`.

**Değişmeyen:** 60 sn tur, puan = eşleşme sayısı, yanlış çift iki kartı sallar ve İngilizce
kelimeyi bir kez zorlanılana yazar, ilk denemede eşleşen doğru sayılır, en iyi skor saklanır.

**Testler:**
- `noPairStartsOnTheSameRow`: 200 tohum, 10 kart; hiçbir satırda bir kartın iki yarısı yok.
- `matchedSlotsRefillInBatches`: 50 tohum, 30 kart, hep görünen bir çifti eşleştir. Her
  eşleşmeden sonra (son tur hariç) her tarafta 3'ten az boş yer var; yeni gelen hiçbir kart iki
  yarısıyla aynı satırda değil; tur 30 puan ve boş tahtayla biter.
- `matchGameScoresAndMisses`: önce yanlış sonra doğru; firstTry ve missed listeleri.

**iOS dosyaları:** `Packages/KelimeCore/Sources/KelimeCore/Games/MatchGame.swift`,
`App/Games/GameViews.swift` (MatchView).

**Android dosyaları:** `android/core/.../games/Games.kt` (`MatchGame`, `REFILL_AT = 3`),
`android/app/.../ui/games/GameScreens.kt` (`MatchSlot`). Testler `GamesTest`: üçü de taşındı.
