import Foundation
import Testing
@testable import KelimeCore

private struct Mock: InviteTransport {
    var answer: String?
    func send(_ body: [String: String]) async throws -> Data {
        guard let answer else { throw URLError(.notConnectedToInternet) }
        return Data(answer.utf8)
    }
}

struct InviteTests {
    // 1
    @Test func codeFormat() {
        #expect(InviteCode.normalize(" ab c d\n2 3 ") == "ABCD23")
        #expect(InviteCode.isValid("ABCD23"))
        #expect(!InviteCode.isValid("ABCD2"))
        #expect(!InviteCode.isValid("ABCD20"))
        #expect(!InviteCode.isValid("ABCDI2"))
        #expect(!InviteCode.isValid("abcd23"))
        #expect(InviteCode.alphabet.count == 31)
    }

    // 2
    @Test func codeRowLastsSevenDays() {
        let install = LocalDate(year: 2026, month: 12, day: 1)
        #expect(InviteRules.showsCodeRow(installDay: install, today: install.adding(days: 6), claimed: false))
        #expect(!InviteRules.showsCodeRow(installDay: install, today: install.adding(days: 7), claimed: false))
        #expect(!InviteRules.showsCodeRow(installDay: install, today: install, claimed: true))
    }

    // 4
    @Test func resultTexts() async {
        func claim(_ answer: String?) async -> InviteClaimResult {
            await InviteClient(transport: Mock(answer: answer)).claim(code: "abcd23", rcID: "r", device: "d", installedAt: "t")
        }
        #expect(await claim(#"{"ok":true,"granted":true}"#).message == "1 haftalık Pro üyeliğin tanımlandı. Arkadaşına da 1 hafta eklendi.")
        #expect(await claim(#"{"ok":true,"granted":false}"#).message == "Kodun kaydedildi. Pro üyeliğin birkaç dakika içinde hesabına tanımlanacak.")
        #expect(await claim(#"{"ok":false,"reason":"not_found"}"#).message == "Bu kod bulunamadı.")
        #expect(await claim(#"{"ok":false,"reason":"self"}"#).message == "Kendi kodunu kullanamazsın.")
        #expect(await claim(#"{"ok":false,"reason":"used"}"#).message == "Bu cihazda bir davet kodu zaten kullanıldı.")
        #expect(await claim(#"{"ok":false,"reason":"expired"}"#).message == "Davet kodları kurulumdan sonraki 7 gün içinde kullanılır.")
        #expect(await claim(nil).message == "Bağlanılamadı, birazdan tekrar dene.")
        #expect(await claim(#"{"error":"boom"}"#) == .error)
        #expect(await claim(#"{"ok":false,"reason":"zzz"}"#) == .error)
        #expect(await claim(#"{"ok":true,"granted":true}"#).signalResult == "ok")
    }

    @Test func statusParsing() async {
        let client = InviteClient(transport: Mock(answer: #"{"code":"ABCD23","joined":3,"weeks":3,"capped":false}"#))
        let status = await client.status(rcID: "r")
        #expect(status == InviteStatus(code: "ABCD23", joined: 3, weeks: 3, capped: false))
        #expect(status?.line == "3 arkadaşın katıldı · 3 hafta Pro kazandın")
        #expect(InviteStatus(code: "ABCD23", joined: 0, weeks: 0, capped: false).line == nil)
        #expect(InviteStatus(code: "ABCD23", joined: 10, weeks: 10, capped: true).line == "10 arkadaş sınırına ulaştın, teşekkürler!")
        #expect(await InviteClient(transport: Mock(answer: nil)).status(rcID: "r") == nil)
    }

    // 5
    @Test func linksCarryTheCodeOnlyWhenThereIsOne() {
        #expect(ShareLinkBuilder.link(source: "word") == "https://enesseval.github.io/kelime/indir.html?k=word&p=ios")
        #expect(ShareLinkBuilder.link(source: "word", code: "ABCD23") == "https://enesseval.github.io/kelime/indir.html?k=word&r=ABCD23&p=ios")
        #expect(ShareLinkBuilder.link(source: "word", code: "bad") == "https://enesseval.github.io/kelime/indir.html?k=word&p=ios")
        #expect(InviteRules.shareText(code: "ABCD23") == "Kilit ekranında her gün İngilizce kelime öğreniyorum. Kilit Kelime'yi kur, ABCD23 koduyla ikimiz de 1 hafta Pro kazanalım: https://enesseval.github.io/kelime/indir.html?k=invite&r=ABCD23&p=ios")
    }

    // 6
    @Test func bannerShowsNewWeeksOnce() {
        #expect(InviteRules.bannerWeeks(weeks: 0, lastSeen: 0) == nil)
        #expect(InviteRules.bannerWeeks(weeks: 2, lastSeen: 0) == 2)
        #expect(InviteRules.bannerWeeks(weeks: 2, lastSeen: 2) == nil)
        #expect(InviteRules.bannerWeeks(weeks: 10, lastSeen: 10) == nil)
        #expect(InviteRules.bannerText(2) == "2 arkadaşın katıldı, 2 hafta Pro eklendi.")
    }
}
