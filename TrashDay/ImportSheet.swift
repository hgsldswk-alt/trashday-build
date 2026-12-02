import SwiftUI

struct ImportSheet: View {
    @EnvironmentObject private var store: TrashStore
    @Environment(\.dismiss) private var dismiss
    @State private var text = Launch.flags.contains("-import-sample")
        ? "普通ごみ：火曜日 金曜日（8:30~10:30）\n資源ごみ：木曜日（9:30~11:30）\nプラスチック資源：月曜日（9:30~11:30）\n古紙・衣類：第2・第4水曜日（8:30~10:30）"
        : ""

    private var found: [Kind] { Importer.kinds(from: Importer.parse(text)) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(1...3, id: \.self) { i in
                            HStack(alignment: .top, spacing: 10) {
                                Text("\(i)").font(.caption.weight(.heavy)).foregroundStyle(.white)
                                    .frame(width: 22, height: 22).background(Theme.teal, in: Circle())
                                Text(L.t("import.step\(i)")).font(.subheadline).foregroundStyle(Theme.ink)
                            }
                        }
                    }
                    .card()

                    ZStack(alignment: .topLeading) {
                        TextEditor(text: $text)
                            .frame(minHeight: 140)
                            .scrollContentBackground(.hidden)
                            .accessibilityIdentifier("import.text")
                        if text.isEmpty {
                            Text(L.t("import.placeholder")).font(.callout).foregroundStyle(Theme.muted.opacity(0.7)).padding(.top, 8).padding(.leading, 5)
                                .allowsHitTesting(false)
                        }
                    }
                    .card()

                    Button {
                        if let s = UIPasteboard.general.string { text = s }
                    } label: {
                        Label(L.t("import.paste"), systemImage: "doc.on.clipboard").font(.headline)
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Theme.tealSoft, in: Capsule()).foregroundStyle(Theme.teal)
                    }
                    .accessibilityIdentifier("import.pasteButton")

                    if !text.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(found.isEmpty ? L.t("import.none") : L.f("import.found", found.count)).font(.headline).foregroundStyle(Theme.ink)
                            ForEach(found) { k in
                                HStack(spacing: 12) {
                                    KindArt(art: k.art, size: 40)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(k.name).font(.subheadline.weight(.bold))
                                        Text(k.rules.map(\.text).joined(separator: " / ") + (k.time.map { "　" + L.f("notify.by", $0) } ?? ""))
                                            .font(.caption).foregroundStyle(Theme.muted)
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                        .accessibilityIdentifier("import.result")
                    }
                }
                .padding(16)
            }
            .background(Theme.cream.ignoresSafeArea())
            .navigationTitle(L.t("import.nav"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.t("import.add")) { store.apply(found); dismiss() }
                        .disabled(found.isEmpty)
                        .accessibilityIdentifier("import.add")
                }
            }
        }
    }
}
