import SwiftUI

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let v = UInt64(s, radix: 16) ?? 0
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

enum Theme {
    static let teal = Color(hex: "#00A7AD")       // 主色青（#00C2C7 压暗一点，白字对比够）
    static let tealSoft = Color(hex: "#DDF5F5")
    static let ink = Color(hex: "#1F2A37")
    static let cream = Color(hex: "#FBF7EF")
    static let rose = Color(hex: "#F28BA8")
    static let muted = Color(hex: "#6B7380")
}

extension View {
    func card(_ color: Color = .white) -> some View {
        padding(16)
            .background(color, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Theme.ink.opacity(0.07), radius: 10, y: 4)
    }
}

struct KindArt: View {
    let art: String
    var size: CGFloat = 44

    var body: some View {
        Image("art-" + art).resizable().scaledToFit().frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct KindChip: View {
    let kind: Kind
    var done = false

    var body: some View {
        HStack(spacing: 6) {
            KindArt(art: kind.art, size: 24)
            Text(kind.name).font(.subheadline.weight(.semibold)).lineLimit(1)
            if done { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.teal) }
        }
        .padding(.vertical, 6).padding(.horizontal, 10)
        .background(Color(hex: kind.color).opacity(0.16), in: Capsule())
        .foregroundStyle(Theme.ink)
    }
}

enum Fmt {
    static func day(_ d: Date) -> String {
        d.formatted(.dateTime.month(.defaultDigits).day().weekday(.abbreviated))
    }

    static func relative(_ d: Date, today: Date) -> String {
        let n = Days.cal.dateComponents([.day], from: today, to: Days.cal.startOfDay(for: d)).day ?? 0
        switch n {
        case 0: return L.t("today")
        case 1: return L.t("tomorrow")
        default: return L.f("in.days", n)
        }
    }
}
