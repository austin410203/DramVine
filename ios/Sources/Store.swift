// 品飲記錄：存在 App 的 Documents（notes.json + photos/），只在這支手機上。
// 匯出格式和網頁版相同（app: dramvine, version 1，照片 base64），兩邊可以互相匯入。
import Foundation
import UIKit

struct Note: Codable, Identifiable, Equatable {
    var id: String
    var drink: String
    var date: String
    var name: String = ""
    var producer: String = ""
    var vintage: String = ""
    var age: String = ""
    var country: String = ""
    var region: String = ""
    var grape: String = ""
    var style: String = ""
    var cask: String = ""
    var abv: String = ""
    var price: String = ""
    var place: String = ""
    var with: String = ""
    var food: String = ""
    var notes: String = ""
    var color: String?
    var aromas: [String] = []
    var structure: [String: Int] = [:]
    var rating: Double = 0
    var again: String?
    var serve: String?
    var tier: String?          // entry / mid / high
    var official: String = ""  // 官方分級（Grand Cru、Gran Reserva…）
    var refLow: Int?           // AI 估計的參考價（美元）
    var refHigh: Int?
    var createdAt: Double
    var updatedAt: Double = 0

    enum CodingKeys: String, CodingKey { case id, drink, date, name, producer, vintage, age, country, region, grape, style, cask, abv, price, place, with, food, notes, color, aromas, structure, rating, again, serve, tier, official, refLow, refHigh, createdAt, updatedAt }
    init(id: String, drink: String, date: String, createdAt: Double) { self.id = id; self.drink = drink; self.date = date; self.createdAt = createdAt }
    // 寬鬆解碼：網頁版匯出的檔案欄位可能缺漏
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        func s(_ k: CodingKeys) -> String { (try? c.decode(String.self, forKey: k)) ?? "" }
        id = s(.id); drink = s(.drink).isEmpty ? "wine" : s(.drink); date = s(.date)
        name = s(.name); producer = s(.producer); vintage = s(.vintage); age = s(.age); country = s(.country); region = s(.region)
        grape = s(.grape); style = s(.style); cask = s(.cask); abv = s(.abv); price = s(.price); place = s(.place); with = s(.with); food = s(.food); notes = s(.notes)
        color = try? c.decode(String.self, forKey: .color)
        aromas = (try? c.decode([String].self, forKey: .aromas)) ?? []
        structure = (try? c.decode([String: Int].self, forKey: .structure)) ?? [:]
        rating = (try? c.decode(Double.self, forKey: .rating)) ?? 0
        again = try? c.decode(String.self, forKey: .again)
        serve = try? c.decode(String.self, forKey: .serve)
        tier = try? c.decode(String.self, forKey: .tier); official = s(.official)
        refLow = try? c.decode(Int.self, forKey: .refLow); refHigh = try? c.decode(Int.self, forKey: .refHigh)
        createdAt = (try? c.decode(Double.self, forKey: .createdAt)) ?? Date().timeIntervalSince1970 * 1000
        updatedAt = (try? c.decode(Double.self, forKey: .updatedAt)) ?? createdAt
    }
}

final class NoteStore: ObservableObject {
    static let shared = NoteStore()
    @Published private(set) var notes: [Note] = []
    private let dir: URL
    private let thumbs = NSCache<NSString, UIImage>()

    private init() {
        dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir.appendingPathComponent("photos"), withIntermediateDirectories: true)
        if let d = try? Data(contentsOf: dir.appendingPathComponent("notes.json")), let n = try? JSONDecoder().decode([Note].self, from: d) { notes = n }
    }

    static func newId() -> String { String(Int(Date().timeIntervalSince1970 * 1000), radix: 36) + String(UUID().uuidString.prefix(5)).lowercased() }
    static func today() -> String { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; return f.string(from: Date()) }

    func note(_ id: String) -> Note? { notes.first { $0.id == id } }
    private func persist() {
        if let d = try? JSONEncoder().encode(notes) { try? d.write(to: dir.appendingPathComponent("notes.json"), options: .atomic) }
    }
    func photoURL(_ id: String, thumb: Bool = false) -> URL { dir.appendingPathComponent("photos/\(id)\(thumb ? "_t" : "").jpg") }
    func photo(_ id: String) -> UIImage? { UIImage(contentsOfFile: photoURL(id).path) }
    func thumb(_ id: String) -> UIImage? {
        if let i = thumbs.object(forKey: id as NSString) { return i }
        guard let i = UIImage(contentsOfFile: photoURL(id, thumb: true).path) else { return nil }
        thumbs.setObject(i, forKey: id as NSString); return i
    }

    func save(_ n: Note, photo: UIImage?) {
        var n = n
        n.updatedAt = Date().timeIntervalSince1970 * 1000
        if let p = photo {
            try? p.resized(1600).jpegData(compressionQuality: 0.86)?.write(to: photoURL(n.id))
            try? p.resized(480).jpegData(compressionQuality: 0.8)?.write(to: photoURL(n.id, thumb: true))
            thumbs.removeObject(forKey: n.id as NSString)
        }
        if let i = notes.firstIndex(where: { $0.id == n.id }) { notes[i] = n } else { notes.insert(n, at: 0) }
        persist()
    }
    func delete(_ id: String) {
        notes.removeAll { $0.id == id }
        try? FileManager.default.removeItem(at: photoURL(id)); try? FileManager.default.removeItem(at: photoURL(id, thumb: true))
        persist()
    }

    // ---- 匯出／匯入 ----
    func exportFile() -> URL? {
        var arr: [[String: Any]] = []
        for n in notes {
            guard let d = try? JSONEncoder().encode(n), var o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { continue }
            if let p = try? Data(contentsOf: photoURL(n.id)) { o["photo"] = p.base64EncodedString() }
            if let t = try? Data(contentsOf: photoURL(n.id, thumb: true)) { o["thumb"] = t.base64EncodedString() }
            arr.append(o)
        }
        let all: [String: Any] = ["app": "dramvine", "version": 1, "exportedAt": ISO8601DateFormatter().string(from: Date()), "notes": arr]
        guard let data = try? JSONSerialization.data(withJSONObject: all) else { return nil }
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("dramvine-\(NoteStore.today()).json")
        try? data.write(to: u)
        return u
    }
    func importFile(_ url: URL) -> Int {
        let ok = url.startAccessingSecurityScopedResource(); defer { if ok { url.stopAccessingSecurityScopedResource() } }
        guard let d = try? Data(contentsOf: url), let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any],
              o["app"] as? String == "dramvine", let arr = o["notes"] as? [[String: Any]] else { return -1 }
        var n = 0
        for var item in arr {
            let photo = (item.removeValue(forKey: "photo") as? String).flatMap { Data(base64Encoded: $0) }
            let thumb = (item.removeValue(forKey: "thumb") as? String).flatMap { Data(base64Encoded: $0) }
            guard let j = try? JSONSerialization.data(withJSONObject: item), let note = try? JSONDecoder().decode(Note.self, from: j), !note.id.isEmpty else { continue }
            if let p = photo { try? p.write(to: photoURL(note.id)) }
            if let t = thumb ?? photo { try? t.write(to: photoURL(note.id, thumb: true)) }
            if let i = notes.firstIndex(where: { $0.id == note.id }) { notes[i] = note } else { notes.append(note) }
            n += 1
        }
        notes.sort { $0.date > $1.date }
        persist()
        return n
    }

    /// CI 截圖用的示範記錄（啟動參數 --demo）
    func seedDemo() {
        guard notes.isEmpty else { return }
        let lib = Lib.shared
        func mk(_ drink: String, _ name: String, _ prod: String, _ v: String, _ region: String, _ g: String, _ ar: [String], _ st: [String: Int], _ r: Double, _ color: String, _ img: String) {
            var n = Note(id: NoteStore.newId(), drink: drink, date: NoteStore.today(), createdAt: Date().timeIntervalSince1970 * 1000)
            n.name = name; n.producer = prod; n.region = region; n.aromas = ar; n.structure = st; n.rating = r; n.color = color
            if drink == "whisky" { n.age = v; n.style = g } else { n.vintage = v; n.grape = g }
            if drink == "whisky" { n.tier = "mid"; n.refLow = 75; n.refHigh = 110 } else { n.tier = "mid"; n.refLow = 45; n.refHigh = 70 }
            n.notes = lib.entry(img).tagline ?? ""
            save(n, photo: Res.image("img/e/\(img).webp"))
        }
        mk("wine", "Château Exemple", "Château Exemple", "2016", "Saint-Julien", "Cabernet Sauvignon, Merlot", ["blackcurrant", "cedar", "tobacco", "vanilla"], ["sweetness": 1, "acidity": 4, "tannin": 4, "body": 4, "alcohol": 3, "finish": 4], 4.5, "garnet", "bordeaux")
        mk("whisky", "Kildalton Bay", "Kildalton", "10", "Islay", "Single Malt Scotch", ["peat_smoke", "sea_salt", "vanilla", "citrus"], ["sweetness": 2, "fruit": 2, "smoke": 5, "spice": 3, "body": 4, "finish": 4], 4, "gold", "islay")
        mk("white", "Sancerre Les Saules", "Domaine des Saules", "2022", "Sancerre", "Sauvignon Blanc", ["grapefruit", "lime", "grass", "wet_stone"], ["sweetness": 1, "acidity": 5, "body": 2, "fruit": 4, "alcohol": 3, "finish": 3], 4, "w_lemon", "loire")
    }
}

extension UIImage {
    /// 縮到最長邊 max（同時套用照片方向）
    func resized(_ max: CGFloat) -> UIImage {
        let k = min(1, max / Swift.max(size.width, size.height))
        let s = CGSize(width: (size.width * k).rounded(), height: (size.height * k).rounded())
        let f = UIGraphicsImageRendererFormat.default(); f.scale = 1
        return UIGraphicsImageRenderer(size: s, format: f).image { _ in draw(in: CGRect(origin: .zero, size: s)) }
    }
}
