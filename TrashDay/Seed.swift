import Foundation

enum Seed {
    static func data(today: Date) -> TrashData {
        var burn = Templates.kind("burn", [.weekly([2, 5])])
        burn.memo = L.t("seed.memo.burn")
        burn.time = "08:30"
        burn.skipHolidays = false
        let plastic = Templates.kind("plastic", [.weekly([3])])
        let bottle = Templates.kind("bottle", [.nth(weeks: [1, 3], weekday: 4)])
        let pet = Templates.kind("pet", [.nth(weeks: [2, 4], weekday: 1)])
        let paper = Templates.kind("paper", [.weekRow(weeks: [2, 4], weekday: 6)])
        var place = Place(name: L.t("place.home"), kinds: [burn, plastic, bottle, pet, paper])
        place.yearEndOff = true
        var d = TrashData(places: [place])
        for i in 1...42 {
            let day = Days.add(-i, to: today)
            let ids = d.kinds(on: day).map(\.id)
            if !ids.isEmpty { d.done[Days.key(day)] = ids }
        }
        d.startupPaywallShown = true
        return d
    }
}
