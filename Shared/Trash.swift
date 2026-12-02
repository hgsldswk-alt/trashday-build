import Foundation

final class TrashResources {}

enum L {
    static func t(_ key: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: Bundle(for: TrashResources.self), value: key, comment: "")
    }
    static func f(_ key: String, _ args: CVarArg...) -> String {
        String(format: t(key), locale: Locale.current, arguments: args)
    }
}

enum Rule: Codable, Hashable {
    case weekly([Int])
    case everyN(anchor: String, weeks: Int)
    case nth(weeks: [Int], weekday: Int)
    case weekRow(weeks: [Int], weekday: Int)
    case monthDay(Int)
    case monthEnd
    case dates([String])

    func matches(_ date: Date, cal: Calendar = Days.cal) -> Bool {
        let c = cal.dateComponents([.year, .month, .day, .weekday], from: date)
        let wd = (c.weekday ?? 1) - 1
        let day = c.day ?? 1
        switch self {
        case .weekly(let days):
            return days.contains(wd)
        case .everyN(let anchor, let weeks):
            guard let a = Days.date(anchor), weeks > 0 else { return false }
            let start = cal.startOfDay(for: a), d = cal.startOfDay(for: date)
            guard d >= start, cal.component(.weekday, from: start) == c.weekday else { return false }
            let diff = cal.dateComponents([.day], from: start, to: d).day ?? 0
            return (diff / 7) % weeks == 0
        case .nth(let weeks, let weekday):
            return wd == weekday && weeks.contains((day - 1) / 7 + 1)
        case .weekRow(let weeks, let weekday):
            var sunday = cal
            sunday.firstWeekday = 1
            return wd == weekday && weeks.contains(sunday.component(.weekOfMonth, from: date))
        case .monthDay(let n):
            return day == n
        case .monthEnd:
            return cal.range(of: .day, in: .month, for: date)?.count == day
        case .dates(let list):
            return list.contains(Days.key(date))
        }
    }

    var text: String {
        let names = Days.weekdayNames
        switch self {
        case .weekly(let days):
            return days.count == 7 ? L.t("rule.everyday") : L.f("rule.weekly", days.sorted().map { names[$0] }.joined(separator: "・"))
        case .everyN(let anchor, let weeks):
            let wd = Days.date(anchor).map { names[Days.cal.component(.weekday, from: $0) - 1] } ?? ""
            return weeks == 2 ? L.f("rule.biweekly", wd) : L.f("rule.everyN", weeks, wd)
        case .nth(let weeks, let weekday):
            return L.f("rule.nth", weeks.sorted().map(String.init).joined(separator: "・"), names[weekday])
        case .weekRow(let weeks, let weekday):
            return L.f("rule.weekRow", weeks.sorted().map(String.init).joined(separator: "・"), names[weekday])
        case .monthDay(let n):
            return L.f("rule.monthDay", n)
        case .monthEnd:
            return L.t("rule.monthEnd")
        case .dates(let list):
            return L.f("rule.dates", list.count)
        }
    }
}

struct Kind: Codable, Identifiable, Hashable {
    var id = UUID().uuidString
    var name: String
    var art: String
    var color: String
    var rules: [Rule]
    var skipHolidays = false
    var memo = ""
    var time: String?
}

struct DayOverride: Codable, Hashable {
    var skip: [String] = []
    var add: [String] = []
}

struct Place: Codable, Identifiable, Hashable {
    var id = UUID().uuidString
    var name: String
    var kinds: [Kind] = []
    var overrides: [String: DayOverride] = [:]
    var yearEndOff = false
}

struct TrashData: Codable, Equatable {
    var places: [Place] = [Place(name: L.t("place.home"))]
    var current = 0
    var eveTime = "20:00"
    var morningTime = "06:30"
    var morningOn = false
    var done: [String: [String]] = [:]
    var samples: [String] = []
    var milestones: [Int] = []
    var reviewed = false
    var proCache = false
    var startupPaywallShown = false

    static let freeKinds = 3

    var place: Place {
        get { places.indices.contains(current) ? places[current] : places[0] }
        set { if places.indices.contains(current) { places[current] = newValue } else { places[0] = newValue } }
    }

    func kinds(on date: Date, in place: Place? = nil) -> [Kind] {
        let p = place ?? self.place
        let key = Days.key(date)
        let o = p.overrides[key] ?? DayOverride()
        let off = p.yearEndOff && Days.isYearEnd(date)
        return p.kinds.filter { k in
            if o.add.contains(k.id) { return true }
            if o.skip.contains(k.id) || off { return false }
            if k.skipHolidays && Holidays.isHoliday(date) { return false }
            return k.rules.contains { $0.matches(date) }
        }
    }

    func next(_ kind: Kind, from date: Date) -> Date? {
        for i in 0..<400 {
            guard let d = Days.cal.date(byAdding: .day, value: i, to: date) else { break }
            if kinds(on: d).contains(where: { $0.id == kind.id }) { return d }
        }
        return nil
    }

    func streak(today: Date) -> Int {
        var count = 0
        for i in 0..<730 {
            guard let d = Days.cal.date(byAdding: .day, value: -i, to: today) else { break }
            let due = kinds(on: d).map(\.id)
            if due.isEmpty { continue }
            let did = Set(done[Days.key(d)] ?? [])
            if due.allSatisfy(did.contains) {
                count += due.count
            } else if i == 0 {
                continue
            } else {
                break
            }
        }
        return count
    }

    mutating func toggleDone(_ kindID: String, on date: Date) {
        let key = Days.key(date)
        var list = done[key] ?? []
        if let i = list.firstIndex(of: kindID) { list.remove(at: i) } else { list.append(kindID) }
        done[key] = list.isEmpty ? nil : list
    }
}

enum Days {
    static var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        return c
    }()

    private static let lock = NSLock()
    private static var formatters: [String: DateFormatter] = [:]

    private static func formatter() -> DateFormatter {
        lock.lock(); defer { lock.unlock() }
        let tz = cal.timeZone.identifier
        if let f = formatters[tz] { return f }
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = cal.timeZone
        f.dateFormat = "yyyy-MM-dd"
        formatters[tz] = f
        return f
    }

    static func key(_ date: Date) -> String { formatter().string(from: date) }
    static func date(_ key: String) -> Date? { formatter().date(from: key) }

    static var weekdayNames: [String] {
        (0..<7).map { L.t("wd.\($0)") }
    }

    static func isYearEnd(_ date: Date) -> Bool {
        let c = cal.dateComponents([.month, .day], from: date)
        return (c.month == 12 && c.day == 31) || (c.month == 1 && (c.day ?? 9) <= 3)
    }

    static func add(_ days: Int, to date: Date) -> Date {
        cal.date(byAdding: .day, value: days, to: date) ?? date
    }
}

enum Holidays {
    static let list: Set<String> = [
        "2026-01-01", "2026-01-12", "2026-02-11", "2026-02-23", "2026-03-20", "2026-04-29", "2026-05-03", "2026-05-04",
        "2026-05-05", "2026-05-06", "2026-07-20", "2026-08-11", "2026-09-21", "2026-09-22", "2026-09-23", "2026-10-12",
        "2026-11-03", "2026-11-23",
        "2027-01-01", "2027-01-11", "2027-02-11", "2027-02-23", "2027-03-21", "2027-03-22", "2027-04-29", "2027-05-03",
        "2027-05-04", "2027-05-05", "2027-07-19", "2027-08-11", "2027-09-20", "2027-09-23", "2027-10-11", "2027-11-03",
        "2027-11-23",
        "2028-01-01", "2028-01-10", "2028-02-11", "2028-02-23", "2028-03-20", "2028-04-29", "2028-05-03", "2028-05-04",
        "2028-05-05", "2028-07-17", "2028-08-11", "2028-09-18", "2028-09-22", "2028-10-09", "2028-11-03", "2028-11-23",
    ]

    static func isHoliday(_ date: Date) -> Bool { list.contains(Days.key(date)) }
}

enum Templates {
    static let arts = ["burn", "nonburn", "plastic", "bottle", "can", "pet", "paper", "bulky"]
    static let colors = ["burn": "#F26B5B", "nonburn": "#5B6B7F", "plastic": "#F2B33D", "bottle": "#3FA66B",
                         "can": "#3A86D1", "pet": "#F59E5B", "paper": "#A9774A", "bulky": "#8C7B6B"]

    static func kind(_ art: String, _ rules: [Rule]) -> Kind {
        Kind(name: L.t("kind." + art), art: art, color: colors[art] ?? "#00C2C7", rules: rules)
    }

    struct Template: Identifiable {
        let id: String
        let kinds: [Kind]
    }

    static var all: [Template] {
        [
            Template(id: "a", kinds: [kind("burn", [.weekly([1, 4])]), kind("plastic", [.weekly([3])]), kind("nonburn", [.nth(weeks: [2, 4], weekday: 3)])]),
            Template(id: "b", kinds: [kind("burn", [.weekly([2, 5])]), kind("plastic", [.weekly([1])]), kind("bottle", [.nth(weeks: [1, 3], weekday: 3)])]),
            Template(id: "c", kinds: [kind("burn", [.weekly([1, 4])]), kind("paper", [.weekly([6])]), kind("pet", [.nth(weeks: [2, 4], weekday: 2)])]),
            Template(id: "d", kinds: [kind("burn", [.weekly([3, 6])]), kind("can", [.weekly([1])]), kind("nonburn", [.nth(weeks: [1], weekday: 4)])]),
        ]
    }

    static func art(for name: String) -> String {
        let n = name.lowercased()
        let table: [(String, [String])] = [
            ("nonburn", ["不燃", "燃えない", "燃やせない", "non-burn", "不可燃"]),
            ("burn", ["可燃", "燃える", "燃やす", "普通ごみ", "家庭ごみ", "生ごみ", "burnable", "可燃垃圾"]),
            ("plastic", ["プラ", "plastic", "塑料"]),
            ("pet", ["ペット", "pet"]),
            ("bottle", ["ビン", "びん", "瓶", "bottle", "glass", "資源"]),
            ("can", ["缶", "かん", "can"]),
            ("paper", ["紙", "古紙", "段ボール", "雑がみ", "paper", "cardboard"]),
            ("bulky", ["粗大", "bulky"]),
        ]
        return table.first { $0.1.contains { n.contains($0) } }?.0 ?? "burn"
    }
}

enum Importer {
    static let dayChars = Array("日月火水木金土")

    static func normalize(_ s: String) -> String {
        var t = String(s.map { c -> Character in
            if let v = "０１２３４５６７８９".firstIndex(of: c) { return Character(String("０１２３４５６７８９".distance(from: "０１２３４５６７８９".startIndex, to: v))) }
            return c == "：" ? ":" : c
        })
        t = t.replacingOccurrences(of: "、", with: "・").replacingOccurrences(of: ",", with: "・").replacingOccurrences(of: "，", with: "・")
        t = t.replacingOccurrences(of: "･", with: "・")
        return t
    }

    private static func regex(_ p: String) -> NSRegularExpression { try! NSRegularExpression(pattern: p) }

    private static func replace(_ s: String, _ p: String, _ with: String) -> String {
        regex(p).stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: with)
    }

    private static func matches(_ s: String, _ p: String) -> [[String]] {
        regex(p).matches(in: s, range: NSRange(s.startIndex..., in: s)).map { m in
            (0..<m.numberOfRanges).map { i in
                Range(m.range(at: i), in: s).map { String(s[$0]) } ?? ""
            }
        }
    }

    static func parseCell(_ text: String) -> [Rule] {
        var t = normalize(text)
        t = replace(t, "[（(][^）)]*[）)]", "")
        t = replace(t, "\\d+月\\d+日の収集はありません。?", "")
        t = replace(t, "(?<!曜)([日月火水木金土])(?=・[日月火水木金土](?:・[日月火水木金土])*曜)", "$1曜")
        var rules: [Rule] = []
        let nthPattern = "((?:第?[1-5](?:回目)?[・と]?)+)の?([日月火水木金土])曜"
        for m in matches(t, nthPattern) {
            let weeks = Set(m[1].compactMap { Int(String($0)) }.filter { (1...5).contains($0) })
            if let d = dayChars.firstIndex(of: Character(m[2])), !weeks.isEmpty {
                rules.append(.nth(weeks: weeks.sorted(), weekday: d))
            }
        }
        let rest = replace(t, "((?:第?[1-5](?:回目)?[・と]?)+)の?[日月火水木金土]曜日?", "")
        var days: [Int] = []
        if !matches(rest, "^\\s*[日月火水木金土](?:・[日月火水木金土])*\\s*$").isEmpty {
            days = rest.compactMap { dayChars.firstIndex(of: $0) }
        } else {
            days = matches(rest, "([日月火水木金土])曜").compactMap { dayChars.firstIndex(of: Character($0[1])) }
        }
        var seen = Set<Int>()
        let unique = days.filter { seen.insert($0).inserted }
        if !unique.isEmpty { rules.append(.weekly(unique)) }
        return rules
    }

    static func time(in text: String) -> String? {
        guard let m = matches(normalize(text), "(\\d{1,2})[:：](\\d{2})").first, let h = Int(m[1]) else { return nil }
        return String(format: "%02d:%@", h, m[2])
    }

    struct Found: Identifiable {
        let id = UUID()
        var name: String
        var rules: [Rule]
        var time: String?
    }

    static func parse(_ text: String) -> [Found] {
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        var out: [Found] = []
        for line in lines {
            let parts = matches(line, "^([^：:\\t]{1,20})[：:]\\s*(.+)$")
            guard let m = parts.first else { continue }
            let rules = parseCell(m[2])
            if !rules.isEmpty { out.append(Found(name: m[1].trimmingCharacters(in: .whitespaces), rules: rules, time: time(in: m[2]))) }
        }
        if !out.isEmpty { return out }
        let tabbed = lines.filter { $0.contains("\t") }
        if tabbed.count >= 2 {
            let header = tabbed[0].components(separatedBy: "\t").map { $0.trimmingCharacters(in: .whitespaces) }
            let row = tabbed[tabbed.count - 1].components(separatedBy: "\t").map { $0.trimmingCharacters(in: .whitespaces) }
            for (i, name) in header.enumerated() where i > 0 && i < row.count {
                if name.contains("申込") || row[i].contains("申込") { continue }
                let rules = parseCell(row[i])
                if !rules.isEmpty { out.append(Found(name: name, rules: rules, time: time(in: row[i]))) }
            }
        }
        return out
    }

    static func kinds(from found: [Found]) -> [Kind] {
        found.map { f in
            let art = Templates.art(for: f.name)
            let short = f.name.components(separatedBy: CharacterSet(charactersIn: "、,・（(")).first ?? f.name
            return Kind(name: String(short.prefix(14)), art: art, color: Templates.colors[art] ?? "#00C2C7", rules: f.rules, time: f.time)
        }
    }
}

enum ShareCode {
    static let prefix = "GOMI1:"

    static func make(_ place: Place) -> String {
        var p = place
        p.overrides = p.overrides.filter { Days.date($0.key).map { $0 >= Days.add(-1, to: Date()) } ?? false }
        guard let data = try? JSONEncoder().encode(p) else { return "" }
        let b = data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
        return prefix + b
    }

    static func read(_ text: String) -> Place? {
        guard let r = text.range(of: prefix) else { return nil }
        var b = String(text[r.upperBound...]).components(separatedBy: .whitespacesAndNewlines).first ?? ""
        b = b.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while b.count % 4 != 0 { b += "=" }
        guard let data = Data(base64Encoded: b), var p = try? JSONDecoder().decode(Place.self, from: data) else { return nil }
        p.id = UUID().uuidString
        return p
    }
}

enum TrashFile {
    static let group = "group.com.hgsldswk.trashday"
    static var url: URL {
        let base = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
            ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let test = ProcessInfo.processInfo.arguments.contains("-ui-test")
        return base.appendingPathComponent(test ? "trash-uitest.json" : "trash.json")
    }

    static func load() -> TrashData {
        guard let data = try? Data(contentsOf: url), let d = try? JSONDecoder().decode(TrashData.self, from: data) else { return TrashData() }
        return d
    }

    static func save(_ d: TrashData) {
        if let data = try? JSONEncoder().encode(d) { try? data.write(to: url, options: .atomic) }
    }
}
