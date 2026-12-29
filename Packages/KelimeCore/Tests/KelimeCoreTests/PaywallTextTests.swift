import Testing
@testable import KelimeCore

@Suite struct PaywallTextTests {
    let germanOnly = [LanguageCount(language: .german, count: 575)]

    @Test func generalTriggersSpeakOfGerman() {
        for trigger in [PaywallTrigger.base, .moment, .language] {
            #expect(PaywallText.headline(trigger, languages: germanOnly) == "Telefonuna baktıkça öğren")
            #expect(PaywallText.reason(trigger, languages: germanOnly, learning: .en) == "İngilizce ücretsiz. Pro ile Almanca da açılır.")
            #expect(PaywallText.reason(trigger, languages: germanOnly, learning: .both) == "İngilizce ücretsiz. Pro ile Almanca da açılır.")
            #expect(PaywallText.reason(trigger, languages: germanOnly, learning: .de) == "İlk 100 kelime ücretsiz. Pro ile hepsi açılır.")
        }
        #expect(PaywallText.headline(.day3, languages: germanOnly) == PaywallTrigger.day3.headline())
        #expect(PaywallText.reason(.day3, languages: germanOnly, learning: .en) == nil)
        #expect(PaywallText.headline(.share, languages: germanOnly) == "Listeni paylaş")
        #expect(PaywallText.reason(.share, languages: germanOnly, learning: .en) == nil)
    }

    @Test func withoutGermanWordsTheOldTexts() {
        #expect(PaywallText.headline(.base, languages: []) == "Kilit Kelime Pro")
        #expect(PaywallText.reason(.base, languages: [], learning: .en) == nil)
        #expect(PaywallText.bullets(.base, languages: [], learning: .en) == ["Günde 24'e kadar yeni kelime", "Sınırsız kendi listen ve bulmaca arşivi"])
    }

    @Test func threeLinesAndTheReasonFirst() {
        let basic = ["Almanca 575 kelime (ilk 100 ücretsiz)", "Günde 24'e kadar yeni kelime", "Sınırsız kendi listen ve bulmaca arşivi"]
        #expect(PaywallText.bullets(.base, languages: germanOnly, learning: .en) == basic)
        #expect(PaywallText.bullets(.language, languages: germanOnly, learning: .both) == basic)
        #expect(PaywallText.bullets(.lists, languages: germanOnly, learning: .en) == [basic[2], basic[0], basic[1]])
        #expect(PaywallText.bullets(.archive, languages: germanOnly, learning: .en).first == basic[2])
        #expect(PaywallText.bullets(.rotation, languages: germanOnly, learning: .en) == [basic[1], basic[0], basic[2]])
        let extra: [(PaywallTrigger, String)] = [
            (.share, "Listeni linkle paylaş"), (.discover, "Keşfet'ten hazır listeler"),
            (.personalPuzzle, "Sana özel bulmaca"), (.examPlan, "Sınav planı: güne göre kelime hedefi"),
            (.garden, "Gece ve Sonbahar bahçe temaları"), (.mistakes, "Zorlandığın kelimelerin hepsini tekrar et"),
        ]
        for (trigger, line) in extra {
            #expect(PaywallText.bullets(trigger, languages: germanOnly, learning: .en) == [line] + basic)
        }
        for trigger in PaywallTrigger.allCases {
            #expect(PaywallText.bullets(trigger, languages: germanOnly, learning: .en).count <= 4)
        }
    }

    @Test func onlyGermanLinesHaveNoEnglishOnlyFeatures() {
        #expect(PaywallText.bullets(.base, languages: germanOnly, learning: .de)
            == ["Almanca 575 kelimenin tamamı", "Günde 24'e kadar yeni kelime", "Bulmaca arşivinin tamamı"])
        for trigger in PaywallTrigger.allCases {
            let lines = PaywallText.bullets(trigger, languages: germanOnly, learning: .de)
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
        #expect(SampleContent.paywallWords(learning: .en, languages: germanOnly).map(\.displayWord) == ["thrive", "der Schlüssel", "eager", "die Reise"])
        #expect(SampleContent.paywallWords(learning: .de, languages: germanOnly).map(\.displayWord) == ["der Schlüssel", "die Reise", "das Geschenk"])
        #expect(SampleContent.paywallWords(learning: .en, languages: []).allSatisfy { $0.isEnglish })
    }
}

@Suite struct PaywallWithoutPuzzleTests {
    private func count(_ code: String) -> LanguageCount {
        LanguageCount(language: Languages.named(code)!, count: 500, free: 100)
    }

    /// Russian and Arabic have no crossword, so nothing sold to their learners names one.
    @Test func noPuzzleIsPromisedWithoutOne() {
        for codes in [["ru"], ["ar"], ["ru", "ar"]] {
            let learning = LearningLanguage(codes)
            let languages = codes.map(count)
            var lines = TrialSummary.freeKept(learning) + TrialSummary.proUnlocks(learning, languages: languages)
            for trigger in [PaywallTrigger.base, .day3, .garden, .rotation, .mistakes] {
                let bullets = PaywallText.bullets(trigger, languages: languages, learning: learning)
                #expect(Set(bullets).count == bullets.count)
                lines += bullets
            }
            lines.append(learning.proLineWithoutEnglish)
            #expect(!learning.hasPuzzle)
            #expect(!lines.contains { $0.localizedCaseInsensitiveContains("bulmaca") })
        }
    }

    @Test func aPuzzleLanguageKeepsItsLines() {
        for codes in [["es"], ["ru", "fr"], ["en", "ar"]] {
            #expect(LearningLanguage(codes).hasPuzzle)
        }
        let learning = LearningLanguage(["es"])
        #expect(PaywallText.bullets(.base, languages: [count("es")], learning: learning).contains("Bulmaca arşivinin tamamı"))
        #expect(TrialSummary.freeKept(learning).contains("Günün Bulmacası"))
    }
}
