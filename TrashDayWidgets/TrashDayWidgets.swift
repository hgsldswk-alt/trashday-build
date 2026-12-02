import AppIntents
import SwiftUI
import WidgetKit

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let v = UInt64(s, radix: 16) ?? 0
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

private let teal = Color(hex: "#00A7AD")
private let ink = Color(hex: "#1F2A37")
private let cream = Color(hex: "#FBF7EF")

struct MarkDone: AppIntent {
    static var title: LocalizedStringResource = "Taken out"
    @Parameter(title: "Day") var day: String

    init() {}
    init(day: String) { self.day = day }

    func perform() async throws -> some IntentResult {
        var d = TrashFile.load()
        guard let date = Days.date(day) else { return .result() }
        for k in d.kinds(on: date) where !(d.done[day] ?? []).contains(k.id) { d.toggleDone(k.id, on: date) }
        TrashFile.save(d)
        return .result()
    }
}

struct Entry: TimelineEntry {
    let date: Date
    let data: TrashData
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now, data: TrashData()) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(Entry(date: .now, data: TrashFile.load())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let now = Date()
        let data = TrashFile.load()
        let start = Days.cal.startOfDay(for: now)
        let points = (0..<4).flatMap { i in [Days.add(i, to: start), Days.cal.date(byAdding: .hour, value: 12, to: Days.add(i, to: start))!] }
        let entries = [Entry(date: now, data: data)] + points.filter { $0 > now }.map { Entry(date: $0, data: data) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

private func focus(_ e: Entry) -> (Date, [Kind], Bool) {
    let today = Days.cal.startOfDay(for: e.date)
    let due = e.data.kinds(on: today)
    let done = Set(e.data.done[Days.key(today)] ?? [])
    if !due.isEmpty && Days.cal.component(.hour, from: e.date) < 12 && !due.allSatisfy({ done.contains($0.id) }) { return (today, due, true) }
    let tomorrow = Days.add(1, to: today)
    return (tomorrow, e.data.kinds(on: tomorrow), false)
}

struct SmallView: View {
    let entry: Entry

    var body: some View {
        let (day, kinds, isToday) = focus(entry)
        VStack(alignment: .leading, spacing: 4) {
            Text(Bundle.main.localizedString(forKey: isToday ? "today" : "tomorrow", value: nil, table: nil)).font(.caption.weight(.bold)).foregroundStyle(teal)
            HStack(alignment: .top) {
                Text(kinds.isEmpty ? "—" : kinds.map(\.name).joined(separator: "\n"))
                    .font(.system(size: 18, weight: .heavy, design: .rounded)).foregroundStyle(ink).minimumScaleFactor(0.6).lineLimit(3)
                Spacer(minLength: 0)
            }
            Spacer(minLength: 0)
            HStack(alignment: .bottom) {
                if let k = kinds.first { Image("art-" + k.art).resizable().scaledToFit().frame(width: 52, height: 52) }
                Spacer()
                if isToday && entry.data.proCache {
                    Button(intent: MarkDone(day: Days.key(day))) {
                        Image(systemName: "checkmark").font(.headline.weight(.bold)).foregroundStyle(.white)
                            .frame(width: 36, height: 36).background(teal, in: Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .containerBackground(cream, for: .widget)
    }
}

struct MediumView: View {
    let entry: Entry

    var body: some View {
        let today = Days.cal.startOfDay(for: entry.date)
        HStack(spacing: 10) {
            ForEach(0..<2, id: \.self) { i in
                let d = Days.add(i, to: today)
                let kinds = entry.data.kinds(on: d)
                VStack(alignment: .leading, spacing: 4) {
                    Text(Bundle.main.localizedString(forKey: i == 0 ? "today" : "tomorrow", value: nil, table: nil)).font(.caption.weight(.bold)).foregroundStyle(teal)
                    Text(kinds.isEmpty ? "—" : kinds.map(\.name).joined(separator: "・")).font(.headline.weight(.heavy)).foregroundStyle(ink).lineLimit(2).minimumScaleFactor(0.6)
                    Spacer(minLength: 0)
                    HStack(spacing: -8) { ForEach(kinds.prefix(3)) { Image("art-" + $0.art).resizable().scaledToFit().frame(width: 44, height: 44) } }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(10)
                .background(.white, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .containerBackground(cream, for: .widget)
    }
}

struct LockView: View {
    let entry: Entry

    var body: some View {
        let (_, kinds, isToday) = focus(entry)
        VStack(alignment: .leading, spacing: 0) {
            Text(Bundle.main.localizedString(forKey: isToday ? "today" : "tomorrow", value: nil, table: nil)).font(.caption2)
            Text(kinds.isEmpty ? "—" : kinds.map(\.name).joined(separator: "・")).font(.headline).minimumScaleFactor(0.6).lineLimit(2)
        }
        .containerBackground(.clear, for: .widget)
    }
}

struct TrashWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TrashDay", provider: Provider()) { e in
            WidgetBody(entry: e)
        }
        .configurationDisplayName("Trash Day")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

struct WidgetBody: View {
    @Environment(\.widgetFamily) private var family
    let entry: Entry

    var body: some View {
        switch family {
        case .systemSmall: SmallView(entry: entry)
        case .accessoryRectangular: LockView(entry: entry)
        default:
            if entry.data.proCache { MediumView(entry: entry) } else { SmallView(entry: entry) }
        }
    }
}

@main
struct TrashDayWidgets: WidgetBundle {
    var body: some Widget { TrashWidget() }
}
