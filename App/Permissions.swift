import SwiftUI
import CoreLocation
import CoreMotion
import EventKit
import Photos
import UserNotifications
import WidgetKit

enum PermState { case ask, on, off }

@MainActor
final class Perms: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var location = PermState.ask
    @Published var calendar = PermState.ask
    @Published var reminders = PermState.ask
    @Published var photos = PermState.ask
    @Published var motion = PermState.ask
    @Published var notify = PermState.ask
    private let loc = CLLocationManager()
    private let store = EKEventStore()
    private let ped = CMPedometer()

    override init() {
        super.init()
        loc.delegate = self
    }

    func refresh() async {
        switch loc.authorizationStatus {
        case .notDetermined: location = .ask
        case .authorizedAlways, .authorizedWhenInUse: location = .on
        default: location = .off
        }
        func ek(_ t: EKEntityType) -> PermState {
            switch EKEventStore.authorizationStatus(for: t) {
            case .notDetermined: return .ask
            case .fullAccess: return .on
            default: return .off
            }
        }
        calendar = ek(.event)
        reminders = ek(.reminder)
        switch PHPhotoLibrary.authorizationStatus(for: .readWrite) {
        case .notDetermined: photos = .ask
        case .authorized, .limited: photos = .on
        default: photos = .off
        }
        switch CMPedometer.authorizationStatus() {
        case .notDetermined: motion = .ask
        case .authorized: motion = .on
        default: motion = .off
        }
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: notify = .ask
        case .denied: notify = .off
        default: notify = .on
        }
    }

    func askLocation() { loc.requestWhenInUseAuthorization() }
    func askCalendar() async { _ = try? await store.requestFullAccessToEvents(); await done() }
    func askReminders() async { _ = try? await store.requestFullAccessToReminders(); await done() }
    func askPhotos() async { _ = await PHPhotoLibrary.requestAuthorization(for: .readWrite); await done() }
    func askNotify() async { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]); await done() }
    func askMotion() async {
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
            ped.queryPedometerData(from: Date().addingTimeInterval(-60), to: Date()) { _, _ in c.resume() }
        }
        await done()
    }

    private func done() async {
        await refresh()
        WidgetCenter.shared.reloadAllTimelines()
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in await self.done() }
    }
}

struct PermissionsView: View {
    @StateObject private var p = Perms()
    @Environment(\.scenePhase) private var phase
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            List {
                Section {
                    row("الموقع", "الطقس وأوقات الصلاة حسب مكانك", "location.fill", .blue, p.location) { p.askLocation() }
                    row("التقويم", "ودجت المواعيد", "calendar", .red, p.calendar) { Task { await p.askCalendar() } }
                    row("التذكيرات", "ودجت المهام", "checklist", .orange, p.reminders) { Task { await p.askReminders() } }
                    row("الصور", "ودجت الصور", "photo.fill", .teal, p.photos) { Task { await p.askPhotos() } }
                    row("الحركة", "ودجت الخطوات", "figure.walk", .green, p.motion) { Task { await p.askMotion() } }
                    row("الإشعارات", "تنبيه نهاية مؤقت التركيز", "bell.fill", .purple, p.notify) { Task { await p.askNotify() } }
                } footer: {
                    Text("فعّل بس اللي تحتاجه. بياناتك تبقى في جهازك، ما عدا إحداثيات موقعك اللي تنرسل لخدمة الطقس Open-Meteo عشان تجيب الحالة.")
                }
            }
            .navigationTitle("الصلاحيات")
        }
        .task { await p.refresh() }
        .onChange(of: phase) { _, x in if x == .active { Task { await p.refresh() } } }
    }

    private func row(_ title: String, _ sub: String, _ icon: String, _ color: Color, _ s: PermState, _ ask: @escaping () -> Void) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white)
                .frame(width: 34, height: 34).background(color.gradient, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold))
                Text(sub).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            switch s {
            case .on: Label("مفعّل", systemImage: "checkmark.circle.fill").labelStyle(.iconOnly).font(.title2).foregroundStyle(.green)
            case .ask: Button("تفعيل", action: ask).buttonStyle(.borderedProminent).controlSize(.small)
            case .off: Button("الإعدادات") { if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) } }.buttonStyle(.bordered).controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }
}

struct HelpView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("الشاشة الرئيسية") {
                    step(1, "اضغط مطولاً على مكان فاضي في الشاشة")
                    step(2, "اضغط «تعديل» ثم «إضافة ودجت»")
                    step(3, "ابحث عن «ودجاتي» واختر الشكل والحجم")
                    step(4, "اضغط مطولاً على الودجت ثم «تعديل الودجت» وغيّر الثيم والخط والمدينة وباقي الخيارات")
                }
                Section("شاشة القفل") {
                    step(1, "اضغط مطولاً على شاشة القفل ثم «تخصيص»")
                    step(2, "اضغط على مكان الودجت تحت الساعة واختر «ودجاتي»")
                }
                Section("مركز التحكم") {
                    step(1, "افتح مركز التحكم واضغط + فوق")
                    step(2, "اضغط «إضافة عنصر تحكم» وابحث عن «ودجاتي»: كوب ماي، تسبيحة، مؤقت تركيز")
                }
                Section {
                    note("تقدر تحط نفس الودجت أكثر من مرة، وكل وحدة بإعدادات مختلفة.")
                    note("«فتح التطبيقات» و«اتصال سريع» يمرّون على ودجاتي لحظة وبعدها ينفتح التطبيق. هذا قيد من أبل على كل تطبيقات الودجتس.")
                    note("أبل هي اللي تحدد متى يتحدث الودجت، فالبطارية والخطوات ممكن تتأخر دقايق.")
                    note("خارج الكويت، أوقات الصلاة حسابية وممكن تفرق دقايق عن التقويم الرسمي.")
                } header: { Text("معلومات تفيدك") }
                Section("مصادر البيانات") {
                    Link("الطقس: Open-Meteo.com", destination: URL(string: "https://open-meteo.com")!)
                    Link("العملات: ExchangeRate-API", destination: URL(string: "https://www.exchangerate-api.com")!)
                    Link("الذهب: gold-api.com", destination: URL(string: "https://gold-api.com")!)
                    Link("نص القرآن: quran-json (CC-BY-4.0)", destination: URL(string: "https://github.com/risan/quran-json")!)
                }
            }
            .navigationTitle("طريقة الاستخدام")
        }
    }
    private func step(_ n: Int, _ t: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(n)").font(.callout.bold()).foregroundStyle(.tint).frame(width: 20)
            Text(t)
        }
    }
    private func note(_ t: String) -> some View { Text(t).font(.subheadline) }
}
