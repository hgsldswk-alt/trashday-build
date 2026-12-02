import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: TrashStore
    @State private var editing: Kind?
    @State private var importing = false
    @State private var showCalendar = false
    @State private var showSettings = false
    @State private var showSearch = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if store.place.kinds.isEmpty {
                        EmptyStart(importing: $importing)
                    } else {
                        hero
                        week
                        upcoming
                    }
                }
                .padding(16)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle(store.place.name)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityIdentifier("home.settings")
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { showSearch = true } label: { Image(systemName: "magnifyingglass") }
                        .accessibilityIdentifier("home.search")
                    Button {
                        if store.allow(.calendar) { showCalendar = true }
                    } label: { Image(systemName: "calendar") }
                        .accessibilityIdentifier("home.calendar")
                    Button { addKind() } label: { Image(systemName: "plus.circle.fill") }
                        .accessibilityIdentifier("home.add")
                }
            }
            .sheet(item: $editing) { KindEditor(kind: $0) }
            .sheet(isPresented: $importing) { ImportSheet() }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .navigationDestination(isPresented: $showCalendar) { CalendarView() }
            .navigationDestination(isPresented: $showSearch) { SearchView() }
            .onAppear {
                guard Launch.testing else { return }
                if Launch.flags.contains("-search-sample") { showSearch = true }
                if Launch.flags.contains("-open-calendar") || Launch.flags.contains("-open-share") { showCalendar = true }
                if Launch.flags.contains("-open-import") { importing = true }
                if Launch.flags.contains("-open-editor") { editing = store.place.kinds.dropFirst(2).first }
            }
        }
    }

    private func addKind() {
        guard store.canAddKind else { store.paywall = .kinds; return }
        editing = Templates.kind("burn", [.weekly([1])]).with(name: "")
    }

    private var focus: (day: Date, kinds: [Kind]) {
        let today = store.today
        let due = store.data.kinds(on: today)
        let done = Set(store.data.done[Days.key(today)] ?? [])
        let hour = Days.cal.component(.hour, from: store.now)
        if !due.isEmpty && hour < 12 && !due.allSatisfy({ done.contains($0.id) }) { return (today, due) }
        for i in 1..<60 {
            let d = Days.add(i, to: today)
            let k = store.data.kinds(on: d)
            if !k.isEmpty { return (d, k) }
        }
        return (Days.add(1, to: today), [])
    }

    private var hero: some View {
        let f = focus
        let rel = Fmt.relative(f.day, today: store.today)
        let done = Set(store.data.done[Days.key(f.day)] ?? [])
        let isToday = Days.cal.isDate(f.day, inSameDayAs: store.today)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L.f("hero.when", rel, Fmt.day(f.day))).font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.9))
                    Text(f.kinds.isEmpty ? L.t("hero.none") : f.kinds.map(\.name).joined(separator: "\n"))
                        .font(.system(size: 30, weight: .heavy, design: .rounded)).foregroundStyle(.white)
                        .minimumScaleFactor(0.6).lineLimit(3)
                        .accessibilityIdentifier("hero.kinds")
                    if let t = f.kinds.compactMap(\.time).first {
                        Label(L.f("notify.by", t), systemImage: "clock").font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.9))
                    }
                }
                Spacer(minLength: 8)
                ZStack {
                    Circle().fill(.white.opacity(0.22)).frame(width: 120, height: 120)
                    KindArt(art: f.kinds.first?.art ?? "empty", size: 104)
                }
            }
            if let memo = f.kinds.first(where: { !$0.memo.isEmpty })?.memo {
                Text(memo).font(.footnote).foregroundStyle(.white).padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
            }
            if isToday {
                HStack(spacing: 8) {
                    ForEach(f.kinds) { k in
                        Button { store.markDone(k.id, on: f.day) } label: {
                            Label(done.contains(k.id) ? L.t("done.yes") : L.f("done.button", k.name),
                                  systemImage: done.contains(k.id) ? "checkmark.circle.fill" : "hand.thumbsup")
                                .font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.7)
                                .padding(.vertical, 10).frame(maxWidth: .infinity)
                                .background(.white, in: Capsule()).foregroundStyle(Theme.teal)
                        }
                        .accessibilityIdentifier("hero.done")
                    }
                }
            }
        }
        .padding(18)
        .background(
            LinearGradient(colors: [Color(hex: f.kinds.first?.color ?? "#00A7AD"), Theme.teal], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 26, style: .continuous)
        )
        .shadow(color: Theme.teal.opacity(0.25), radius: 14, y: 6)
    }

    private var week: some View {
        HStack(spacing: 6) {
            ForEach(0..<7, id: \.self) { i in
                let d = Days.add(i, to: store.today)
                let kinds = store.data.kinds(on: d)
                VStack(spacing: 6) {
                    Text(Days.weekdayNames[Days.cal.component(.weekday, from: d) - 1]).font(.caption2.weight(.bold))
                        .foregroundStyle(i == 0 ? Theme.teal : Theme.muted)
                    Text("\(Days.cal.component(.day, from: d))").font(.subheadline.weight(.bold)).foregroundStyle(Theme.ink)
                    VStack(spacing: 2) {
                        ForEach(kinds.prefix(2)) { k in KindArt(art: k.art, size: 26) }
                        if kinds.isEmpty { Circle().fill(Theme.muted.opacity(0.2)).frame(width: 6, height: 6).frame(height: 26) }
                    }
                    .frame(height: 54, alignment: .top)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(i == 0 ? Theme.tealSoft : .clear, in: RoundedRectangle(cornerRadius: 14))
            }
        }
        .card()
        .accessibilityIdentifier("home.week")
    }

    private var upcoming: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L.t("home.kinds")).font(.headline).foregroundStyle(Theme.ink)
            ForEach(store.place.kinds.sorted { (store.data.next($0, from: store.today) ?? .distantFuture) < (store.data.next($1, from: store.today) ?? .distantFuture) }) { k in
                Button { editing = k } label: {
                    HStack(spacing: 12) {
                        KindArt(art: k.art, size: 46)
                            .frame(width: 56, height: 56)
                            .background(Color(hex: k.color).opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(k.name).font(.headline).foregroundStyle(Theme.ink)
                            Text(k.rules.map(\.text).joined(separator: " / ")).font(.caption).foregroundStyle(Theme.muted).lineLimit(2)
                        }
                        Spacer()
                        if let n = store.data.next(k, from: store.today) {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(Fmt.relative(n, today: store.today)).font(.subheadline.weight(.bold)).foregroundStyle(Color(hex: k.color))
                                Text(Fmt.day(n)).font(.caption2).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("kind.row")
            }
        }
        .card()
    }
}

extension Kind {
    func with(name: String) -> Kind {
        var k = self
        k.name = name
        return k
    }
}

struct EmptyStart: View {
    @EnvironmentObject private var store: TrashStore
    @Binding var importing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(spacing: 10) {
                KindArt(art: "empty", size: 200).frame(height: 110)
                Text(L.t("empty.title")).font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
                Text(L.t("empty.body")).font(.subheadline).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .card()

            Button { importing = true } label: {
                HStack(spacing: 12) {
                    Image(systemName: "doc.on.clipboard.fill").font(.title2).foregroundStyle(.white)
                        .frame(width: 48, height: 48).background(Theme.teal, in: RoundedRectangle(cornerRadius: 14))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.t("import.title")).font(.headline).foregroundStyle(Theme.ink)
                        Text(L.t("import.sub")).font(.caption).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                }
                .card()
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("empty.import")

            Text(L.t("empty.templates")).font(.headline).foregroundStyle(Theme.ink)
            ForEach(Templates.all) { t in
                Button { store.apply(t.kinds) } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: -8) {
                            ForEach(t.kinds) { KindArt(art: $0.art, size: 40) }
                        }
                        ForEach(t.kinds) { k in
                            HStack {
                                Circle().fill(Color(hex: k.color)).frame(width: 8, height: 8)
                                Text(k.name).font(.subheadline.weight(.semibold))
                                Spacer()
                                Text(k.rules.map(\.text).joined()).font(.subheadline).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                    .foregroundStyle(Theme.ink)
                    .card()
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("template." + t.id)
            }
        }
    }
}
