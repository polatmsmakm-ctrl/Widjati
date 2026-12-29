import SwiftUI
import WidgetKit
import UIKit

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
    static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
    }
}

struct Palette {
    let bg: [Color]
    let fg: Color
    let accent: Color
    let accent2: Color
    var sub: Color { fg.opacity(0.68) }
    var card: Color { fg.opacity(0.10) }
    var track: Color { fg.opacity(0.16) }
}

extension ThemeChoice {
    var palette: Palette {
        switch self {
        case .auto:
            return Palette(bg: [.dynamic(0xFFFFFF, 0x1C1C1E), .dynamic(0xF4F5F8, 0x141416)],
                           fg: .dynamic(0x14161A, 0xF7F7F8), accent: .dynamic(0x0A6CFF, 0x5CA8FF), accent2: .dynamic(0xE0552B, 0xFF9F5A))
        case .midnight:
            return Palette(bg: [Color(hex: 0x1B2A52), Color(hex: 0x0B1228)], fg: Color(hex: 0xF2F5FF), accent: Color(hex: 0x8FB4FF), accent2: Color(hex: 0xFFC978))
        case .nebula:
            return Palette(bg: [Color(hex: 0x3A1D5E), Color(hex: 0x141034), Color(hex: 0x0B2140)], fg: Color(hex: 0xF8F2FF), accent: Color(hex: 0xF0A6FF), accent2: Color(hex: 0x7FE0FF))
        case .gold:
            return Palette(bg: [Color(hex: 0x1D1A14), Color(hex: 0x0A0908)], fg: Color(hex: 0xF8F1E0), accent: Color(hex: 0xE3B95B), accent2: Color(hex: 0xF7DFA0))
        case .black:
            return Palette(bg: [.black, .black], fg: .white, accent: Color(hex: 0x6EE7B7), accent2: Color(hex: 0xFDBA74))
        case .emerald:
            return Palette(bg: [Color(hex: 0x0C5B4A), Color(hex: 0x04302A)], fg: Color(hex: 0xF1FBF6), accent: Color(hex: 0xF3CC75), accent2: Color(hex: 0x8CE8C3))
        case .ocean:
            return Palette(bg: [Color(hex: 0x0F6E93), Color(hex: 0x083A5C)], fg: Color(hex: 0xF0FAFF), accent: Color(hex: 0x86E5F5), accent2: Color(hex: 0xFFD58A))
        case .sunset:
            return Palette(bg: [Color(hex: 0xA93A4E), Color(hex: 0x4B1C49)], fg: Color(hex: 0xFFF5EE), accent: Color(hex: 0xFFC27A), accent2: Color(hex: 0xFFA3B5))
        case .rose:
            return Palette(bg: [Color(hex: 0xFFE9EE), Color(hex: 0xFBD0DB)], fg: Color(hex: 0x4A1526), accent: Color(hex: 0xC2274F), accent2: Color(hex: 0x8A4FBF))
        case .lavender:
            return Palette(bg: [Color(hex: 0xEFEAFF), Color(hex: 0xD9CFFB)], fg: Color(hex: 0x2A1D55), accent: Color(hex: 0x6A3FD1), accent2: Color(hex: 0xB5307F))
        case .sand:
            return Palette(bg: [Color(hex: 0xF3E4CB), Color(hex: 0xE2CBA4)], fg: Color(hex: 0x3D2A14), accent: Color(hex: 0x9A4F16), accent2: Color(hex: 0x2F6B5E))
        case .ivory:
            return Palette(bg: [Color(hex: 0xFFFDF7), Color(hex: 0xF6F0E2)], fg: Color(hex: 0x22302C), accent: Color(hex: 0x0E6B57), accent2: Color(hex: 0xA97A1B))
        case .mint:
            return Palette(bg: [Color(hex: 0xDDF7EC), Color(hex: 0xBDEBD9)], fg: Color(hex: 0x0F3B30), accent: Color(hex: 0x0B7A5E), accent2: Color(hex: 0xC2541D))
        case .graphite:
            return Palette(bg: [Color(hex: 0x3A3F47), Color(hex: 0x23262C)], fg: Color(hex: 0xF5F6F8), accent: Color(hex: 0xA9C7E8), accent2: Color(hex: 0xF2B8A0))
        }
    }
}

struct WStyle {
    var theme: ThemeChoice = .midnight
    var font: FontChoice = .rounded
    var p: Palette { theme.palette }
    func f(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: font.design)
    }
}

private struct StyleKey: EnvironmentKey { static let defaultValue = WStyle() }
private struct FamKey: EnvironmentKey { static let defaultValue = WidgetFamily.systemSmall }
extension EnvironmentValues {
    var st: WStyle {
        get { self[StyleKey.self] }
        set { self[StyleKey.self] = newValue }
    }
    var fam: WidgetFamily {
        get { self[FamKey.self] }
        set { self[FamKey.self] = newValue }
    }
}

struct ThemeBackground: View {
    let theme: ThemeChoice
    var body: some View {
        ZStack {
            LinearGradient(colors: theme.palette.bg, startPoint: .topLeading, endPoint: .bottomTrailing)
            if theme == .nebula {
                Canvas { ctx, size in
                    for (c, x, y, r) in [(Color(hex: 0xC04CE0), 0.2, 0.15, 0.55), (Color(hex: 0x2E8BD8), 0.9, 0.9, 0.6)] {
                        let rad = size.width * r
                        let pt = CGPoint(x: size.width * x, y: size.height * y)
                        ctx.fill(Path(ellipseIn: CGRect(x: pt.x - rad, y: pt.y - rad, width: rad * 2, height: rad * 2)),
                                 with: .radialGradient(Gradient(colors: [c.opacity(0.42), c.opacity(0)]), center: pt, startRadius: 0, endRadius: rad))
                    }
                    for i in 0..<46 {
                        let x = CGFloat((i * 7919) % 997) / 997 * size.width
                        let y = CGFloat((i * 6271) % 991) / 991 * size.height
                        let r: CGFloat = i % 7 == 0 ? 1.1 : 0.6
                        ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.white.opacity(i % 3 == 0 ? 0.6 : 0.3)))
                    }
                }
            }
        }
    }
}

extension WidgetFamily {
    var isAccessory: Bool { self == .accessoryCircular || self == .accessoryRectangular || self == .accessoryInline }
}

// MARK: - قطع مشتركة

struct WHead: View {
    @Environment(\.st) private var st
    let icon: String
    let title: String
    var trailing: String = ""
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(st.f(12, .semibold)).foregroundStyle(st.p.accent).widgetAccentable()
            Text(title).font(st.f(13, .semibold)).foregroundStyle(st.p.sub)
            Spacer(minLength: 0)
            if !trailing.isEmpty { Text(trailing).font(st.f(12, .medium)).foregroundStyle(st.p.sub) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.75)
    }
}

struct Ring<Content: View>: View {
    @Environment(\.st) private var st
    let value: Double
    var width: CGFloat = 9
    @ViewBuilder let content: () -> Content
    var body: some View {
        ZStack {
            Circle().stroke(st.p.track, lineWidth: width)
            Circle().trim(from: 0, to: max(0.001, min(1, value)))
                .stroke(st.p.accent, style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .widgetAccentable()
            content().padding(width + 3)
        }
        .padding(width / 2)
    }
}

struct Bar: View {
    @Environment(\.st) private var st
    let value: Double
    var height: CGFloat = 7
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(st.p.track)
                Capsule().fill(st.p.accent).frame(width: max(height, g.size.width * min(1, max(0, value)))).widgetAccentable()
            }
        }
        .frame(height: height)
    }
}

/// رسالة لما تكون الصلاحية ناقصة أو ما فيه بيانات
struct Hint: View {
    @Environment(\.st) private var st
    let icon: String
    let text: String
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon).font(st.f(24, .semibold)).foregroundStyle(st.p.accent)
            Text(text).font(st.f(13, .medium)).foregroundStyle(st.p.sub).multilineTextAlignment(.center).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// شاشة القفل: دائرة بقيمة
struct AccRing: View {
    let value: Double
    let icon: String
    let text: String
    var body: some View {
        Gauge(value: min(1, max(0, value))) {
            Image(systemName: icon)
        } currentValueLabel: {
            Text(text).minimumScaleFactor(0.5)
        }
        .gaugeStyle(.accessoryCircular)
    }
}

struct AccRect: View {
    let icon: String
    let title: String
    let line1: Text
    let line2: String
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label(title, systemImage: icon).font(.system(size: 13, weight: .semibold)).widgetAccentable()
            line1.font(.system(size: 17, weight: .bold, design: .rounded))
            if !line2.isEmpty { Text(line2).font(.system(size: 13)).opacity(0.8) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
