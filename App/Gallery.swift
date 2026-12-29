import SwiftUI
import WidgetKit

struct GItem: Identifiable {
    let id: String
    let name: String
    let note: String
    let group: String
    let theme: ThemeChoice
    let families: [WidgetFamily]
    var lock: [WidgetFamily] = []
    let view: () -> AnyView
}

func previewSize(_ f: WidgetFamily) -> CGSize {
    switch f {
    case .systemMedium: return CGSize(width: 364, height: 170)
    case .systemLarge: return CGSize(width: 364, height: 382)
    case .accessoryRectangular: return CGSize(width: 172, height: 76)
    case .accessoryCircular: return CGSize(width: 76, height: 76)
    default: return CGSize(width: 170, height: 170)
    }
}

/// نفس الودجت الحقيقي، معروض داخل التطبيق
struct Tile: View {
    let item: GItem
    let family: WidgetFamily
    let theme: ThemeChoice
    let font: FontChoice
    var body: some View {
        let s = previewSize(family)
        item.view()
            .environment(\.st, WStyle(theme: theme, font: font))
            .environment(\.fam, family)
            .environment(\.layoutDirection, .rightToLeft)
            .padding(item.id == "photo" ? 0 : 16)
            .frame(width: s.width, height: s.height)
            .background(ThemeBackground(theme: theme))
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .allowsHitTesting(false)
    }
}

/// شكل الودجت على شاشة القفل
struct LockTile: View {
    let item: GItem
    let family: WidgetFamily
    var body: some View {
        let s = previewSize(family)
        item.view()
            .environment(\.st, WStyle(theme: .black, font: .rounded))
            .environment(\.fam, family)
            .environment(\.layoutDirection, .rightToLeft)
            .environment(\.colorScheme, .dark)
            .foregroundStyle(.white)
            .tint(.white)
            .frame(width: s.width, height: s.height)
            .padding(14)
            .background(LinearGradient(colors: [Color(hex: 0x4A5A78), Color(hex: 0x27304A)], startPoint: .top, endPoint: .bottom))
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .allowsHitTesting(false)
    }
}

enum Catalog {
    static let groups = ["الأساسية", "إيماني", "يومك", "أدوات", "وقت وسماء"]

    static func items(photo: UIImage?) -> [GItem] {
        let now = Date()
        let kw = CityChoice.kuwait.fixed
        let S = WidgetFamily.systemSmall, M = WidgetFamily.systemMedium, L = WidgetFamily.systemLarge
        let C = WidgetFamily.accessoryCircular, R = WidgetFamily.accessoryRectangular
        let done = [[true, true, false, true, true, true, true], [false, true, false, true, false, true, false], [true, false, true, true, true, false, false]]
        let ayahs = [S, M, L, R].map { f in (f, AyahView.pick(3, max: AyahView.limit(f))) }
        let people = [(name: "أمي", phone: "1"), (name: "أبوي", phone: "2"), (name: "خالد", phone: "3"), (name: "سارة", phone: "4")]
        return [
            GItem(id: "dash", name: "الكل في واحد", note: "الوقت والطقس والصلاة والمواعيد والجهاز", group: "الأساسية", theme: .nebula, families: [L, M]) {
                AnyView(DashView(d: DashData(now: now, weather: .sample, prayer: .make(now, kw), events: EventItem.sample, device: .sample)))
            },
            GItem(id: "clock", name: "الساعة", note: "رقمية، بالثواني، أو عقارب", group: "الأساسية", theme: .midnight, families: [M, S, L]) {
                AnyView(ClockView(date: now, style: .digital))
            },
            GItem(id: "analog", name: "ساعة العقارب", note: "شكل ثاني من ودجت الساعة", group: "الأساسية", theme: .gold, families: [M, S]) {
                AnyView(ClockView(date: now, style: .analog))
            },
            GItem(id: "date", name: "التاريخ والتقويم", note: "ميلادي وهجري", group: "الأساسية", theme: .ivory, families: [M, S, L], lock: [R]) {
                AnyView(DateView(date: now))
            },
            GItem(id: "weather", name: "الطقس", note: "بموقعك أو أي مدينة", group: "الأساسية", theme: .ocean, families: [M, S, L], lock: [C, R]) {
                AnyView(WeatherView(w: .sample))
            },
            GItem(id: "photo", name: "الصور", note: "تتبدل من ألبومك", group: "الأساسية", theme: .graphite, families: [S, M]) {
                AnyView(PhotoView(image: photo ?? PhotoLoader.sample, date: now, showDate: true))
            },
            GItem(id: "prayer", name: "أوقات الصلاة", note: "مع عد تنازلي للصلاة القادمة", group: "إيماني", theme: .emerald, families: [M, S, L], lock: [C, R]) {
                AnyView(PrayerView(d: .make(now, kw)))
            },
            GItem(id: "ayah", name: "آية", note: "تتجدد خلال اليوم", group: "إيماني", theme: .gold, families: [M, S], lock: [R]) {
                AnyView(FamilyPick { f in AyahView(a: ayahs.first { $0.0 == f }?.1 ?? Ayah.all[0]) })
            },
            GItem(id: "tasbih", name: "السبحة", note: "تسبّح بالضغط على الودجت", group: "إيماني", theme: .emerald, families: [M, S], lock: [C]) {
                AnyView(TasbihView(dhikr: .subhan, count: 21, target: 33))
            },
            GItem(id: "events", name: "المواعيد", note: "من تقويم الآيفون", group: "يومك", theme: .auto, families: [M, S, L], lock: [R]) {
                AnyView(EventsView(now: now, items: EventItem.sample))
            },
            GItem(id: "tasks", name: "المهام", note: "تخلّصها من الودجت", group: "يومك", theme: .auto, families: [M, S, L], lock: [R]) {
                AnyView(TasksView(now: now, items: TaskItem.sample))
            },
            GItem(id: "habits", name: "العادات", note: "لين ٤ عادات", group: "يومك", theme: .mint, families: [M, S]) {
                AnyView(HabitsView(now: now, names: ["قراءة ورد", "رياضة", "قراءة كتاب"], done: done))
            },
            GItem(id: "water", name: "شرب الماي", note: "كوب بكل ضغطة", group: "يومك", theme: .ocean, families: [M, S], lock: [C]) {
                AnyView(WaterView(count: 5, goal: 8))
            },
            GItem(id: "steps", name: "الخطوات", note: "اليوم وآخر أسبوع", group: "يومك", theme: .black, families: [M, S], lock: [C]) {
                AnyView(StepsView(s: .sample, goal: 8000))
            },
            GItem(id: "focus", name: "مؤقت التركيز", note: "مع تنبيه لما يخلص", group: "يومك", theme: .sunset, families: [M, S]) {
                AnyView(FocusView(now: now, start: nil, end: nil, minutes: 25))
            },
            GItem(id: "launcher", name: "فتح التطبيقات", note: "لين ٨ تطبيقات", group: "أدوات", theme: .midnight, families: [M, S], lock: [C]) {
                AnyView(LauncherView(apps: [.whatsapp, .instagram, .youtube, .x, .snapchat, .googlemaps, .photos, .settings]))
            },
            GItem(id: "contacts", name: "اتصال سريع", note: "اتصال أو واتساب أو رسالة", group: "أدوات", theme: .lavender, families: [M, S], lock: [C]) {
                AnyView(ContactsView(people: people, action: .call))
            },
            GItem(id: "rates", name: "العملات والذهب", note: "بالدينار أو أي عملة", group: "أدوات", theme: .gold, families: [M, S, L]) {
                AnyView(RatesView(r: .sample, base: .KWD, list: [.USD, .SAR, .EUR, .GBP, .AED], gold: true))
            },
            GItem(id: "device", name: "البطارية والتخزين", note: "حالة جهازك", group: "أدوات", theme: .graphite, families: [M, S], lock: [C]) {
                AnyView(DeviceView(d: .sample))
            },
            GItem(id: "note", name: "ملاحظة", note: "ورقة لاصقة", group: "أدوات", theme: .sand, families: [M, S], lock: [R]) {
                AnyView(NoteView(title: "لا تنسى", text: "أطبع أوراق العمل للصف الثاني\nوأرسل الكشف للإدارة"))
            },
            GItem(id: "countdown", name: "عد تنازلي", note: "سفر، اختبار، ميلاد…", group: "وقت وسماء", theme: .sunset, families: [M, S], lock: [C, R]) {
                AnyView(CountdownView(now: now, title: "سفرة إسطنبول", target: now.addingTimeInterval(86400 * 24), icon: .plane))
            },
            GItem(id: "world", name: "ساعات العالم", note: "٤ مدن", group: "وقت وسماء", theme: .graphite, families: [M, S]) {
                AnyView(WorldClockView(date: now, cities: [CityChoice.kuwait, .london, .newyork, .tokyo].map(\.fixed)))
            },
            GItem(id: "progress", name: "تقدم السنة", note: "نقطة لكل يوم", group: "وقت وسماء", theme: .black, families: [M, S], lock: [C]) {
                AnyView(ProgressView2(date: now))
            },
            GItem(id: "moon", name: "القمر", note: "شكله الليلة ومتى البدر", group: "وقت وسماء", theme: .nebula, families: [M, S], lock: [C]) {
                AnyView(MoonView(date: now))
            }
        ]
    }
}

struct FamilyPick<C: View>: View {
    @Environment(\.fam) private var fam
    let make: (WidgetFamily) -> C
    var body: some View { make(fam) }
}

struct GalleryView: View {
    @State private var theme: ThemeChoice?
    @State private var font: FontChoice = .rounded
    @State private var photo: UIImage?

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 26) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("جرّب الثيمات هنا، وبعدها اختر نفس الاسم من «تعديل الودجت».")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .padding(.horizontal, 20)
                        themes
                        Picker("الخط", selection: $font) {
                            ForEach(FontChoice.allCases, id: \.self) { Text($0.label).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 20)
                    }
                    ForEach(Catalog.groups, id: \.self) { g in
                        Text(g).font(.title2.bold()).padding(.horizontal, 20).padding(.top, 6)
                        ForEach(Catalog.items(photo: photo).filter { $0.group == g }) { row($0) }
                    }
                }
                .padding(.vertical, 12)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("ودجاتي")
        }
        .task { if photo == nil { photo = PhotoLoader.image(album: nil, slot: 0, size: CGSize(width: 364, height: 170)) } }
    }

    private var themes: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                chip(nil, "الأصلي")
                ForEach(ThemeChoice.allCases, id: \.self) { chip($0, $0.label) }
            }
            .padding(.horizontal, 20)
        }
    }

    private func chip(_ t: ThemeChoice?, _ name: String) -> some View {
        Button { theme = t } label: {
            VStack(spacing: 6) {
                ZStack {
                    if let t {
                        Circle().fill(LinearGradient(colors: t.palette.bg, startPoint: .topLeading, endPoint: .bottomTrailing))
                        Circle().fill(t.palette.accent).frame(width: 16, height: 16)
                    } else {
                        Circle().fill(Color(uiColor: .secondarySystemGroupedBackground))
                        Image(systemName: "sparkles").foregroundStyle(.tint)
                    }
                }
                .frame(width: 46, height: 46)
                .overlay(Circle().strokeBorder(theme == t ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.primary.opacity(0.12)), lineWidth: theme == t ? 3 : 1))
                Text(name).font(.caption2.weight(theme == t ? .bold : .regular)).foregroundStyle(.primary)
            }
            .frame(minWidth: 54)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(theme == t ? .isSelected : [])
    }

    private func row(_ item: GItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.name).font(.headline)
                Text(item.note).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                Spacer(minLength: 0)
                if !item.lock.isEmpty { Image(systemName: "lock.iphone").font(.subheadline).foregroundStyle(.tint).accessibilityLabel("يدعم شاشة القفل") }
            }
            .padding(.horizontal, 20)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(item.families, id: \.self) { f in
                        Tile(item: item, family: f, theme: theme ?? item.theme, font: font)
                            .shadow(color: .black.opacity(0.10), radius: 8, y: 4)
                    }
                    ForEach(item.lock, id: \.self) { LockTile(item: item, family: $0) }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
        }
    }
}

/// للفحص الآلي في GitHub: يحفظ صورة لكل ودجت بكل حجم
@MainActor
enum Render {
    static func all() async {
        let dir = URL.documentsDirectory.appending(path: "shots")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for item in Catalog.items(photo: nil) {
            for f in item.families {
                let r = ImageRenderer(content: Tile(item: item, family: f, theme: item.theme, font: .rounded).environment(\.locale, arLocale))
                r.scale = 2
                let n = f == .systemSmall ? "S" : f == .systemMedium ? "M" : "L"
                try? r.uiImage?.pngData()?.write(to: dir.appending(path: "\(item.id)_\(n).png"))
            }
            for f in item.lock {
                let r = ImageRenderer(content: LockTile(item: item, family: f).environment(\.locale, arLocale))
                r.scale = 2
                try? r.uiImage?.pngData()?.write(to: dir.appending(path: "\(item.id)_\(f == .accessoryCircular ? "C" : "R").png"))
            }
        }
        try? "ok".write(to: dir.appending(path: "done.txt"), atomically: true, encoding: .utf8)
    }
}
