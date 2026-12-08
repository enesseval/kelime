# 1.4.0 test listesi

İki platformda aynı sırayla. Her maddede beklenen sonuç yazılı; tutmayan maddenin numarasını ve
mümkünse ekran görüntüsünü lead'e ver. Bölüm numaraları `docs/V1_4_PLAN.md` ile aynıdır.

## Hazırlık

**iOS (TestFlight):** IPA'yı Transporter ile yükle, TestFlight'tan kur. Ayarlar'ın en altında
"Geliştirici" bölümü çıkar (yalnızca TestFlight'ta): "Pro'yu zorla" anahtarı buradadır.

**Android (debug APK):** kurulum komutu ve varsa kısayollar bu dosyanın sonundaki "Android kurulum"
başlığında.

**İki ayrı durum gerekiyor:**
- **A. Mevcut kurulum** (verilerin duruyor, Pro açık): güncelleme sorunsuz mu, bahçe eski kelimelerle
  doluyor mu.
- **B. Temiz kurulum** (uygulamayı sil, yeniden kur; Pro'suz hesap ya da "Pro'yu zorla" kapalı):
  tanıtım, bildirim sorusu, deneme, ödeme ekranları. Silmeden önce A'yı bitir.

## A. Mevcut kurulumla

### A1. Güncelleme
- [ ] Uygulama açılıyor, çökmüyor; seri, listeler, öğrenilen kelimeler yerinde.
- [ ] Ayarlar'da sürüm 1.4.0.

### A2. Bahçen kartı (ana ekran)
- [ ] "Bahçen" kartı günün kelimesi kartının hemen altında, bölüm kartının üstünde.
- [ ] Kartta "N bitki · M susamış" yazıyor; susamış yoksa yalnızca "N bitki" ("0 susamış" yazmamalı).
- [ ] Şeritte 5 bitki var ve hepsi aynı değil (farklı aşamalar); susamış varsa ilki susamış.
- [ ] Karta dokununca Bahçe ekranı açılıyor.

### A3. Bahçe ekranı
- [ ] Zemin görseli, tepeler ve gökyüzü görünüyor; başlık ve aşama sayıları gökyüzünde, tepelere ve
      bitkilere değmiyor.
- [ ] Bitkiler dağınık duruyor (düz tablo gibi değil), kenardan taşmıyor, altlarında gölge var.
- [ ] Bitki sayısı başlıktaki N ile, aşama sayıları (Tohum, Filiz, Fidan, Çiçek, Ağaç, Meyveli ağaç)
      toplamı N ile tutuyor.
- [ ] Susamış bitkiler solmuş çiziliyor ve sağ üstlerinde mavi su damlası var; listede en başta.
- [ ] Bir bitkiye dokununca o kelimenin detayı açılıyor.
- [ ] Ekranı kapatıp aç: her bitki aynı yerde, aynı görünümde.
- [ ] **Akıcılık:** çok bitki varsa (100+) aşağı yukarı hızlı kaydır; takılma, boş kalan satır ya da
      geç yüklenen bitki var mı.
- [ ] Alt kenarda "Sula" düğmesinin altında farklı renkte şerit yok.
- [ ] Geri oku ve paylaş simgesi üç temada da görünüyor (özellikle Gece).

### A4. Sula
- [ ] Susamış varsa altta "Sula (M)" düğmesi; dokununca tekrar günü gelen kelimelerle Hızlı Tekrar
      başlıyor.
- [ ] Tur bitince bahçeye dön: doğru cevapladıkların artık susamış değil, M azalmış.
- [ ] Yanlış cevapladığın kelime Tohum'a dönmüş (bitki silinmemiş).
- [ ] Susamış yoksa "Bugün hepsi sulandı." yazıyor.

### A5. Temalar (Pro açıkken)
- [ ] Üstte üç tema önizlemesi; Gündüz, Gece, Sonbahar arasında geçiş anında oluyor.
- [ ] Gece'de yazılar açık renk ve okunuyor; bitkiler koyu zeminde seçiliyor.
- [ ] Uygulamayı kapatıp aç: seçili tema korunmuş.
- [ ] Ana ekrandaki kart temadan etkilenmiyor (hep açık yeşil).

### A6. Paylaş
- [ ] Üst çubuktaki paylaş simgesi paylaşım sayfasını açıyor.
- [ ] Görsel dikey (1080×1920), seçili temanın zemininde; üstte "N bitki", altında "Kilit Kelime".
- [ ] En çok 25 bitki (5 sıra) çizilmiş, hepsi görselin içinde; N toplam sayıyı gösteriyor.
- [ ] Fotoğraflara kaydet ya da Instagram hikâyesine gönder: görsel bozulmadan gidiyor.
- [ ] Görselde ve paylaşım metninde yapay zekâ ile ilgili bir ifade yok.

### A7. Günlük bildirim
- [ ] Hatırlatma açıkken ve susamış bitki varken ertesi günkü bildirim: "Bahçende N bitki susadı."
      (N, o andaki susamış sayısı). Susamış yoksa eski metin.

### A8. Puan isteme (bölüm 6)
- [ ] 2. çalışma gününde, iyi biten (doğruluk %80 ve üstü) bir turun sonunda mağaza puan penceresi
      çıkabilir. Sistem her seferinde göstermeyebilir; çıkmaması tek başına hata değil. Çıkarsa hangi
      anda çıktığını not et. (TestFlight'ta Apple puan penceresini göstermez; iOS'ta bu madde mağaza
      sürümünde görülür.)

## B. Temiz kurulumla (Pro'suz)

### B1. Tanıtım ve bildirim sorusu (bölüm 2)
- [ ] Tanıtım sırasında bildirim izni SORULMUYOR.
- [ ] İlk Hızlı Tekrar ya da oyun turu bitince sonuç ekranında soru çıkıyor: başlık "Yarın da
      hatırlatalım mı?", düğmeler "Hatırlat" ve "Şimdi değil".
- [ ] "Şimdi değil" de: aynı gün başka tur bitirince yeniden sormuyor.
- [ ] (Ayrı denemede) "Hatırlat" de: sistem izin penceresi çıkıyor; izin verince Ayarlar'da
      hatırlatma açık görünüyor.
- [ ] Android: kilit ekranı adımında bildirim izni zaten verildiyse soru yine tur sonunda çıkar ve
      "Hatırlat" yalnızca hatırlatmayı kurar.

### B2. Boş bahçe
- [ ] Hiç kelime çalışmadan Bahçe: "İlk tohumun için bir kelime çalış." ve "Hızlı Tekrar" düğmesi.
- [ ] Bir tur çalış, bahçeye dön: çalıştığın kelimeler bitki olmuş (yanlışlar Tohum, doğrular Filiz).

### B3. Bahçe temaları, Pro'suz
- [ ] Gece ya da Sonbahar'a dokununca ödeme ekranı açılıyor: başlık "Bahçe temaları", alt metin "Gece
      ve Sonbahar temaları Pro ile açılır; bahçen ve Gündüz teması ücretsiz."
- [ ] Ödeme ekranını kapatınca tema Gündüz kalıyor.

### B4. Ödeme ekranı
- [ ] Planlara dokununca seçim değişiyor; fiyatlar doğru para biriminde.
- [ ] Satın al'a bas, mağaza penceresini iptal et: uygulama takılmıyor, ödeme ekranı açık kalıyor.
- [ ] (İstersen) deneme hesabıyla satın almayı tamamla: Pro açılıyor, ödeme ekranı kapanıyor.

### B5. Deneme bitiş ekranı (bölüm 3 ve 4)
Uygulama içi deneme 3 gün. Kısaltmanın tek yolu cihaz tarihini 4 gün ileri almak (Ayarlar › Tarih ve
Saat, otomatiği kapat); bu yöntem denenmedi, çalışmazsa 3 gün beklemek gerekir. Test bitince tarihi
geri al.
- [ ] Deneme bitince uygulamayı aç: ekran bir kez çıkıyor. Başlık "3 günde N kelime çalıştın." (N
      senin sayın; hiç çalışmadıysan "Denemen bitti.").
- [ ] Kutucuklarda "Bahçendeki bitki" sayısı var (0 ise yok).
- [ ] Birincil düğme "7 gün ücretsiz dene" (deneme hakkı kullanıldıysa "Yıllık Pro'ya geç"); altında
      "Sonra yıllık {fiyat} (ayda {fiyat/12}). İstediğin zaman iptal."
- [ ] Birincil düğme ödeme ekranını açmadan doğrudan mağaza satın alma penceresini açıyor. İptal et:
      ekran yerinde kalıyor.
- [ ] "Diğer planlar" eski ödeme ekranını açıyor.
- [ ] "Ücretsiz devam et" ekranı kapatıyor; uygulamayı yeniden açınca ekran bir daha çıkmıyor.
- [ ] Android: bu ekran denemesi biten herkese çıkmalı (eski sürümde çoğu kullanıcıya çıkmıyordu).

### B6. Bildirim sorusunun tekrarı
- [ ] 1. gün "Şimdi değil" dediysen, 3. çalışma gününde bir tur sonunda yeniden soruyor; sonra
      7. çalışma gününde. Toplam en çok 3 kez.
- [ ] Sistem iznini reddettiysen bir daha sormuyor.

## Genel
- [ ] Hızlı Tekrar, dört oyun (Eşleştir, Boşluk doldur, Cümle, Kelime avı) ve Günün Bulmacası açılıp
      bitiyor.
- [ ] iOS: widget ve kilit ekranı widget'ı kelime gösteriyor. Android: duvar kâğıdı ve widget.
- [ ] Koyu modda ana ekran kartı ve bahçe düzgün.
- [ ] Küçük ekranlı ya da büyük yazı tipi ayarlı cihazda bahçe başlığı taşmıyor.

## Kelime Avı (bölüm 7)
- [ ] Art arda 5 tur oyna: bir turun kelimeleri önceki turlarda çıkmamış.
- [ ] Kelime sayısı turdan tura değişiyor (6, 7 ya da 8).
- [ ] Kelimeler yalnızca yatay/dikey değil: çapraz ve ters (sağdan sola, aşağıdan yukarıya) yazılmış
      kelimeler de var; ters kelimeyi iki yönden çizince de kabul ediyor.
- [ ] 8 kelimelik turda ipuçlarının hepsi okunuyor (gerekirse liste kayıyor).

## Bilinen küçük kusurlar (hata olarak yazma)
- Gece temasında ay, üst çubuktaki tema önizlemelerinin yanına denk geliyor.
- Bahçe açılışında "Sula" düğmesine yakın son sıra soluk görünüyor; kaydırınca açılıyor.

## Android kurulum

Debug APK (1.4.0), Windows'ta:
`C:\Users\Enes\Desktop\kelime\android\app\build\outputs\apk\debug\app-debug.apk`

Telefon ya da emülatör bağlıyken PowerShell'de:

```
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r "C:\Users\Enes\Desktop\kelime\android\app\build\outputs\apk\debug\app-debug.apk"
```

- Debug sürümü mağaza sürümüyle **yan yana** kurulur (ayrı uygulama, `…kilitkelime.debug`) ve onun
  verisine dokunmaz. Yani Android'de debug APK ile yalnızca **B (temiz kurulum)** test edilir; A
  bölümündeki bahçe maddelerine birkaç tur çalıştıktan sonra bakılır. Mevcut veriyle güncelleme (A1)
  ancak Play'e yüklenen sürümle (kapalı test) denenir.
- Debug sürümünde mağaza satın alması çalışmayabilir (uygulama kimliği farklı): B4 ve B5'te fiyatlar
  ya da satın alma penceresi gelmezse hata yazma; düğme metinleri ve ekran akışına bak.
- Gizli kısayol yok. Denemeyi bitirmek ve bitkileri susatmak için cihaz tarihini ileri al (deneme 3
  gün; ilk susama 3 gün sonra). Bu yol denenmedi.
- Sinyaller test modunda gider, gerçek istatistikleri kirletmez.
