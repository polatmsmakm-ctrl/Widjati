import SwiftUI
import WidgetKit
import UIKit

/// في التطبيق الأزرار للعرض فقط
struct WButton<L: View>: View {
    let label: () -> L
    init(_ action: WAction, @ViewBuilder label: @escaping () -> L) { self.label = label }
    var body: some View { label() }
}

@main
struct WidjatiApp: App {
    @Environment(\.scenePhase) private var phase
    @Environment(\.openURL) private var openURL
    @State private var failed = false

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, arLocale)
                .onOpenURL(perform: handle)
                .alert("ما انفتح التطبيق", isPresented: $failed) {
                    Button("تمام", role: .cancel) {}
                } message: {
                    Text("تأكد إنه مثبت على جهازك، أو اختر تطبيق ثاني من «تعديل الودجت».")
                }
        }
        .onChange(of: phase) { _, p in
            if p == .background { WidgetCenter.shared.reloadAllTimelines() }
        }
    }

    private func handle(_ url: URL) {
        guard url.scheme == "widjati",
              let u = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "u" })?.value,
              let target = URL(string: u) else { return }
        openURL(target) { ok in if !ok { failed = true } }
    }
}

struct RootView: View {
    @State private var tab = UserDefaults.standard.integer(forKey: "startTab")
    var body: some View {
        TabView(selection: $tab) {
            GalleryView().tabItem { Label("المعرض", systemImage: "square.grid.2x2.fill") }.tag(0)
            PermissionsView().tabItem { Label("الصلاحيات", systemImage: "checkmark.shield.fill") }.tag(1)
            HelpView().tabItem { Label("الطريقة", systemImage: "questionmark.circle.fill") }.tag(2)
        }
        .tint(Color.dynamic(0x0E6B57, 0x6EE7B7))
        .task {
            if UserDefaults.standard.bool(forKey: "render") { await Render.all() }
        }
    }
}
