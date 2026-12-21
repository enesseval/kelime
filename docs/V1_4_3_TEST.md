# 1.4.3 cihaz testi

Her madde iPhone (TestFlight) ve Android (Internal testing) için ayrı işaretlenir: `iOS [ ] Android [ ]`.
Yeni kurulum gereken maddeler için uygulamayı silip yeniden kur. Kampanya maddeleri için lead
RevenueCat'te test metadata'sını açar (testten sonra kapatır).

## Kullanıcı notları (iPhone TestFlight 1.4.3 (54), 22.12) ve kararlar

1. A-2: YDS seçince "Sınavın ne zaman?" sormaya gerek yok → YDS'de bilgi satırı (plan §4.1, 22.12).
2. Yılbaşı şeridinde "İncele" düğmesi yarıda kalmış; × daha sağ üstte; düğme tam genişlikte (§7.3).
3. Yanlışlarım ile zorlanılan kelimeler ikilemesi, "yanlış" sözü suçlayıcı → **birleştirildi: "Zorlandığın kelimeler"** (karar 22.12, §6).
4. Davet: kod girildi, iki cihazda da Pro açılmadı. Sunucu testi (lead, 22.12): davet kaydediliyor ama
   `granted:false` → Supabase'deki `REVENUECAT_SECRET_KEY` eksik ya da yanlış tür. Bekleme metni
   "Pro'n birazdan açılacak" yerine **"Kodun kaydedildi. Pro üyeliğin birkaç dakika içinde hesabına
   tanımlanacak."** (§3).
5. F-18: × sonrası 3. gün yine çıkıyor → kural netleşti: kapatıldığı gün + 3 gün görünmez, 4. gün döner (§7.3).
6. F-19: eski fiyat çizili değil → **beklenen**: mağaza fiyatı henüz 599,99 (indirim yok), indirim
   yokken üstü çizili fiyat gizleniyor. Fiyatlar 1.4.3 onayında girilince çizili görünecek.
7. D-11..13 iOS'ta görünmedi → büyük olasılıkla kurulumdan sonraki 2 gün kuralı; otomatik testte zorlanarak denenecek.
8. G-23: YDS planı sayfası çirkin ve tam ekran → **alttan yarım sayfa, özenli tasarım** (karar 22.12, §8.3).
9. iOS testleri tek tek yapmak yerine geliştirici bölümünde **"Otomatik test"** (§9).

## A. Tanıtım (yeni kurulum)
1. Seviyeden sonra "İlerlemeni sana göre ayarlayalım" geliyor; düğme "Benim için hazırla". `iOS [x] Android [x]`
2. YDS seçince tarih 28 Mart 2027 hazır; YÖKDİL/IELTS seçince tarih seçici kendiliğinden açılıyor; "Tarih belli değil" çalışıyor. `iOS [x] Android [x]`
3. "Son bir soru: bizi nereden duydun?" çıkıyor; bir seçeneğe dokununca geçiyor; "Geç" çalışıyor. `iOS [x] Android [x]`
4. YDS seçtiysen Bugün'de "YDS'ye N gün" kartı, "Çalış" sınav listesini açıyor; Pro değilken "Günlük plan ve mini sınav" kilitli. `iOS [x] Android [x]`

## B. Güncelleyen kullanıcı (1.4.2 üstüne kur)
5. Bugün'de bir kez "Seni daha iyi tanıyalım" kartı; kaydedince "Hazır! …" bildirimi; bir daha çıkmıyor. `iOS [x] Android [x]`
6. Son 30 günde yanlış yaptığın kelimeler Yanlışlarım'da (en az 3 ise Bugün'de "Senin zayıf kelimelerin"). `iOS [?] Android [x]`
7. Profil'de "Hedef" satırı, "Arkadaşını davet et", "Kampanya bildirimleri" anahtarı var. `iOS [x] Android [x]`

## C. Yanlışlarım
8. Hızlı Tekrar'da bir kelimeyi bilerek yanlış cevapla → listeye giriyor. `iOS [?] Android [x]`
9. Oyna'da "Yanlışlarım · N" satırı; Kelimeler'de "Yanlışlarım" filtresi. `iOS [?] Android [x]`
10. Tur sonu "d/N doğru"; Pro değilken 10'dan fazlası varsa 11. ve sonrası kilitli, "… Pro" satırı paywall açıyor. `iOS [?] Android [x]`

## D. Paylaşım anları
11. Kurulumdan 2 gün sonra, ≥10 kelimelik bir turu hepsi doğru bitirince sonuçta "Bir arkadaşına göster…" kartı. `iOS [yok] Android [x]`
12. "Paylaş" → kart görseli ve link (kilitkelime…/indir.html?k=…&r=KOD) paylaşım ekranında. `iOS [yok] Android [x]`
13. "Şimdi değil" → o gün bir daha çıkmıyor; Profil'de "Paylaşım önerileri" kapatınca hiç çıkmıyor. `iOS [yok] Android [x]`

## E. Arkadaşını davet et (Supabase kurulduktan sonra)
14. Profil › "Arkadaşını davet et": 6 harfli kod görünüyor, kopyala/paylaş çalışıyor. `iOS [x] Android [x]`
15. İkinci telefonda: Android'de davet linkinden Play'e gidip kur → kod kendiliğinden kullanılıyor; iPhone'da "Davet kodun var mı?" ile kodu gir → "1 hafta Pro" açılıyor. `iOS [ ] Android [ ]`
16. Davet eden telefonda (6 saat içinde ya da uygulamayı yeniden açınca) Bugün'de "1 arkadaşın katıldı" şeridi, Pro süresi 1 hafta uzamış. `iOS [ ] Android [ ]`
17. Aynı kodu üçüncü kez/aynı cihazda kullanmak "kullanılmış" hatası veriyor. `iOS [ ] Android [ ]`

## F. Yılbaşı kampanyası (lead test metadata'sını açınca)
18. Bugün'ün en üstünde "Yılbaşına özel" şeridi; × → 3 gün çıkmıyor. `iOS [3.gün çıkıyor.] Android [x]`
19. "İncele" → paywall, ömür boyu seçili, eski fiyat üstü çizili, "%33 indirim", üstte "Yılbaşına özel · 7 Ocak'a kadar". `iOS [eski fiyat çizili değil hala normal yazıyor.] Android [x]`
20. Uygulamayı açtıktan ~3 saat sonra "Yeni yıla İngilizceyle girelim mi?" bildirimi; dokununca paywall. `iOS [ ] Android [x]`
21. "Kampanya bildirimleri" kapatınca bildirim gelmiyor. `iOS [ ] Android [x]`
22. Metadata kapatılınca şerit ve paywall öğeleri kayboluyor. `iOS [ ] Android [x]`

## G. YDS Hazırlık Planı (sandbox; ürün Apple onayından önce yalnız TestFlight sandbox'ta)
23. Pro değilken hedef YDS: Bugün'de "Günlük plan ve mini deneme" kilitli → "YDS'ye kadar senin planın" sayfası, fiyat "149,99 TL · tek seferlik · 28 Mart 2027'ye kadar". `iOS [ yds paywall screen bok gibi ayrıca tam ekran geliyor splash gibi gelmesi lazım] Android [ ]`
24. Paywall altında "Yalnız YDS'ye mi hazırlanıyorsun? 149,99 TL'lik plana bak"; Pro ve ömür boyu sahibinde görünmüyor. `iOS [x] Android [ ]`
25. Sandbox satın alma → "Planın hazır!…", günlük plan ve geri sayım açık, Yanlışlarım sınırsız, arşiv bulmacası hâlâ kilitli. `iOS [ ] Android [ ]`
26. Mini deneme: 20 soru, sonuç "%… doğru", yanlışlar Yanlışlarım'a giriyor. `iOS [ ] Android [x]`
27. Uygulamayı silip kur → Satın alımları geri yükle → "Planın geri yüklendi". `iOS [ ] Android [ ]`

## H. Genel
28. YDS listesi 1.000+ kelime (Kelimeler › YDS). `iOS [x] Android [x]`
29. Widget'lar, hatırlatma, satın alma ekranı eskisi gibi çalışıyor; çökme yok. `iOS [x] Android [ ]`

## Android cihaz testi (2026-12-21, Samsung A70, debug 1.4.3)

| Madde | Sonuç | Not |
|---|---|---|
| 1-9, 11, 14, 26, 28 | geçti | 26: 20 soru, "%80 doğru", yanlışlar listede. 28: "Listede 1055 kelime". |
| 10 | geçti (düzeltildi) | Kelimeler'de "Yanlışlarım" filtresi ortadan açılıyordu, yalnız kilitli satırlar görünüyordu; artık baştan açılıyor. |
| 12 | geçti (düzeltildi) | Paylaşım ekranında görsel önizlemesi çıkmıyordu (`FileProvider` Permission Denial). Link metni Samsung sayfasında görünmüyor. |
| 13 | geçti | "Şimdi değil" ve anahtar; anahtarın engellemesi ayrıca birim testinde. |
| 22 | geçti (kısmen) | Yalnız "metadata yokken şerit ve paywall öğesi yok" bakıldı. |
| 15, 16, 17 | denenemedi | İkinci cihaz yok; Android'de elle kod girişi yok. |
| 18-21 | geçti (önizlemeyle) | Debug paketi ürünleri, dolayısıyla metadata'yı okuyamıyor: geliştirici bölümündeki kampanya önizlemesiyle denendi. Bildirim saatleri (09-21, 6 Ocak) birim testinde. İndirimsiz fiyatta (599,99) eski fiyat ve yüzde gizli (düzeltildi). |
| 23 | denenemedi (sayfa doğru) | Debug paketinde Play ürünü yok, kilitli satır paywall açıyor. Sayfa geliştirici önizlemesiyle kontrol edildi (149,99 TL satırı önizlemeye özel). |
| 24, 25, 27 | denenemedi | Ürün yüklenmiyor; satın alma yapılmadı. |
| 29 | kısmen | Satın alma ekranı ve bildirim çalışıyor, çökme yok; widget eklenmedi (ana ekran değiştirilmedi). |

## iOS otomatik test (22.12)

Profil › GELİŞTİRİCİ › "Otomatik test" (yalnız Debug ya da DEV_TOOLS'lu TestFlight yapısı). Düğme senaryoları
sırayla çalıştırır: geçti / kaldı / atlandı ve kısa not. Kayıt `Documents/autotest-{tarih}.log` ve
`autotest-latest.log`; "Kaydı paylaş" ile gönderilir. İzole geçici veritabanı ve sanal saat kullanılır;
RevenueCat, mağaza ve Supabase'den canlı okur, satın alma yapmaz. Bir adım kalırsa diğerleri sürer.
Kapsam: A hedef yazımı, B güncelleme alımı, C Zorlandıklar girişi/çıkışı/10 sınırı, D paylaşım anları,
E davet (gerçek kod, sonuç metinleri), F kampanya (canlı metadata, şerit/× kuralı, fiyat biçimi, bildirim planı;
bildirim izni yoksa atlanır), G YDS planı (canlı teklif, tarih sınırı, mini deneme dağılımı), H YDS listesi.

Dokunmadan çalıştırma (USB iPhone; cihaz kimliği `xcrun devicectl list devices` ile):

```
xcrun devicectl device process launch --device <ID> --terminate-existing com.enesseval.kelime -autotest 1
sleep 60
xcrun devicectl device copy from --device <ID> --domain-type appDataContainer \
  --domain-identifier com.enesseval.kelime --source Documents/autotest-latest.log --destination ~/Desktop/autotest.log
```

Simülatör: `xcrun simctl launch <SIM> com.enesseval.kelime -autotest 1`, kayıt `$(xcrun simctl get_app_container <SIM> com.enesseval.kelime data)/Documents/autotest-latest.log`.

İki cihazlı davet denemesi (yalnız DEV_TOOLS): `xcrun devicectl device process launch --device <ID> --terminate-existing com.enesseval.kelime -- -inviteclaim KOD`
gerçek kabul akışını çalıştırır; `Documents/invite-claim.log` sunucu cevabını ve 10 sn / 60 sn / 5 dk'daki hak durumunu yazar (~5,5 dk sürer; uygulama açık kalmalı).
