# 1.4.3 cihaz testi

Her madde iPhone (TestFlight) ve Android (Internal testing) için ayrı işaretlenir: `iOS [ ] Android [ ]`.
Yeni kurulum gereken maddeler için uygulamayı silip yeniden kur. Kampanya maddeleri için lead
RevenueCat'te test metadata'sını açar (testten sonra kapatır).

## A. Tanıtım (yeni kurulum)
1. Seviyeden sonra "İlerlemeni sana göre ayarlayalım" geliyor; düğme "Benim için hazırla". `iOS [ ] Android [ ]`
2. YDS seçince tarih 28 Mart 2027 hazır; YÖKDİL/IELTS seçince tarih seçici kendiliğinden açılıyor; "Tarih belli değil" çalışıyor. `iOS [ ] Android [ ]`
3. "Son bir soru: bizi nereden duydun?" çıkıyor; bir seçeneğe dokununca geçiyor; "Geç" çalışıyor. `iOS [ ] Android [ ]`
4. YDS seçtiysen Bugün'de "YDS'ye N gün" kartı, "Çalış" sınav listesini açıyor; Pro değilken "Günlük plan ve mini sınav" kilitli. `iOS [ ] Android [ ]`

## B. Güncelleyen kullanıcı (1.4.2 üstüne kur)
5. Bugün'de bir kez "Seni daha iyi tanıyalım" kartı; kaydedince "Hazır! …" bildirimi; bir daha çıkmıyor. `iOS [ ] Android [ ]`
6. Son 30 günde yanlış yaptığın kelimeler Yanlışlarım'da (en az 3 ise Bugün'de "Senin zayıf kelimelerin"). `iOS [ ] Android [ ]`
7. Profil'de "Hedef" satırı, "Arkadaşını davet et", "Kampanya bildirimleri" anahtarı var. `iOS [ ] Android [ ]`

## C. Yanlışlarım
8. Hızlı Tekrar'da bir kelimeyi bilerek yanlış cevapla → listeye giriyor. `iOS [ ] Android [ ]`
9. Oyna'da "Yanlışlarım · N" satırı; Kelimeler'de "Yanlışlarım" filtresi. `iOS [ ] Android [ ]`
10. Tur sonu "d/N doğru"; Pro değilken 10'dan fazlası varsa 11. ve sonrası kilitli, "… Pro" satırı paywall açıyor. `iOS [ ] Android [ ]`

## D. Paylaşım anları
11. Kurulumdan 2 gün sonra, ≥10 kelimelik bir turu hepsi doğru bitirince sonuçta "Bir arkadaşına göster…" kartı. `iOS [ ] Android [ ]`
12. "Paylaş" → kart görseli ve link (kilitkelime…/indir.html?k=…&r=KOD) paylaşım ekranında. `iOS [ ] Android [ ]`
13. "Şimdi değil" → o gün bir daha çıkmıyor; Profil'de "Paylaşım önerileri" kapatınca hiç çıkmıyor. `iOS [ ] Android [ ]`

## E. Arkadaşını davet et (Supabase kurulduktan sonra)
14. Profil › "Arkadaşını davet et": 6 harfli kod görünüyor, kopyala/paylaş çalışıyor. `iOS [ ] Android [ ]`
15. İkinci telefonda: Android'de davet linkinden Play'e gidip kur → kod kendiliğinden kullanılıyor; iPhone'da "Davet kodun var mı?" ile kodu gir → "1 hafta Pro" açılıyor. `iOS [ ] Android [ ]`
16. Davet eden telefonda (6 saat içinde ya da uygulamayı yeniden açınca) Bugün'de "1 arkadaşın katıldı" şeridi, Pro süresi 1 hafta uzamış. `iOS [ ] Android [ ]`
17. Aynı kodu üçüncü kez/aynı cihazda kullanmak "kullanılmış" hatası veriyor. `iOS [ ] Android [ ]`

## F. Yılbaşı kampanyası (lead test metadata'sını açınca)
18. Bugün'ün en üstünde "Yılbaşına özel" şeridi; × → 3 gün çıkmıyor. `iOS [ ] Android [ ]`
19. "İncele" → paywall, ömür boyu seçili, eski fiyat üstü çizili, "%33 indirim", üstte "Yılbaşına özel · 7 Ocak'a kadar". `iOS [ ] Android [ ]`
20. Uygulamayı açtıktan ~3 saat sonra "Yeni yıla İngilizceyle girelim mi?" bildirimi; dokununca paywall. `iOS [ ] Android [ ]`
21. "Kampanya bildirimleri" kapatınca bildirim gelmiyor. `iOS [ ] Android [ ]`
22. Metadata kapatılınca şerit ve paywall öğeleri kayboluyor. `iOS [ ] Android [ ]`

## G. Genel
23. YDS listesi 1.000+ kelime (Kelimeler › YDS). `iOS [ ] Android [ ]`
24. Widget'lar, hatırlatma, satın alma ekranı eskisi gibi çalışıyor; çökme yok. `iOS [ ] Android [ ]`
