import SwiftUI

enum RuleType: String, CaseIterable, Identifiable {
    case weekly, everyN, nth, weekRow, monthDay, monthEnd, dates
    var id: String { rawValue }

    init(_ r: Rule) {
        switch r {
        case .weekly: self = .weekly
        case .everyN: self = .everyN
        case .nth: self = .nth
        case .weekRow: self = .weekRow
        case .monthDay: self = .monthDay
        case .monthEnd: self = .monthEnd
        case .dates: self = .dates
        }
    }
}

struct KindEditor: View {
    @EnvironmentObject private var store: TrashStore
    @Environment(\.dismiss) private var dismiss
    @State private var kind: Kind
    @State private var type: RuleType
    @State private var days: Set<Int>
    @State private var weeks: Set<Int>
    @State private var weekday: Int
    @State private var everyN: Int
    @State private var anchor: Date
    @State private var monthDay: Int
    @State private var dates: Set<DateComponents>
    @State private var hasTime: Bool
    @State private var time: Date
    private let isNew: Bool

    init(kind: Kind) {
        _kind = State(initialValue: kind)
        let r = kind.rules.first ?? .weekly([1])
        _type = State(initialValue: RuleType(r))
        var d: Set<Int> = [1], w: Set<Int> = [2, 4], wd = 3, n = 2, a = Date(), md = 1, ds = Set<DateComponents>()
        switch r {
        case .weekly(let x): d = Set(x)
        case .everyN(let an, let k): n = k; a = Days.date(an) ?? Date()
        case .nth(let x, let y), .weekRow(let x, let y): w = Set(x); wd = y
        case .monthDay(let x): md = x
        case .monthEnd: break
        case .dates(let x): ds = Set(x.compactMap { Days.date($0).map { Days.cal.dateComponents([.calendar, .era, .year, .month, .day], from: $0) } })
        }
        _days = State(initialValue: d); _weeks = State(initialValue: w); _weekday = State(initialValue: wd)
        _everyN = State(initialValue: n); _anchor = State(initialValue: a); _monthDay = State(initialValue: md); _dates = State(initialValue: ds)
        _hasTime = State(initialValue: kind.time != nil)
        let p = (kind.time ?? "08:30").split(separator: ":").compactMap { Int($0) }
        _time = State(initialValue: Days.cal.date(bySettingHour: p.first ?? 8, minute: p.last ?? 30, second: 0, of: Date()) ?? Date())
        isNew = kind.name.isEmpty
    }

    private var rule: Rule {
        switch type {
        case .weekly: return .weekly(days.sorted())
        case .everyN: return .everyN(anchor: Days.key(anchor), weeks: everyN)
        case .nth: return .nth(weeks: weeks.sorted(), weekday: weekday)
        case .weekRow: return .weekRow(weeks: weeks.sorted(), weekday: weekday)
        case .monthDay: return .monthDay(monthDay)
        case .monthEnd: return .monthEnd
        case .dates: return .dates(dates.compactMap { Days.cal.date(from: $0).map(Days.key) }.sorted())
        }
    }

    private var result: Kind {
        var k = kind
        if k.name.trimmingCharacters(in: .whitespaces).isEmpty { k.name = L.t("kind." + k.art) }
        k.rules = [rule]
        let hm = Days.cal.dateComponents([.hour, .minute], from: time)
        k.time = hasTime ? String(format: "%02d:%02d", hm.hour ?? 0, hm.minute ?? 0) : nil
        return k
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(L.t("kind." + kind.art), text: $kind.name)
                        .accessibilityIdentifier("editor.name")
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                        ForEach(Templates.arts, id: \.self) { a in
                            Button {
                                kind.art = a
                                kind.color = Templates.colors[a] ?? kind.color
                            } label: {
                                VStack(spacing: 2) {
                                    KindArt(art: a, size: 44)
                                    Text(L.t("kind." + a)).font(.caption2).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(Theme.ink)
                                }
                                .frame(maxWidth: .infinity).padding(.vertical, 6)
                                .background(Color(hex: Templates.colors[a] ?? "#00C2C7").opacity(kind.art == a ? 0.28 : 0.08), in: RoundedRectangle(cornerRadius: 14))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(kind.art == a ? Color(hex: Templates.colors[a] ?? "#00C2C7") : .clear, lineWidth: 2))
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("art." + a)
                        }
                    }
                }

                Section(L.t("editor.rule")) {
                    Picker(L.t("editor.type"), selection: $type) {
                        ForEach(RuleType.allCases) { Text(L.t("type." + $0.rawValue)).tag($0) }
                    }
                    .accessibilityIdentifier("editor.type")
                    ruleControls
                }

                Section(footer: Text(L.t("editor.preview.hint"))) {
                    MonthPreview(kind: result, place: store.place, today: store.today)
                }

                Section {
                    Toggle(isOn: Binding(get: { kind.skipHolidays }, set: { v in
                        if !v || store.hasPro { kind.skipHolidays = v } else { store.paywall = .holidays }
                    })) {
                        Label(L.t("editor.holidays"), systemImage: store.hasPro ? "flag" : "lock.fill")
                    }
                    Toggle(L.t("editor.time"), isOn: $hasTime)
                    if hasTime { DatePicker(L.t("editor.time.at"), selection: $time, displayedComponents: .hourAndMinute) }
                    TextField(L.t("editor.memo"), text: $kind.memo, axis: .vertical).lineLimit(2...4)
                        .accessibilityIdentifier("editor.memo")
                }

                if !isNew {
                    Section {
                        Button(L.t("delete"), role: .destructive) { store.delete(kind); dismiss() }
                    }
                }
            }
            .navigationTitle(isNew ? L.t("editor.new") : kind.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.t("save")) { store.save(result); dismiss() }
                        .accessibilityIdentifier("editor.save")
                        .disabled(type == .weekly && days.isEmpty || (type == .nth || type == .weekRow) && weeks.isEmpty)
                }
            }
        }
    }

    @ViewBuilder private var ruleControls: some View {
        switch type {
        case .weekly:
            DayPicker(selected: $days)
        case .everyN:
            Stepper(L.f("editor.everyN", everyN), value: $everyN, in: 2...8)
            DatePicker(L.t("editor.anchor"), selection: $anchor, displayedComponents: .date)
        case .nth, .weekRow:
            HStack {
                ForEach(1...5, id: \.self) { w in
                    Button { if weeks.contains(w) { weeks.remove(w) } else { weeks.insert(w) } } label: {
                        Text(L.f("editor.nth", w)).font(.subheadline.weight(.bold)).frame(maxWidth: .infinity).padding(.vertical, 8)
                            .background(weeks.contains(w) ? Theme.teal : Theme.tealSoft, in: Capsule())
                            .foregroundStyle(weeks.contains(w) ? .white : Theme.ink)
                    }
                    .buttonStyle(.plain)
                }
            }
            DayPicker(selected: Binding(get: { [weekday] }, set: { if let d = $0.subtracting([weekday]).first { weekday = d } }))
            if type == .weekRow { Text(L.t("editor.weekRow.hint")).font(.caption).foregroundStyle(Theme.muted) }
        case .monthDay:
            Stepper(L.f("rule.monthDay", monthDay), value: $monthDay, in: 1...31)
        case .monthEnd:
            Text(L.t("rule.monthEnd"))
        case .dates:
            MultiDatePicker(L.t("type.dates"), selection: $dates)
        }
    }
}

struct DayPicker: View {
    @Binding var selected: Set<Int>

    var body: some View {
        HStack(spacing: 6) {
            ForEach([1, 2, 3, 4, 5, 6, 0], id: \.self) { d in
                Button { if selected.contains(d) { selected.remove(d) } else { selected.insert(d) } } label: {
                    Text(Days.weekdayNames[d]).font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity).frame(height: 36)
                        .background(selected.contains(d) ? Theme.teal : Theme.tealSoft, in: Circle())
                        .foregroundStyle(selected.contains(d) ? .white : (d == 0 ? Theme.rose : Theme.ink))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("day.\(d)")
            }
        }
    }
}

struct MonthPreview: View {
    let kind: Kind
    let place: Place
    let today: Date

    var body: some View {
        var data = TrashData()
        data.places = [Place(id: place.id, name: place.name, kinds: [kind], overrides: [:], yearEndOff: place.yearEndOff)]
        return VStack(alignment: .leading, spacing: 4) {
            Text(today.formatted(.dateTime.year().month(.wide))).font(.subheadline.weight(.bold))
            HStack(spacing: 2) {
                ForEach(0..<7, id: \.self) { Text(Days.weekdayNames[$0]).font(.caption2).foregroundStyle($0 == 0 ? Theme.rose : Theme.muted).frame(maxWidth: .infinity) }
            }
            ForEach(Array(MonthWeeks.rows(today).enumerated()), id: \.offset) { _, week in
                HStack(spacing: 2) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, d in
                        if let d {
                            let hit = !data.kinds(on: d).isEmpty
                            Text("\(Days.cal.component(.day, from: d))").font(.caption.weight(hit ? .bold : .regular))
                                .frame(width: 28, height: 28)
                                .background(hit ? Color(hex: kind.color) : .clear, in: Circle())
                                .foregroundStyle(hit ? .white : Theme.ink)
                                .frame(maxWidth: .infinity)
                        } else {
                            Color.clear.frame(maxWidth: .infinity, maxHeight: 28)
                        }
                    }
                }
            }
        }
        .accessibilityIdentifier("editor.preview")
    }
}
