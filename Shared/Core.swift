import Foundation

let arLocale = Locale(identifier: "ar@numbers=latn")

/// يثبّت اتجاه النص المخلوط بأرقام من اليمين لليسار، حتى لو لغة الجهاز إنجليزي
func rtl(_ s: String) -> String { "\u{2067}\(s)\u{2069}" }

enum F {
    static var greg: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = arLocale
        c.firstWeekday = 1
        return c
    }()

    static func s(_ d: Date, _ pattern: String, tz: TimeZone = .current, cal: Calendar? = nil) -> String {
        let f = DateFormatter()
        f.locale = arLocale
        f.calendar = cal ?? Calendar(identifier: .gregorian)
        f.timeZone = tz
        f.dateFormat = pattern
        return f.string(from: d)
    }
    static func time(_ d: Date, h24: Bool = false, tz: TimeZone = .current) -> String { s(d, h24 ? "HH:mm" : "h:mm", tz: tz) }
    static func ampm(_ d: Date, tz: TimeZone = .current) -> String { s(d, "a", tz: tz) }

    static func hijri(_ d: Date, _ pattern: String = "d MMMM yyyy", offset: Int = 0) -> String {
        let shifted = greg.date(byAdding: .day, value: offset, to: d) ?? d
        return s(shifted, pattern, cal: Calendar(identifier: .islamicUmmAlQura))
    }

    static func num(_ v: Double, _ digits: Int) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US")
        f.numberStyle = .decimal
        f.minimumFractionDigits = digits
        f.maximumFractionDigits = digits
        return f.string(from: NSNumber(value: v)) ?? "\(v)"
    }
    static func int(_ v: Int) -> String { num(Double(v), 0) }

    /// نسبة تظهر بترتيب ثابت داخل النص العربي
    static func pct(_ v: Double) -> String { "\u{200E}\(Int((v * 100).rounded(.down)))%\u{200E}" }

    /// "يوم واحد"، "يومين"، "٥ أيام"
    static func daysText(_ n: Int) -> String {
        n == 1 ? "يوم واحد" : n == 2 ? "يومين" : "\(n) \(days(n))"
    }

    /// تمييز العدد: ٣ أيام، ٢٤ يوم
    static func days(_ n: Int) -> String {
        switch n {
        case 3...10: return "أيام"
        default: return n % 100 >= 3 && n % 100 <= 10 ? "أيام" : "يوم"
        }
    }
}

// MARK: - تخزين الودجت (داخل الودجت نفسه، بدون App Group)

enum Store {
    static let d = UserDefaults.standard

    static func dayKey(_ date: Date = Date()) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return "\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }
    static func count(_ key: String, _ date: Date = Date()) -> Int { d.integer(forKey: "c.\(key).\(dayKey(date))") }
    static func add(_ key: String, _ n: Int) {
        d.set(max(0, count(key) + n), forKey: "c.\(key).\(dayKey())")
    }
    static func reset(_ key: String) { d.removeObject(forKey: "c.\(key).\(dayKey())") }

    static var focusEnd: Date? {
        get { d.object(forKey: "focus.end") as? Date }
        set { d.set(newValue, forKey: "focus.end") }
    }
    static var focusStart: Date? {
        get { d.object(forKey: "focus.start") as? Date }
        set { d.set(newValue, forKey: "focus.start") }
    }

    static func save<T: Encodable>(_ v: T, _ key: String) {
        if let data = try? JSONEncoder().encode(v) { d.set(data, forKey: key) }
    }
    static func load<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        guard let data = d.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}

/// كل ضغطة على زر داخل الودجت
struct WAction {
    let kind: String
    var key: String = ""
    var value: Int = 0
    static func add(_ key: String, _ n: Int = 1) -> WAction { WAction(kind: "add", key: key, value: n) }
    static func reset(_ key: String) -> WAction { WAction(kind: "reset", key: key) }
    static func toggle(_ key: String) -> WAction { WAction(kind: "toggle", key: key) }
    static func reminder(_ id: String) -> WAction { WAction(kind: "reminder", key: id) }
    static func focus(_ minutes: Int) -> WAction { WAction(kind: "focus", value: minutes) }
    static let stop = WAction(kind: "stop")
}

func launchURL(_ target: String) -> URL {
    var c = URLComponents()
    c.scheme = "widjati"
    c.host = "open"
    c.queryItems = [URLQueryItem(name: "u", value: target)]
    return c.url ?? URL(string: "widjati://open")!
}

// MARK: - الأماكن

enum Method: String, Codable { case kuwait, ummAlQura, gulf, qatar, egypt, mwl }

struct Place: Codable, Equatable {
    var name: String
    var lat: Double
    var lon: Double
    var tz: String
    var method: Method
    var zone: TimeZone { TimeZone(identifier: tz) ?? .current }
}

extension CityChoice {
    var fixed: Place {
        switch self {
        case .current, .kuwait: return Place(name: "الكويت", lat: 29.3759, lon: 47.9774, tz: "Asia/Kuwait", method: .kuwait)
        case .makkah: return Place(name: "مكة المكرمة", lat: 21.4225, lon: 39.8262, tz: "Asia/Riyadh", method: .ummAlQura)
        case .madinah: return Place(name: "المدينة المنورة", lat: 24.4672, lon: 39.6111, tz: "Asia/Riyadh", method: .ummAlQura)
        case .riyadh: return Place(name: "الرياض", lat: 24.7136, lon: 46.6753, tz: "Asia/Riyadh", method: .ummAlQura)
        case .jeddah: return Place(name: "جدة", lat: 21.5433, lon: 39.1728, tz: "Asia/Riyadh", method: .ummAlQura)
        case .dammam: return Place(name: "الدمام", lat: 26.4207, lon: 50.0888, tz: "Asia/Riyadh", method: .ummAlQura)
        case .dubai: return Place(name: "دبي", lat: 25.2048, lon: 55.2708, tz: "Asia/Dubai", method: .gulf)
        case .abudhabi: return Place(name: "أبوظبي", lat: 24.4539, lon: 54.3773, tz: "Asia/Dubai", method: .gulf)
        case .doha: return Place(name: "الدوحة", lat: 25.2854, lon: 51.5310, tz: "Asia/Qatar", method: .qatar)
        case .manama: return Place(name: "المنامة", lat: 26.2285, lon: 50.5860, tz: "Asia/Bahrain", method: .ummAlQura)
        case .muscat: return Place(name: "مسقط", lat: 23.5880, lon: 58.3829, tz: "Asia/Muscat", method: .mwl)
        case .baghdad: return Place(name: "بغداد", lat: 33.3152, lon: 44.3661, tz: "Asia/Baghdad", method: .mwl)
        case .amman: return Place(name: "عمّان", lat: 31.9539, lon: 35.9106, tz: "Asia/Amman", method: .mwl)
        case .beirut: return Place(name: "بيروت", lat: 33.8938, lon: 35.5018, tz: "Asia/Beirut", method: .mwl)
        case .cairo: return Place(name: "القاهرة", lat: 30.0444, lon: 31.2357, tz: "Africa/Cairo", method: .egypt)
        case .istanbul: return Place(name: "إسطنبول", lat: 41.0082, lon: 28.9784, tz: "Europe/Istanbul", method: .mwl)
        case .london: return Place(name: "لندن", lat: 51.5074, lon: -0.1278, tz: "Europe/London", method: .mwl)
        case .paris: return Place(name: "باريس", lat: 48.8566, lon: 2.3522, tz: "Europe/Paris", method: .mwl)
        case .newyork: return Place(name: "نيويورك", lat: 40.7128, lon: -74.0060, tz: "America/New_York", method: .mwl)
        case .losangeles: return Place(name: "لوس أنجلوس", lat: 34.0522, lon: -118.2437, tz: "America/Los_Angeles", method: .mwl)
        case .kualalumpur: return Place(name: "كوالالمبور", lat: 3.1390, lon: 101.6869, tz: "Asia/Kuala_Lumpur", method: .mwl)
        case .tokyo: return Place(name: "طوكيو", lat: 35.6762, lon: 139.6503, tz: "Asia/Tokyo", method: .mwl)
        case .sydney: return Place(name: "سيدني", lat: -33.8688, lon: 151.2093, tz: "Australia/Sydney", method: .mwl)
        }
    }

    /// أقرب مدينة معروفة، عشان نختار طريقة الحساب المناسبة للموقع الحالي
    static func nearest(lat: Double, lon: Double) -> (place: Place, km: Double) {
        var best = CityChoice.kuwait.fixed
        var bestD = Double.greatestFiniteMagnitude
        for c in CityChoice.allCases where c != .current {
            let p = c.fixed
            let r = Double.pi / 180
            let a = pow(sin((p.lat - lat) * r / 2), 2) + cos(lat * r) * cos(p.lat * r) * pow(sin((p.lon - lon) * r / 2), 2)
            let km = 2 * 6371 * asin(min(1, sqrt(a)))
            if km < bestD { bestD = km; best = p }
        }
        return (best, bestD)
    }
}

// MARK: - مواقيت الصلاة (نفس حساب تطبيق منار القرآن، معمّم لأي مدينة)

enum Prayer: Int, CaseIterable, Codable, Identifiable {
    case fajr, sunrise, dhuhr, asr, maghrib, isha
    var id: Int { rawValue }
    static let five: [Prayer] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
    var symbol: String {
        ["sunrise.fill", "sun.horizon.fill", "sun.max.fill", "sun.haze.fill", "sunset.fill", "moon.stars.fill"][rawValue]
    }
    func name(_ d: Date, tz: TimeZone) -> String {
        if self == .dhuhr {
            var c = Calendar(identifier: .gregorian)
            c.timeZone = tz
            if c.component(.weekday, from: d) == 6 { return "الجمعة" }
        }
        return ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"][rawValue]
    }
}

enum PrayerCalc {
    private static func rad(_ d: Double) -> Double { d * .pi / 180 }
    private static func deg(_ r: Double) -> Double { r * 180 / .pi }
    private static func fix(_ a: Double, _ m: Double) -> Double { a - m * floor(a / m) }

    private static func julian(_ y0: Int, _ m0: Int, _ d: Int) -> Double {
        var y = y0, m = m0
        if m <= 2 { y -= 1; m += 12 }
        let a = floor(Double(y) / 100)
        let b = 2 - a + floor(a / 4)
        return floor(365.25 * Double(y + 4716)) + floor(30.6001 * Double(m + 1)) + Double(d) + b - 1524.5
    }

    private static func sun(_ jd: Double) -> (decl: Double, eqt: Double) {
        let d = jd - 2451545.0
        let g = fix(357.529 + 0.98560028 * d, 360)
        let q = fix(280.459 + 0.98564736 * d, 360)
        let l = fix(q + 1.915 * sin(rad(g)) + 0.020 * sin(rad(2 * g)), 360)
        let e = 23.439 - 0.00000036 * d
        let ra = fix(deg(atan2(cos(rad(e)) * sin(rad(l)), cos(rad(l)))) / 15, 24)
        return (deg(asin(sin(rad(e)) * sin(rad(l)))), q / 15 - ra)
    }

    static func day(_ date: Date, _ place: Place) -> [Prayer: Date] {
        let tz = place.zone
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let c = cal.dateComponents([.year, .month, .day], from: date)
        let jd = julian(c.year ?? 2026, c.month ?? 1, c.day ?? 1) - place.lon / 360

        let angles: (fajr: Double, isha: Double?)
        switch place.method {
        case .kuwait: angles = (18, 17.5)
        case .ummAlQura: angles = (18.5, nil)
        case .qatar: angles = (18, nil)
        case .gulf: angles = (18.2, 18.2)
        case .egypt: angles = (19.5, 17.5)
        case .mwl: angles = (18, 17)
        }

        func noon(_ t: Double) -> Double { fix(12 - sun(jd + t).eqt, 24) }
        func at(_ angle: Double, _ t: Double, before: Bool) -> Double {
            let decl = sun(jd + t).decl
            let x = (-sin(rad(angle)) - sin(rad(decl)) * sin(rad(place.lat))) / (cos(rad(decl)) * cos(rad(place.lat)))
            let h = deg(acos(min(1, max(-1, x)))) / 15
            return noon(t) + (before ? -h : h)
        }
        func asr(_ t: Double) -> Double {
            let decl = sun(jd + t).decl
            return at(-deg(atan(1 / (1 + tan(rad(abs(place.lat - decl)))))), t, before: false)
        }

        // منتصف اليوم أدق لفرق التوقيت لما يتغير التوقيت الصيفي
        let noonDate = cal.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
        let shift = Double(tz.secondsFromGMT(for: noonDate)) / 3600 - place.lon / 15
        var t: [Double] = [5, 6, 12, 13, 18, 18]
        for _ in 0..<2 {
            let u = t.map { $0 / 24 }
            t = [at(angles.fajr, u[0], before: true), at(0.833, u[1], before: true), noon(u[2]), asr(u[3]),
                 at(0.833, u[4], before: false), at(angles.isha ?? 18, u[5], before: false)]
        }
        if angles.isha == nil {
            var h = Calendar(identifier: .islamicUmmAlQura)
            h.timeZone = tz
            let ramadan = place.method == .ummAlQura && h.component(.month, from: date) == 9
            t[5] = t[4] + (ramadan ? 2 : 1.5)
        }
        var out: [Prayer: Date] = [:]
        for p in Prayer.allCases {
            let minutes = Int(((t[p.rawValue] + shift) * 60).rounded())
            let base = cal.startOfDay(for: date)
            // نبني الوقت بالساعة والدقيقة عشان التوقيت الصيفي ما يزحزحه
            let dayOff = Int(floor(Double(minutes) / 1440))
            let m = minutes - dayOff * 1440
            let day = cal.date(byAdding: .day, value: dayOff, to: base) ?? base
            out[p] = cal.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: day) ?? base.addingTimeInterval(Double(minutes) * 60)
        }
        return out
    }

    static func next(_ now: Date, _ place: Place) -> (p: Prayer, at: Date) {
        for off in 0...2 {
            let t = day(now.addingTimeInterval(Double(off) * 86400), place)
            for p in Prayer.five { if let d = t[p], d > now { return (p, d) } }
        }
        return (.fajr, now)
    }
    static func previous(_ now: Date, _ place: Place) -> (p: Prayer, at: Date) {
        for off in 0...2 {
            let t = day(now.addingTimeInterval(Double(-off) * 86400), place)
            for p in Prayer.five.reversed() { if let d = t[p], d <= now { return (p, d) } }
        }
        return (.isha, now)
    }
}

// MARK: - القمر

enum Moon {
    static let synodic = 29.530588853
    /// 0 = محاق، 0.5 = بدر
    static func phase(_ d: Date) -> Double {
        let ref = 947182440.0 // 2000-01-06 18:14 UTC
        let x = (d.timeIntervalSince1970 - ref) / 86400 / synodic
        return x - floor(x)
    }
    static func light(_ p: Double) -> Double { (1 - cos(2 * .pi * p)) / 2 }
    static func name(_ p: Double) -> String {
        switch p {
        case ..<0.034, 0.966...: return "محاق"
        case ..<0.216: return "هلال متزايد"
        case ..<0.284: return "تربيع أول"
        case ..<0.466: return "أحدب متزايد"
        case ..<0.534: return "بدر"
        case ..<0.716: return "أحدب متناقص"
        case ..<0.784: return "تربيع ثانٍ"
        default: return "هلال متناقص"
        }
    }
    static func daysToFull(_ p: Double) -> Int { Int((((p <= 0.5 ? 0.5 : 1.5) - p) * synodic).rounded()) }
}
