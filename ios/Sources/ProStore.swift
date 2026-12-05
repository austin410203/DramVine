// 品飲手帳 Pro：年訂閱 NT$990／月訂閱 NT$120（StoreKit 2，同一個訂閱群組）。額度由伺服器控管：每次 AI 呼叫都在 x-sub 標頭附上目前有效的簽章交易（JWS），
// worker/appstore.js 驗證 Apple 憑證鏈後，依這個月實際的模型成本累計，上限 US$0.92（≈NT$30）／月（年訂閱也是每月）。
import SwiftUI
import StoreKit

@MainActor
final class ProStore: ObservableObject {
    static let shared = ProStore()
    static let yearlyId = "com.austin410203.dramvine.pro.yearly"
    static let monthlyId = "com.austin410203.dramvine.pro.monthly"
    static let productIds = [yearlyId, monthlyId]
    /// API 從背景執行緒讀，所以放在 UserDefaults（只有簽章交易字串，不是秘密）
    nonisolated static var jws: String? { UserDefaults.standard.string(forKey: "subJWS") }

    @Published var products: [String: Product] = [:]
    @Published var isPro = UserDefaults.standard.string(forKey: "subJWS") != nil
    @Published var expires: Date?
    @Published var busy = false
    private var updates: Task<Void, Never>?

    func start() {
        guard updates == nil else { return }
        updates = Task.detached {
            for await result in Transaction.updates {   // 續訂、退款、家長核准
                if case .verified(let tx) = result { await tx.finish() }
                await ProStore.shared.refresh()
            }
        }
        Task { await refresh(); await loadProduct() }
    }

    func refresh() async {
        var best: (String, Date)?
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, Self.productIds.contains(tx.productID), tx.revocationDate == nil,
               let exp = tx.expirationDate, exp > Date(), exp > (best?.1 ?? .distantPast) {
                best = (result.jwsRepresentation, exp)
            }
        }
        if let b = best { UserDefaults.standard.set(b.0, forKey: "subJWS") } else { UserDefaults.standard.removeObject(forKey: "subJWS") }
        isPro = best != nil
        expires = best?.1
    }

    func loadProduct() async {
        guard products.count < Self.productIds.count, let list = try? await Product.products(for: Self.productIds) else { return }
        products = Dictionary(list.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    }

    /// 年訂閱比 12 個月的月訂閱省多少（%）
    var yearlySave: Int? {
        guard let y = products[Self.yearlyId], let m = products[Self.monthlyId], m.price > 0 else { return nil }
        let r = NSDecimalNumber(decimal: y.price / (m.price * 12)).doubleValue
        return Int((1 - r) * 100)
    }

    enum Outcome { case purchased, pending, cancelled, failed }

    func purchase(_ id: String) async -> Outcome {
        busy = true; defer { busy = false }
        await loadProduct()
        guard let product = products[id] else { return .failed }
        do {
            switch try await product.purchase() {
            case .success(let v):
                guard case .verified(let tx) = v else { return .failed }
                await tx.finish(); await refresh()
                return .purchased
            case .userCancelled: return .cancelled
            case .pending: return .pending
            @unknown default: return .failed
            }
        } catch { return .failed }
    }

    func restore() async -> Bool {
        busy = true; defer { busy = false }
        try? await AppStore.sync()
        await refresh()
        return isPro
    }
}

/// 訂閱頁：價格與期間、內容、訂閱鈕、恢復購買、自動續訂說明、使用條款與隱私權政策（App Store 3.1.2 要求）
struct PaywallView: View {
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @ObservedObject private var pro = ProStore.shared
    @Environment(\.dismiss) private var dismiss
    var demoPrice: String? = nil   // 截圖用（模擬器拿不到 StoreKit 商品）：月訂閱價，年訂閱顯示 NT$990
    @State private var pick = ProStore.yearlyId

    /// 年訂閱換算每月（用商品自己的幣別格式）
    private var perMonth: String? {
        guard let y = pro.products[ProStore.yearlyId] else { return demoPrice != nil ? "NT$82.5" : nil }
        return (y.price / 12).formatted(y.priceFormatStyle)   // 不四捨五入到整數（$2.50 不能寫成 $2）
    }

    private func plan(_ id: String, title: String, price: String, note: String?, badge: String?) -> some View {
        let on = pick == id, gold = Color(hex: "#e8c890"), cream = Color(hex: "#f7e3bf")
        return Button { pick = id } label: {
            HStack(spacing: 12) {
                Image(systemName: on ? "largecircle.fill.circle" : "circle").font(.system(size: 20)).foregroundStyle(on ? gold : cream.opacity(0.5))
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(title).font(.system(size: 16, weight: .bold))
                        if let badge { Text(badge).font(.system(size: 11.5, weight: .bold)).foregroundStyle(Color(hex: "#2a1416")).padding(.horizontal, 8).padding(.vertical, 3).background(gold, in: Capsule()) }
                    }
                    if let note { Text(note).font(.system(size: 12.5)).foregroundStyle(Color(hex: "#d9c0a0")) }
                }
                Spacer()
                Text(price).font(.system(size: 16, weight: .bold, design: .serif))
            }
            .foregroundStyle(cream).padding(.horizontal, 16).padding(.vertical, 14)
            .background(Color.white.opacity(on ? 0.10 : 0.04), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(on ? gold : gold.opacity(0.25), lineWidth: on ? 2 : 1))
        }.buttonStyle(.plain)
    }

    var body: some View {
        let gold = Color(hex: "#e8c890"), cream = Color(hex: "#f7e3bf"), soft = Color(hex: "#d9c0a0")
        ScrollView {
            VStack(spacing: 18) {
                HStack { Spacer(); Button { dismiss() } label: { Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).foregroundStyle(soft).padding(10) } }
                if let i = Res.image("img/sommelier.webp") {
                    Image(uiImage: i).resizable().scaledToFill().frame(width: 112, height: 112).clipShape(Circle())
                        .overlay(Circle().stroke(gold, lineWidth: 2)).shadow(color: .black.opacity(0.4), radius: 14, y: 8)
                }
                VStack(spacing: 6) {
                    Text(lib.ui("pro_title")).font(.serif(28)).foregroundStyle(cream)
                    Text(lib.ui("pro_sub")).font(.system(size: 15)).foregroundStyle(soft)
                }
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(["pro_b1", "pro_b2", "pro_b3"], id: \.self) { k in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(gold).font(.system(size: 17))
                            Text(lib.ui(k)).font(.system(size: 15)).foregroundStyle(cream).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    Text(lib.ui("pro_free_line")).font(.system(size: 12.5)).foregroundStyle(soft.opacity(0.8)).padding(.top, 2)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18)).overlay(RoundedRectangle(cornerRadius: 18).stroke(gold.opacity(0.35)))

                if demoPrice != nil || !pro.products.isEmpty {
                    VStack(spacing: 10) {
                        plan(ProStore.yearlyId, title: lib.ui("pro_yearly"),
                             price: lib.ui("pro_price_year", ["price": pro.products[ProStore.yearlyId]?.displayPrice ?? "NT$990"]),
                             note: perMonth.map { lib.ui("pro_per_month", ["price": $0]) },
                             badge: (pro.yearlySave ?? (demoPrice != nil ? 31 : nil)).map { lib.ui("pro_save", ["pct": "\($0)"]) })
                        plan(ProStore.monthlyId, title: lib.ui("pro_monthly"),
                             price: lib.ui("pro_price", ["price": pro.products[ProStore.monthlyId]?.displayPrice ?? demoPrice ?? ""]), note: nil, badge: nil)
                    }
                } else {
                    ProgressView().tint(cream)
                }
                Button {
                    Task {
                        switch await pro.purchase(pick) {
                        case .purchased: app.show(lib.ui("pro_thanks")); dismiss()
                        case .pending: app.show(lib.ui("pro_pending"))
                        case .failed: app.show(lib.ui("pro_failed"))
                        case .cancelled: break
                        }
                    }
                } label: {
                    Text(lib.ui("pro_subscribe")).font(.system(size: 17, weight: .bold)).foregroundStyle(Color(hex: "#2a1416"))
                        .frame(maxWidth: .infinity).padding(.vertical, 16).background(gold, in: Capsule())
                }
                .disabled(pro.busy || (pro.products[pick] == nil && demoPrice == nil)).opacity(pro.busy ? 0.6 : 1)
                Button(lib.ui("pro_restore")) {
                    Task { app.show(await pro.restore() ? lib.ui("pro_restored") : lib.ui("pro_none")); if pro.isPro { dismiss() } }
                }.font(.system(size: 14, weight: .semibold)).foregroundStyle(gold).disabled(pro.busy)

                Text(lib.ui("pro_legal")).font(.system(size: 11.5)).foregroundStyle(soft.opacity(0.8)).multilineTextAlignment(.center).lineSpacing(3)
                HStack(spacing: 18) {
                    Link(lib.ui("pro_terms"), destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                    Link(lib.ui("me_privacy_link"), destination: URL(string: "https://dramvine.austin410203.workers.dev/legal/privacy#\(lib.lang)")!)
                }.font(.system(size: 12.5, weight: .semibold)).foregroundStyle(gold)
            }
            .padding(.horizontal, 24).padding(.bottom, 30)
        }
        .background(RadialGradient(colors: [Color(hex: "#5a2a2f"), Color(hex: "#2a1416"), Color(hex: "#1a0d0e")], center: .top, startRadius: 0, endRadius: 700).ignoresSafeArea())
        .task { await pro.loadProduct() }
    }
}

/// 我的頁面的 Pro 卡片：未訂閱 → 開訂閱頁；已訂閱 → 本期剩餘額度、管理訂閱
struct ProCard: View {
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @ObservedObject private var pro = ProStore.shared
    var pct: Int?
    @State private var manage = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(lib.ui("pro_title")).font(.serif(20))
            if pro.isPro {
                Text(lib.ui("pro_active") + (pct.map { " · " + lib.ui("pro_left", ["pct": "\($0)"]) } ?? "")).font(.system(size: 13.5)).foregroundStyle(Color(hex: "#d9c0a0"))
                Button(lib.ui("pro_manage")) { manage = true }.font(.system(size: 13, weight: .bold)).foregroundStyle(Color(hex: "#e8c890")).padding(.top, 2)
            } else {
                Text(lib.ui("pro_card_desc")).font(.system(size: 13.5)).foregroundStyle(Color(hex: "#d9c0a0"))
                Button { app.paywall = true } label: {
                    Text(lib.ui("pro_upgrade")).font(.system(size: 14, weight: .bold)).foregroundStyle(Color(hex: "#2a1416"))
                        .padding(.horizontal, 18).padding(.vertical, 9).background(Color(hex: "#e8c890"), in: Capsule())
                }.padding(.top, 4)
            }
        }
        .foregroundStyle(Color(hex: "#f7e3bf")).padding(18).frame(maxWidth: .infinity, alignment: .leading)
        .background(RadialGradient(colors: [Color(hex: "#5a2a2f"), Color(hex: "#2a1416"), Color(hex: "#1a0d0e")], center: .topLeading, startRadius: 0, endRadius: 420), in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.25), radius: 16, y: 10)
        .padding(.horizontal, 20)
        .manageSubscriptionsSheet(isPresented: $manage)
        .onChange(of: manage) { _, open in if !open { Task { await pro.refresh() } } }
    }
}
