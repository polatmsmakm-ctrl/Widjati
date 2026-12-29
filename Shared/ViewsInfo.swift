import SwiftUI
import WidgetKit

// MARK: - الطقس

struct WxIcon: View {
    let code: Int
    let day: Bool
    let size: CGFloat
    @Environment(\.st) private var st
    var body: some View {
        Image(systemName: Weather.symbol(code, day))
            .symbolRenderingMode(.palette)
            .foregroundStyle(primary, st.p.accent2)
            .font(.system(size: size))
    }
    private var primary: Color {
        code == 0 ? st.p.accent2 : st.p.fg.opacity(0.85)
    }
}

struct WeatherView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let w: Weather?

    private func t(_ v: Double) -> String { "\u{200E}\(Int(v.rounded()))°\u{200E}" }

    var body: some View {
        if let w { content(w) } else {
            if fam.isAccessory { Label("لا يوجد اتصال", systemImage: "wifi.slash") }
            else { Hint(icon: "wifi.slash", text: "ما قدرت أجيب الطقس، بيحاول مرة ثانية تلقائياً") }
        }
    }

    @ViewBuilder private func content(_ w: Weather) -> some View {
        switch fam {
        case .accessoryInline:
            Label(rtl("\(t(w.temp)) \(Weather.text(w.code))"), systemImage: Weather.symbol(w.code, w.isDay))
        case .accessoryCircular:
            Gauge(value: min(max(w.temp, w.lo), max(w.hi, w.lo + 1)), in: w.lo...max(w.hi, w.lo + 1)) {
                Image(systemName: Weather.symbol(w.code, w.isDay))
            } currentValueLabel: { Text(t(w.temp)) } minimumValueLabel: { Text("\(Int(w.lo.rounded()))") } maximumValueLabel: { Text("\(Int(w.hi.rounded()))") }
            .gaugeStyle(.accessoryCircular)
        case .accessoryRectangular:
            AccRect(icon: Weather.symbol(w.code, w.isDay), title: w.place.name, line1: Text(rtl("\(t(w.temp)) \(Weather.text(w.code))")),
                    line2: "العظمى \(t(w.hi)) · الصغرى \(t(w.lo))")
        case .systemSmall:
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Text(w.place.name).font(st.f(14, .semibold)).foregroundStyle(st.p.fg)
                    Spacer()
                    WxIcon(code: w.code, day: w.isDay, size: 26)
                }
                Spacer(minLength: 0)
                Text(t(w.temp)).font(st.f(48, .semibold)).foregroundStyle(st.p.fg)
                Text(Weather.text(w.code)).font(st.f(14, .medium)).foregroundStyle(st.p.accent)
                Text("↑\(t(w.hi))  ↓\(t(w.lo))").font(st.f(13)).foregroundStyle(st.p.sub)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
        case .systemMedium:
            VStack(spacing: 10) {
                top(w)
                hourly(w)
            }
        default:
            VStack(spacing: 14) {
                top(w)
                hourly(w).padding(.vertical, 10).padding(.horizontal, 6).background(st.p.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                daily(w)
            }
        }
    }

    private func top(_ w: Weather) -> some View {
        HStack(spacing: 10) {
            Text(t(w.temp)).font(st.f(46, .semibold)).foregroundStyle(st.p.fg)
            VStack(alignment: .leading, spacing: 1) {
                Text(w.place.name).font(st.f(15, .bold)).foregroundStyle(st.p.fg)
                Text(Weather.text(w.code)).font(st.f(13, .medium)).foregroundStyle(st.p.accent)
                Text(rtl("تحس كأنها \(t(w.feels))")).font(st.f(12)).foregroundStyle(st.p.sub)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 3) {
                WxIcon(code: w.code, day: w.isDay, size: 26)
                Text("↑\(t(w.hi)) ↓\(t(w.lo))").font(st.f(12)).foregroundStyle(st.p.sub)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.6)
    }

    private func hourly(_ w: Weather) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(w.hours.prefix(6).enumerated()), id: \.offset) { _, h in
                VStack(spacing: 5) {
                    Text(F.s(h.t, "h a", tz: w.place.zone)).font(st.f(11)).foregroundStyle(st.p.sub)
                    WxIcon(code: h.code, day: h.day, size: 16).frame(height: 20)
                    Text(t(h.temp)).font(st.f(14, .semibold)).foregroundStyle(st.p.fg)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.7)
    }

    private func daily(_ w: Weather) -> some View {
        let days = Array(w.days.prefix(6))
        let lo = days.map(\.lo).min() ?? 0, hi = days.map(\.hi).max() ?? 1
        let span = max(1, hi - lo)
        return VStack(spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.offset) { i, d in
                HStack(spacing: 10) {
                    Text(i == 0 ? "اليوم" : F.s(d.t, "EEEE", tz: w.place.zone)).font(st.f(14, .semibold)).foregroundStyle(st.p.fg).frame(width: 68, alignment: .leading)
                    WxIcon(code: d.code, day: true, size: 15).frame(width: 26)
                    Text(t(d.lo)).font(st.f(13)).foregroundStyle(st.p.sub).frame(width: 32)
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(st.p.track)
                            Capsule().fill(LinearGradient(colors: [st.p.accent, st.p.accent2], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(8, g.size.width * (d.hi - d.lo) / span))
                                .padding(.leading, g.size.width * (d.lo - lo) / span)
                        }
                    }
                    .frame(height: 5)
                    Text(t(d.hi)).font(st.f(13, .semibold)).foregroundStyle(st.p.fg).frame(width: 32)
                }
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxHeight: .infinity)
            }
        }
    }
}

// MARK: - العملات والذهب

struct RatesView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let r: Rates?
    let base: CurrencyChoice
    let list: [CurrencyChoice]
    let gold: Bool

    private func fmt(_ v: Double) -> String { F.num(v, v < 10 ? 3 : 2) }

    private var rows: [(flag: String, name: String, value: String)] {
        guard let r else { return [] }
        var out: [(flag: String, name: String, value: String)] = []
        let small = fam == .systemSmall
        if gold {
            for k in small ? [21.0] : fam == .systemLarge ? [24.0, 22, 21, 18] : [24.0, 21] {
                if let v = r.goldGram(k, in: base) { out.append(("🪙", "ذهب \(Int(k))", fmt(v))) }
            }
        }
        for c in list where c != base {
            if let v = r.value(of: c, in: base) { out.append((c.flag, c.arabic, fmt(v))) }
        }
        return Array(out.prefix(small ? 4 : fam == .systemLarge ? 9 : 6))
    }

    var body: some View {
        if let r {
            VStack(spacing: 7) {
                WHead(icon: "arrow.left.arrow.right", title: fam == .systemSmall ? base.arabic : "الأسعار (\(base.arabic))",
                      trailing: fam == .systemSmall ? "" : F.s(r.fetched, "h:mm a"))
                if fam == .systemMedium {
                    let all = rows
                    HStack(spacing: 14) {
                        column(Array(all.prefix(3)))
                        column(Array(all.dropFirst(3)))
                    }
                } else {
                    column(rows)
                }
                if fam == .systemLarge {
                    Text("سعر الجرام للذهب الخام بدون مصنعية").font(st.f(11)).foregroundStyle(st.p.sub)
                }
            }
        } else {
            Hint(icon: "wifi.slash", text: "ما قدرت أجيب الأسعار، بيحاول مرة ثانية")
        }
    }

    @ViewBuilder private func icon(_ flag: String, _ s: CGFloat) -> some View {
        if flag == "🪙" {
            Circle().fill(LinearGradient(colors: [Color(hex: 0xFFE59A), Color(hex: 0xD49A2A)], startPoint: .top, endPoint: .bottom))
                .overlay(Circle().strokeBorder(Color(hex: 0xA87416).opacity(0.7), lineWidth: 1.5).padding(1.5))
                .frame(width: s, height: s)
        } else {
            Text(flag).font(.system(size: s))
        }
    }

    private func column(_ rows: [(flag: String, name: String, value: String)]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, x in
                HStack(spacing: 6) {
                    icon(x.flag, fam == .systemLarge ? 20 : 15)
                    if fam != .systemSmall || x.flag == "🪙" { Text(x.name).font(st.f(fam == .systemLarge ? 16 : 13, .medium)).foregroundStyle(st.p.fg) }
                    Spacer(minLength: 2)
                    Text(x.value).font(st.f(fam == .systemLarge ? 17 : 15, .bold)).monospacedDigit().foregroundStyle(st.p.accent).widgetAccentable()
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxHeight: .infinity)
            }
        }
    }
}

// MARK: - المواعيد

struct EventsView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let now: Date
    let items: [EventItem]?

    private func when(_ e: EventItem) -> String {
        let c = F.greg
        let day = c.isDate(e.start, inSameDayAs: now) || e.start < now ? "اليوم"
            : c.isDate(e.start, inSameDayAs: now.addingTimeInterval(86400)) ? "باجر" : F.s(e.start, "EEEE d MMM")
        return e.allDay ? day : "\(day) \(F.s(e.start, "h:mm a"))"
    }

    var body: some View {
        if let items {
            if fam == .accessoryInline {
                if let e = items.first { Label(rtl("\(e.title) · \(when(e))"), systemImage: "calendar") } else { Label("ما عندك مواعيد", systemImage: "calendar") }
            } else if fam == .accessoryRectangular {
                if let e = items.first { AccRect(icon: "calendar", title: when(e), line1: Text(e.title), line2: items.count > 1 ? "بعده: \(items[1].title)" : "") }
                else { AccRect(icon: "calendar", title: "المواعيد", line1: Text("ما عندك شي"), line2: "") }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    WHead(icon: "calendar", title: "المواعيد", trailing: fam == .systemSmall ? "" : F.s(now, "EEEE d MMMM"))
                    if items.isEmpty {
                        Hint(icon: "checkmark.seal.fill", text: "ما عندك مواعيد قريبة")
                    } else {
                        let n = fam == .systemLarge ? 7 : 3
                        VStack(alignment: .leading, spacing: 7) {
                            ForEach(items.prefix(fam == .systemSmall ? 2 : n)) { e in
                                HStack(spacing: 8) {
                                    Capsule().fill(Color(hex: e.rgb)).frame(width: 4)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(e.title).font(st.f(14, .semibold)).foregroundStyle(st.p.fg)
                                        Text(when(e)).font(st.f(12)).foregroundStyle(st.p.sub)
                                    }
                                    Spacer(minLength: 0)
                                }
                                .lineLimit(1).minimumScaleFactor(0.75)
                                .frame(maxHeight: 40)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        } else if fam.isAccessory {
            Label("فعّل التقويم من التطبيق", systemImage: "calendar.badge.exclamationmark")
        } else {
            Hint(icon: "calendar.badge.exclamationmark", text: "افتح ودجاتي وفعّل صلاحية التقويم")
        }
    }
}

struct TasksView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let now: Date
    let items: [TaskItem]?

    var body: some View {
        if let items {
            if fam == .accessoryRectangular {
                VStack(alignment: .leading, spacing: 1) {
                    if items.isEmpty { Text("خلصت كل شي ✓").font(.headline) }
                    ForEach(items.prefix(3)) { t in Label(t.title, systemImage: "circle").font(.system(size: 14, weight: .medium)) }
                }
                .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    WHead(icon: "checklist", title: "المهام", trailing: "\(items.count)")
                    if items.isEmpty {
                        Hint(icon: "checkmark.circle.fill", text: "خلصت كل مهامك")
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(items.prefix(fam == .systemLarge ? 8 : 3)) { t in
                                HStack(spacing: 9) {
                                    WButton(.reminder(t.id)) {
                                        Image(systemName: "circle").font(.system(size: 21, weight: .medium)).foregroundStyle(Color(hex: t.rgb))
                                    }
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(t.title).font(st.f(14, .semibold)).foregroundStyle(st.p.fg)
                                        if let d = t.due, fam != .systemSmall {
                                            Text(F.s(d, "EEEE h:mm a")).font(st.f(11)).foregroundStyle(d < now ? st.p.accent2 : st.p.sub)
                                        }
                                    }
                                    Spacer(minLength: 0)
                                }
                                .lineLimit(1).minimumScaleFactor(0.75)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        } else if fam.isAccessory {
            Label("فعّل التذكيرات من التطبيق", systemImage: "checklist")
        } else {
            Hint(icon: "checklist", text: "افتح ودجاتي وفعّل صلاحية التذكيرات")
        }
    }
}

// MARK: - الخطوات

struct StepsView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let s: Steps?
    let goal: Int

    var body: some View {
        if let s {
            let v = Double(s.today) / Double(max(1, goal))
            switch fam {
            case .accessoryCircular: AccRing(value: v, icon: "figure.walk", text: s.today >= 1000 ? String(format: "%.1fk", Double(s.today) / 1000) : "\(s.today)")
            case .accessoryInline: Label(rtl("\(F.int(s.today)) خطوة"), systemImage: "figure.walk")
            case .systemMedium:
                HStack(spacing: 16) {
                    ring(s, v).aspectRatio(1, contentMode: .fit)
                    VStack(spacing: 6) {
                        WHead(icon: "figure.walk", title: "آخر ٧ أيام", trailing: "\(F.num(s.km, 1)) كم")
                        let top = Double(max(goal, s.week.max() ?? 1))
                        HStack(alignment: .bottom, spacing: 7) {
                            ForEach(Array(s.week.enumerated()), id: \.offset) { i, n in
                                VStack(spacing: 3) {
                                    GeometryReader { g in
                                        VStack {
                                            Spacer(minLength: 0)
                                            RoundedRectangle(cornerRadius: 4).fill(n >= goal ? st.p.accent : st.p.accent.opacity(0.45))
                                                .frame(height: max(4, g.size.height * Double(n) / top)).widgetAccentable()
                                        }
                                    }
                                    Text(F.s(Date().addingTimeInterval(Double(i - 6) * 86400), "EEEEE")).font(st.f(10, .medium)).foregroundStyle(st.p.sub)
                                }
                            }
                        }
                    }
                }
            default: ring(s, v)
            }
        } else if fam.isAccessory {
            Image(systemName: "figure.walk")
        } else {
            Hint(icon: "figure.walk", text: "افتح ودجاتي وفعّل صلاحية الحركة")
        }
    }

    private func ring(_ s: Steps, _ v: Double) -> some View {
        Ring(value: v, width: 11) {
            VStack(spacing: 1) {
                Image(systemName: "figure.walk").font(st.f(17, .semibold)).foregroundStyle(st.p.accent)
                Text(F.int(s.today)).font(st.f(25, .bold)).foregroundStyle(st.p.fg)
                Text(rtl("من \(F.int(goal))")).font(st.f(11)).foregroundStyle(st.p.sub)
            }
            .lineLimit(1).minimumScaleFactor(0.5)
        }
    }
}

// MARK: - الجهاز

struct DeviceView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let d: Device

    private var pct: String { "\(Int((d.battery * 100).rounded()))%" }
    private var icon: String { d.charging ? "bolt.fill" : d.lowPower ? "leaf.fill" : "battery.100percent" }

    var body: some View {
        switch fam {
        case .accessoryCircular: AccRing(value: d.battery, icon: d.charging ? "bolt.fill" : "iphone", text: "\(Int((d.battery * 100).rounded()))")
        case .accessoryInline: Label(rtl("البطارية \(pct)"), systemImage: icon)
        case .systemMedium:
            HStack(spacing: 18) {
                battery.aspectRatio(1, contentMode: .fit)
                VStack(alignment: .leading, spacing: 9) {
                    WHead(icon: "internaldrive.fill", title: "التخزين", trailing: "\(Int(d.used * 100))%")
                    Bar(value: d.used, height: 9)
                    Text(rtl("متبقي \(F.int(Int(d.free))) GB")).font(st.f(20, .bold)).foregroundStyle(st.p.fg)
                    Text(rtl("من أصل \(F.int(Int(d.total))) GB")).font(st.f(13)).foregroundStyle(st.p.sub)
                }
                .lineLimit(1).minimumScaleFactor(0.6)
            }
        default: battery
        }
    }

    private var battery: some View {
        Ring(value: d.battery, width: 12) {
            VStack(spacing: 2) {
                Image(systemName: icon).font(st.f(17, .semibold)).foregroundStyle(st.p.accent)
                Text(pct).font(st.f(28, .bold)).foregroundStyle(st.p.fg)
                Text(d.charging ? "يشحن" : d.lowPower ? "توفير الطاقة" : "البطارية").font(st.f(11)).foregroundStyle(st.p.sub)
            }
            .lineLimit(1).minimumScaleFactor(0.5)
        }
    }
}

// MARK: - الصور

struct PhotoView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let image: UIImage?
    let date: Date
    var showDate = false
    var needsPermission = false

    var body: some View {
        if let image {
            GeometryReader { g in
                ZStack(alignment: .bottomLeading) {
                    Image(uiImage: image).resizable().widgetAccentedRenderingMode(.fullColor)
                        .scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                    if showDate {
                        LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .center, endPoint: .bottom)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(F.s(date, "EEEE")).font(st.f(20, .bold))
                            Text(F.s(date, "d MMMM")).font(st.f(14, .medium)).opacity(0.9)
                        }
                        .foregroundStyle(.white)
                        .padding(16)
                    }
                }
            }
        } else {
            Hint(icon: "photo.on.rectangle.angled", text: needsPermission ? "افتح ودجاتي وفعّل صلاحية الصور" : "الألبوم فاضي، اختر ألبوم ثاني").padding(16)
        }
    }
}
