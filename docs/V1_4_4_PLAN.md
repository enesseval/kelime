# 1.4.4 planı: widget kurma oranı (taslak notlar, 22.12.2026)

> **25.12.2026:** hatırlatma kartı, Kilit çiçeği ve YDS fiyat düzeltmesi 1.4.4'e alındı; kesin kurallar `docs/SYNC.md`'de.
> Onboarding'in yeniden yapılması ve bağlamsal öneri (1 ve 2) bekliyor.
>
> **24.12.2026:** 1.4.4 yalnızca çökme düzeltmesi oldu (`docs/SYNC.md`). Bu plan 1.4.5 içindir.

Durum: taslak. Kullanıcıyla konuşulup kesinleşince kurallar `docs/SYNC.md`'ye girer, iki platforma birlikte verilir.

## Neden

TelemetryDeck, ilk görülme 01.11–08.12 kohortu (256 kişi, 22.12'de ölçüldü). Widget veri göndermez; "görülme" = uygulama açılışı.

| | Widget kuran (93, %36) | Kurmayan (163) |
|---|---|---|
| 7+ gün sonra hâlâ açan | %68 | %25 |
| 14+ gün sonra hâlâ açan | %52 | %4 |
| Son 7 günde aktif | %35 | %3 |

Widget kuran kullanıcı kalıyor, kurmayan neredeyse tamamen kayboluyor. Bu korelasyon, kısmen istekli kullanıcının kendini seçmesi de olabilir; ama 1.4.4'ün tek odağı bu.

**Hedef:** yeni kullanıcıda widget kurma oranı %36 → %55. Başarı ölçütü bu tek rakam ve 14. gün kalma.

## Araştırma özeti (22.12, researcher)

- Widget'a özgü, yayımlanmış kontrollü bir A/B sonucu yok. Kanıtlar platform dokümanları ve vaka yazıları.
- Ortak yön: kurulumu en ilgili anda önermek, gerçek önizleme göstermek, sürtünmeyi azaltmak.
- Harvest vakası (tek kaynak): onboarding'i widget kurulumunu bir "iş" yapacak şekilde yeniden kurmak, aktivasyonu %6,6 → %25,2 çıkarmış.
- Android: `AppWidgetManager.requestPinAppWidget` tek dokunuşla ana ekrana ekler (API 26+, launcher destekliyorsa; `isRequestPinAppWidgetSupported`). Sonuç garanti değil.
- iOS: widget programla eklenemez. `WidgetCenter.getCurrentConfigurations` güvenilmez (forumlarda yanlış sonuç bildirimleri). Dolaylı tespit: widget'ın timeline'ı çalışınca App Group'a "son render" zamanı yazar, uygulama okur.
- Yasak: widget kurmayana özellik kilitlemek (App Review 5.1.2(i), 3.2.2(x)), yanıltıcı ya da sürekli çıkan ekranlar.

Kaynaklar: developer.android.com (widget discovery-promotion, discoverability), developer.apple.com (widget suggestions in Smart Stacks, App Review Guidelines), nikolaylechev.com/work/widgets, asowin.com.

## Yapılacaklar (öncelik sırası, öneri)

1. **Onboarding'deki widget adımı yeniden.**
   - Gerçek boyutta kilit ekranı önizlemesi (kendi kelimesiyle).
   - Adım adım kısa animasyonlu rehber (iOS: kilit ekranına uzun bas › Özelleştir › widget ekle).
   - Android: "Ana ekrana ekle" düğmesi → `requestPinAppWidget`; desteklenmiyorsa rehber.
   - "Ekledim" doğrulaması: iOS heartbeat ile, Android `getAppWidgetIds` ile. Kurulmadıysa "Sonra" seçeneği kalır (zorlama yok).
2. **Bağlamsal öneri.** İlk hızlı tekrarı ya da ilk 5 kelimeyi bitirince, widget yoksa tek seferlik kart: "Bu kelimeleri kilit ekranında gör".
3. **Kurmayana sarı uyarı (kullanıcı kararı 22.12: yalnız uygulama içi).**
   - Bugün ekranında sarı "!" kart: "Widget ekli değil. Kelimeler kilit ekranına gelmiyor, tam verim için ekle (30 sn)." Düğme "Ekle" (rehber / Android pin), ve "Ekledim" + kapat.
   - Gösterim: 1. ve 3. gün, en fazla 2 kez; kapatılınca o gün çıkmaz. Ayarlar'daki "Widget" satırında widget yokken küçük sarı nokta kalır.
   - iOS'ta tespit dolaylı (heartbeat), yanlış uyarı olabilir: "Ekledim" kartı kalıcı kapatır. Özellik kilitlenmez (App Review 5.1.2(i)).
4. **Kurunca ödül: "Kilit çiçeği" (karar 22.12).** İlk widget tespitinde bir kez bahçeye özel bir bitki eklenir; kısa kutlama ekranı ("Kilit ekranın artık bahçene bağlı"). Bitki kalıcıdır, solmaz, bahçede ayrı bir yerde durur, bahçe paylaşım görselinde görünür. Görseli `design/bahce/` kurallarıyla çizilir. Neden: kullanıcı kendi bahçesinde gördüğü bir şeyi daha çok sahiplenir; seri dondurma görünmez kalırdı.
5. **Ayarlar/Profil'de "Widget kurulu / değil" satırı.** Değilse rehberi açar.

## Ölçüm (yeni olaylar, iki platform aynı ad)

- `widget.prompt.shown` {source: onboarding / firstReview / day1 / day3 / settings}
- `widget.prompt.tapped` {source}
- `widget.pin.requested` (Android), `widget.pin.result` {supported}
- `widget.detected` {kind: lock / home / standby} — ilk tespitte bir kez
- `widget.lost` — tespit edilen widget 3 gün render etmezse

Analiz: kurma oranı kaynağa göre; kuran/kurmayan 7. ve 14. gün kalma (TelemetryDeck playground, clientUser groupBy; filtered aggregator içinde `count` kullan).

## Açık sorular (kullanıcıya)

- Widget adımı onboarding'de kaçıncı sırada olsun, seviye testinden önce mi sonra mı?

## 1.4.5 hata listesi

- **YDS planı fiyatı para birimini yok sayıyor** (24.12'de iOS simülatöründe görüldü: ABD mağazasında $1.99 yerine
  "1,99 TL"). `PurchaseManager.ydsPlanPrice` tutarı hep "TL" ile yazıyor. Kural `lifetimeCampaignPrice` ile aynı olsun:
  `currencyCode == "TRY"` ise `YDSPlan.priceText`, değilse mağazanın kendi metni. Türkiye mağazasında görünmez;
  mağazanın ödeme penceresi doğru tutarı gösterir. Android'de aynı yol kontrol edilecek. iOS [ ] Android [ ]
