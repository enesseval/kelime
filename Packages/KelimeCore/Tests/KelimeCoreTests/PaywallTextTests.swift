import Testing
@testable import KelimeCore

@Suite struct PaywallTextTests {
    @Test func generalTriggersSpeakOfGerman() {
        for trigger in [PaywallTrigger.base, .moment, .german] {
            #expect(PaywallText.headline(trigger, german: 575) == "Telefonuna baktıkça öğren")
            #expect(PaywallText.germanReason(trigger, german: 575, learning: .en) == "İngilizce ücretsiz. Pro ile Almanca da açılır.")
            #expect(PaywallText.germanReason(trigger, german: 575, learning: .both) == "İngilizce ücretsiz. Pro ile Almanca da açılır.")
            #expect(PaywallText.germanReason(trigger, german: 575, learning: .de) == "İlk 100 kelime ücretsiz. Pro ile hepsi açılır.")
        }
        #expect(PaywallText.headline(.trialEnded, german: 575) == PaywallTrigger.trialEnded.headline())
        #expect(PaywallText.germanReason(.trialEnded, german: 575, learning: .en) == nil)
        #expect(PaywallText.headline(.share, german: 575) == "Listeni paylaş")
        #expect(PaywallText.germanReason(.share, german: 575, learning: .en) == nil)
    }

    @Test func withoutGermanWordsTheOldTexts() {
        #expect(PaywallText.headline(.base, german: 0) == "Kilit Kelime Pro")
        #expect(PaywallText.germanReason(.base, german: 0, learning: .en) == nil)
        #expect(PaywallText.germanReason(.german, german: 0, learning: .en) == "Almanca kelimelerin tamamı Pro ile açılır.")
        #expect(PaywallText.bullets(.base, german: 0, learning: .en) == ["Günde 24'e kadar yeni kelime", "Sınırsız kendi listen ve bulmaca arşivi"])
    }

    @Test func threeLinesAndTheReasonFirst() {
        let basic = ["Almanca 575 kelime (ilk 100 ücretsiz)", "Günde 24'e kadar yeni kelime", "Sınırsız kendi listen ve bulmaca arşivi"]
        #expect(PaywallText.bullets(.base, german: 575, learning: .en) == basic)
        #expect(PaywallText.bullets(.german, german: 575, learning: .both) == basic)
        #expect(PaywallText.bullets(.lists, german: 575, learning: .en) == [basic[2], basic[0], basic[1]])
        #expect(PaywallText.bullets(.archive, german: 575, learning: .en).first == basic[2])
        #expect(PaywallText.bullets(.rotation, german: 575, learning: .en) == [basic[1], basic[0], basic[2]])
        let extra: [(PaywallTrigger, String)] = [
            (.share, "Listeni linkle paylaş"), (.discover, "Keşfet'ten hazır listeler"),
            (.personalPuzzle, "Sana özel bulmaca"), (.examPlan, "Sınav planı: güne göre kelime hedefi"),
            (.garden, "Gece ve Sonbahar bahçe temaları"), (.mistakes, "Zorlandığın kelimelerin hepsini tekrar et"),
        ]
        for (trigger, line) in extra {
            #expect(PaywallText.bullets(trigger, german: 575, learning: .en) == [line] + basic)
        }
        for trigger in PaywallTrigger.allCases {
            #expect(PaywallText.bullets(trigger, german: 575, learning: .en).count <= 4)
        }
    }

    @Test func onlyGermanLinesHaveNoEnglishOnlyFeatures() {
        #expect(PaywallText.bullets(.base, german: 575, learning: .de)
            == ["Almanca 575 kelimenin tamamı", "Günde 24'e kadar yeni kelime", "Bulmaca arşivinin tamamı"])
        for trigger in PaywallTrigger.allCases {
            let lines = PaywallText.bullets(trigger, german: 575, learning: .de)
            #expect(lines.count <= 4)
            #expect(!lines.contains { $0.contains("listen") || $0.contains("Keşfet") || $0.contains("Sınav") })
        }
    }

    @Test func billingLineFollowsPlanAndOffer() {
        #expect(PaywallText.billing(.annual, price: "399,99 TL", intro: .trial) == "7 gün ücretsiz, sonra yılda 399,99 TL")
        #expect(PaywallText.billing(.annual, price: "399,99 TL", intro: .none) == "Yılda 399,99 TL, istediğin zaman iptal")
        #expect(PaywallText.billing(.annual, price: "399,99 TL", intro: .paidFirstYear(price: "279,99 TL", normal: "399,99 TL"))
            == "İlk yıl 279,99 TL, sonra yılda 399,99 TL")
        #expect(PaywallText.billing(.monthly, price: "49,99 TL", intro: .trial) == "Ayda 49,99 TL, istediğin zaman iptal")
        #expect(PaywallText.billing(.lifetime, price: "699,99 TL", intro: .trial) == "Tek ödeme, abonelik değil")
    }

    @Test func lockScreenWords() {
        #expect(SampleContent.paywallWords(learning: .en, german: 575).map(\.displayWord) == ["thrive", "der Schlüssel", "eager", "die Reise"])
        #expect(SampleContent.paywallWords(learning: .de, german: 575).map(\.displayWord) == ["der Schlüssel", "die Reise", "das Geschenk"])
        #expect(SampleContent.paywallWords(learning: .en, german: 0).allSatisfy { !$0.isGerman })
    }
}
