import SwiftUI
import AppIntents

// كل الخيارات اللي تظهر في "تعديل الودجت". مشتركة بين التطبيق والودجت.

enum ThemeChoice: String, AppEnum, CaseIterable {
    case auto, midnight, nebula, gold, black, emerald, ocean, sunset, rose, lavender, sand, ivory, mint, graphite

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "الثيم"
    static let caseDisplayRepresentations: [ThemeChoice: DisplayRepresentation] = [
        .auto: "تلقائي (فاتح/داكن)",
        .midnight: "منتصف الليل",
        .nebula: "سديم",
        .gold: "أسود وذهبي",
        .black: "أسود صافي",
        .emerald: "زمردي",
        .ocean: "بحر",
        .sunset: "غروب",
        .rose: "وردي",
        .lavender: "خزامى",
        .sand: "رملي",
        .ivory: "عاجي",
        .mint: "نعناع",
        .graphite: "رمادي"
    ]

    var label: String {
        switch self {
        case .auto: return "تلقائي"
        case .midnight: return "منتصف الليل"
        case .nebula: return "سديم"
        case .gold: return "ذهبي"
        case .black: return "أسود"
        case .emerald: return "زمردي"
        case .ocean: return "بحر"
        case .sunset: return "غروب"
        case .rose: return "وردي"
        case .lavender: return "خزامى"
        case .sand: return "رملي"
        case .ivory: return "عاجي"
        case .mint: return "نعناع"
        case .graphite: return "رمادي"
        }
    }
}

enum FontChoice: String, AppEnum, CaseIterable {
    case rounded, standard, serif, mono

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "الخط"
    static let caseDisplayRepresentations: [FontChoice: DisplayRepresentation] = [
        .rounded: "دائري",
        .standard: "عادي",
        .serif: "كلاسيكي",
        .mono: "رقمي"
    ]

    var label: String {
        switch self {
        case .rounded: return "دائري"
        case .standard: return "عادي"
        case .serif: return "كلاسيكي"
        case .mono: return "رقمي"
        }
    }

    var design: Font.Design {
        switch self {
        case .rounded: return .rounded
        case .standard: return .default
        case .serif: return .serif
        case .mono: return .monospaced
        }
    }
}

enum ClockStyle: String, AppEnum, CaseIterable {
    case digital, seconds, analog
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "شكل الساعة"
    static let caseDisplayRepresentations: [ClockStyle: DisplayRepresentation] = [
        .digital: "رقمية",
        .seconds: "رقمية بالثواني",
        .analog: "عقارب"
    ]
}

enum CityChoice: String, AppEnum, CaseIterable {
    case current, kuwait, makkah, madinah, riyadh, jeddah, dammam, dubai, abudhabi, doha, manama, muscat
    case baghdad, amman, beirut, cairo, istanbul, london, paris, newyork, losangeles, kualalumpur, tokyo, sydney

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "المدينة"
    static let caseDisplayRepresentations: [CityChoice: DisplayRepresentation] = [
        .current: "موقعي الحالي",
        .kuwait: "الكويت",
        .makkah: "مكة المكرمة",
        .madinah: "المدينة المنورة",
        .riyadh: "الرياض",
        .jeddah: "جدة",
        .dammam: "الدمام",
        .dubai: "دبي",
        .abudhabi: "أبوظبي",
        .doha: "الدوحة",
        .manama: "المنامة",
        .muscat: "مسقط",
        .baghdad: "بغداد",
        .amman: "عمّان",
        .beirut: "بيروت",
        .cairo: "القاهرة",
        .istanbul: "إسطنبول",
        .london: "لندن",
        .paris: "باريس",
        .newyork: "نيويورك",
        .losangeles: "لوس أنجلوس",
        .kualalumpur: "كوالالمبور",
        .tokyo: "طوكيو",
        .sydney: "سيدني"
    ]
}

enum CurrencyChoice: String, AppEnum, CaseIterable {
    case KWD, USD, SAR, AED, QAR, BHD, OMR, EUR, GBP, EGP, JOD, TRY, INR, PKR, PHP, JPY, CNY, CAD, AUD, CHF

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "العملة"
    static let caseDisplayRepresentations: [CurrencyChoice: DisplayRepresentation] = [
        .KWD: "دينار كويتي",
        .USD: "دولار أمريكي",
        .SAR: "ريال سعودي",
        .AED: "درهم إماراتي",
        .QAR: "ريال قطري",
        .BHD: "دينار بحريني",
        .OMR: "ريال عماني",
        .EUR: "يورو",
        .GBP: "جنيه إسترليني",
        .EGP: "جنيه مصري",
        .JOD: "دينار أردني",
        .TRY: "ليرة تركية",
        .INR: "روبية هندية",
        .PKR: "روبية باكستانية",
        .PHP: "بيسو فلبيني",
        .JPY: "ين ياباني",
        .CNY: "يوان صيني",
        .CAD: "دولار كندي",
        .AUD: "دولار أسترالي",
        .CHF: "فرنك سويسري"
    ]

    var arabic: String {
        switch self {
        case .KWD: return "دينار كويتي"
        case .USD: return "دولار"
        case .SAR: return "ريال سعودي"
        case .AED: return "درهم إماراتي"
        case .QAR: return "ريال قطري"
        case .BHD: return "دينار بحريني"
        case .OMR: return "ريال عماني"
        case .EUR: return "يورو"
        case .GBP: return "جنيه إسترليني"
        case .EGP: return "جنيه مصري"
        case .JOD: return "دينار أردني"
        case .TRY: return "ليرة تركية"
        case .INR: return "روبية هندية"
        case .PKR: return "روبية باكستانية"
        case .PHP: return "بيسو فلبيني"
        case .JPY: return "ين ياباني"
        case .CNY: return "يوان صيني"
        case .CAD: return "دولار كندي"
        case .AUD: return "دولار أسترالي"
        case .CHF: return "فرنك سويسري"
        }
    }

    var flag: String {
        switch self {
        case .KWD: return "🇰🇼"
        case .USD: return "🇺🇸"
        case .SAR: return "🇸🇦"
        case .AED: return "🇦🇪"
        case .QAR: return "🇶🇦"
        case .BHD: return "🇧🇭"
        case .OMR: return "🇴🇲"
        case .EUR: return "🇪🇺"
        case .GBP: return "🇬🇧"
        case .EGP: return "🇪🇬"
        case .JOD: return "🇯🇴"
        case .TRY: return "🇹🇷"
        case .INR: return "🇮🇳"
        case .PKR: return "🇵🇰"
        case .PHP: return "🇵🇭"
        case .JPY: return "🇯🇵"
        case .CNY: return "🇨🇳"
        case .CAD: return "🇨🇦"
        case .AUD: return "🇦🇺"
        case .CHF: return "🇨🇭"
        }
    }
}

enum DhikrChoice: String, AppEnum, CaseIterable {
    case subhan, hamd, takbir, tahlil, istighfar, salawat, hawqala

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "الذكر"
    static let caseDisplayRepresentations: [DhikrChoice: DisplayRepresentation] = [
        .subhan: "سبحان الله",
        .hamd: "الحمد لله",
        .takbir: "الله أكبر",
        .tahlil: "لا إله إلا الله",
        .istighfar: "أستغفر الله",
        .salawat: "اللهم صلِّ على محمد",
        .hawqala: "لا حول ولا قوة إلا بالله"
    ]

    var text: String {
        switch self {
        case .subhan: return "سبحان الله"
        case .hamd: return "الحمد لله"
        case .takbir: return "الله أكبر"
        case .tahlil: return "لا إله إلا الله"
        case .istighfar: return "أستغفر الله"
        case .salawat: return "اللهم صلِّ على محمد"
        case .hawqala: return "لا حول ولا قوة إلا بالله"
        }
    }
}

enum EventIcon: String, AppEnum, CaseIterable {
    case star, plane, graduation, exam, cake, heart, moon, kaaba, home, money, game, baby, gift, sport

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "الأيقونة"
    static let caseDisplayRepresentations: [EventIcon: DisplayRepresentation] = [
        .star: "نجمة",
        .plane: "سفر",
        .graduation: "تخرج",
        .exam: "اختبار",
        .cake: "ميلاد",
        .heart: "قلب",
        .moon: "رمضان / عيد",
        .kaaba: "عمرة / حج",
        .home: "بيت",
        .money: "راتب",
        .game: "لعبة",
        .baby: "مولود",
        .gift: "هدية",
        .sport: "رياضة"
    ]

    var symbol: String {
        switch self {
        case .star: return "star.fill"
        case .plane: return "airplane"
        case .graduation: return "graduationcap.fill"
        case .exam: return "pencil.and.list.clipboard"
        case .cake: return "birthday.cake.fill"
        case .heart: return "heart.fill"
        case .moon: return "moon.stars.fill"
        case .kaaba: return "building.columns.fill"
        case .home: return "house.fill"
        case .money: return "banknote.fill"
        case .game: return "gamecontroller.fill"
        case .baby: return "figure.and.child.holdinghands"
        case .gift: return "gift.fill"
        case .sport: return "figure.run"
        }
    }
}

enum PhotoRotation: String, AppEnum, CaseIterable {
    case hour, sixHours, day
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "تبديل الصورة"
    static let caseDisplayRepresentations: [PhotoRotation: DisplayRepresentation] = [
        .hour: "كل ساعة",
        .sixHours: "كل ٦ ساعات",
        .day: "كل يوم"
    ]
    var seconds: Double {
        switch self {
        case .hour: return 3600
        case .sixHours: return 21600
        case .day: return 86400
        }
    }
}

enum ContactAction: String, AppEnum, CaseIterable {
    case call, whatsapp, message
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "عند الضغط"
    static let caseDisplayRepresentations: [ContactAction: DisplayRepresentation] = [
        .call: "اتصال",
        .whatsapp: "واتساب",
        .message: "رسالة"
    ]
    var symbol: String {
        switch self {
        case .call: return "phone.fill"
        case .whatsapp: return "bubble.left.and.phone.bubble.right.fill"
        case .message: return "message.fill"
        }
    }
    func url(_ phone: String) -> String {
        let digits = phone.applyingTransform(.toLatin, reverse: false) ?? phone
        let clean = digits.filter { $0.isASCII && ($0.isNumber || $0 == "+") }
        switch self {
        case .call: return "tel:\(clean)"
        case .message: return "sms:\(clean)"
        case .whatsapp:
            var n = clean.replacingOccurrences(of: "+", with: "")
            if n.hasPrefix("00") { n = String(n.dropFirst(2)) }
            if n.count == 8 { n = "965" + n }
            return "whatsapp://send?phone=\(n)"
        }
    }
}

enum LaunchApp: String, AppEnum, CaseIterable {
    case none, whatsapp, instagram, snapchat, tiktok, x, telegram, youtube, facebook
    case spotify, music, netflix, googlemaps, maps, waze, safari, chrome, gmail, mail, messages
    case photos, files, notes, reminders, calendar, shortcuts, appstore, wallet, settings, github

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "تطبيق"
    static let caseDisplayRepresentations: [LaunchApp: DisplayRepresentation] = [
        .none: "بدون",
        .whatsapp: "واتساب",
        .instagram: "انستقرام",
        .snapchat: "سناب شات",
        .tiktok: "تيك توك",
        .x: "X",
        .telegram: "تيليجرام",
        .youtube: "يوتيوب",
        .facebook: "فيسبوك",
        .spotify: "سبوتيفاي",
        .music: "الموسيقى",
        .netflix: "نتفلكس",
        .googlemaps: "خرائط قوقل",
        .maps: "خرائط أبل",
        .waze: "ويز",
        .safari: "سفاري",
        .chrome: "كروم",
        .gmail: "جيميل",
        .mail: "البريد",
        .messages: "الرسائل",
        .photos: "الصور",
        .files: "الملفات",
        .notes: "الملاحظات",
        .reminders: "التذكيرات",
        .calendar: "التقويم",
        .shortcuts: "الاختصارات",
        .appstore: "آب ستور",
        .wallet: "المحفظة",
        .settings: "الإعدادات",
        .github: "GitHub"
    ]

    /// الاسم، الرمز، اللون، رابط الفتح
    var info: (name: String, symbol: String, color: Color, url: String) {
        switch self {
        case .none: return ("", "plus", .gray, "")
        case .whatsapp: return ("واتساب", "phone.bubble.fill", Color(hex: 0x25D366), "whatsapp://")
        case .instagram: return ("انستقرام", "camera.fill", Color(hex: 0xE1306C), "instagram://")
        case .snapchat: return ("سناب", "bolt.fill", Color(hex: 0xF7C600), "snapchat://")
        case .tiktok: return ("تيك توك", "music.note.tv.fill", Color(hex: 0x25C7C1), "snssdk1233://")
        case .x: return ("X", "at", Color(hex: 0x6E7681), "twitter://")
        case .telegram: return ("تيليجرام", "paperplane.fill", Color(hex: 0x2AABEE), "tg://")
        case .youtube: return ("يوتيوب", "play.rectangle.fill", Color(hex: 0xFF3B30), "youtube://")
        case .facebook: return ("فيسبوك", "person.2.fill", Color(hex: 0x1877F2), "fb://")
        case .spotify: return ("سبوتيفاي", "waveform", Color(hex: 0x1DB954), "spotify://")
        case .music: return ("الموسيقى", "music.note", Color(hex: 0xFA2D48), "music://")
        case .netflix: return ("نتفلكس", "film.fill", Color(hex: 0xD81F26), "nflx://")
        case .googlemaps: return ("قوقل ماب", "mappin.and.ellipse", Color(hex: 0x34A853), "comgooglemaps://")
        case .maps: return ("الخرائط", "map.fill", Color(hex: 0x3E9BFF), "maps://")
        case .waze: return ("ويز", "car.fill", Color(hex: 0x33B5E5), "waze://")
        case .safari: return ("سفاري", "safari.fill", Color(hex: 0x1B88F5), "x-web-search://")
        case .chrome: return ("كروم", "globe", Color(hex: 0xEA8600), "googlechrome://")
        case .gmail: return ("جيميل", "envelope.badge.fill", Color(hex: 0xEA4335), "googlegmail://")
        case .mail: return ("البريد", "envelope.fill", Color(hex: 0x1C8EF9), "message://")
        case .messages: return ("الرسائل", "message.fill", Color(hex: 0x34C759), "sms:")
        case .photos: return ("الصور", "photo.fill.on.rectangle.fill", Color(hex: 0xFF9500), "photos-redirect://")
        case .files: return ("الملفات", "folder.fill", Color(hex: 0x32ADE6), "shareddocuments://")
        case .notes: return ("الملاحظات", "note.text", Color(hex: 0xE5B400), "mobilenotes://")
        case .reminders: return ("التذكيرات", "checklist", Color(hex: 0xFF6B3D), "x-apple-reminderkit://")
        case .calendar: return ("التقويم", "calendar", Color(hex: 0xFF453A), "calshow://")
        case .shortcuts: return ("الاختصارات", "square.stack.3d.up.fill", Color(hex: 0x7D5CFF), "shortcuts://")
        case .appstore: return ("آب ستور", "bag.fill", Color(hex: 0x0A84FF), "itms-apps://apps.apple.com")
        case .wallet: return ("المحفظة", "wallet.pass.fill", Color(hex: 0x5E5CE6), "shoebox://")
        case .settings: return ("الإعدادات", "gearshape.fill", Color(hex: 0x8E8E93), "App-prefs:")
        case .github: return ("GitHub", "chevron.left.forwardslash.chevron.right", Color(hex: 0x8957E5), "github://")
        }
    }
}
