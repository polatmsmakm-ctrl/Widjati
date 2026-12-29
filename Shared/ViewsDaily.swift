import SwiftUI
import WidgetKit

// MARK: - الصلاة

struct PrayerData {
    var now: Date
    var place: Place
    var times: [Prayer: Date]
    var next: Prayer
    var nextAt: Date
    var prevAt: Date
    var offset = 0

    static func make(_ now: Date, _ place: Place, offset: Int = 0) -> PrayerData {
        let n = PrayerCalc.next(now, place), p = PrayerCalc.previous(now, place)
        return PrayerData(now: now, place: place, times: PrayerCalc.day(now, place), next: n.p, nextAt: n.at, prevAt: p.at, offset: offset)
    }
    var nextName: String { next.name(nextAt, tz: place.zone) }
}

struct PrayerView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let d: PrayerData

    private var tz: TimeZone { d.place.zone }
    private func t(_ x: Date) -> String { F.time(x, tz: tz) }
    private var timer: some View {
        Text(timerInterval: d.now...max(d.nextAt, d.now.addingTimeInterval(1)), countsDown: true).monospacedDigit().environment(\.locale, arLocale)
    }

    var body: some View {
        switch fam {
        case .accessoryInline:
            Label(rtl("\(d.nextName) \(F.s(d.nextAt, "h:mm a", tz: tz))"), systemImage: d.next.symbol)
        case .accessoryCircular:
            ProgressView(timerInterval: d.prevAt...max(d.nextAt, d.prevAt.addingTimeInterval(1)), countsDown: false) { EmptyView() } currentValueLabel: {
                VStack(spacing: 0) {
                    Text(d.nextName).font(.system(size: 11, weight: .semibold))
                    Text(t(d.nextAt)).font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .lineLimit(1).minimumScaleFactor(0.5)
            }
            .progressViewStyle(.circular)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Label(rtl("\(d.nextName) \(F.s(d.nextAt, "h:mm a", tz: tz))"), systemImage: d.next.symbol).font(.system(size: 15, weight: .bold)).widgetAccentable()
                HStack(spacing: 4) { Text("باقي"); timer }.font(.system(size: 14, weight: .medium))
                ProgressView(timerInterval: d.prevAt...max(d.nextAt, d.prevAt.addingTimeInterval(1)), countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
            }
            .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
        case .systemMedium:
            VStack(spacing: 10) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("الصلاة القادمة").font(st.f(12)).foregroundStyle(st.p.sub)
                        Text(d.nextName).font(st.f(25, .bold)).foregroundStyle(st.p.fg)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        timer.font(st.f(23, .bold)).foregroundStyle(st.p.accent).multilineTextAlignment(.trailing).widgetAccentable()
                        Text(rtl("\(d.place.name) · \(F.hijri(d.now, "d MMMM", offset: d.offset))")).font(st.f(11)).foregroundStyle(st.p.sub)
                    }
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                PrayerRow(d: d)
            }
        case .systemLarge:
            VStack(spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(d.nextName).font(st.f(30, .bold)).foregroundStyle(st.p.fg)
                        Text(F.hijri(d.now, offset: d.offset)).font(st.f(13)).foregroundStyle(st.p.sub)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        timer.font(st.f(28, .bold)).foregroundStyle(st.p.accent).multilineTextAlignment(.trailing).widgetAccentable()
                        Text(d.place.name).font(st.f(13)).foregroundStyle(st.p.sub)
                    }
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                VStack(spacing: 4) {
                    ForEach(Prayer.allCases) { p in
                        let at = d.times[p] ?? d.now
                        let on = p == d.next && F.greg.isDate(at, equalTo: d.nextAt, toGranularity: .minute)
                        HStack(spacing: 12) {
                            Image(systemName: p.symbol).font(st.f(16, .semibold)).foregroundStyle(on ? st.p.accent : st.p.sub).frame(width: 28)
                            Text(p.name(at, tz: tz)).font(st.f(17, on ? .bold : .medium)).foregroundStyle(st.p.fg)
                            Spacer()
                            Text(F.s(at, "h:mm a", tz: tz)).font(st.f(17, on ? .bold : .medium)).monospacedDigit().foregroundStyle(on ? st.p.accent : st.p.fg)
                        }
                        .padding(.horizontal, 12)
                        .frame(maxHeight: .infinity)
                        .background(on ? st.p.track : .clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
        default:
            VStack(alignment: .leading, spacing: 2) {
                WHead(icon: d.next.symbol, title: d.place.name)
                Spacer(minLength: 0)
                Text(d.nextName).font(st.f(25, .bold)).foregroundStyle(st.p.fg)
                Text(F.s(d.nextAt, "h:mm a", tz: tz)).font(st.f(20, .semibold)).foregroundStyle(st.p.accent).widgetAccentable()
                HStack(spacing: 4) { Text("باقي"); timer }.font(st.f(13, .medium)).foregroundStyle(st.p.sub)
                ProgressView(timerInterval: d.prevAt...max(d.nextAt, d.prevAt.addingTimeInterval(1)), countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                    .tint(st.p.accent).padding(.top, 4)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
        }
    }
}

struct PrayerRow: View {
    @Environment(\.st) private var st
    let d: PrayerData
    var body: some View {
        HStack(spacing: 4) {
            ForEach(Prayer.five) { p in
                let at = d.times[p] ?? d.now
                let on = p == d.next && F.greg.isDate(at, equalTo: d.nextAt, toGranularity: .minute)
                VStack(spacing: 4) {
                    Text(p.name(at, tz: d.place.zone)).font(st.f(12, .semibold)).foregroundStyle(on ? st.p.accent : st.p.sub)
                    Image(systemName: p.symbol).font(st.f(14)).foregroundStyle(on ? st.p.accent : st.p.sub).frame(height: 17)
                    Text(F.time(at, tz: d.place.zone)).font(st.f(14, .bold)).foregroundStyle(st.p.fg)
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(on ? st.p.track : st.p.card.opacity(0.5), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }
}

// MARK: - آية اليوم

struct AyahView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let a: Ayah

    static func pick(_ slot: Int, max: Int) -> Ayah {
        let list = Ayah.all.filter { $0.text.count <= max }
        return list[(slot &* 37) % list.count]
    }
    static func limit(_ f: WidgetFamily) -> Int { f == .systemLarge ? 400 : f == .systemMedium ? 130 : f == .systemSmall ? 62 : 48 }

    var body: some View {
        if fam == .accessoryRectangular {
            VStack(alignment: .leading, spacing: 1) {
                Text(a.text).font(.system(size: 15, weight: .medium)).minimumScaleFactor(0.6)
                Text(a.ref).font(.system(size: 11)).opacity(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(spacing: 8) {
                Text("\u{200F}﴿\(a.text)﴾\u{200F}")
                    .font(.system(size: fam == .systemLarge ? 32 : fam == .systemMedium ? 23 : 19, weight: .medium))
                    .foregroundStyle(st.p.fg)
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
                    .minimumScaleFactor(0.45)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(a.ref).font(st.f(12, .semibold)).foregroundStyle(st.p.accent).widgetAccentable()
            }
        }
    }
}

// MARK: - السبحة

struct TasbihView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let dhikr: DhikrChoice
    let count: Int
    let target: Int
    private var key: String { "tasbih.\(dhikr.rawValue)" }
    private var v: Double {
        guard target > 0, count > 0 else { return 0 }
        let r = count % target
        return r == 0 ? 1 : Double(r) / Double(target)
    }

    var body: some View {
        switch fam {
        case .accessoryCircular:
            WButton(.add(key)) { AccRing(value: v, icon: "hand.tap.fill", text: "\(count)") }
        case .systemMedium:
            HStack(spacing: 18) {
                WButton(.add(key)) { ring }.aspectRatio(1, contentMode: .fit)
                VStack(alignment: .leading, spacing: 8) {
                    Text(dhikr.text).font(st.f(23, .bold)).foregroundStyle(st.p.fg).lineLimit(2).minimumScaleFactor(0.6)
                    Text(rtl("اليوم \(F.int(count)) · الدورة \(target)")).font(st.f(13)).foregroundStyle(st.p.sub)
                    WButton(.reset(key)) {
                        Label("تصفير", systemImage: "arrow.counterclockwise").font(st.f(13, .semibold)).foregroundStyle(st.p.fg)
                            .padding(.horizontal, 14).padding(.vertical, 8).background(st.p.track, in: Capsule())
                    }
                }
                Spacer(minLength: 0)
            }
        default:
            WButton(.add(key)) {
                VStack(spacing: 6) {
                    ring
                    Text(dhikr.text).font(st.f(13, .semibold)).foregroundStyle(st.p.sub).lineLimit(1).minimumScaleFactor(0.6)
                }
            }
        }
    }

    private var ring: some View {
        Ring(value: v, width: 9) {
            VStack(spacing: 0) {
                Text("\(count)").font(st.f(38, .bold)).foregroundStyle(st.p.fg).contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.4)
                Image(systemName: "hand.tap.fill").font(st.f(13)).foregroundStyle(st.p.accent)
            }
        }
    }
}

// MARK: - الماي

struct WaterView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let count: Int
    let goal: Int

    var body: some View {
        switch fam {
        case .accessoryCircular:
            WButton(.add("water")) { AccRing(value: Double(count) / Double(max(1, goal)), icon: "drop.fill", text: "\(count)") }
        case .systemMedium:
            VStack(spacing: 12) {
                WHead(icon: "drop.fill", title: "شرب الماي", trailing: count >= goal ? "كملت هدفك 👏" : "باقي \(goal - count)")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: min(10, max(1, goal))), spacing: 6) {
                    ForEach(0..<max(1, goal), id: \.self) { i in
                        Image(systemName: i < count ? "drop.fill" : "drop").font(.system(size: goal > 10 ? 17 : 24)).foregroundStyle(i < count ? st.p.accent : st.p.track).widgetAccentable(i < count)
                    }
                }
                Spacer(minLength: 0)
                controls
            }
        default:
            VStack(spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Image(systemName: "drop.fill").font(st.f(20)).foregroundStyle(st.p.accent)
                    Text("\(count)").font(st.f(42, .bold)).foregroundStyle(st.p.fg).contentTransition(.numericText())
                    Text(rtl("من \(goal)")).font(st.f(17, .semibold)).foregroundStyle(st.p.sub)
                }
                Bar(value: Double(count) / Double(max(1, goal)))
                Spacer(minLength: 0)
                controls
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 8) {
            WButton(.add("water", 1)) { pill("plus", st.p.accent.opacity(0.32)) }
            WButton(.add("water", -1)) { pill("minus", st.p.card) }.frame(maxWidth: 52)
        }
        .frame(height: 38)
    }
    private func pill(_ icon: String, _ bg: Color) -> some View {
        Image(systemName: icon).font(st.f(17, .bold)).foregroundStyle(st.p.fg)
            .frame(maxWidth: .infinity, maxHeight: .infinity).background(bg, in: Capsule())
    }
}

// MARK: - العادات

struct HabitsView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let now: Date
    let names: [String]
    /// لكل عادة: آخر ٧ أيام، آخرها اليوم
    let done: [[Bool]]

    var body: some View {
        let shown = Array(names.prefix(4).enumerated())
        if shown.isEmpty {
            Hint(icon: "checkmark.circle", text: "اضغط مطولاً ثم «تعديل الودجت» واكتب عاداتك")
        } else {
            VStack(spacing: 6) {
                if fam != .systemSmall {
                    HStack(spacing: 6) {
                        WHead(icon: "flame.fill", title: "عاداتي")
                        ForEach(0..<7, id: \.self) { i in
                            Text(F.s(now.addingTimeInterval(Double(i - 6) * 86400), "EEEEE")).font(st.f(11, .semibold))
                                .foregroundStyle(i == 6 ? st.p.accent : st.p.sub).frame(width: 22)
                        }
                    }
                }
                ForEach(shown, id: \.offset) { i, n in
                    let row = i < done.count ? done[i] : Array(repeating: false, count: 7)
                    WButton(.toggle("habit.\(n)")) {
                        HStack(spacing: 6) {
                            if fam == .systemSmall {
                                Image(systemName: row[6] ? "checkmark.circle.fill" : "circle").font(.system(size: 21, weight: .medium)).foregroundStyle(row[6] ? st.p.accent : st.p.sub)
                            }
                            Text(n).font(st.f(15, .semibold)).foregroundStyle(st.p.fg)
                            Spacer(minLength: 2)
                            if fam != .systemSmall {
                                ForEach(0..<7, id: \.self) { k in
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 7, style: .continuous).fill(row[k] ? st.p.accent.opacity(0.38) : st.p.card)
                                        if row[k] { Image(systemName: "checkmark").font(.system(size: 11, weight: .heavy)).foregroundStyle(st.p.fg) }
                                        if k == 6 { RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(st.p.accent, lineWidth: 1.4) }
                                    }
                                    .frame(width: 22, height: 22)
                                }
                            }
                        }
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxHeight: .infinity)
                        .contentShape(Rectangle())
                    }
                }
            }
        }
    }
}

// MARK: - التركيز

struct FocusView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let now: Date
    let start: Date?
    let end: Date?
    let minutes: Int

    var body: some View {
        let running = (end ?? .distantPast) > now
        VStack(spacing: 8) {
            WHead(icon: "timer", title: running ? "وقت التركيز" : "مؤقت التركيز")
            Spacer(minLength: 0)
            if running, let end, let start {
                Text(timerInterval: now...end, countsDown: true).font(st.f(fam == .systemSmall ? 38 : 50, .bold)).monospacedDigit()
                    .multilineTextAlignment(.center).foregroundStyle(st.p.fg).environment(\.locale, arLocale)
                ProgressView(timerInterval: start...end, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }.tint(st.p.accent)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("\(minutes)").font(st.f(fam == .systemSmall ? 44 : 54, .bold)).foregroundStyle(st.p.fg)
                    Text("دقيقة").font(st.f(15, .semibold)).foregroundStyle(st.p.sub)
                }
            }
            Spacer(minLength: 0)
            if running {
                WButton(.stop) { pill("إيقاف", "stop.fill") }
            } else if fam == .systemSmall {
                WButton(.focus(minutes)) { pill("ابدأ", "play.fill") }
            } else {
                HStack(spacing: 8) {
                    WButton(.focus(minutes)) { pill("ابدأ", "play.fill") }
                    ForEach([5, 15, 45].filter { $0 != minutes }, id: \.self) { m in WButton(.focus(m)) { pill("\(m)", nil) } }
                }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.5)
    }

    private func pill(_ t: String, _ icon: String?) -> some View {
        HStack(spacing: 6) {
            if let icon { Image(systemName: icon) }
            Text(t)
        }
        .font(st.f(15, .bold)).foregroundStyle(st.p.fg).frame(maxWidth: .infinity).frame(height: 36)
        .background(st.p.accent.opacity(icon == nil ? 0.15 : 0.32), in: Capsule())
    }
}

// MARK: - ملاحظة، تشغيل التطبيقات، اتصال سريع

struct NoteView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let title: String
    let text: String
    var body: some View {
        if fam == .accessoryRectangular {
            Text(text).font(.system(size: 15, weight: .medium)).minimumScaleFactor(0.7).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                if !title.isEmpty { WHead(icon: "note.text", title: title) }
                Text(text).font(st.f(fam == .systemSmall ? 16 : 19, .medium)).foregroundStyle(st.p.fg).lineSpacing(3).minimumScaleFactor(0.55)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
    }
}

struct LauncherView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let apps: [LaunchApp]
    var body: some View {
        let list = apps.filter { $0 != .none }
        if fam == .accessoryCircular {
            let a = list.first ?? .whatsapp
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: a.info.symbol).font(.system(size: 25, weight: .semibold))
            }
            .widgetURL(launchURL(a.info.url))
        } else {
            let cols = fam == .systemMedium ? 4 : 2
            let shown = Array(list.prefix(fam == .systemMedium ? 8 : 4))
            VStack(spacing: 8) {
                ForEach(0..<((shown.count + cols - 1) / cols), id: \.self) { r in
                    HStack(spacing: 10) {
                        ForEach(0..<cols, id: \.self) { c in
                            let i = r * cols + c
                            if i < shown.count { tile(shown[i]) } else { Color.clear }
                        }
                    }
                }
            }
        }
    }
    private func tile(_ a: LaunchApp) -> some View {
        Link(destination: launchURL(a.info.url)) {
            VStack(spacing: 4) {
                Image(systemName: a.info.symbol).font(.system(size: 21, weight: .semibold)).foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(a.info.color.gradient, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                Text(a.info.name).font(st.f(11, .medium)).foregroundStyle(st.p.fg).lineLimit(1).minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct ContactsView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let people: [(name: String, phone: String)]
    let action: ContactAction
    var body: some View {
        if people.isEmpty {
            if fam == .accessoryCircular { Image(systemName: "phone.fill").font(.title2) }
            else { Hint(icon: "person.crop.circle.badge.plus", text: "اضغط مطولاً ثم «تعديل الودجت» واكتب الأسماء والأرقام") }
        } else if fam == .accessoryCircular {
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 1) {
                    Image(systemName: action.symbol).font(.system(size: 18, weight: .semibold))
                    Text(people[0].name).font(.system(size: 11, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 4)
                }
            }
            .widgetURL(launchURL(action.url(people[0].phone)))
        } else if fam == .systemSmall {
            person(people[0], 66).widgetURL(launchURL(action.url(people[0].phone)))
        } else {
            HStack(spacing: 8) {
                ForEach(Array(people.prefix(4).enumerated()), id: \.offset) { _, p in
                    Link(destination: launchURL(action.url(p.phone))) { person(p, 58) }
                }
            }
        }
    }
    private func person(_ p: (name: String, phone: String), _ s: CGFloat) -> some View {
        VStack(spacing: 7) {
            Text(String(p.name.prefix(1))).font(st.f(s * 0.45, .bold)).foregroundStyle(st.p.fg)
                .frame(width: s, height: s).background(st.p.accent.opacity(0.30), in: Circle())
            Text(p.name).font(st.f(14, .semibold)).foregroundStyle(st.p.fg).lineLimit(1).minimumScaleFactor(0.6)
            Image(systemName: action.symbol).font(st.f(13)).foregroundStyle(st.p.accent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - الكل في واحد

struct DashData {
    var now: Date
    var weather: Weather?
    var prayer: PrayerData
    var events: [EventItem]?
    var device: Device
    var offset = 0
}

struct DashView: View {
    @Environment(\.st) private var st
    @Environment(\.fam) private var fam
    let d: DashData

    var body: some View {
        if fam == .systemMedium {
            VStack(spacing: 8) {
                header(40)
                PrayerRow(d: d.prayer)
            }
        } else {
            VStack(spacing: 10) {
                header(46)
                PrayerRow(d: d.prayer).frame(height: 84)
                HStack(spacing: 10) {
                    box {
                        VStack(alignment: .leading, spacing: 5) {
                            WHead(icon: "calendar", title: "مواعيدك")
                            if let list = d.events, !list.isEmpty {
                                ForEach(list.prefix(2)) { e in
                                    HStack(spacing: 7) {
                                        Capsule().fill(Color(hex: e.rgb)).frame(width: 3)
                                        VStack(alignment: .leading, spacing: 0) {
                                            Text(e.title).font(st.f(14, .bold)).foregroundStyle(st.p.fg)
                                            Text(e.allDay ? F.s(e.start, "EEEE d MMM") : F.s(e.start, "EEEE h:mm a")).font(st.f(11)).foregroundStyle(st.p.sub)
                                        }
                                        .lineLimit(1).minimumScaleFactor(0.7)
                                    }
                                    .frame(maxHeight: 34)
                                }
                            } else {
                                Text(d.events == nil ? "فعّل التقويم من التطبيق" : "ما عندك مواعيد").font(st.f(13)).foregroundStyle(st.p.sub)
                            }
                            Spacer(minLength: 0)
                        }
                    }
                    box {
                        VStack(alignment: .leading, spacing: 5) {
                            WHead(icon: d.device.charging ? "bolt.fill" : "iphone", title: "الجهاز")
                            line("البطارية", "\(Int(d.device.battery * 100))%", d.device.battery)
                            line("التخزين", "\(Int(d.device.used * 100))%", d.device.used)
                            Text(rtl("متبقي \(F.int(Int(d.device.free))) GB")).font(st.f(12)).foregroundStyle(st.p.sub).padding(.top, 2)
                            Spacer(minLength: 0)
                        }
                    }
                }
                if let w = d.weather {
                    HStack(spacing: 0) {
                        ForEach(Array(w.days.prefix(5).enumerated()), id: \.offset) { i, x in
                            VStack(spacing: 3) {
                                Text(i == 0 ? "اليوم" : F.s(x.t, "EEE", tz: w.place.zone)).font(st.f(11)).foregroundStyle(st.p.sub)
                                WxIcon(code: x.code, day: true, size: 15).frame(height: 18)
                                Text("\(Int(x.hi.rounded()))°").font(st.f(13, .semibold)).foregroundStyle(st.p.fg)
                            }
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
    }

    private func line(_ t: String, _ v: String, _ x: Double) -> some View {
        VStack(spacing: 2) {
            HStack { Text(t).foregroundStyle(st.p.sub); Spacer(); Text(v).foregroundStyle(st.p.fg) }.font(st.f(12, .semibold))
            Bar(value: x, height: 5)
        }
    }

    private func box<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        c().padding(10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(st.p.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func header(_ s: CGFloat) -> some View {
        HStack(alignment: .center) {
            BigTime(date: d.now, size: s).layoutPriority(1)
            VStack(alignment: .leading, spacing: 1) {
                Text(F.s(d.now, "EEEE d MMMM")).font(st.f(13, .semibold)).foregroundStyle(st.p.fg)
                Text(F.hijri(d.now, "d MMMM yyyy", offset: d.offset)).font(st.f(11)).foregroundStyle(st.p.sub)
            }
            Spacer(minLength: 10)
            if let w = d.weather {
                WxIcon(code: w.code, day: w.isDay, size: 20)
                Text("\(Int(w.temp.rounded()))°").font(st.f(25, .bold)).foregroundStyle(st.p.fg)
            }
        }
        .lineLimit(1).minimumScaleFactor(0.55)
    }
}
