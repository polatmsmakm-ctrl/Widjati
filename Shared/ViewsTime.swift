import SwiftUI
import WidgetKit

// MARK: - الساعة

struct AnalogFace: View {
    @Environment(\.st) private var st
    let date: Date
    var tz: TimeZone = .current
    var numbers = true

    var body: some View {
        let p = st.p
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let h = Double(cal.component(.hour, from: date) % 12)
        let m = Double(cal.component(.minute, from: date))
        let design = st.font.design
        return Canvas { ctx, size in
            let r = min(size.width, size.height) / 2
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            func pt(_ turn: Double, _ len: CGFloat) -> CGPoint {
                let a = turn * 2 * .pi - .pi / 2
                return CGPoint(x: c.x + CGFloat(cos(a)) * len, y: c.y + CGFloat(sin(a)) * len)
            }
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(p.card))
            for i in 0..<60 where !(numbers && i % 5 == 0) {
                var t = Path()
                t.move(to: pt(Double(i) / 60, r * 0.95))
                t.addLine(to: pt(Double(i) / 60, r * (i % 5 == 0 ? 0.84 : 0.90)))
                ctx.stroke(t, with: .color(p.fg.opacity(i % 5 == 0 ? 0.9 : 0.35)), style: StrokeStyle(lineWidth: i % 5 == 0 ? 2.2 : 1, lineCap: .round))
            }
            if numbers {
                for i in 1...12 {
                    ctx.draw(Text(verbatim: "\(i)").font(.system(size: r * 0.21, weight: .semibold, design: design)).foregroundStyle(p.fg),
                             at: pt(Double(i) / 12, r * 0.81))
                }
            }
            func hand(_ turn: Double, _ len: CGFloat, _ w: CGFloat, _ color: Color) {
                var t = Path()
                t.move(to: pt(turn + 0.5, r * 0.10))
                t.addLine(to: pt(turn, len))
                ctx.stroke(t, with: .color(color), style: StrokeStyle(lineWidth: w, lineCap: .round))
            }
            hand((h + m / 60) / 12, r * 0.46, r * 0.075, p.fg)
            hand(m / 60, r * 0.66, r * 0.05, p.accent)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.07, y: c.y - r * 0.07, width: r * 0.14, height: r * 0.14)), with: .color(p.accent))
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

struct BigTime: View {
    @Environment(\.st) private var st
    let date: Date
    var h24 = false
    var seconds = false
    var size: CGFloat = 52
    var tz: TimeZone = .current

    /// بداية العدّاد بحيث يعرض الساعة الصحيحة ويمشي بالثواني لحاله
    private var base: Date {
        var cal = Calendar.current
        cal.timeZone = tz
        let start = cal.startOfDay(for: date)
        if h24 { return start }
        let h = cal.component(.hour, from: date)
        let shown = (h + 11) % 12 + 1
        return start.addingTimeInterval(Double(h - shown) * 3600)
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if seconds {
                Text(timerInterval: base...base.addingTimeInterval(86400), countsDown: false)
                    .multilineTextAlignment(.center)
            } else {
                Text(F.time(date, h24: h24, tz: tz))
            }
            if !h24 && !seconds {
                Text(F.ampm(date, tz: tz)).font(st.f(size * 0.32, .semibold)).foregroundStyle(st.p.accent)
            }
        }
        .font(st.f(size, .bold))
        .monospacedDigit()
        .foregroundStyle(st.p.fg)
        .lineLimit(1)
        .minimumScaleFactor(0.4)
        .environment(\.locale, arLocale)
    }
}

struct ClockView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let date: Date
    var style: ClockStyle = .digital
    var h24 = false
    var showDate = true
    var offset = 0

    var body: some View {
        if style == .analog {
            if fam == .systemMedium {
                HStack(spacing: 18) {
                    AnalogFace(date: date)
                        .aspectRatio(1, contentMode: .fit)
                    if showDate { dateBlock(.leading).frame(maxWidth: .infinity, alignment: .leading) }
                }
            } else {
                AnalogFace(date: date).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } else {
            VStack(spacing: fam == .systemSmall ? 6 : 8) {
                BigTime(date: date, h24: h24, seconds: style == .seconds, size: fam == .systemSmall ? 46 : fam == .systemMedium ? 68 : 86)
                if showDate { dateBlock(.center) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func dateBlock(_ al: HorizontalAlignment) -> some View {
        VStack(alignment: al, spacing: 3) {
            Text(F.s(date, "EEEE")).font(st.f(fam == .systemSmall ? 15 : 19, .semibold)).foregroundStyle(st.p.accent).widgetAccentable()
            Text(F.s(date, "d MMMM")).font(st.f(fam == .systemSmall ? 14 : 16, .medium)).foregroundStyle(st.p.fg)
            Text(F.hijri(date, "d MMMM", offset: offset)).font(st.f(fam == .systemSmall ? 13 : 15)).foregroundStyle(st.p.sub)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}

struct WorldClockView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let date: Date
    let cities: [Place]

    private func diff(_ p: Place) -> String {
        let m = (p.zone.secondsFromGMT(for: date) - TimeZone.current.secondsFromGMT(for: date)) / 60
        if m == 0 { return "نفس توقيتك" }
        let h = abs(m) / 60, r = abs(m) % 60
        let minutes = r > 0 ? ":" + String(format: "%02d", r) : ""
        let sign = m > 0 ? "+" : "−"
        return rtl("\u{200E}\(sign)\(h)\(minutes)\u{200E} س")
    }

    var body: some View {
        if fam == .systemMedium {
            HStack(spacing: 10) {
                ForEach(Array(cities.prefix(4).enumerated()), id: \.offset) { _, p in
                    VStack(spacing: 5) {
                        AnalogFace(date: date, tz: p.zone, numbers: false).aspectRatio(1, contentMode: .fit)
                        Text(p.name).font(st.f(12, .semibold)).foregroundStyle(st.p.fg)
                        Text(F.s(date, "h:mm a", tz: p.zone)).font(st.f(12, .medium)).foregroundStyle(st.p.accent)
                        Text(diff(p)).font(st.f(10)).foregroundStyle(st.p.sub)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity)
                }
            }
        } else {
            VStack(spacing: 8) {
                ForEach(Array(cities.prefix(3).enumerated()), id: \.offset) { _, p in
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(p.name).font(st.f(13, .semibold)).foregroundStyle(st.p.fg)
                            Text(diff(p)).font(st.f(10)).foregroundStyle(st.p.sub)
                        }
                        Spacer(minLength: 4)
                        Text(F.s(date, "h:mm a", tz: p.zone)).font(st.f(16, .bold)).foregroundStyle(st.p.accent).widgetAccentable()
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxHeight: .infinity)
                }
            }
        }
    }
}

// MARK: - التاريخ والتقويم

struct MonthGrid: View {
    @Environment(\.st) private var st
    let date: Date
    var size: CGFloat = 11

    private var cells: [Int?] {
        let cal = F.greg
        guard let first = cal.date(from: cal.dateComponents([.year, .month], from: date)),
              let range = cal.range(of: .day, in: .month, for: date) else { return [] }
        let lead = (cal.component(.weekday, from: first) - cal.firstWeekday + 7) % 7
        return Array(repeating: nil, count: lead) + range.map { Optional($0) }
    }

    var body: some View {
        let today = F.greg.component(.day, from: date)
        let all = cells
        let rows = (all.count + 6) / 7
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(["ح", "ن", "ث", "ر", "خ", "ج", "س"], id: \.self) { d in
                    Text(d).font(st.f(size - 1, .semibold)).foregroundStyle(st.p.accent).frame(maxWidth: .infinity)
                }
            }
            .frame(maxHeight: .infinity)
            ForEach(0..<rows, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { c in
                        let i = r * 7 + c
                        let d = i < all.count ? all[i] : nil
                        ZStack {
                            if d == today { Circle().fill(st.p.accent.opacity(0.32)).frame(width: size * 1.9, height: size * 1.9).widgetAccentable() }
                            Text(d.map { "\($0)" } ?? "")
                                .font(st.f(size, d == today ? .bold : .medium))
                                .foregroundStyle(c >= 5 ? st.p.sub : st.p.fg)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
    }
}

struct DateView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let date: Date
    var offset = 0

    var body: some View {
        switch fam {
        case .accessoryInline:
            Text(rtl("\(F.s(date, "EEE d MMM")) · \(F.hijri(date, "d MMMM", offset: offset))"))
        case .accessoryRectangular:
            AccRect(icon: "calendar", title: F.s(date, "EEEE"), line1: Text(F.s(date, "d MMMM yyyy")), line2: F.hijri(date, offset: offset))
        case .systemMedium:
            HStack(spacing: 16) {
                big.frame(maxWidth: .infinity)
                MonthGrid(date: date, size: 11).frame(maxWidth: .infinity)
            }
        case .systemLarge:
            VStack(spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(F.s(date, "MMMM yyyy")).font(st.f(22, .bold)).foregroundStyle(st.p.fg)
                    Spacer()
                    Text(F.hijri(date, offset: offset)).font(st.f(14, .medium)).foregroundStyle(st.p.sub)
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                MonthGrid(date: date, size: 17)
            }
        default:
            big
        }
    }

    private var big: some View {
        VStack(spacing: 0) {
            Text(F.s(date, "EEEE")).font(st.f(16, .semibold)).foregroundStyle(st.p.accent).widgetAccentable()
            Text(F.s(date, "d")).font(st.f(60, .bold)).foregroundStyle(st.p.fg).frame(maxHeight: 64)
            Text(F.s(date, "MMMM")).font(st.f(15, .semibold)).foregroundStyle(st.p.fg)
            Text(F.hijri(date, "d MMMM yyyy", offset: offset)).font(st.f(12)).foregroundStyle(st.p.sub).padding(.top, 3)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - العد التنازلي

struct CountdownView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let now: Date
    let title: String
    let target: Date
    let icon: EventIcon

    private var days: Int {
        let c = F.greg
        return c.dateComponents([.day], from: c.startOfDay(for: now), to: c.startOfDay(for: target)).day ?? 0
    }
    private var sub: String {
        if days == 0 { return "اليوم!" }
        return days > 0 ? "\(F.days(days)) باقي" : "\(F.days(-days)) مضى"
    }

    var body: some View {
        switch fam {
        case .accessoryInline:
            Label(rtl(days == 0 ? "\(title) اليوم" : "\(title): \(abs(days)) \(sub)"), systemImage: icon.symbol)
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: icon.symbol).font(.system(size: 12))
                    Text("\(abs(days))").font(.system(size: 20, weight: .bold, design: .rounded)).minimumScaleFactor(0.5)
                    Text(F.days(abs(days))).font(.system(size: 9))
                }
                .padding(4)
            }
        case .accessoryRectangular:
            AccRect(icon: icon.symbol, title: title, line1: Text(rtl(days == 0 ? "اليوم!" : "\(abs(days)) \(sub)")), line2: F.s(target, "EEEE d MMMM"))
        case .systemMedium:
            HStack(spacing: 18) {
                Image(systemName: icon.symbol).font(st.f(46, .semibold)).foregroundStyle(st.p.accent).widgetAccentable()
                    .frame(width: 92, height: 92).background(st.p.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(st.f(18, .semibold)).foregroundStyle(st.p.fg)
                    count(48)
                    Text(F.s(target, "EEEE d MMMM yyyy")).font(st.f(13)).foregroundStyle(st.p.sub)
                }
                Spacer(minLength: 0)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
        default:
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Image(systemName: icon.symbol).font(st.f(22, .semibold)).foregroundStyle(st.p.accent).widgetAccentable()
                    Spacer()
                }
                Spacer(minLength: 0)
                count(44)
                Text(title).font(st.f(15, .semibold)).foregroundStyle(st.p.fg)
                Text(F.s(target, "d MMMM yyyy")).font(st.f(12)).foregroundStyle(st.p.sub)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
        }
    }

    @ViewBuilder private func count(_ s: CGFloat) -> some View {
        if days == 0 && target > now {
            Text(timerInterval: now...target, countsDown: true).font(st.f(s * 0.72, .bold)).monospacedDigit().foregroundStyle(st.p.fg)
                .environment(\.locale, arLocale)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                if days != 0 { Text(F.int(abs(days))).font(st.f(s, .bold)).foregroundStyle(st.p.fg) }
                Text(sub).font(st.f(days == 0 ? s * 0.7 : 15, .semibold)).foregroundStyle(st.p.accent)
            }
        }
    }
}

// MARK: - تقدم السنة

struct ProgressView2: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let date: Date

    private func part(_ c: Calendar.Component) -> Double {
        guard let i = F.greg.dateInterval(of: c, for: date) else { return 0 }
        return date.timeIntervalSince(i.start) / i.duration
    }
    private var doy: Int { F.greg.ordinality(of: .day, in: .year, for: date) ?? 1 }
    private var total: Int { F.greg.range(of: .day, in: .year, for: date)?.count ?? 365 }
    private var year: String { F.s(date, "yyyy") }

    var body: some View {
        switch fam {
        case .accessoryCircular:
            AccRing(value: part(.year), icon: "calendar", text: "\(Int(part(.year) * 100))%")
        case .systemMedium:
            VStack(spacing: 8) {
                WHead(icon: "circle.grid.3x3.fill", title: "سنة \(year)", trailing: (total == doy ? "آخر يوم" : "باقي \(F.daysText(total - doy))") + " · " + F.pct(part(.year)))
                dots
            }
        default:
            VStack(alignment: .leading, spacing: 9) {
                WHead(icon: "hourglass", title: "التقدم")
                row("اليوم", part(.day))
                row("الشهر", part(.month))
                row(year, part(.year))
            }
            .frame(maxHeight: .infinity)
        }
    }

    private func row(_ t: String, _ v: Double) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(t).foregroundStyle(st.p.fg)
                Spacer()
                Text("\(Int(v * 100))%").foregroundStyle(st.p.sub)
            }
            .font(st.f(13, .semibold))
            Bar(value: v, height: 6)
        }
    }

    private var dots: some View {
        let p = st.p
        let done = doy, n = total
        return Canvas { ctx, size in
            let cols = 41
            let rows = Int(ceil(Double(n) / Double(cols)))
            let cw = size.width / CGFloat(cols), ch = size.height / CGFloat(rows)
            let r = min(cw, ch) * 0.36
            for i in 0..<n {
                // يبدأ من اليمين
                let x = size.width - (CGFloat(i % cols) + 0.5) * cw
                let y = (CGFloat(i / cols) + 0.5) * ch
                let rr = i + 1 == done ? r * 1.35 : r
                ctx.fill(Path(ellipseIn: CGRect(x: x - rr, y: y - rr, width: rr * 2, height: rr * 2)),
                         with: .color(i + 1 == done ? p.accent2 : i < done ? p.accent : p.track))
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

// MARK: - القمر

struct MoonDisc: View {
    let phase: Double
    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height) / 2 * 0.94
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let full = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            ctx.fill(full, with: .color(.white.opacity(0.13)))
            let k = cos(2 * .pi * phase)
            let side: Double = phase <= 0.5 ? 1 : -1
            var lit = Path()
            for i in 0...60 {
                let a = -Double.pi / 2 + Double(i) / 60 * .pi
                let q = CGPoint(x: c.x + CGFloat(side * cos(a)) * r, y: c.y + CGFloat(sin(a)) * r)
                if i == 0 { lit.move(to: q) } else { lit.addLine(to: q) }
            }
            for i in stride(from: 60, through: 0, by: -1) {
                let a = -Double.pi / 2 + Double(i) / 60 * .pi
                lit.addLine(to: CGPoint(x: c.x + CGFloat(side * k * cos(a)) * r, y: c.y + CGFloat(sin(a)) * r))
            }
            lit.closeSubpath()
            ctx.fill(lit, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFFBEA), Color(hex: 0xD9D2BC)]),
                                                startPoint: CGPoint(x: c.x, y: c.y - r), endPoint: CGPoint(x: c.x, y: c.y + r)))
            var inner = ctx
            inner.clip(to: lit)
            for (x, y, s) in [(-0.3, -0.35, 0.2), (0.25, -0.1, 0.26), (-0.15, 0.3, 0.16), (0.4, 0.45, 0.13), (0.1, -0.6, 0.1), (-0.55, 0.05, 0.12)] {
                let cr = r * s
                inner.fill(Path(ellipseIn: CGRect(x: c.x + r * x - cr, y: c.y + r * y - cr, width: cr * 2, height: cr * 2)), with: .color(Color(hex: 0xA59F8C).opacity(0.32)))
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

struct MoonView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let date: Date

    var body: some View {
        let p = Moon.phase(date)
        let left = Moon.daysToFull(p)
        switch fam {
        case .accessoryCircular:
            MoonDisc(phase: p).padding(6)
        case .systemMedium:
            HStack(spacing: 18) {
                MoonDisc(phase: p).aspectRatio(1, contentMode: .fit)
                VStack(alignment: .leading, spacing: 5) {
                    Text(Moon.name(p)).font(st.f(24, .bold)).foregroundStyle(st.p.fg)
                    Text(rtl("الإضاءة \(F.pct(Moon.light(p)))")).font(st.f(15, .medium)).foregroundStyle(st.p.accent)
                    Text(left == 0 ? "البدر الليلة" : "البدر بعد \(F.daysText(left))").font(st.f(14)).foregroundStyle(st.p.sub)
                    Text(F.hijri(date)).font(st.f(13)).foregroundStyle(st.p.sub)
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 0)
            }
        default:
            VStack(spacing: 6) {
                MoonDisc(phase: p).frame(maxHeight: .infinity)
                Text(Moon.name(p)).font(st.f(15, .semibold)).foregroundStyle(st.p.fg)
                Text(rtl("الإضاءة \(F.pct(Moon.light(p)))")).font(st.f(12)).foregroundStyle(st.p.sub)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
        }
    }
}
