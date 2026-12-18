// 內容資料（和網頁版共用 data/content.json + data/i18n/*.json）與五語切換
import Foundation
import SwiftUI

let DRINKS = ["wine", "white", "whisky"]

struct AromaGroup: Decodable, Identifiable { let id: String; let color: String; let items: [String] }
struct ColorDef: Decodable, Identifiable { let id: String; let hex: String }
struct SectionDef: Decodable, Identifiable { let id: String; let items: [String] }
struct TierDef: Decodable, Identifiable { let id: String; let low: Int; let high: Int?; let ex: [String] }
struct LadderDef: Decodable { let name: String; let steps: [String] }
struct AwardDef: Decodable { let year: Int; let name: String; let org: String }
struct FxDef: Decodable { let sym: String; let rate: Double }
let TIERS = ["entry", "mid", "high"]
struct EntryDef: Decodable {
    let kind: String
    let drink: String
    let origin: String?
    let profile: [String: Int]?
    let aromas: [String]?
    let related: [String]?
    let temp: String?
    let stepIcons: [String]?
    let noteIcons: [String]?
    let tiers: [TierDef]?
    let ladders: [LadderDef]?
    let awards: [AwardDef]?
}
struct ContentData: Decodable {
    let aromaGroups: [String: [AromaGroup]]
    let structure: [String: [String]]
    let colors: [String: [ColorDef]]
    let sections: [String: [SectionDef]]
    let entries: [String: EntryDef]
    let icons: [String: String]
    let fx: [String: FxDef]
}

struct HT: Decodable, Hashable { let h: String; let t: String }
struct EntryText: Decodable {
    let name: String
    let sub: String?
    let tagline: String?
    let intro: String?
    let notes: [HT]?
    let steps: [HT]?
    let pairing: String?
    let tip: String?
}

/// ui 裡的值可能是字串或字串陣列（例如拉桿的五個等級）
enum UIValue: Decodable {
    case s(String), list([String])
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) { self = .s(s) } else { self = .list((try? c.decode([String].self)) ?? []) }
    }
}
struct I18nFile: Decodable {
    let ui: [String: UIValue]
    let aromas: [String: String]
    let countries: [String: String]
    let entries: [String: EntryText]
}

enum Res {
    static func url(_ path: String) -> URL? {
        let ns = path as NSString
        return Bundle.main.url(forResource: (ns.lastPathComponent as NSString).deletingPathExtension,
                               withExtension: ns.pathExtension, subdirectory: ns.deletingLastPathComponent)
    }
    static func json<T: Decodable>(_ path: String, _ type: T.Type) -> T? {
        guard let u = url(path), let d = try? Data(contentsOf: u) else { return nil }
        do { return try JSONDecoder().decode(T.self, from: d) } catch { print("DRAMVINE json error", path, error); return nil }
    }
    private static let cache = NSCache<NSString, UIImage>()
    static func image(_ path: String) -> UIImage? {
        if let i = cache.object(forKey: path as NSString) { return i }
        guard let u = url(path), let i = UIImage(contentsOfFile: u.path) else { return nil }
        cache.setObject(i, forKey: path as NSString)
        return i
    }
}

final class Lib: ObservableObject {
    static let shared = Lib()
    let content: ContentData
    @Published private(set) var lang: String = "en"
    private var cur: I18nFile?
    private var fb: I18nFile?
    static let langs: [(String, String)] = [("zh", "繁體中文"), ("en", "English"), ("ja", "日本語"), ("ko", "한국어"), ("es", "Español")]

    private init() {
        content = Res.json("data/content.json", ContentData.self)!
        fb = Res.json("data/i18n/en.json", I18nFile.self)
        setLang(UserDefaults.standard.string(forKey: "lang") ?? "auto")
    }

    static func detect() -> String {
        for l in Locale.preferredLanguages {
            let p = l.lowercased()
            if p.hasPrefix("zh") { return "zh" }
            if p.hasPrefix("ja") { return "ja" }
            if p.hasPrefix("ko") { return "ko" }
            if p.hasPrefix("es") { return "es" }
            if p.hasPrefix("en") { return "en" }
        }
        return "en"
    }

    func setLang(_ pref: String) {
        UserDefaults.standard.set(pref, forKey: "lang")
        let l = pref == "auto" ? Lib.detect() : pref
        cur = l == "en" ? fb : Res.json("data/i18n/\(l).json", I18nFile.self)
        lang = l
    }

    func ui(_ k: String, _ vars: [String: String] = [:]) -> String {
        var s: String = k
        if case .s(let v)? = cur?.ui[k] { s = v } else if case .s(let v)? = fb?.ui[k] { s = v }
        for (a, b) in vars { s = s.replacingOccurrences(of: "{\(a)}", with: b) }
        return s
    }
    func list(_ k: String) -> [String] {
        if case .list(let v)? = cur?.ui[k] { return v }
        if case .list(let v)? = fb?.ui[k] { return v }
        return []
    }
    func aroma(_ id: String) -> String { cur?.aromas[id] ?? fb?.aromas[id] ?? id }
    func country(_ c: String) -> String { cur?.countries[c] ?? fb?.countries[c] ?? c }
    func entry(_ id: String) -> EntryText { cur?.entries[id] ?? fb?.entries[id] ?? EntryText(name: id, sub: nil, tagline: nil, intro: nil, notes: nil, steps: nil, pairing: nil, tip: nil) }

    /// 參考價：資料存美元，依語言換成當地幣別的大約數字（兩位有效數字）
    func money(_ usd: Int) -> String {
        guard let f = content.fx[lang] ?? content.fx["en"] else { return "US$\(usd)" }
        let v = Double(usd) * f.rate
        let step: Double = v < 100 ? 1 : pow(10, floor(log10(v)) - 1)
        let nf = NumberFormatter(); nf.locale = Locale(identifier: "en_US"); nf.numberStyle = .decimal; nf.maximumFractionDigits = 0
        let rounded = (v / step).rounded() * step
        return f.sym + (nf.string(from: NSNumber(value: rounded)) ?? "\(Int(rounded))")
    }
    func priceRange(_ a: Int, _ b: Int?) -> String {
        if let b, b > 0 { return ui("price_about", ["a": money(a), "b": money(b)]) }
        return ui("price_up", ["a": money(a)])
    }

    func levelKey(_ k: String, _ drink: String) -> String { k == "sweetness" ? "lv_sweetness_\(drink == "whisky" ? "whisky" : "wine")" : "lv_\(k)" }
    func level(_ k: String, _ drink: String, _ v: Int) -> String {
        let l = list(levelKey(k, drink)); return v >= 1 && v <= l.count ? l[v - 1] : ""
    }
    func aromaColor(_ id: String, _ drink: String) -> Color {
        for d in [drink] + DRINKS { for g in content.aromaGroups[d] ?? [] where g.items.contains(id) { return Color(hex: g.color) } }
        return Theme.gold
    }
    var dateLocale: Locale { Locale(identifier: ["zh": "zh_TW", "ja": "ja_JP", "ko": "ko_KR", "es": "es_ES"][lang] ?? "en_US") }
    func fmtDate(_ iso: String) -> String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        guard let d = f.date(from: iso) else { return iso }
        let o = DateFormatter(); o.locale = dateLocale; o.dateStyle = .medium
        return o.string(from: d)
    }
}

/// 全 App 共用的導覽狀態
final class AppState: ObservableObject {
    enum Tab: Hashable { case explore, journal, ask, me }
    struct RecordRequest: Identifiable { let id = UUID(); var noteId: String?; var from: String?; var drink: String }
    @Published var tab: Tab = .explore
    @Published var record: RecordRequest?
    @Published var askContext: (key: String, name: String, text: String)?
    @Published var toast: String?
    @Published var paywall = false   // Pro 訂閱頁
    static var demoPrice: String?    // --paywall 截圖用
    @Published var journalPath = NavigationPath()
    @Published var explorePath = NavigationPath()
    @Published var pendingEntry: String? {
        didSet { if let e = pendingEntry { explorePath.append(Route.entry(e)); pendingEntry = nil } }
    }
    @Published var drink: String = UserDefaults.standard.string(forKey: "drink") ?? "wine" {
        didSet { UserDefaults.standard.set(drink, forKey: "drink") }
    }

    func show(_ msg: String) {
        toast = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in if self?.toast == msg { self?.toast = nil } }
    }
}

enum Route: Hashable { case entry(String), note(String) }

/// 長頁面最底下要留的空間：浮動分頁列（含凸出的「記錄」鈕）約 75pt，再加間距，讓最後一個按鈕不會被蓋住
let TABBAR_CLEARANCE: CGFloat = 110

/// CI 截圖用：--scrollend 讓長頁面開啟後捲到最底，檢查底部按鈕
let SCROLL_END = ProcessInfo.processInfo.arguments.contains("--scrollend")
/// CI 截圖用：--scrollgrade 捲到「等級與參考價」
let SCROLL_GRADE = ProcessInfo.processInfo.arguments.contains("--scrollgrade")
