import XCTest
@testable import TrashDay

final class TrashTests: XCTestCase {
    private func d(_ s: String) -> Date { Days.date(s)! }

    func testWeeklyAndNth() {
        XCTAssertTrue(Rule.weekly([2, 5]).matches(d("2026-12-01")))
        XCTAssertFalse(Rule.weekly([2, 5]).matches(d("2026-12-02")))
        let r = Rule.nth(weeks: [2, 4], weekday: 3)
        XCTAssertEqual((1...31).filter { r.matches(d(String(format: "2026-12-%02d", $0))) }, [9, 23])
    }

    func testWeekRowDiffersFromNth() {
        let row = Rule.weekRow(weeks: [2], weekday: 1)
        let nth = Rule.nth(weeks: [1], weekday: 1)
        XCTAssertTrue(row.matches(d("2026-08-03")))
        XCTAssertTrue(nth.matches(d("2026-08-03")))
        XCTAssertFalse(Rule.weekRow(weeks: [1], weekday: 1).matches(d("2026-08-03")))
    }

    func testEveryNAndMonthRules() {
        let r = Rule.everyN(anchor: "2026-12-01", weeks: 2)
        XCTAssertTrue(r.matches(d("2026-12-15")))
        XCTAssertFalse(r.matches(d("2026-12-08")))
        XCTAssertFalse(r.matches(d("2026-11-17")))
        XCTAssertTrue(Rule.monthEnd.matches(d("2026-02-28")))
        XCTAssertTrue(Rule.monthDay(15).matches(d("2026-12-15")))
        XCTAssertTrue(Rule.dates(["2026-12-20"]).matches(d("2026-12-20")))
    }

    func testHolidaysYearEndAndOverrides() {
        var k = Templates.kind("burn", [.weekly([1])])
        k.skipHolidays = true
        var data = TrashData(places: [Place(name: "x", kinds: [k])])
        XCTAssertTrue(data.kinds(on: d("2026-11-23")).isEmpty) // 勤労感謝の日（月）
        XCTAssertEqual(data.kinds(on: d("2026-11-30")).count, 1)
        data.places[0].yearEndOff = true
        var p = data.places[0]
        p.kinds[0].skipHolidays = false
        p.kinds[0].rules = [.weekly([4, 5, 6])]
        data.places[0] = p
        XCTAssertTrue(data.kinds(on: d("2026-12-31")).isEmpty)
        XCTAssertTrue(data.kinds(on: d("2027-01-02")).isEmpty)
        XCTAssertEqual(data.kinds(on: d("2027-01-07")).count, 1)
        data.places[0].overrides["2027-01-02"] = DayOverride(add: [k.id])
        XCTAssertEqual(data.kinds(on: d("2027-01-02")).count, 1)
        data.places[0].overrides["2027-01-07"] = DayOverride(skip: [k.id])
        XCTAssertTrue(data.kinds(on: d("2027-01-07")).isEmpty)
    }

    func testImporterOfficialSamples() {
        let expect: [(String, String)] = [
            ("月曜日、木曜日", "W1,4"), ("第2水曜日", "N2:3"), ("３回目の金曜日", "N3:5"),
            ("水・土曜日", "W3,6"), ("火・金曜日", "W2,5"), ("月曜日 木曜日（8:30~10:30）", "W1,4"),
            ("「かん・びん」「ペットボトル」は毎週水曜日に収集します。", "W3"), ("第1木曜日", "N1:4"),
            ("第2・第4月曜日", "N2,4:1"), ("月・木", "W1,4"),
        ]
        for (text, want) in expect {
            let got = Importer.parseCell(text).map { r -> String in
                switch r {
                case .weekly(let x): return "W" + x.sorted().map(String.init).joined(separator: ",")
                case .nth(let w, let wd): return "N" + w.map(String.init).joined(separator: ",") + ":\(wd)"
                default: return "?"
                }
            }.joined(separator: " ")
            XCTAssertEqual(got, want, text)
        }
        XCTAssertTrue(Importer.parseCell("対象地域と曜日については、令和9年2月から変更").isEmpty)
    }

    func testImporterTableAndLines() {
        let table = "地区名\t可燃ごみ、発火性危険物\t不燃ごみ\t粗大ごみ【事前申込制】\tプラスチック資源、電池類\n東区　相生町\t月曜日、木曜日\t第2水曜日\t\t水曜日"
        let a = Importer.kinds(from: Importer.parse(table))
        XCTAssertEqual(a.map(\.art), ["burn", "nonburn", "plastic"])
        XCTAssertEqual(a[0].name, "可燃ごみ")
        let lines = "普通ごみ：火曜日 金曜日（8:30~10:30）\n資源ごみ：木曜日（9:30~11:30）\nプラスチック資源：月曜日（9:30~11:30）"
        let b = Importer.parse(lines)
        XCTAssertEqual(b.count, 3)
        XCTAssertEqual(b[0].time, "08:30")
        XCTAssertEqual(Importer.kinds(from: b).map(\.art), ["burn", "bottle", "plastic"])
    }

    func testShareCodeRoundTrip() {
        let p = Place(name: "実家", kinds: [Templates.kind("plastic", [.nth(weeks: [1, 3], weekday: 2)])], yearEndOff: true)
        let code = ShareCode.make(p)
        XCTAssertTrue(code.hasPrefix("GOMI1:"))
        let back = ShareCode.read("家のゴミ日です " + code)
        XCTAssertEqual(back?.name, "実家")
        XCTAssertEqual(back?.kinds.first?.rules, p.kinds.first?.rules)
        XCTAssertNotEqual(back?.id, p.id)
        XCTAssertNil(ShareCode.read("GOMI1:@@@"))
    }

    func testStreakAndNext() {
        let k = Templates.kind("burn", [.weekly([2, 5])])
        var data = TrashData(places: [Place(name: "x", kinds: [k])])
        data.toggleDone(k.id, on: d("2026-12-01"))
        data.toggleDone(k.id, on: d("2026-12-04"))
        XCTAssertEqual(data.streak(today: d("2026-12-07")), 2)
        XCTAssertEqual(data.next(k, from: d("2026-12-07")).map(Days.key), "2026-12-08")
        data.toggleDone(k.id, on: d("2026-12-04"))
        XCTAssertEqual(data.streak(today: d("2026-12-07")), 0)
    }

    func testEncodingKeepsRules() throws {
        let k = Templates.kind("paper", [.everyN(anchor: "2026-12-05", weeks: 3), .monthEnd])
        let data = try JSONEncoder().encode(TrashData(places: [Place(name: "x", kinds: [k])]))
        let back = try JSONDecoder().decode(TrashData.self, from: data)
        XCTAssertEqual(back.places[0].kinds[0].rules, k.rules)
    }

    func testBunbetsuSearch() {
        XCTAssertEqual(Bunbetsu.search("スプレー").first?.art, "can")
        XCTAssertEqual(Bunbetsu.search("light bulb").first?.art, "nonburn")
        XCTAssertEqual(Bunbetsu.search("牛奶").first?.art, "paper")
        XCTAssertTrue(Bunbetsu.search("  ").isEmpty)
        XCTAssertEqual(Set(Bunbetsu.items.map(\.id)).count, Bunbetsu.items.count, "no duplicate items")
        XCTAssertTrue(Bunbetsu.items.allSatisfy { Templates.arts.contains($0.art) })
    }

    func testHolidayTable() {
        XCTAssertTrue(Holidays.isHoliday(d("2026-05-06"))) // 振替休日
        XCTAssertTrue(Holidays.isHoliday(d("2026-09-22"))) // 国民の休日
        XCTAssertTrue(Holidays.isHoliday(d("2027-03-22"))) // 春分の日（日）の振替
        XCTAssertFalse(Holidays.isHoliday(d("2026-12-07")))
    }
}
