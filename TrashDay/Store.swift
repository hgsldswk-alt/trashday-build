import StoreKit
import SwiftUI
import UserNotifications
import WidgetKit

enum Launch {
    static let flags = ProcessInfo.processInfo.arguments
    static let testing = flags.contains("-ui-test")
    static let seeded = testing && flags.contains("-seed")
    static let unitTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    static var offline: Bool { testing || unitTests }
    static let productID = "com.hgsldswk.trashday.pro"
    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    static let feedback = "2522855586@qq.com"

    static var now: Date {
        guard seeded else { return .now }
        return Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 7, hour: 19, minute: 30)) ?? .now
    }

    static var storeURL: URL? {
        let raw = Bundle.main.object(forInfoDictionaryKey: "APP_STORE_ID") as? String ?? ""
        guard !raw.isEmpty, raw.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
        return URL(string: "https://apps.apple.com/app/id" + raw)
    }
}

enum Premium: String {
    case kinds, morning, holidays, calendar, share, places, widget
    var sample: Bool { self == .calendar || self == .share }
}

@MainActor final class TrashStore: ObservableObject {
    @Published private(set) var data: TrashData
    @Published private(set) var pro = false
    @Published private(set) var product: Product?
    @Published private(set) var purchasing = false
    @Published private(set) var now: Date
    @Published var notice: String?
    @Published var paywall: Premium?
    @Published var startupPaywall = false
    @Published var milestone: Int?
    @Published var askReview = false

    private var listener: Task<Void, Never>?
    let notifier = Notifier()

    var hasPro: Bool { pro }
    var place: Place { data.place }
    var today: Date { Days.cal.startOfDay(for: now) }
    var tomorrow: Date { Days.add(1, to: today) }

    init() {
        now = Launch.now
        if Launch.testing && Launch.flags.contains("-reset") {
            try? FileManager.default.removeItem(at: TrashFile.url)
        }
        var loaded = TrashFile.load()
        if Launch.seeded && loaded.place.kinds.isEmpty { loaded = Seed.data(today: Days.cal.startOfDay(for: Launch.now)) }
        data = loaded
        if Launch.flags.contains("-pro") { pro = true }
        let wantsFirst = Launch.testing ? Launch.flags.contains("-first-paywall") : !data.startupPaywallShown
        if wantsFirst {
            startupPaywall = true
            data.startupPaywallShown = true
        }
        TrashFile.save(data)
        notifier.onDone = { [weak self] id, date in self?.markDone(id, on: date) }
    }

    func start() async {
        refresh()
        guard !Launch.offline else { return }
        if listener == nil {
            listener = Task { [weak self] in
                for await update in StoreKit.Transaction.updates {
                    guard let self, case .verified(let t) = update, t.productID == Launch.productID else { continue }
                    await self.refreshEntitlement()
                    await t.finish()
                }
            }
        }
        await refreshEntitlement()
        product = try? await Product.products(for: [Launch.productID]).first
        notifier.schedule(data, pro: pro, from: now)
    }

    func refresh() {
        now = Launch.now
        let saved = TrashFile.load()
        if saved != data && !Launch.seeded { data = saved }
    }

    private func refreshEntitlement() async {
        var ok = false
        for await r in StoreKit.Transaction.currentEntitlements {
            if case .verified(let t) = r, t.productID == Launch.productID, t.revocationDate == nil { ok = true }
        }
        pro = ok
        if data.proCache != ok { change { $0.proCache = ok } }
    }

    func purchase() async -> Bool {
        guard !purchasing, !Launch.offline else { return false }
        purchasing = true
        defer { purchasing = false }
        if product == nil { product = try? await Product.products(for: [Launch.productID]).first }
        guard let product else { notice = L.t("purchase.unavailable"); return false }
        do {
            switch try await product.purchase() {
            case .success(.verified(let t)):
                await refreshEntitlement()
                await t.finish()
                return pro
            case .pending: notice = L.t("purchase.pending")
            case .userCancelled: break
            default: notice = L.t("purchase.failed")
            }
        } catch { notice = L.t("purchase.failed") }
        return false
    }

    func restore() async {
        guard !Launch.offline, !purchasing else { return }
        purchasing = true
        defer { purchasing = false }
        do {
            try await AppStore.sync()
            await refreshEntitlement()
            if !pro { notice = L.t("purchase.none") }
        } catch { notice = L.t("purchase.failed") }
    }


    func allow(_ f: Premium) -> Bool {
        if pro { return true }
        if f.sample && !data.samples.contains(f.rawValue) {
            change { $0.samples.append(f.rawValue) }
            return true
        }
        paywall = f
        return false
    }

    func canTry(_ f: Premium) -> Bool { pro || (f.sample && !data.samples.contains(f.rawValue)) }

    var canAddKind: Bool { pro || place.kinds.count < TrashData.freeKinds }


    func change(_ edit: (inout TrashData) -> Void) {
        var d = data
        edit(&d)
        guard d != data else { return }
        data = d
        TrashFile.save(d)
        guard !Launch.offline else { return }
        WidgetCenter.shared.reloadAllTimelines()
        notifier.schedule(d, pro: pro, from: now)
    }

    func editPlace(_ edit: (inout Place) -> Void) {
        change { d in
            var p = d.place
            edit(&p)
            d.place = p
        }
    }

    func apply(_ kinds: [Kind]) {
        let room = pro ? kinds.count : max(0, TrashData.freeKinds - place.kinds.count)
        editPlace { $0.kinds += kinds.prefix(room) }
        if kinds.count > room {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in self?.paywall = .kinds }
        }
    }

    func save(_ kind: Kind) {
        editPlace { p in
            if let i = p.kinds.firstIndex(where: { $0.id == kind.id }) { p.kinds[i] = kind } else { p.kinds.append(kind) }
        }
    }

    func delete(_ kind: Kind) {
        editPlace { $0.kinds.removeAll { $0.id == kind.id } }
    }

    func setOverride(_ date: Date, kind: Kind, collect: Bool) {
        editPlace { p in
            let key = Days.key(date)
            var o = p.overrides[key] ?? DayOverride()
            o.skip.removeAll { $0 == kind.id }
            o.add.removeAll { $0 == kind.id }
            let normally = kind.rules.contains { $0.matches(date) }
            if collect && !normally { o.add.append(kind.id) }
            if !collect && normally { o.skip.append(kind.id) }
            p.overrides[key] = (o.skip.isEmpty && o.add.isEmpty) ? nil : o
        }
    }

    func markDone(_ id: String, on date: Date) {
        let before = data.streak(today: today)
        change { $0.toggleDone(id, on: date) }
        let after = data.streak(today: today)
        if after > before, let m = [10, 50, 100, 300].first(where: { before < $0 && after >= $0 }), !data.milestones.contains(m) {
            change { $0.milestones.append(m) }
            milestone = m
        }
        let total = data.done.values.reduce(0) { $0 + $1.count }
        if total >= 3 && !data.reviewed && !Launch.testing {
            change { $0.reviewed = true }
            askReview = true
        }
    }

    func importCode(_ text: String) -> Bool {
        guard let p = ShareCode.read(text) else { return false }
        change { d in
            if let i = d.places.firstIndex(where: { $0.name == p.name }) { d.places[i] = p; d.current = i } else if pro || d.places.isEmpty {
                d.places.append(p); d.current = d.places.count - 1
            } else {
                d.places[d.current] = Place(id: d.place.id, name: d.place.name, kinds: p.kinds, overrides: p.overrides, yearEndOff: p.yearEndOff)
            }
        }
        return true
    }
}

final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    var onDone: ((String, Date) -> Void)?
    static let category = "TRASH"

    override init() {
        super.init()
        guard !Launch.offline else { return }
        let c = UNUserNotificationCenter.current()
        c.delegate = self
        let done = UNNotificationAction(identifier: "done", title: L.t("notify.done"), options: [])
        c.setNotificationCategories([UNNotificationCategory(identifier: Self.category, actions: [done], intentIdentifiers: [])])
    }

    func requestAuth() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func schedule(_ data: TrashData, pro: Bool, from now: Date) {
        guard !Launch.offline else { return }
        let c = UNUserNotificationCenter.current()
        c.removeAllPendingNotificationRequests()
        var added = 0
        for i in 0..<31 where added < 60 {
            let day = Days.add(i, to: Days.cal.startOfDay(for: now))
            let kinds = data.kinds(on: day)
            guard !kinds.isEmpty else { continue }
            let names = kinds.map(\.name).joined(separator: "・")
            if let eve = fire(Days.add(-1, to: day), data.eveTime), eve > now {
                add(c, id: "eve-\(Days.key(day))", title: L.f("notify.eve", names), body: kinds.compactMap { $0.memo.isEmpty ? nil : $0.memo }.first ?? L.t("notify.eve.body"), at: eve, day: day, kinds: kinds)
                added += 1
            }
            if pro && data.morningOn, let m = fire(day, data.morningTime), m > now {
                let t = kinds.compactMap(\.time).first.map { " " + L.f("notify.by", $0) } ?? ""
                add(c, id: "am-\(Days.key(day))", title: L.f("notify.today", names) + t, body: L.t("notify.today.body"), at: m, day: day, kinds: kinds)
                added += 1
            }
        }
    }

    private func fire(_ day: Date, _ hhmm: String) -> Date? {
        let p = hhmm.split(separator: ":").compactMap { Int($0) }
        guard p.count == 2 else { return nil }
        return Days.cal.date(bySettingHour: p[0], minute: p[1], second: 0, of: day)
    }

    private func add(_ c: UNUserNotificationCenter, id: String, title: String, body: String, at: Date, day: Date, kinds: [Kind]) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = Self.category
        content.userInfo = ["day": Days.key(day), "kinds": kinds.map(\.id)]
        let comps = Days.cal.dateComponents([.year, .month, .day, .hour, .minute], from: at)
        c.add(UNNotificationRequest(identifier: id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == "done" else { return }
        let info = response.notification.request.content.userInfo
        guard let key = info["day"] as? String, let day = Days.date(key), let ids = info["kinds"] as? [String] else { return }
        await MainActor.run { for id in ids { self.onDone?(id, day) } }
    }
}
