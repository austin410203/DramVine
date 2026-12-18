// 呼叫 Cloudflare Worker（和網頁版同一個後端；Anthropic 金鑰只在伺服器）
import Foundation
import UIKit

private struct Wrap<U: Decodable>: Decodable { let ok: Bool; let data: U?; let error: String?; let detail: String? }

extension Notification.Name { static let dvPaywall = Notification.Name("dvPaywall") }

enum API {
    static let base = URL(string: "https://dramvine.austin410203.workers.dev")!
    static let uid: String = {
        if let u = UserDefaults.standard.string(forKey: "uid") { return u }
        let u = UUID().uuidString; UserDefaults.standard.set(u, forKey: "uid"); return u
    }()

    struct APIError: Error { let code: String }
    struct ScanResult: Decodable {
        var drink = "", name = "", producer = "", vintage = "", age = "", country = "", region = "", grape = "", style = "", cask = "", abv = ""
        var aromas: [String] = []
        var structure: [String: Int] = [:]
        var color = "", description = "", confidence = "", tier = "", official = ""
        var priceLow = 0, priceHigh = 0
        enum K: String, CodingKey { case drink, name, producer, vintage, age, country, region, grape, style, cask, abv, aromas, structure, color, description, confidence, tier, official; case priceLow = "price_low"; case priceHigh = "price_high" }
        init(from d: Decoder) throws {
            let c = try d.container(keyedBy: K.self)
            func s(_ k: K) -> String { (try? c.decode(String.self, forKey: k)) ?? "" }
            drink = s(.drink); name = s(.name); producer = s(.producer); vintage = s(.vintage); age = s(.age); country = s(.country)
            region = s(.region); grape = s(.grape); style = s(.style); cask = s(.cask); abv = s(.abv)
            aromas = (try? c.decode([String].self, forKey: .aromas)) ?? []
            structure = (try? c.decode([String: Int].self, forKey: .structure)) ?? [:]
            color = s(.color); description = s(.description); confidence = s(.confidence)
            tier = s(.tier); official = s(.official)
            priceLow = (try? c.decode(Int.self, forKey: .priceLow)) ?? 0; priceHigh = (try? c.decode(Int.self, forKey: .priceHigh)) ?? 0
        }
    }

    private static func request(_ path: String, _ body: [String: Any]?) -> URLRequest {
        var r = URLRequest(url: base.appendingPathComponent(path))
        r.timeoutInterval = 60
        r.setValue("application/json", forHTTPHeaderField: "content-type")
        r.setValue(uid, forHTTPHeaderField: "x-uid")
        r.setValue("DramVine-iOS/1.0", forHTTPHeaderField: "x-client")
        if let s = ProStore.jws { r.setValue(s, forHTTPHeaderField: "x-sub") }   // Pro：伺服器驗 Apple 簽章
        if let b = body { r.httpMethod = "POST"; r.httpBody = try? JSONSerialization.data(withJSONObject: b) }
        return r
    }

    private static func post<T: Decodable>(_ path: String, _ body: [String: Any], _ type: T.Type) async throws -> T {
        let d: Data
        do { d = try await URLSession.shared.data(for: request(path, body)).0 } catch { throw APIError(code: "network") }
        guard let w = try? JSONDecoder().decode(Wrap<T>.self, from: d) else {
            // detail 可能是數字
            if let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let e = o["error"] as? String { throw APIError(code: e + ((o["detail"]).map { "_\($0)" } ?? "")) }
            throw APIError(code: "bad_response")
        }
        if w.ok, let v = w.data { return v }
        throw APIError(code: (w.error ?? "upstream") + (w.detail.map { "_\($0)" } ?? ""))
    }

    static func scan(_ image: UIImage, drink: String) async throws -> ScanResult {
        guard let jpg = image.resized(1024).jpegData(compressionQuality: 0.8) else { throw APIError(code: "photo") }
        return try await post("api/scan", ["image": jpg.base64EncodedString(), "drink": drink, "lang": Lib.shared.lang], ScanResult.self)
    }

    static func write(_ note: [String: Any]) async throws -> String {
        struct T: Decodable { let text: String }
        return try await post("api/write", ["note": note, "lang": Lib.shared.lang], T.self).text
    }

    /// 侍酒師：串流文字，onText 收到累積到目前的全文
    static func ask(_ messages: [[String: String]], context: String, journal: String = "", onText: @escaping (String) -> Void) async throws {
        let r = request("api/ask", ["messages": messages, "context": context, "journal": journal, "lang": Lib.shared.lang])
        let res: (URLSession.AsyncBytes, URLResponse)
        do { res = try await URLSession.shared.bytes(for: r) } catch { throw APIError(code: "network") }
        let (bytes, resp) = res
        if let h = resp as? HTTPURLResponse, h.statusCode != 200 {
            var d = Data(); for try await b in bytes { d.append(b) }
            let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any]
            throw APIError(code: (o?["error"] as? String) ?? "http_\(h.statusCode)")
        }
        var data = Data(), last = Date.distantPast
        for try await b in bytes {
            data.append(b)
            if Date().timeIntervalSince(last) > 0.05 {
                last = Date()
                let s = clean(String(decoding: data, as: UTF8.self))
                await MainActor.run { onText(s) }
            }
        }
        let full = String(decoding: data, as: UTF8.self)
        await MainActor.run { onText(clean(full)) }
        if let m = full.range(of: #"\[\[error(:\w+)?\]\]\s*$"#, options: .regularExpression) {
            throw APIError(code: "upstream" + String(full[m]).replacingOccurrences(of: "[[error", with: "").replacingOccurrences(of: "]]", with: "").replacingOccurrences(of: ":", with: "_").trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
    private static func clean(_ s: String) -> String {
        s.replacingOccurrences(of: #"\n*\[\[(error[^\]]*|refusal)\]\]\s*$"#, with: "", options: .regularExpression)
    }

    struct Quota: Decodable { struct Left: Decodable { let scan: Int; let ask: Int; let write: Int? }; let ok: Bool; let ai: Bool?; let plan: String?; let pct: Int?; let left: Left? }
    static func quota() async -> Quota? {
        guard let (d, _) = try? await URLSession.shared.data(for: request("api/quota", nil)) else { return nil }
        return try? JSONDecoder().decode(Quota.self, from: d)
    }

    /// 錯誤回報（只送錯誤代碼與系統版本，不含照片或個人資料）
    static func report(_ wherePart: String, _ code: String) {
        print("DRAMVINE error", wherePart, code)
        let r = request("api/log", ["where": wherePart, "msg": code, "ua": "iOS \(UIDevice.current.systemVersion) app"])
        URLSession.shared.dataTask(with: r).resume()
    }

    static func errorText(_ e: Error) -> String {
        let code = (e as? APIError)?.code ?? e.localizedDescription
        if code.hasPrefix("quota") {
            if code.contains("cap_user") {   // 免費次數用完 → 開訂閱頁
                DispatchQueue.main.async { NotificationCenter.default.post(name: .dvPaywall, object: nil) }
                return Lib.shared.ui("ai_quota_upsell")
            }
            if code.contains("cap_pro_day") || code.contains("cap_ip") || code.contains("cap_global") { return Lib.shared.ui("ai_quota_day") }
            if code.contains("cap_pro") { return Lib.shared.ui("ai_quota_pro") }
            return Lib.shared.ui("ai_quota")
        }
        return "\(Lib.shared.ui("ai_error"))（\(code)）"
    }
}
