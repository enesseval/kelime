# Instagram hafta 4 (Çar 09.12 – Cmt 12.12): yeni dört özellik tanıtımı
Hepsi ekran kaydından (marketing/instagram/tanitim/rec/), şablonlar tanitim/{liste,bosluk,kelimeavi,hizlitekrar}.{html,mjs,_tl.json}
(ortak: promo.js, promo_run.mjs, make_tl.py). Üretim: `node tanitim/<ad>.mjs out/<klasör>/<ad>.mp4`; kapak: `... out/<klasör> cover`.

| Gün | Klasör | Açılış (kare 0) | Süre |
|---|---|---|---|
| Çar 09.12 | h4-gun3-carsamba | Hocanın kelime listesi 10 saniyede kilit ekranında. | 13,5 sn |
| Per 10.12 | h4-gun4-persembe | Kelimeyi biliyorsun. Cümlede de biliyor musun? | 14,9 sn |
| Cum 11.12 | h4-gun5-cuma | 6 kelime saklı. Kaç saniyede bulursun? | 15,5 sn |
| Cmt 12.12 | h4-gun6-cumartesi | Günde 2 dakika. 10 kelime. | 15,1 sn |

Açıklamalar her klasörde aciklama.txt. Kesilenler: liste kaydında Bugün sekmesi karelerı ve sondaki Listeler dönüşü; boşlukta puan penceresi
(sonuç temiz karede donduruldu); Kelime Avı'nda ipucu düğmesine basılan an (sonuç ekranında "1 ipucu" görünür); Hızlı Tekrar'da Bugün/Oyna sekmesi.

## Doğrulanacak kaynaklar
- "10 saniyede": içe aktar dokunuşundan liste hazır ekranına kayıtta ~6 sn (videodaki kronometre bunu gösterir); kilit ekranında kelimenin görünmesi kayıtta ~15 sn sürdü.
- "10 kelime · 2 dakika": uygulama metni, App/MainTabView.swift:326; "2 dakikalık Hızlı Tekrar", ReminderPlan.swift:22.
- Kelime Avı 6 kelime, 1:41, 1 ipucu; Boşluğu Doldur 60 sn, 15 doğru: kayıttaki sonuç ekranları.
- Tüm kelime, anlam ve cümleler kayıttaki uygulama ekranından.
