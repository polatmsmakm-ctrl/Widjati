import WidgetKit
import SwiftUI
import AppIntents

// MARK: - مزود عام لكل الودجتس

struct GEntry<I: Styled, D>: TimelineEntry {
    let date: Date
    let config: I
    let data: D
}

struct Ctx {
    let family: WidgetFamily
    let size: CGSize
    let preview: Bool
}

struct GProvider<I: Styled, D>: AppIntentTimelineProvider {
    let sample: (WidgetFamily) -> D
    let make: (I, Ctx) async -> (entries: [(Date, D)], policy: TimelineReloadPolicy)

    func placeholder(in context: Context) -> GEntry<I, D> {
        GEntry(date: Date(), config: I(), data: sample(context.family))
    }
    func snapshot(for configuration: I, in context: Context) async -> GEntry<I, D> {
        if context.isPreview { return GEntry(date: Date(), config: configuration, data: sample(context.family)) }
        let r = await make(configuration, Ctx(family: context.family, size: context.displaySize, preview: false))
        return GEntry(date: Date(), config: configuration, data: r.entries.first?.1 ?? sample(context.family))
    }
    func timeline(for configuration: I, in context: Context) async -> Timeline<GEntry<I, D>> {
        let r = await make(configuration, Ctx(family: context.family, size: context.displaySize, preview: false))
        return Timeline(entries: r.entries.map { GEntry(date: $0.0, config: configuration, data: $0.1) }, policy: r.policy)
    }
}

struct Shell<Content: View>: View {
    @Environment(\.widgetFamily) private var family
    let theme: ThemeChoice
    let font: FontChoice
    @ViewBuilder let content: () -> Content
    var body: some View {
        content()
            .environment(\.st, WStyle(theme: theme, font: font))
            .environment(\.fam, family)
            .environment(\.layoutDirection, .rightToLeft)
            .containerBackground(for: .widget) {
                if family.isAccessory { Color.clear } else { ThemeBackground(theme: theme) }
            }
    }
}

private func minutes(_ n: Int) -> [Date] {
    let now = Date()
    let start = Calendar.current.dateInterval(of: .minute, for: now)?.start ?? now
    return [now] + (1..<n).map { start.addingTimeInterval(Double($0) * 60) }
}

/// الحين + كل منتصف ليل جاي
private func midnights(_ n: Int) -> [Date] {
    let now = Date(), c = Calendar.current
    let s = c.startOfDay(for: now)
    return [now] + (1...n).compactMap { c.date(byAdding: .day, value: $0, to: s) }
}

private func after(_ min: Double) -> TimelineReloadPolicy { .after(Date().addingTimeInterval(min * 60)) }

private let home: [WidgetFamily] = [.systemSmall, .systemMedium]
private let homeL: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]

// MARK: - الوقت

struct ClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "clock", intent: ClockIntent.self, provider: GProvider<ClockIntent, Int>(
            sample: { _ in 0 }, make: { _, _ in (minutes(120).map { ($0, 0) }, .atEnd) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) {
                ClockView(date: e.date, style: e.config.style, h24: e.config.h24, showDate: e.config.showDate)
            }
        }
        .configurationDisplayName("الساعة").description("رقمية، بالثواني، أو عقارب").supportedFamilies(homeL)
    }
}

struct WorldWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "world", intent: WorldIntent.self, provider: GProvider<WorldIntent, Int>(
            sample: { _ in 0 }, make: { _, _ in (minutes(120).map { ($0, 0) }, .atEnd) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) {
                WorldClockView(date: e.date, cities: [e.config.c1, e.config.c2, e.config.c3, e.config.c4].map { c in
                    var p = c.fixed
                    if c == .current { p.name = "هنا"; p.tz = TimeZone.current.identifier }
                    return p
                })
            }
        }
        .configurationDisplayName("ساعات العالم").description("أوقات مدنك المفضلة").supportedFamilies(home)
    }
}

struct DateWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "date", intent: DateIntent.self, provider: GProvider<DateIntent, Int>(
            sample: { _ in 0 }, make: { _, _ in (midnights(3).map { ($0, 0) }, .atEnd) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { DateView(date: e.date, offset: e.config.offset) }
        }
        .configurationDisplayName("التاريخ والتقويم").description("ميلادي وهجري مع تقويم الشهر")
        .supportedFamilies(homeL + [.accessoryRectangular, .accessoryInline])
    }
}

struct CountdownWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "countdown", intent: CountdownIntent.self, provider: GProvider<CountdownIntent, Int>(
            sample: { _ in 0 }, make: { c, _ in
                var d = midnights(3)
                if let t = c.target, t > Date() { d.append(t) }
                return (d.sorted().map { ($0, 0) }, .atEnd)
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) {
                CountdownView(now: e.date, title: e.config.name, target: e.config.target ?? CountdownWidget.newYear(e.date), icon: e.config.icon)
            }
        }
        .configurationDisplayName("عد تنازلي").description("كم باقي على مناسبتك")
        .supportedFamilies(home + [.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
    static func newYear(_ d: Date) -> Date {
        F.greg.date(from: DateComponents(year: F.greg.component(.year, from: d) + 1, month: 1, day: 1)) ?? d
    }
}

struct ProgressWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "progress", intent: ProgressIntent.self, provider: GProvider<ProgressIntent, Int>(
            sample: { _ in 0 }, make: { _, _ in
                let now = Date()
                return ((0..<24).map { (now.addingTimeInterval(Double($0) * 1800), 0) }, .atEnd)
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { ProgressView2(date: e.date) }
        }
        .configurationDisplayName("تقدم السنة").description("كم مضى من اليوم والشهر والسنة").supportedFamilies(home + [.accessoryCircular])
    }
}

struct MoonWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "moon", intent: MoonIntent.self, provider: GProvider<MoonIntent, Int>(
            sample: { _ in 0 }, make: { _, _ in
                let now = Date()
                return ((0..<8).map { (now.addingTimeInterval(Double($0) * 10800), 0) }, .atEnd)
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { MoonView(date: e.date) }
        }
        .configurationDisplayName("القمر").description("شكل القمر الليلة ومتى البدر").supportedFamilies(home + [.accessoryCircular])
    }
}

// MARK: - يومي

struct DashWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "dash", intent: DashIntent.self, provider: GProvider<DashIntent, DashData>(
            sample: { _ in
                DashData(now: Date(), weather: .sample, prayer: .make(Date(), CityChoice.kuwait.fixed), events: EventItem.sample, device: .sample)
            },
            make: { c, _ in
                let place = await c.city.resolve()
                let w = await Weather.load(place)
                let ev = EventItem.load()
                let dev = await Device.load()
                let list = minutes(45).map { t in
                    (t, DashData(now: t, weather: w, prayer: .make(t, place), events: ev?.filter { $0.end > t }, device: dev, offset: c.offset))
                }
                return (list, .atEnd)
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) {
                DashView(d: e.data)
            }
        }
        .configurationDisplayName("الكل في واحد").description("الوقت والطقس والصلاة ومواعيدك وجهازك في ودجت واحد")
        .supportedFamilies([.systemLarge, .systemMedium])
    }
}

struct WeatherWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "weather", intent: WeatherIntent.self, provider: GProvider<WeatherIntent, Weather?>(
            sample: { _ in .sample },
            make: { c, _ in
                let w = await Weather.load(await c.city.resolve())
                return ([(Date(), w)], after(w == nil ? 10 : 30))
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { WeatherView(w: e.data) }
        }
        .configurationDisplayName("الطقس").description("الحين، بالساعات، وللأيام الجاية")
        .supportedFamilies(homeL + [.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct EventsWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "events", intent: EventsIntent.self, provider: GProvider<EventsIntent, [EventItem]?>(
            sample: { _ in EventItem.sample },
            make: { _, _ in
                guard let all = EventItem.load() else { return ([(Date(), nil)], after(15)) }
                let now = Date()
                let cuts = ([now] + all.map(\.end).filter { $0 > now && $0 < now.addingTimeInterval(43200) }).sorted()
                return (cuts.map { t in (t, all.filter { $0.end > t }) }, after(30))
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { EventsView(now: e.date, items: e.data) }
        }
        .configurationDisplayName("المواعيد").description("مواعيدك الجاية من تقويم الآيفون")
        .supportedFamilies(homeL + [.accessoryRectangular, .accessoryInline])
    }
}

struct TasksWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "tasks", intent: TasksIntent.self, provider: GProvider<TasksIntent, [TaskItem]?>(
            sample: { _ in TaskItem.sample },
            make: { _, _ in ([(Date(), await TaskItem.load())], after(20)) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { TasksView(now: e.date, items: e.data) }
        }
        .configurationDisplayName("المهام").description("تذكيراتك، وخلّصها بضغطة من الودجت")
        .supportedFamilies(homeL + [.accessoryRectangular])
    }
}

struct HabitsWidget: Widget {
    static func done(_ names: [String], _ now: Date) -> [[Bool]] {
        names.map { n in (0..<7).map { Store.count("habit.\(n)", now.addingTimeInterval(Double($0 - 6) * 86400)) > 0 } }
    }
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "habits", intent: HabitsIntent.self, provider: GProvider<HabitsIntent, [[Bool]]>(
            sample: { _ in [[true, true, false, true, true, true, true], [false, true, false, true, false, true, false], [true, false, true, true, true, false, false], []] },
            make: { c, _ in (midnights(1).map { ($0, HabitsWidget.done(c.names, $0)) }, .atEnd) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { HabitsView(now: e.date, names: e.config.names, done: e.data) }
        }
        .configurationDisplayName("العادات").description("علّم عاداتك اليومية بضغطة").supportedFamilies(home)
    }
}

struct WaterWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "water", intent: WaterIntent.self, provider: GProvider<WaterIntent, Int>(
            sample: { _ in 5 }, make: { _, _ in (midnights(1).map { ($0, Store.count("water", $0)) }, .atEnd) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { WaterView(count: e.data, goal: e.config.goal) }
        }
        .configurationDisplayName("شرب الماي").description("احسب أكوابك بضغطة").supportedFamilies(home + [.accessoryCircular])
    }
}

struct FocusWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "focus", intent: FocusIntent.self, provider: GProvider<FocusIntent, [Date]>(
            sample: { _ in [] },
            make: { _, _ in
                let now = Date()
                guard let s = Store.focusStart, let end = Store.focusEnd, end > now else { return ([(now, [])], .never) }
                return ([(now, [s, end]), (end, [])], .never)
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) {
                FocusView(now: e.date, start: e.data.first, end: e.data.last, minutes: e.config.minutes)
            }
        }
        .configurationDisplayName("مؤقت التركيز").description("ابدأ مؤقت من الشاشة الرئيسية").supportedFamilies(home)
    }
}

// MARK: - إيماني

struct PrayerWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "prayer", intent: PrayerIntent.self, provider: GProvider<PrayerIntent, PrayerData>(
            sample: { _ in .make(Date(), CityChoice.kuwait.fixed) },
            make: { c, _ in
                let place = await c.city.resolve()
                let now = Date()
                var dates = [now] + midnights(1).dropFirst()
                for k in 0...1 {
                    dates += PrayerCalc.day(now.addingTimeInterval(Double(k) * 86400), place).filter { $0.key != .sunrise }.map(\.value).filter { $0 > now }
                }
                return (dates.sorted().map { ($0, PrayerData.make($0, place, offset: c.offset)) }, after(360))
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { PrayerView(d: e.data) }
        }
        .configurationDisplayName("أوقات الصلاة").description("الصلاة القادمة مع العد التنازلي")
        .supportedFamilies(homeL + [.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct AyahWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "ayah", intent: AyahIntent.self, provider: GProvider<AyahIntent, Ayah>(
            sample: { _ in Ayah.all[0] },
            make: { c, x in
                let step = Double(max(1, c.hours)) * 3600
                let first = floor(Date().timeIntervalSince1970 / step)
                let list = (0..<8).map { i -> (Date, Ayah) in
                    let slot = first + Double(i)
                    return (Date(timeIntervalSince1970: slot * step), AyahView.pick(Int(slot), max: AyahView.limit(x.family)))
                }
                return (list, .atEnd)
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { AyahView(a: e.data) }
        }
        .configurationDisplayName("آية").description("آية تتجدد خلال اليوم").supportedFamilies(homeL + [.accessoryRectangular])
    }
}

struct TasbihWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "tasbih", intent: TasbihIntent.self, provider: GProvider<TasbihIntent, Int>(
            sample: { _ in 21 },
            make: { c, _ in (midnights(1).map { ($0, Store.count("tasbih.\(c.dhikr.rawValue)", $0)) }, .atEnd) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { TasbihView(dhikr: e.config.dhikr, count: e.data, target: e.config.target) }
        }
        .configurationDisplayName("السبحة").description("سبّح بالضغط على الودجت").supportedFamilies(home + [.accessoryCircular])
    }
}

// MARK: - أدوات

struct PhotoData { var image: UIImage?; var allowed: Bool }

struct PhotoWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "photo", intent: PhotoIntent.self, provider: GProvider<PhotoIntent, PhotoData>(
            sample: { _ in PhotoData(image: PhotoLoader.sample, allowed: true) },
            make: { c, x in
                let step = c.rotation.seconds
                let slot = floor(Date().timeIntervalSince1970 / step)
                let img = PhotoLoader.image(album: c.album?.id, slot: Int(slot), size: x.size)
                return ([(Date(), PhotoData(image: img, allowed: PhotoLoader.allowed))], .after(Date(timeIntervalSince1970: (slot + 1) * step + 5)))
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) {
                PhotoView(image: e.data.image, date: e.date, showDate: e.config.showDate, needsPermission: !e.data.allowed)
            }
        }
        .configurationDisplayName("الصور").description("صور من ألبومك تتبدل لحالها")
        .supportedFamilies(homeL).contentMarginsDisabled()
    }
}

struct RatesWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "rates", intent: RatesIntent.self, provider: GProvider<RatesIntent, Rates?>(
            sample: { _ in .sample },
            make: { _, _ in
                let r = await Rates.load()
                return ([(Date(), r)], after(r == nil ? 15 : 60))
            })) { e in
            Shell(theme: e.config.theme, font: e.config.font) {
                RatesView(r: e.data, base: e.config.base, list: [e.config.c1, e.config.c2, e.config.c3, e.config.c4, e.config.c5], gold: e.config.gold)
            }
        }
        .configurationDisplayName("العملات والذهب").description("أسعار الصرف وجرام الذهب").supportedFamilies(homeL)
    }
}

struct StepsWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "steps", intent: StepsIntent.self, provider: GProvider<StepsIntent, Steps?>(
            sample: { _ in .sample }, make: { _, _ in ([(Date(), await Steps.load())], after(20)) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { StepsView(s: e.data, goal: e.config.goal) }
        }
        .configurationDisplayName("الخطوات").description("خطواتك اليوم وآخر ٧ أيام")
        .supportedFamilies(home + [.accessoryCircular, .accessoryInline])
    }
}

struct DeviceWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "device", intent: DeviceIntent.self, provider: GProvider<DeviceIntent, Device>(
            sample: { _ in .sample }, make: { _, _ in ([(Date(), await Device.load())], after(15)) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { DeviceView(d: e.data) }
        }
        .configurationDisplayName("البطارية والتخزين").description("نسبة الشحن والمساحة الباقية")
        .supportedFamilies(home + [.accessoryCircular, .accessoryInline])
    }
}

struct NoteWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "note", intent: NoteIntent.self, provider: GProvider<NoteIntent, Int>(
            sample: { _ in 0 }, make: { _, _ in ([(Date(), 0)], .never) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { NoteView(title: e.config.heading ?? "", text: e.config.text) }
        }
        .configurationDisplayName("ملاحظة").description("ورقة لاصقة على شاشتك").supportedFamilies(homeL + [.accessoryRectangular])
    }
}

struct LauncherWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "launcher", intent: LauncherIntent.self, provider: GProvider<LauncherIntent, Int>(
            sample: { _ in 0 }, make: { _, _ in ([(Date(), 0)], .never) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { LauncherView(apps: e.config.apps) }
        }
        .configurationDisplayName("فتح التطبيقات").description("تطبيقاتك المفضلة، ومن شاشة القفل بعد").supportedFamilies(home + [.accessoryCircular])
    }
}

struct ContactsWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "contacts", intent: ContactsIntent.self, provider: GProvider<ContactsIntent, Int>(
            sample: { _ in 0 }, make: { _, _ in ([(Date(), 0)], .never) })) { e in
            Shell(theme: e.config.theme, font: e.config.font) { ContactsView(people: e.config.people, action: e.config.action) }
        }
        .configurationDisplayName("اتصال سريع").description("اتصل أو راسل بضغطة").supportedFamilies(home + [.accessoryCircular])
    }
}

// MARK: - أزرار مركز التحكم

private func act(_ a: WAction) -> ControlIntent { ControlIntent(a) }

/// مثل ActIntent لكنه يحدّث الودجتس بعد الضغط من مركز التحكم
struct ControlIntent: AppIntent {
    static let title: LocalizedStringResource = "إجراء مركز التحكم"
    static let isDiscoverable = false
    @Parameter(title: "kind") var kind: String
    @Parameter(title: "key") var key: String
    @Parameter(title: "value") var value: Int
    init() {}
    init(_ a: WAction) { kind = a.kind; key = a.key; value = a.value }
    func perform() async throws -> some IntentResult {
        _ = try await ActIntent(WAction(kind: kind, key: key, value: value)).perform()
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct WaterControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "ctl.water") {
            ControlWidgetButton(action: act(.add("water"))) { Label("كوب ماي", systemImage: "drop.fill") }
        }
        .displayName("كوب ماي")
    }
}

struct TasbihControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "ctl.tasbih") {
            ControlWidgetButton(action: act(.add("tasbih.subhan"))) { Label("سبحان الله", systemImage: "hand.tap.fill") }
        }
        .displayName("تسبيحة")
    }
}

struct FocusControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "ctl.focus") {
            ControlWidgetButton(action: act(.focus(25))) { Label("تركيز ٢٥ د", systemImage: "timer") }
        }
        .displayName("مؤقت تركيز")
    }
}

// MARK: - التجميع (كل مجموعة ١٠ كحد أقصى)

struct GroupA: WidgetBundle {
    var body: some Widget {
        DashWidget()
        ClockWidget()
        DateWidget()
        WeatherWidget()
        PrayerWidget()
        EventsWidget()
        TasksWidget()
        CountdownWidget()
    }
}

struct GroupB: WidgetBundle {
    var body: some Widget {
        PhotoWidget()
        AyahWidget()
        TasbihWidget()
        WaterWidget()
        HabitsWidget()
        FocusWidget()
        StepsWidget()
        DeviceWidget()
    }
}

struct GroupC: WidgetBundle {
    var body: some Widget {
        RatesWidget()
        LauncherWidget()
        ContactsWidget()
        NoteWidget()
        WorldWidget()
        ProgressWidget()
        MoonWidget()
        WaterControl()
        TasbihControl()
        FocusControl()
    }
}

@main
struct WidjatiWidgets: WidgetBundle {
    var body: some Widget {
        GroupA().body
        GroupB().body
        GroupC().body
    }
}
