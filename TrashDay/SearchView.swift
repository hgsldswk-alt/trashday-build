import SwiftUI

struct SearchView: View {
    @EnvironmentObject private var store: TrashStore
    @State private var query: String = {
        guard Launch.flags.contains("-search-sample") else { return "" }
        let l = Locale.preferredLanguages.first ?? "en"
        return l.hasPrefix("ja") ? "ペット" : l.hasPrefix("zh") ? "瓶" : "bottle"
    }()

    private var lang: String { Locale.preferredLanguages.first ?? "en" }

    private func display(_ item: Bunbetsu.Item) -> String {
        if lang.hasPrefix("ja") { return item.id }
        if lang.hasPrefix("zh") { return item.zh }
        return item.en
    }

    private var mine: [Kind] {
        let k = query.trimmingCharacters(in: .whitespaces)
        guard !k.isEmpty else { return [] }
        return store.place.kinds.filter { $0.name.localizedCaseInsensitiveContains(k) || $0.memo.localizedCaseInsensitiveContains(k) }
    }

    var body: some View {
        List {
            if query.isEmpty {
                Section {
                    Text(L.t("search.hint")).font(.subheadline).foregroundStyle(Theme.muted)
                }
                Section(L.t("search.popular")) {
                    ForEach(["ペットボトル", "スプレー缶", "電球", "牛乳パック", "乾電池", "布団"], id: \.self) { id in
                        if let item = Bunbetsu.items.first(where: { $0.id == id }) { row(item) }
                    }
                }
            }
            if !mine.isEmpty {
                Section(L.t("search.mine")) {
                    ForEach(mine) { k in kindLine(k, title: k.name, memo: k.memo) }
                }
            }
            let found = Bunbetsu.search(query)
            if !found.isEmpty {
                Section(footer: Text(L.t("search.disclaimer"))) {
                    ForEach(found) { row($0) }
                }
            } else if !query.isEmpty && mine.isEmpty {
                Text(L.t("search.none")).foregroundStyle(Theme.muted)
            }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: L.t("search.prompt"))
        .navigationTitle(L.t("search.title"))
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("search.list")
    }

    private func row(_ item: Bunbetsu.Item) -> some View {
        let kind = store.place.kinds.first { $0.art == item.art }
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                KindArt(art: item.art, size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(display(item)).font(.headline).foregroundStyle(Theme.ink)
                    Text(L.t("kind." + item.art)).font(.subheadline.weight(.semibold)).foregroundStyle(Color(hex: Templates.colors[item.art] ?? "#00A7AD"))
                }
                Spacer()
                if let kind, let n = store.data.next(kind, from: store.today) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(Fmt.relative(n, today: store.today)).font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
                        Text(Fmt.day(n)).font(.caption2).foregroundStyle(Theme.muted)
                    }
                } else {
                    Text(L.t("search.notset")).font(.caption).foregroundStyle(Theme.muted)
                }
            }
            if !item.tip.isEmpty {
                Text(L.t(item.tip)).font(.caption).foregroundStyle(Theme.muted)
            }
        }
        .padding(.vertical, 2)
        .accessibilityIdentifier("search.row")
    }

    private func kindLine(_ k: Kind, title: String, memo: String) -> some View {
        HStack(spacing: 12) {
            KindArt(art: k.art, size: 36)
            VStack(alignment: .leading) {
                Text(title).font(.headline)
                if !memo.isEmpty { Text(memo).font(.caption).foregroundStyle(Theme.muted) }
            }
            Spacer()
            if let n = store.data.next(k, from: store.today) {
                Text(Fmt.relative(n, today: store.today)).font(.subheadline.weight(.bold)).foregroundStyle(Theme.teal)
            }
        }
    }
}
