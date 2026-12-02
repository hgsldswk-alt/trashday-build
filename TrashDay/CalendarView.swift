import CoreImage.CIFilterBuiltins
import SwiftUI

struct CalendarView: View {
    @EnvironmentObject private var store: TrashStore
    @State private var offset = 0
    @State private var picked: PickedDay?
    @State private var shareImage: ShareImage?

    private var month: Date { Days.cal.date(byAdding: .month, value: offset, to: store.today) ?? store.today }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Button { offset -= 1 } label: { Image(systemName: "chevron.left") }
                    Spacer()
                    Text(month.formatted(.dateTime.year().month(.wide))).font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
                    Spacer()
                    Button { offset += 1 } label: { Image(systemName: "chevron.right") }
                        .accessibilityIdentifier("calendar.next")
                }
                MonthGrid(month: month, data: store.data, today: store.today) { picked = PickedDay(date: $0) }
                    .card()
                legend
                Button {
                    if store.allow(.share) {
                        shareImage = ShareImage(image: ShareCard.render(month: month, data: store.data, today: store.today))
                    }
                } label: {
                    Label(L.t("calendar.share"), systemImage: "square.and.arrow.up").font(.headline)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Theme.teal, in: Capsule()).foregroundStyle(.white)
                }
                .accessibilityIdentifier("calendar.share")
            }
            .padding(16)
        }
        .background(Theme.cream.ignoresSafeArea())
        .navigationTitle(L.t("calendar.title"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if Launch.testing && Launch.flags.contains("-open-share") {
                shareImage = ShareImage(image: ShareCard.render(month: month, data: store.data, today: store.today))
            }
        }
        .sheet(item: $picked) { DaySheet(date: $0.date).presentationDetents([.medium]) }
        .sheet(item: $shareImage) { s in
            ShareLink(item: Image(uiImage: s.image), message: Text(ShareCard.caption(L.t("share.title"))),
                      preview: SharePreview(L.t("calendar.share"), image: Image(uiImage: s.image))) {
                VStack(spacing: 12) {
                    Image(uiImage: s.image).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 16)).padding()
                        .accessibilityIdentifier("share.preview")
                    Label(L.t("share"), systemImage: "square.and.arrow.up").font(.headline)
                }
            }
            .presentationDetents([.large])
        }
    }

    private var legend: some View {
        FlowLayout(spacing: 8) {
            ForEach(store.place.kinds) { KindChip(kind: $0) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct PickedDay: Identifiable { let date: Date; var id: String { Days.key(date) } }
struct ShareImage: Identifiable { let id = UUID(); let image: UIImage }

struct MonthGrid: View {
    let month: Date
    let data: TrashData
    let today: Date
    var onTap: ((Date) -> Void)?

    var body: some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                ForEach(0..<7, id: \.self) { Text(Days.weekdayNames[$0]).font(.caption2.weight(.bold)).foregroundStyle($0 == 0 ? Theme.rose : Theme.muted).frame(maxWidth: .infinity) }
            }
            ForEach(Array(MonthWeeks.rows(month).enumerated()), id: \.offset) { _, week in
                HStack(spacing: 3) {
                    ForEach(Array(week.enumerated()), id: \.offset) { _, d in
                        if let d { cell(d) } else { Color.clear.frame(maxWidth: .infinity, minHeight: 62) }
                    }
                }
            }
        }
        .accessibilityIdentifier("calendar.grid")
    }

    @ViewBuilder private func cell(_ d: Date) -> some View {
                let day = Days.cal.component(.day, from: d)
                let kinds = data.kinds(on: d)
                let off = data.place.yearEndOff && Days.isYearEnd(d)
                let isToday = Days.cal.isDate(d, inSameDayAs: today)
                VStack(spacing: 1) {
                    Text("\(day)").font(.caption.weight(isToday ? .heavy : .semibold))
                        .foregroundStyle(isToday ? .white : (Holidays.isHoliday(d) || Days.cal.component(.weekday, from: d) == 1 ? Theme.rose : Theme.ink))
                        .frame(width: 22, height: 22).background(isToday ? Theme.teal : .clear, in: Circle())
                    if off {
                        Text(L.t("calendar.off")).font(.system(size: 9, weight: .bold)).foregroundStyle(Theme.muted)
                    }
                    HStack(spacing: -6) {
                        ForEach(kinds.prefix(2)) { KindArt(art: $0.art, size: 24) }
                    }
                    if let k = kinds.first {
                        Text(k.name).font(.system(size: 8, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6).foregroundStyle(Color(hex: k.color))
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 62, alignment: .top)
                .padding(.vertical, 2)
                .background(off ? Theme.muted.opacity(0.12) : (kinds.isEmpty ? .clear : Color(hex: kinds[0].color).opacity(0.10)), in: RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
                .onTapGesture { onTap?(d) }
    }
}

enum MonthWeeks {
    static func rows(_ month: Date) -> [[Date?]] {
        let first = Days.cal.dateInterval(of: .month, for: month)!.start
        let lead = Days.cal.component(.weekday, from: first) - 1
        let count = Days.cal.range(of: .day, in: .month, for: first)?.count ?? 30
        var cells: [Date?] = Array(repeating: nil, count: lead) + (0..<count).map { Days.add($0, to: first) }
        while cells.count % 7 != 0 { cells.append(nil) }
        return stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<$0 + 7]) }
    }
}

struct DaySheet: View {
    @EnvironmentObject private var store: TrashStore
    let date: Date

    var body: some View {
        NavigationStack {
            List {
                Section(footer: Text(L.t("day.hint"))) {
                    ForEach(store.place.kinds) { k in
                        let on = store.data.kinds(on: date).contains { $0.id == k.id }
                        Toggle(isOn: Binding(get: { on }, set: { store.setOverride(date, kind: k, collect: $0) })) {
                            HStack { KindArt(art: k.art, size: 32); Text(k.name) }
                        }
                    }
                }
                if Holidays.isHoliday(date) {
                    Label(L.t("day.holiday"), systemImage: "flag.fill").foregroundStyle(Theme.rose)
                }
            }
            .navigationTitle(Fmt.day(date))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 { x = 0; y += row + spacing; row = 0 }
            x += size.width + spacing
            row = max(row, size.height)
        }
        return CGSize(width: width, height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, row: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += row + spacing; row = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            row = max(row, size.height)
        }
    }
}

enum ShareCard {
    static func caption(_ title: String) -> String {
        [title, Launch.storeURL?.absoluteString, L.t("share.tags")].compactMap { $0 }.joined(separator: "\n")
    }

    @MainActor static func render(month: Date, data: TrashData, today: Date) -> UIImage {
        let view = VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L.t("share.title")).font(.system(size: 26, weight: .heavy, design: .rounded)).foregroundStyle(Theme.ink)
                    Text(month.formatted(.dateTime.year().month(.wide)) + "・" + data.place.name).font(.headline).foregroundStyle(Theme.muted)
                }
                Spacer()
                KindArt(art: data.place.kinds.first?.art ?? "empty", size: 70)
            }
            MonthGrid(month: month, data: data, today: today).padding(10).background(.white, in: RoundedRectangle(cornerRadius: 18))
            FlowLayout(spacing: 6) { ForEach(data.place.kinds) { KindChip(kind: $0) } }
            HStack(spacing: 12) {
                if let qr = QR.image(Launch.storeURL?.absoluteString ?? "https://apps.apple.com") {
                    Image(uiImage: qr).interpolation(.none).resizable().frame(width: 76, height: 76)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(L.t("share.app")).font(.headline).foregroundStyle(Theme.ink)
                    Text(L.t("share.tags")).font(.caption.weight(.semibold)).foregroundStyle(Theme.teal)
                }
            }
        }
        .padding(22)
        .frame(width: 390)
        .background(Theme.cream)
        let r = ImageRenderer(content: view)
        r.scale = 3
        return r.uiImage ?? UIImage()
    }
}

enum QR {
    static func image(_ text: String) -> UIImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(text.utf8)
        guard let out = f.outputImage?.transformed(by: CGAffineTransform(scaleX: 8, y: 8)),
              let cg = CIContext().createCGImage(out, from: out.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}
