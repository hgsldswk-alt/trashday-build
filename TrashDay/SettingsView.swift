import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: TrashStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var importing = false
    @State private var pasteCode = false
    @State private var code = ""
    @State private var shareCode: String?
    @State private var newPlace = false
    @State private var placeName = ""

    private func time(_ hhmm: String) -> Date {
        let p = hhmm.split(separator: ":").compactMap { Int($0) }
        return Days.cal.date(bySettingHour: p.first ?? 20, minute: p.last ?? 0, second: 0, of: Date()) ?? Date()
    }

    private func hhmm(_ d: Date) -> String {
        let c = Days.cal.dateComponents([.hour, .minute], from: d)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                if !store.hasPro {
                    Section {
                        Button { store.paywall = .kinds } label: {
                            HStack(spacing: 12) {
                                KindArt(art: "empty", size: 60).frame(width: 60)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L.t("pro.row")).font(.headline).foregroundStyle(Theme.ink)
                                    Text(L.t("pro.row.sub")).font(.caption).foregroundStyle(Theme.muted)
                                }
                            }
                        }
                        .accessibilityIdentifier("settings.pro")
                    }
                }

                Section(L.t("settings.places")) {
                    Picker(L.t("settings.place"), selection: Binding(get: { store.data.current }, set: { i in store.change { $0.current = i } })) {
                        ForEach(store.data.places.indices, id: \.self) { Text(store.data.places[$0].name).tag($0) }
                    }
                    Button { if store.hasPro { newPlace = true } else { store.paywall = .places } } label: {
                        Label(L.t("settings.place.add"), systemImage: store.hasPro ? "plus" : "lock.fill")
                    }
                }

                Section(L.t("settings.notify")) {
                    DatePicker(L.t("settings.eve"), selection: Binding(get: { time(store.data.eveTime) }, set: { v in store.change { $0.eveTime = hhmm(v) } }), displayedComponents: .hourAndMinute)
                    Toggle(isOn: Binding(get: { store.data.morningOn }, set: { v in
                        if !v || store.hasPro { store.change { $0.morningOn = v } } else { store.paywall = .morning }
                    })) { Label(L.t("settings.morning"), systemImage: store.hasPro ? "sunrise" : "lock.fill") }
                    if store.data.morningOn {
                        DatePicker(L.t("settings.morning.at"), selection: Binding(get: { time(store.data.morningTime) }, set: { v in store.change { $0.morningTime = hhmm(v) } }), displayedComponents: .hourAndMinute)
                    }
                    Button(L.t("settings.notify.allow")) { Task { _ = await store.notifier.requestAuth(); store.change { $0.eveTime = $0.eveTime } } }
                }

                Section(footer: Text(L.t("settings.yearEnd.hint"))) {
                    Toggle(isOn: Binding(get: { store.place.yearEndOff }, set: { v in
                        if !v || store.hasPro { store.editPlace { $0.yearEndOff = v } } else { store.paywall = .holidays }
                    })) { Label(L.t("settings.yearEnd"), systemImage: store.hasPro ? "snowflake" : "lock.fill") }
                        .accessibilityIdentifier("settings.yearEnd")
                }

                Section(L.t("settings.data")) {
                    Button { importing = true } label: { Label(L.t("import.title"), systemImage: "doc.on.clipboard") }
                    Button {
                        if store.allow(.share) { shareCode = ShareCode.make(store.place) }
                    } label: { Label(L.t("settings.code.share"), systemImage: "person.2") }
                        .accessibilityIdentifier("settings.code.share")
                    Button { code = UIPasteboard.general.string ?? ""; pasteCode = true } label: { Label(L.t("settings.code.paste"), systemImage: "arrow.down.doc") }
                    Button { Task { await store.restore() } } label: { Label(L.t("restore"), systemImage: "arrow.clockwise") }
                }

                Section {
                    if let url = Launch.storeURL.flatMap({ URL(string: $0.absoluteString + "?action=write-review") }) {
                        Button { openURL(url) } label: { Label(L.t("settings.rate"), systemImage: "star") }
                    }
                    Button {
                        if let url = URL(string: "mailto:2522855586@qq.com?subject=Trash%20Day%20\(Launch.version)%20Feedback") { openURL(url) }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Label(L.t("settings.feedback"), systemImage: "envelope")
                            Text(Launch.feedback).font(.caption).foregroundStyle(Theme.muted)
                        }
                    }
                    .accessibilityIdentifier("settings.feedback")
                }
            }
            .navigationTitle(L.t("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(L.t("done")) { dismiss() } } }
            .sheet(isPresented: $importing) { ImportSheet() }
            .sheet(item: Binding(get: { shareCode.map(CodeItem.init) }, set: { shareCode = $0?.text })) { c in
                ShareSheet(items: [L.f("settings.code.message", store.place.name) + "\n" + c.text])
            }
            .alert(L.t("settings.code.paste"), isPresented: $pasteCode) {
                TextField("GOMI1:…", text: $code)
                Button(L.t("import.add")) { if !store.importCode(code) { store.notice = L.t("settings.code.bad") } }
                Button(L.t("cancel"), role: .cancel) {}
            }
            .alert(L.t("settings.place.add"), isPresented: $newPlace) {
                TextField(L.t("settings.place.name"), text: $placeName)
                Button(L.t("save")) {
                    let name = placeName.isEmpty ? L.t("place.parents") : placeName
                    store.change { $0.places.append(Place(name: name)); $0.current = $0.places.count - 1 }
                    placeName = ""
                }
                Button(L.t("cancel"), role: .cancel) {}
            }
        }
    }
}

struct CodeItem: Identifiable { let text: String; var id: String { text } }

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

struct PaywallView: View {
    @EnvironmentObject private var store: TrashStore
    @Environment(\.dismiss) private var dismiss
    let feature: Premium?

    private let perks: [(String, String)] = [
        ("square.grid.3x3.fill", "pro.perk.kinds"), ("sunrise.fill", "pro.perk.morning"), ("flag.fill", "pro.perk.holidays"),
        ("calendar", "pro.perk.calendar"), ("person.2.fill", "pro.perk.share"), ("house.fill", "pro.perk.places"),
        ("rectangle.on.rectangle", "pro.perk.widget"),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    HStack(spacing: -14) {
                        ForEach(["burn", "plastic", "bottle", "paper"], id: \.self) { KindArt(art: $0, size: 78) }
                    }
                    Text(L.t("pro.title")).font(.system(size: 26, weight: .heavy, design: .rounded)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
                        .accessibilityIdentifier("paywall.title")
                    if let feature {
                        Text(L.t("pro.why." + feature.rawValue)).font(.subheadline).foregroundStyle(Theme.teal).multilineTextAlignment(.center)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(perks, id: \.1) { icon, key in
                            HStack(spacing: 12) {
                                Image(systemName: icon).foregroundStyle(.white).frame(width: 34, height: 34).background(Theme.teal, in: RoundedRectangle(cornerRadius: 10))
                                Text(L.t(key)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                    Text(L.t("pro.free")).font(.footnote).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    Button {
                        Task { if await store.purchase() { dismiss() } }
                    } label: {
                        Text(L.f("pro.buy", store.product?.displayPrice ?? "US$2.99")).font(.headline)
                            .frame(maxWidth: .infinity).padding(.vertical, 16)
                            .background(Theme.teal, in: Capsule()).foregroundStyle(.white)
                    }
                    .accessibilityIdentifier("paywall.buy")
                    Text(L.t("pro.once")).font(.caption).foregroundStyle(Theme.muted)
                    Button(L.t("restore")) { Task { await store.restore() } }.font(.footnote)
                }
                .padding(20)
            }
            .background(Theme.cream.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.muted) }
                        .accessibilityIdentifier("paywall.close")
                }
            }
        }
    }
}

struct MilestoneView: View {
    @Environment(\.dismiss) private var dismiss
    let count: Int

    @MainActor private var image: UIImage {
        let v = VStack(spacing: 14) {
            HStack(spacing: -12) { ForEach(["burn", "plastic", "bottle"], id: \.self) { KindArt(art: $0, size: 90) } }
            Text(L.f("milestone.title", count)).font(.system(size: 30, weight: .heavy, design: .rounded)).foregroundStyle(Theme.ink)
            Text(L.t("milestone.body")).font(.headline).foregroundStyle(Theme.muted)
            Text(L.t("share.tags")).font(.caption.weight(.bold)).foregroundStyle(Theme.teal)
        }
        .padding(30).frame(width: 360).background(Theme.cream)
        let r = ImageRenderer(content: v)
        r.scale = 3
        return r.uiImage ?? UIImage()
    }

    var body: some View {
        VStack(spacing: 20) {
            Image(uiImage: image).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 20)).padding()
            ShareLink(item: Image(uiImage: image), message: Text(ShareCard.caption(L.f("milestone.title", count))),
                      preview: SharePreview(L.f("milestone.title", count), image: Image(uiImage: image))) {
                Label(L.t("share"), systemImage: "square.and.arrow.up").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Theme.teal, in: Capsule()).foregroundStyle(.white)
            }
            .padding(.horizontal)
            Button(L.t("done")) { dismiss() }
        }
        .background(Theme.cream.ignoresSafeArea())
    }
}
