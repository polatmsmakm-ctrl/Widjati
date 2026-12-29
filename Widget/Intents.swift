import AppIntents
import WidgetKit
import EventKit
import UserNotifications
import SwiftUI

protocol Styled: WidgetConfigurationIntent {
    var theme: ThemeChoice { get }
    var font: FontChoice { get }
}

// MARK: - ضغطات الأزرار داخل الودجت

struct ActIntent: AppIntent {
    static let title: LocalizedStringResource = "إجراء الودجت"
    static let isDiscoverable = false

    @Parameter(title: "kind") var kind: String
    @Parameter(title: "key") var key: String
    @Parameter(title: "value") var value: Int

    init() {}
    init(_ a: WAction) {
        kind = a.kind
        key = a.key
        value = a.value
    }

    func perform() async throws -> some IntentResult {
        switch kind {
        case "add": Store.add(key, value)
        case "reset": Store.reset(key)
        case "toggle": if Store.count(key) > 0 { Store.reset(key) } else { Store.add(key, 1) }
        case "reminder": TaskItem.complete(key)
        case "focus": await Focus.start(value)
        case "stop": Focus.stop()
        default: break
        }
        return .result()
    }
}

enum Focus {
    static func start(_ minutes: Int) async {
        let now = Date()
        Store.focusStart = now
        Store.focusEnd = now.addingTimeInterval(Double(minutes) * 60)
        let c = UNMutableNotificationContent()
        c.title = "انتهى وقت التركيز"
        c.body = "خلصت \(minutes) دقيقة، خذ لك راحة."
        c.sound = .default
        let t = UNTimeIntervalNotificationTrigger(timeInterval: Double(max(1, minutes)) * 60, repeats: false)
        try? await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "focus", content: c, trigger: t))
    }
    static func stop() {
        Store.focusEnd = nil
        Store.focusStart = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["focus"])
    }
}

/// زر حقيقي داخل الودجت (في التطبيق نفس الاسم لكنه شكل فقط)
struct WButton<L: View>: View {
    let action: WAction
    let label: () -> L
    init(_ action: WAction, @ViewBuilder label: @escaping () -> L) {
        self.action = action
        self.label = label
    }
    var body: some View {
        Button(intent: ActIntent(action), label: label).buttonStyle(.plain)
    }
}

// MARK: - إعدادات كل ودجت

struct ClockIntent: Styled {
    static let title: LocalizedStringResource = "الساعة"
    @Parameter(title: "الشكل", default: .digital) var style: ClockStyle
    @Parameter(title: "نظام ٢٤ ساعة", default: false) var h24: Bool
    @Parameter(title: "إظهار التاريخ", default: true) var showDate: Bool
    @Parameter(title: "الثيم", default: .midnight) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct WorldIntent: Styled {
    static let title: LocalizedStringResource = "ساعات العالم"
    @Parameter(title: "المدينة ١", default: .kuwait) var c1: CityChoice
    @Parameter(title: "المدينة ٢", default: .london) var c2: CityChoice
    @Parameter(title: "المدينة ٣", default: .newyork) var c3: CityChoice
    @Parameter(title: "المدينة ٤", default: .tokyo) var c4: CityChoice
    @Parameter(title: "الثيم", default: .graphite) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct DateIntent: Styled {
    static let title: LocalizedStringResource = "التاريخ"
    @Parameter(title: "تعديل الهجري (يوم)", default: 0, inclusiveRange: (-2, 2)) var offset: Int
    @Parameter(title: "الثيم", default: .ivory) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct CountdownIntent: Styled {
    static let title: LocalizedStringResource = "عد تنازلي"
    @Parameter(title: "اسم المناسبة", default: "مناسبتي") var name: String
    @Parameter(title: "التاريخ") var target: Date?
    @Parameter(title: "الأيقونة", default: .star) var icon: EventIcon
    @Parameter(title: "الثيم", default: .sunset) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct ProgressIntent: Styled {
    static let title: LocalizedStringResource = "تقدم السنة"
    @Parameter(title: "الثيم", default: .black) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct MoonIntent: Styled {
    static let title: LocalizedStringResource = "القمر"
    @Parameter(title: "الثيم", default: .nebula) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct WeatherIntent: Styled {
    static let title: LocalizedStringResource = "الطقس"
    @Parameter(title: "المدينة", default: .current) var city: CityChoice
    @Parameter(title: "الثيم", default: .ocean) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct PrayerIntent: Styled {
    static let title: LocalizedStringResource = "أوقات الصلاة"
    @Parameter(title: "المدينة", default: .current) var city: CityChoice
    @Parameter(title: "تعديل الهجري (يوم)", default: 0, inclusiveRange: (-2, 2)) var offset: Int
    @Parameter(title: "الثيم", default: .emerald) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct AyahIntent: Styled {
    static let title: LocalizedStringResource = "آية"
    @Parameter(title: "تتغير كل (ساعات)", default: 6, inclusiveRange: (1, 24)) var hours: Int
    @Parameter(title: "الثيم", default: .gold) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .standard) var font: FontChoice
}

struct TasbihIntent: Styled {
    static let title: LocalizedStringResource = "السبحة"
    @Parameter(title: "الذكر", default: .subhan) var dhikr: DhikrChoice
    @Parameter(title: "عدد الدورة", default: 33, inclusiveRange: (1, 1000)) var target: Int
    @Parameter(title: "الثيم", default: .emerald) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct EventsIntent: Styled {
    static let title: LocalizedStringResource = "المواعيد"
    @Parameter(title: "الثيم", default: .auto) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct TasksIntent: Styled {
    static let title: LocalizedStringResource = "المهام"
    @Parameter(title: "الثيم", default: .auto) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct HabitsIntent: Styled {
    static let title: LocalizedStringResource = "العادات"
    @Parameter(title: "العادة ١", default: "قراءة ورد") var h1: String?
    @Parameter(title: "العادة ٢", default: "رياضة") var h2: String?
    @Parameter(title: "العادة ٣", default: "قراءة كتاب") var h3: String?
    @Parameter(title: "العادة ٤") var h4: String?
    @Parameter(title: "الثيم", default: .mint) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice

    var names: [String] { [h1, h2, h3, h4].compactMap { $0?.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } }
}

struct WaterIntent: Styled {
    static let title: LocalizedStringResource = "شرب الماي"
    @Parameter(title: "الهدف (أكواب)", default: 8, inclusiveRange: (1, 20)) var goal: Int
    @Parameter(title: "الثيم", default: .ocean) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct FocusIntent: Styled {
    static let title: LocalizedStringResource = "مؤقت التركيز"
    @Parameter(title: "الدقائق", default: 25, inclusiveRange: (1, 180)) var minutes: Int
    @Parameter(title: "الثيم", default: .sunset) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct NoteIntent: Styled {
    static let title: LocalizedStringResource = "ملاحظة"
    @Parameter(title: "العنوان", default: "ملاحظة") var heading: String?
    @Parameter(title: "النص", default: "اضغط مطولاً ثم «تعديل الودجت» واكتب ملاحظتك", inputOptions: String.IntentInputOptions(multiline: true)) var text: String
    @Parameter(title: "الثيم", default: .sand) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct RatesIntent: Styled {
    static let title: LocalizedStringResource = "العملات والذهب"
    @Parameter(title: "العملة الأساسية", default: .KWD) var base: CurrencyChoice
    @Parameter(title: "إظهار الذهب", default: true) var gold: Bool
    @Parameter(title: "العملة ١", default: .USD) var c1: CurrencyChoice
    @Parameter(title: "العملة ٢", default: .SAR) var c2: CurrencyChoice
    @Parameter(title: "العملة ٣", default: .EUR) var c3: CurrencyChoice
    @Parameter(title: "العملة ٤", default: .GBP) var c4: CurrencyChoice
    @Parameter(title: "العملة ٥", default: .AED) var c5: CurrencyChoice
    @Parameter(title: "الثيم", default: .gold) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct StepsIntent: Styled {
    static let title: LocalizedStringResource = "الخطوات"
    @Parameter(title: "الهدف اليومي", default: 8000, inclusiveRange: (500, 50000)) var goal: Int
    @Parameter(title: "الثيم", default: .black) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct DeviceIntent: Styled {
    static let title: LocalizedStringResource = "البطارية والتخزين"
    @Parameter(title: "الثيم", default: .graphite) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct AlbumEntity: AppEntity {
    let id: String
    let name: String
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "ألبوم"
    static let defaultQuery = AlbumQuery()
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct AlbumQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [AlbumEntity] {
        let known = PhotoLoader.albums()
        return identifiers.map { id in AlbumEntity(id: id, name: known.first { $0.id == id }?.name ?? "ألبوم") }
    }
    func suggestedEntities() async throws -> [AlbumEntity] {
        PhotoLoader.albums().map { AlbumEntity(id: $0.id, name: $0.name) }
    }
}

struct PhotoIntent: Styled {
    static let title: LocalizedStringResource = "الصور"
    @Parameter(title: "الألبوم (فاضي = المفضلة)") var album: AlbumEntity?
    @Parameter(title: "تبديل الصورة", default: .hour) var rotation: PhotoRotation
    @Parameter(title: "إظهار التاريخ", default: false) var showDate: Bool
    @Parameter(title: "الثيم", default: .graphite) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}

struct LauncherIntent: Styled {
    static let title: LocalizedStringResource = "فتح التطبيقات"
    @Parameter(title: "التطبيق ١", default: .whatsapp) var a1: LaunchApp
    @Parameter(title: "التطبيق ٢", default: .instagram) var a2: LaunchApp
    @Parameter(title: "التطبيق ٣", default: .youtube) var a3: LaunchApp
    @Parameter(title: "التطبيق ٤", default: .x) var a4: LaunchApp
    @Parameter(title: "التطبيق ٥", default: .snapchat) var a5: LaunchApp
    @Parameter(title: "التطبيق ٦", default: .googlemaps) var a6: LaunchApp
    @Parameter(title: "التطبيق ٧", default: .photos) var a7: LaunchApp
    @Parameter(title: "التطبيق ٨", default: .settings) var a8: LaunchApp
    @Parameter(title: "الثيم", default: .midnight) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
    var apps: [LaunchApp] { [a1, a2, a3, a4, a5, a6, a7, a8] }
}

struct ContactsIntent: Styled {
    static let title: LocalizedStringResource = "اتصال سريع"
    @Parameter(title: "عند الضغط", default: .call) var action: ContactAction
    @Parameter(title: "الاسم ١") var n1: String?
    @Parameter(title: "الرقم ١") var p1: String?
    @Parameter(title: "الاسم ٢") var n2: String?
    @Parameter(title: "الرقم ٢") var p2: String?
    @Parameter(title: "الاسم ٣") var n3: String?
    @Parameter(title: "الرقم ٣") var p3: String?
    @Parameter(title: "الاسم ٤") var n4: String?
    @Parameter(title: "الرقم ٤") var p4: String?
    @Parameter(title: "الثيم", default: .lavender) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
    var people: [(name: String, phone: String)] {
        [(n1, p1), (n2, p2), (n3, p3), (n4, p4)].compactMap { n, p in
            guard let p, !p.isEmpty else { return nil }
            return (name: (n ?? "").isEmpty ? p : n!, phone: p)
        }
    }
}

struct DashIntent: Styled {
    static let title: LocalizedStringResource = "الكل في واحد"
    @Parameter(title: "المدينة", default: .current) var city: CityChoice
    @Parameter(title: "تعديل الهجري (يوم)", default: 0, inclusiveRange: (-2, 2)) var offset: Int
    @Parameter(title: "الثيم", default: .nebula) var theme: ThemeChoice
    @Parameter(title: "الخط", default: .rounded) var font: FontChoice
}
