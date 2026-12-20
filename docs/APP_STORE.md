# App Store metinleri (sürüm 1.0)

App Store Connect'e kopyala-yapıştır. Sınırlar parantez içinde; hepsi sınırın altında.

## Ad (30)
Kilit Kelime: İngilizce

## Alt başlık (30)
Kilit ekranında kelime ezberle

## Anahtar kelimeler (100, virgülle, boşluksuz)
öğren,öğrenme,kelimeler,ezberleme,kartı,kart,widget,sözlük,günlük,tekrar,bulmaca,yabancı,dil,kurs
1.3.0'dan beri (21.11): Apple Ads'te indirme getiren aramalara göre seçildi ([ingilizce kelime] 14, [ingilizce öğren] 9,
[ingilizce kelime öğren] 7, [ingilizce kelime ezberleme] 5 indirme). Sınav adları (yds, ielts…) reklamda çalışmadı, çıkarıldı.
Adda ve alt başlıkta geçen kelimeler (kilit, kelime, ingilizce, ekran, ezber) burada tekrar edilmez;
App Store ad, alt başlık ve anahtar kelimeleri birlikte eşleştirir ("ingilizce kelime" araması tutar).

## İngilizce (ABD) ve İngilizce (Avustralya) sayfaları
Türkiye mağazası İngilizce (ABD) sayfasının ad, alt başlık ve anahtar kelimelerini de aramaya katar:
ikinci bir anahtar kelime alanı. Avustralya sayfası aynı metinle (Avustralya mağazası için).
- Ad: `Kilit Kelime: Vocabulary`
- Alt başlık: `Learn English on Lock Screen`
- Anahtar kelimeler: `widget,flashcards,words,daily,turkish,dictionary,quiz,crossword,öğrenmek,sözlük,kelimeleri,ezber`
- Açıklama ve tanıtım metni: Türkçesinin İngilizcesi (App Store Connect'te).
Ekran görüntüleri (14.12, 1.4.2 taslağına yüklendi): Türkçe `docs/store-shots/spec.json`, İngilizce `spec-en.json`
(1206 × 2622); iPad 13" `spec-ipad.json` ve `spec-ipad-en.json` (2064 × 2752), ilk sırada gerçek iPad kilit ekranı.
Avustralya sayfası görselleri ABD sayfasından alır.

## Ana ekrandaki ad
Kilit Kelime (uygulamada `APP_DISPLAY_NAME`)

## Tanıtım metni (170; uygulama güncellemesi gerekmeden değiştirilebilir)
Telefonuna her baktığında bir İngilizce kelime. A1'den C2'ye kurs, YDS, YÖKDİL ve IELTS listeleri, günlük bulmaca. Kendi listeni kur, kilit ekranında öğren.

## Özel ürün sayfaları (14.12.2026, 7/70)
Görseller `docs/store-shots/pages/<sayfa>.json`, iPad seti ortak. Bağlantı:
`https://apps.apple.com/tr/app/id6823302964?ppid=<kimlik>` (Apple onayından sonra çalışır).
Anahtar kelime yalnızca uygulamanın kendi kelime alanından seçilebilir; bir kelime tek sayfaya verildi.

| Sayfa | Anahtar kelimeler | ppid |
|---|---|---|
| Ezberleme | kelimeler, ezberleme, tekrar | 03d69f45-bc2a-4e5f-947a-6fee3af8b95b |
| Kelime kartları | kartı, kart, sözlük | bec98632-df9b-4acc-ac66-3aa8b488b27c |
| Bulmaca | bulmaca, günlük | a46f1c80-39ef-4b8b-84ed-9cf04803338b |
| Widget | widget | de8cf40c-1595-471f-8fae-9bf89605754d |
| Kurs | öğren, öğrenme, kurs, dil, yabancı | 2f1317e3-45ab-41ce-b1da-8c350caa416d |
| Sınav listeleri | yok (bağlantı ve reklam için) | 27ced1e8-17be-4fd2-9dec-499465a5a09b |
| Instagram | yok (profil bağlantısı, ölçüm için) | 35ea1225-410a-412d-9cbd-a9423d584c54 |

## Her sürümde yayın öncesi liste (kullanıcı kararı, 14.12.2026)
Bunlar bitmeden güncelleme gönderilmez:
- [ ] Yeni özelliği gösteren görseller: iPhone 6.3" (tr, en-US), iPad 13" (tr, en-US), Play (tr)
- [ ] Özel ürün sayfaları gözden geçirildi; yeni özellik için sayfa gerekiyorsa eklendi (her sayfada en az bir iPad 13" görseli şart)
- [ ] Yenilikler metni: tr, en-US, en-AU
- [ ] Tanıtım metni dolu (yeni sürüm açılınca boş gelebiliyor): tr, en-US, en-AU

## TrackASO başlangıç ölçümü (14.12.2026, Türkiye, 25 kelime)
kilit kelime 1, kilit kelime ingilizce 1, ingilizce widget 99, ingilizce kelime ezberleme 113, english on 128,
ingilizce kelime kartları 141, ingilizce kelimeler 145, ingilizce kurs 191, ezberleme 203, ingilizce kelime bulmaca 205,
ingilizce kelime öğrenme 210, on lock 220; kalan 13 kelimede sıralama yok. Rakipler: English Words Trainer, Verba,
İngilizce Kelime Kartları, LockWords. Deneme bitmeden (yaklaşık 20.12) yeniden bakılacak; alt başlık ve kelimeler o zamana dek aynı.

16.12.2026 ölçümü: görünürlük 20,4/100, 10/25 aramada görünüyor. widget 106, kelime kartları 116, kurs 129, english on 124,
on lock 216, learn english 123 (yeni), kelimeler 175, ezberleme 209; kelime ezberleme, kelime bulmaca, kelime öğrenme sırasız düştü.
TrackASO önerisi: alt başlığa "sözcük, hafıza oyunu". Verba 21 aramada ilk 10'da.

20.12.2026 son ölçüm (deneme sonu): görünürlük 20,4, 12/25 aramada, uygulama gücü 18/100. widget 98, kurs 100, kelime bulmaca 115,
english on 134, kelime kartları 176, kelimeler 200, ezberleme 219, kelime öğrenme 229, on lock 232, kelime öğren 243; learn english düştü.
Verba 19 aramada ilk 10'da. Rakip boşluğu (rakip ilk 10, biz yokuz): sözcük 89/31, bulmaca oyunları internetsiz 74/36,
kelime öğren 59/36, hafıza oyunu 56/29, zeka geliştirme oyunları 56/32, ücretsiz kelime oyunları 41/36, ingilizce kelime eşleştirme 5/12.
Kolay kazanım: ezber (68/16). En yakın rakipler: Filizlen, Vocaki, Widget Vocabulary, Lumvoca, Kelime Vakti, Vocaleaf.

## Açıklama
Telefonuna günde onlarca kez bakıyorsun. Kilit Kelime, bu bakışları İngilizce kelime öğrenmeye çeviriyor: kilit ekranına eklediğin widget gün boyu sana yeni kelimeler gösterir, anlamıyla ve örnek cümlesiyle.

KİLİT EKRANINDA ÖĞREN
• Widget gün içinde yeni kelimeler gösterir; uygulamayı açmana gerek kalmaz
• Kart, sözlük, örnek cümle ya da "kendini sına" görünümü
• Zorlandığın kelimeler daha sık, öğrendiklerin aralıklarla geri gelir; böylece unutmazsın

A1'DEN C2'YE KURS
• 6 seviye, bölüm bölüm ilerleyen kurs; her bölümde kelimeler, kalıplar ve kısa hikâyeler
• Seviyeni bilmiyorsan 2 dakikalık testle bulursun
• Bütün kartlar Türkçe anlamı ve örnek cümlesiyle

SINAVA HAZIRLAN
• YDS, YÖKDİL ve IELTS kelime listeleri, kursla birlikte widget'ta
• Sınav tarihini gir, Bugün ekranında geri sayımı gör

OYNAYARAK PEKİŞTİR
• Hızlı Tekrar: 2 dakikalık turlar, sınırsız
• Günün Bulmacası: bulunduğun bölümün kelimeleriyle Türkçe ipuçlu bulmaca

KENDİ LİSTEN VE KEŞFET
• Kendi kelime listeni oluştur; uygulamadaki kelimelerden seç ya da kendin yaz
• Listen widget'ta kursla birlikte ya da tek başına döner
• Keşfet'te diğer öğrencilerin hazırladığı listelere göz at

KİLİT KELİME PRO
• Sınırsız kendi listesi; listeni linkle ya da Keşfet'te paylaşma
• Keşfet'ten hazır listeleri ekleme
• Sınav planı: sınav gününe kadar her gün kaç kelime çalışacağını gösterir
• Widget'ta daha sık yeni kelime
• Sana özel bulmaca ve bulmaca arşivi
Pro aylık ya da yıllık abonelikle (yıllıkta 7 gün ücretsiz deneme) veya ömür boyu tek seferlik ödemeyle alınır. Abonelikler, dönem bitmeden en az 24 saat önce iptal edilmezse otomatik yenilenir; App Store hesap ayarlarından yönetilir.

Reklam yok. İnternetsiz çalışır. Hesap isteğe bağlı: Apple ile giriş yaparsan listelerin yedeklenir, cihazların arasında eşitlenir ve Keşfet'te paylaşabilirsin.

Koşullar: https://enesseval.github.io/kelime/kosullar.html
Gizlilik: https://enesseval.github.io/kelime/gizlilik.html

## Ekran görüntüsü yazıları (sırayla)
1. Telefonuna her baktığında bir kelime
2. Gün boyu kilit ekranında, hiç uğraşmadan
3. A1'den C2'ye kurs, bölüm bölüm
4. YDS · YÖKDİL · IELTS listeleri
5. Günün bulmacası ve Hızlı Tekrar
6. Kendi listeni kur, widget'ta öğren
7. Keşfet: hazır listeleri tek dokunuşla ekle

Ekran görüntüleri için: tanıtım filmi (1–2), Bugün ve Listeler (3–4), Oyna (5), bir kendi listesi (6), Keşfet (7).
Apple Watch, "3 saatte bir" ya da belirli bir yenileme aralığı vaadi kullanma.

## App Privacy (Uygulama Gizliliği)
docs/ASC_GUIDE.md bölüm 4'teki gibi: Ürün Etkileşimi (analiz, kimliğe bağlı değil), Satın Alma
Geçmişi, Kullanıcı Kimliği, Ad ve Diğer Kullanıcı İçeriği (uygulama işlevi, kimliğe bağlı). İzleme yok.

## Kategori
Birincil: Eğitim. İkincil: Başvuru Kaynakları (isteğe bağlı).

## Yaş derecelendirmesi
Ankette "Kullanıcı tarafından oluşturulan içerik" için Evet: herkese açık kelime listeleri (Keşfet).
Şikayet ve engelleme var, sohbet ya da mesajlaşma yok. Apple'ın verdiği derecelendirmeyi kabul et.

## App Review notu
Hesap isteğe bağlıdır (Profil › Apple ile devam et); uygulamanın tamamı hesapsız çalışır. Hesap silme: Profil › Hesabı sil. Keşfet'teki herkese açık listeler ⋯ menüsünden şikayet edilebilir ve sahipleri engellenebilir; 3 şikayet alan liste otomatik gizlenir, şikayetler 24 saat içinde incelenir. Pro'yu denemek için sandbox hesabıyla satın alma yapılabilir. Kendi listesi: Kelimelerim › Listeler › Kendi listelerim. Widget'ı kilit ekranına ekleyince kelimeler orada görünür.

## Uygulama içi satın almalar (bu sürüme ekle)
- Aylık (`pro.monthly`, otomatik yenilenen): "Kilit Kelime Pro, aylık"
- Yıllık (`pro.yearly`, otomatik yenilenen, 7 gün ücretsiz deneme): "Kilit Kelime Pro, yıllık"
- Ömür boyu (`pro.lifetime`, tek seferlik): "Kilit Kelime Pro, ömür boyu"
Açıklama (ikisi için): "Sınırsız kendi listesi, liste paylaşma, sınav planı, daha sık yeni kelime, sana özel bulmaca ve arşiv."

## Yenilikler (ilk sürüm)
İlk sürüm. Kilit ekranında İngilizce kelime öğrenmeye hoş geldin.
