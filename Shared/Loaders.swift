import Foundation
import CoreLocation
import CoreMotion
import EventKit
import Photos
import UIKit

// MARK: - الموقع

@MainActor
final class LocationOnce: NSObject, CLLocationManagerDelegate {
    private let m = CLLocationManager()
    private var cont: CheckedContinuation<CLLocation?, Never>?

    static func get() async -> CLLocation? {
        let me = LocationOnce()
        return await me.run()
    }

    private func run() async -> CLLocation? {
        let s = m.authorizationStatus
        guard s == .authorizedWhenInUse || s == .authorizedAlways else { return nil }
        if let l = m.location, abs(l.timestamp.timeIntervalSinceNow) < 3600 { return l }
        let fallback = m.location
        let fresh: CLLocation? = await withCheckedContinuation { c in
            cont = c
            m.delegate = self
            m.desiredAccuracy = kCLLocationAccuracyKilometer
            m.requestLocation()
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                self.finish(nil)
            }
        }
        return fresh ?? fallback
    }

    private func finish(_ l: CLLocation?) {
        cont?.resume(returning: l)
        cont = nil
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let l = locations.last
        Task { @MainActor in self.finish(l) }
    }
    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in self.finish(nil) }
    }
}

extension CityChoice {
    /// مدينة ثابتة، أو موقعك الحالي (ولو ما فيه صلاحية: آخر مكان معروف ثم الكويت)
    func resolve() async -> Place {
        guard self == .current else { return fixed }
        let old = Store.load(Place.self, "place.last")
        guard let l = await LocationOnce.get() else { return old ?? CityChoice.kuwait.fixed }
        let lat = l.coordinate.latitude, lon = l.coordinate.longitude
        let near = CityChoice.nearest(lat: lat, lon: lon)
        if var o = old, abs(o.lat - lat) < 0.03, abs(o.lon - lon) < 0.03 {
            o.tz = TimeZone.current.identifier
            return o
        }
        var name = near.km < 60 ? near.place.name : "موقعي"
        if let mark = try? await CLGeocoder().reverseGeocodeLocation(l, preferredLocale: Locale(identifier: "ar")).first {
            name = mark.subLocality ?? mark.locality ?? mark.administrativeArea ?? name
        }
        let p = Place(name: name, lat: lat, lon: lon, tz: TimeZone.current.identifier,
                      method: near.km < 500 ? near.place.method : .mwl)
        Store.save(p, "place.last")
        return p
    }
}

private func fetch(_ url: String) async -> Data? {
    guard let u = URL(string: url) else { return nil }
    var r = URLRequest(url: u, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 12)
    r.setValue("Widjati/1.0", forHTTPHeaderField: "User-Agent")
    guard let (data, resp) = try? await URLSession.shared.data(for: r),
          (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
    return data
}

// MARK: - الطقس (Open-Meteo)

struct Weather: Codable {
    struct Hour: Codable { var t: Date; var temp: Double; var code: Int; var day: Bool }
    struct Day: Codable { var t: Date; var hi: Double; var lo: Double; var code: Int }
    var place: Place
    var temp: Double
    var feels: Double
    var humidity: Double
    var wind: Double
    var code: Int
    var isDay: Bool
    var hours: [Hour]
    var days: [Day]
    var fetched: Date

    var hi: Double { days.first?.hi ?? temp }
    var lo: Double { days.first?.lo ?? temp }

    static func symbol(_ c: Int, _ day: Bool) -> String {
        switch c {
        case 0: return day ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: return day ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...57: return "cloud.drizzle.fill"
        case 61...67, 80...82: return "cloud.rain.fill"
        case 71...77, 85, 86: return "cloud.snow.fill"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }
    static func text(_ c: Int) -> String {
        switch c {
        case 0: return "صافي"
        case 1: return "صافي غالباً"
        case 2: return "غائم جزئياً"
        case 3: return "غائم"
        case 45, 48: return "ضباب"
        case 51...57: return "رذاذ"
        case 61...67: return "مطر"
        case 80...82: return "زخات مطر"
        case 71...77, 85, 86: return "ثلج"
        case 95...99: return "عواصف رعدية"
        default: return "—"
        }
    }

    private struct Raw: Decodable {
        struct Cur: Decodable {
            var temperature_2m: Double; var apparent_temperature: Double; var relative_humidity_2m: Double
            var wind_speed_10m: Double; var weather_code: Int; var is_day: Int
        }
        struct Hr: Decodable { var time: [Double]; var temperature_2m: [Double?]; var weather_code: [Int?]; var is_day: [Int?] }
        struct Dy: Decodable { var time: [Double]; var temperature_2m_max: [Double?]; var temperature_2m_min: [Double?]; var weather_code: [Int?] }
        var current: Cur
        var hourly: Hr
        var daily: Dy
    }

    static func load(_ place: Place) async -> Weather? {
        let key = "wx.\(Int(place.lat * 20)).\(Int(place.lon * 20))"
        let cached = Store.load(Weather.self, key)
        if let c = cached, -c.fetched.timeIntervalSinceNow < 900 { return c }
        let url = "https://api.open-meteo.com/v1/forecast?latitude=\(place.lat)&longitude=\(place.lon)"
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day"
            + "&hourly=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min"
            + "&timezone=auto&forecast_days=7&timeformat=unixtime"
        guard let data = await fetch(url), let r = try? JSONDecoder().decode(Raw.self, from: data) else {
            // بيانات أقدم من ١٢ ساعة تضلل، فما نعرضها
            if let c = cached, -c.fetched.timeIntervalSinceNow < 43200 { return c }
            return nil
        }
        let now = Date()
        var hours: [Hour] = []
        for i in r.hourly.time.indices {
            let t = Date(timeIntervalSince1970: r.hourly.time[i])
            guard t > now.addingTimeInterval(-1800), hours.count < 24,
                  i < r.hourly.temperature_2m.count, let v = r.hourly.temperature_2m[i] else { continue }
            hours.append(Hour(t: t, temp: v, code: r.hourly.weather_code[i] ?? 0, day: r.hourly.is_day[i] == 1))
        }
        var days: [Day] = []
        for i in r.daily.time.indices {
            guard let hi = r.daily.temperature_2m_max[i], let lo = r.daily.temperature_2m_min[i] else { continue }
            days.append(Day(t: Date(timeIntervalSince1970: r.daily.time[i] + 43200), hi: hi, lo: lo, code: r.daily.weather_code[i] ?? 0))
        }
        let w = Weather(place: place, temp: r.current.temperature_2m, feels: r.current.apparent_temperature,
                        humidity: r.current.relative_humidity_2m, wind: r.current.wind_speed_10m,
                        code: r.current.weather_code, isDay: r.current.is_day == 1, hours: hours, days: days, fetched: now)
        Store.save(w, key)
        return w
    }

    static var sample: Weather {
        let now = Date()
        let codes = [0, 1, 2, 61, 3, 0, 0]
        let h: [Hour] = (1...8).map { (i: Int) -> Hour in
            let temp: Double = 19 - Double(i) * 0.7
            return Hour(t: now.addingTimeInterval(Double(i) * 3600), temp: temp, code: i % 3 == 0 ? 2 : 0, day: i < 3)
        }
        let d: [Day] = (0..<7).map { (i: Int) -> Day in
            let hi = Double(20 + i % 3), lo = Double(9 + i % 2)
            return Day(t: now.addingTimeInterval(Double(i) * 86400), hi: hi, lo: lo, code: codes[i])
        }
        return Weather(place: CityChoice.kuwait.fixed, temp: 19, feels: 17, humidity: 48, wind: 14, code: 1, isDay: true, hours: h, days: d, fetched: now)
    }
}

// MARK: - العملات والذهب

struct Rates: Codable {
    /// كم وحدة من كل عملة مقابل ١ دولار
    var perUSD: [String: Double]
    var goldOunceUSD: Double?
    var fetched: Date

    func value(of c: CurrencyChoice, in base: CurrencyChoice) -> Double? {
        guard let a = perUSD[c.rawValue], let b = perUSD[base.rawValue], a > 0 else { return nil }
        return b / a
    }
    func goldGram(_ karat: Double, in base: CurrencyChoice) -> Double? {
        guard let g = goldOunceUSD, let b = perUSD[base.rawValue] else { return nil }
        return g / 31.1034768 * karat / 24 * b
    }

    private struct FX: Decodable { var rates: [String: Double] }
    private struct Gold: Decodable { var price: Double }

    static func load() async -> Rates? {
        let cached = Store.load(Rates.self, "rates")
        if let c = cached, -c.fetched.timeIntervalSinceNow < 1800 { return c }
        async let fx = fetch("https://open.er-api.com/v6/latest/USD")
        async let gold = fetch("https://api.gold-api.com/price/XAU")
        let (a, b) = await (fx, gold)
        guard let a, let r = try? JSONDecoder().decode(FX.self, from: a) else { return cached }
        let g = b.flatMap { try? JSONDecoder().decode(Gold.self, from: $0) }?.price
        let out = Rates(perUSD: r.rates, goldOunceUSD: g ?? cached?.goldOunceUSD, fetched: Date())
        Store.save(out, "rates")
        return out
    }

    static let sample = Rates(perUSD: ["USD": 1, "KWD": 0.3112, "SAR": 3.75, "AED": 3.6725, "EUR": 0.935, "GBP": 0.782, "EGP": 53.9, "QAR": 3.64, "BHD": 0.376, "OMR": 0.3845, "TRY": 51.6, "INR": 92.9],
                              goldOunceUSD: 3602, fetched: Date())
}

// MARK: - التقويم والتذكيرات

struct EventItem: Identifiable {
    var id: String
    var title: String
    var start: Date
    var end: Date
    var allDay: Bool
    var rgb: UInt32

    static var allowed: Bool { EKEventStore.authorizationStatus(for: .event) == .fullAccess }

    static func load(days: Int = 14) -> [EventItem]? {
        guard allowed else { return nil }
        let store = EKEventStore()
        let now = Date()
        let end = now.addingTimeInterval(Double(days) * 86400)
        let pred = store.predicateForEvents(withStart: now, end: end, calendars: nil)
        return store.events(matching: pred)
            .filter { $0.endDate > now }
            .sorted { $0.startDate < $1.startDate }
            .prefix(12)
            .map { EventItem(id: ($0.eventIdentifier ?? "") + "\($0.startDate.timeIntervalSince1970)", title: $0.title ?? "موعد",
                             start: $0.startDate, end: $0.endDate, allDay: $0.isAllDay, rgb: rgb($0.calendar.cgColor)) }
    }

    static func rgb(_ c: CGColor?) -> UInt32 {
        guard let c else { return 0x5CA8FF }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(cgColor: c).getRed(&r, green: &g, blue: &b, alpha: &a)
        func u(_ v: CGFloat) -> UInt32 { UInt32(max(0, min(1, v)) * 255) }
        return u(r) << 16 | u(g) << 8 | u(b)
    }

    static var sample: [EventItem] {
        let n = Date()
        return [EventItem(id: "1", title: "اجتماع القسم", start: n.addingTimeInterval(3600), end: n.addingTimeInterval(7200), allDay: false, rgb: 0x5CA8FF),
                EventItem(id: "2", title: "موعد الأسنان", start: n.addingTimeInterval(20000), end: n.addingTimeInterval(23000), allDay: false, rgb: 0xFF8A65),
                EventItem(id: "3", title: "تسليم المشروع", start: n.addingTimeInterval(90000), end: n.addingTimeInterval(93000), allDay: false, rgb: 0x7BD88F),
                EventItem(id: "4", title: "عشاء مع الربع", start: n.addingTimeInterval(180000), end: n.addingTimeInterval(190000), allDay: false, rgb: 0xC792EA)]
    }
}

struct TaskItem: Identifiable {
    var id: String
    var title: String
    var due: Date?
    var rgb: UInt32

    static var allowed: Bool { EKEventStore.authorizationStatus(for: .reminder) == .fullAccess }

    static func load() async -> [TaskItem]? {
        guard allowed else { return nil }
        let store = EKEventStore()
        let pred = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: nil)
        return await withCheckedContinuation { c in
            store.fetchReminders(matching: pred) { list in
                let items = (list ?? []).map { r in
                    TaskItem(id: r.calendarItemIdentifier, title: r.title ?? "",
                             due: r.dueDateComponents.flatMap { Calendar.current.date(from: $0) }, rgb: EventItem.rgb(r.calendar?.cgColor))
                }
                .sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
                c.resume(returning: Array(items.prefix(12)))
            }
        }
    }

    static func complete(_ id: String) {
        let store = EKEventStore()
        guard let r = store.calendarItem(withIdentifier: id) as? EKReminder else { return }
        r.isCompleted = true
        try? store.save(r, commit: true)
    }

    static var sample: [TaskItem] {
        [TaskItem(id: "1", title: "تصحيح الأوراق", due: Date().addingTimeInterval(7200), rgb: 0xFF8A65),
         TaskItem(id: "2", title: "أشتري خبز وحليب", due: nil, rgb: 0x5CA8FF),
         TaskItem(id: "3", title: "أتصل على أبوي", due: Date().addingTimeInterval(20000), rgb: 0x7BD88F),
         TaskItem(id: "4", title: "أجدد التأمين", due: Date().addingTimeInterval(400000), rgb: 0xC792EA)]
    }
}

// MARK: - الخطوات

struct Steps {
    var today: Int
    var km: Double
    var week: [Int]

    static var allowed: Bool { CMPedometer.isStepCountingAvailable() && CMPedometer.authorizationStatus() == .authorized }

    private static func query(_ ped: CMPedometer, _ a: Date, _ b: Date) async -> (Int, Double) {
        await withCheckedContinuation { c in
            ped.queryPedometerData(from: a, to: b) { d, _ in
                c.resume(returning: (d?.numberOfSteps.intValue ?? 0, (d?.distance?.doubleValue ?? 0) / 1000))
            }
        }
    }

    static func load() async -> Steps? {
        guard allowed else { return nil }
        let ped = CMPedometer()
        let cal = Calendar.current
        let now = Date()
        let start = cal.startOfDay(for: now)
        let t = await query(ped, start, now)
        var week: [Int] = []
        for i in stride(from: 6, through: 1, by: -1) {
            guard let a = cal.date(byAdding: .day, value: -i, to: start), let b = cal.date(byAdding: .day, value: 1, to: a) else { continue }
            week.append(await query(ped, a, b).0)
        }
        week.append(t.0)
        return Steps(today: t.0, km: t.1, week: week)
    }

    static let sample = Steps(today: 6420, km: 4.6, week: [8200, 5400, 10100, 7300, 3900, 9600, 6420])
}

// MARK: - الجهاز

struct Device {
    var battery: Double
    var charging: Bool
    var lowPower: Bool
    var free: Double
    var total: Double
    var used: Double { total > 0 ? (total - free) / total : 0 }

    @MainActor static func load() -> Device {
        let d = UIDevice.current
        d.isBatteryMonitoringEnabled = true
        let level = d.batteryLevel < 0 ? 1 : Double(d.batteryLevel)
        let v = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey])
        return Device(battery: level, charging: d.batteryState == .charging || d.batteryState == .full,
                      lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled,
                      free: Double(v?.volumeAvailableCapacityForImportantUsage ?? 0) / 1e9,
                      total: Double(v?.volumeTotalCapacity ?? 0) / 1e9)
    }
    static let sample = Device(battery: 0.78, charging: false, lowPower: false, free: 142, total: 512)
}

// MARK: - الصور

enum PhotoLoader {
    /// منظر مرسوم للمعاينة قبل ما تختار صورك
    static let sample: UIImage = {
        let size = CGSize(width: 728, height: 764)
        let f = UIGraphicsImageRendererFormat()
        f.scale = 1
        return UIGraphicsImageRenderer(size: size, format: f).image { r in
            let c = r.cgContext
            func col(_ h: UInt32) -> CGColor {
                CGColor(srgbRed: CGFloat((h >> 16) & 255) / 255, green: CGFloat((h >> 8) & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1)
            }
            let sky = [col(0x2B3A78), col(0xC96A7B), col(0xFFC98A)] as CFArray
            if let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: sky, locations: [0, 0.5, 0.75]) {
                c.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            c.setFillColor(col(0xFFF0C9))
            c.fillEllipse(in: CGRect(x: 430, y: 330, width: 120, height: 120))
            for (i, h) in [UInt32(0x8E4A66), 0x5A3158, 0x2A1C3E].enumerated() {
                let base = CGFloat(440 + i * 75)
                c.setFillColor(col(h))
                c.move(to: CGPoint(x: 0, y: size.height))
                for x in stride(from: CGFloat(0), through: size.width, by: 8) {
                    let y = base + sin(x / CGFloat(120 - i * 18) + CGFloat(i) * 2) * CGFloat(34 - i * 6)
                    c.addLine(to: CGPoint(x: x, y: y))
                }
                c.addLine(to: CGPoint(x: size.width, y: size.height))
                c.fillPath()
            }
        }
    }()

    static var allowed: Bool {
        let s = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        return s == .authorized || s == .limited
    }

    static func albums() -> [(id: String, name: String)] {
        guard allowed else { return [] }
        var out: [(String, String)] = []
        let kinds: [(PHAssetCollectionType, PHAssetCollectionSubtype)] = [
            (.smartAlbum, .smartAlbumFavorites), (.smartAlbum, .smartAlbumUserLibrary), (.album, .albumRegular)]
        for (t, s) in kinds {
            PHAssetCollection.fetchAssetCollections(with: t, subtype: s, options: nil).enumerateObjects { c, _, _ in
                out.append((c.localIdentifier, c.localizedTitle ?? "ألبوم"))
            }
        }
        return out
    }

    /// صورة وحدة حسب الفترة الزمنية، تتغير كل فترة
    static func image(album: String?, slot: Int, size: CGSize) -> UIImage? {
        guard allowed else { return nil }
        let opt = PHFetchOptions()
        opt.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        opt.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        var assets: PHFetchResult<PHAsset>?
        if let album, let c = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [album], options: nil).firstObject {
            assets = PHAsset.fetchAssets(in: c, options: opt)
        } else if let fav = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .smartAlbumFavorites, options: nil).firstObject {
            assets = PHAsset.fetchAssets(in: fav, options: opt)
        }
        if (assets?.count ?? 0) == 0, album == nil { assets = PHAsset.fetchAssets(with: opt) }
        guard let assets, assets.count > 0 else { return nil }
        // قفزة ثابتة عشان الترتيب يبين عشوائي بدون تكرار قريب
        let asset = assets.object(at: (slot &* 7919) % assets.count)
        let req = PHImageRequestOptions()
        req.isSynchronous = true
        req.isNetworkAccessAllowed = true
        req.deliveryMode = .highQualityFormat
        req.resizeMode = .exact
        var out: UIImage?
        PHImageManager.default().requestImage(for: asset, targetSize: CGSize(width: size.width * 2, height: size.height * 2),
                                              contentMode: .aspectFill, options: req) { img, _ in out = img }
        return out
    }
}
