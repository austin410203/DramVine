// 免費版廣告（2026-12-14 老闆要求；做法沿用名片灣 Cardbay）：
// Google AdMob 錨定自動調整橫幅，只放在「圖鑑」「手帳」兩個分頁的分頁列上方。記錄、侍酒師、我的、訂閱頁、條目內頁捲到底都不會被擋（safeAreaInset）。
// Pro 訂閱者沒有廣告。不跳 Apple 的「允許追蹤」視窗、不讀 IDFA；歐盟／英國等地區先跑 Google 同意訊息（UMP），「我的」頁有「廣告隱私選項」。
// TestFlight／除錯版一律用 Google 測試廣告；正式版的單元在 Info.plist DVAdBannerID（project.yml 的 DV_ADMOB_BANNER），空的就不放廣告。
// 啟動參數 --noads：商店截圖不放廣告。
import SwiftUI
import GoogleMobileAds
import UserMessagingPlatform

@MainActor @Observable
final class Ads {
    static let shared = Ads()
    enum Phase: Equatable { case idle, starting, ready, off(String) }
    private(set) var phase: Phase = .idle
    var bannerStatus = "-"
    var ready: Bool { phase == .ready }

    static let disabledByArg = ProcessInfo.processInfo.arguments.contains("--noads")
    static let testBanner = "ca-app-pub-3940256099942544/2435281174"
    static var testBuild: Bool {
        #if DEBUG
        return true
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }
    static var bannerID: String? {
        if disabledByArg { return nil }
        if testBuild { return testBanner }
        let s = (Bundle.main.object(forInfoDictionaryKey: "DVAdBannerID") as? String ?? "").trimmingCharacters(in: .whitespaces)
        return s.hasPrefix("ca-app-pub-") ? s : nil
    }

    /// 同意訊息 → 啟動 SDK，只跑一次
    func start() {
        guard !ProStore.shared.isPro else { return }
        guard Ads.bannerID != nil else { phase = .off("no banner id"); return }
        switch phase { case .starting, .ready: return; default: break }
        phase = .starting
        UMPConsentInformation.sharedInstance.requestConsentInfoUpdate(with: UMPRequestParameters()) { error in
            Task { @MainActor in
                if let error { self.finish(consentError: error.localizedDescription); return }
                guard let vc = Ads.topViewController() else { self.finish(consentError: nil); return }
                UMPConsentForm.loadAndPresentIfRequired(from: vc) { err in
                    Task { @MainActor in self.finish(consentError: err?.localizedDescription) }
                }
            }
        }
    }

    private func finish(consentError: String?) {
        let info = UMPConsentInformation.sharedInstance
        // 不需要同意的地區（台灣等）就算同意訊息拿不到也照常放廣告；需要同意但還沒同意就不放
        let allowed = info.canRequestAds || (consentError != nil && info.consentStatus != .required && info.consentStatus != .obtained)
        guard allowed else { phase = .off("consent \(info.consentStatus.rawValue) \(consentError ?? "")"); return }
        GADMobileAds.sharedInstance().start(completionHandler: nil)
        phase = .ready
    }

    /// 「我的」頁的「廣告隱私選項」：只在需要的地區顯示
    var hasPrivacyOptions: Bool { ready && UMPConsentInformation.sharedInstance.privacyOptionsRequirementStatus == .required }
    func showPrivacyOptions() {
        guard let vc = Ads.topViewController() else { return }
        UMPConsentForm.presentPrivacyOptionsForm(from: vc) { _ in }
    }

    static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var vc = scene?.windows.first(where: \.isKeyWindow)?.rootViewController ?? scene?.windows.first?.rootViewController
        while let p = vc?.presentedViewController { vc = p }
        return vc
    }
}

/// 分頁列上方的廣告列：橫幅＋右上角小小的「移除廣告」（開訂閱頁）
struct AdBannerSlot: View {
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @ObservedObject private var pro = ProStore.shared
    @State private var ads = Ads.shared
    @State private var loaded = false
    @State private var failed = false
    /// 先保留橫幅的實際高度：高度 0 時 Google 會拒絕載入
    @State private var height: CGFloat = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 390).size.height

    var body: some View {
        // 外層一定要有實體畫面：if 為 false 時空的 Group 不會觸發 onAppear，廣告就永遠不會啟動（名片灣 build 7/8 的坑）
        VStack(spacing: 0) {
            Color.clear.frame(height: 0)
            if !pro.isPro && ads.ready {
                GeometryReader { g in
                    BannerView(width: g.size.width, loaded: $loaded, failed: $failed, height: $height)
                }
                .accessibilityIdentifier("adBanner")
                .frame(height: failed ? 0 : height)
                .overlay(alignment: .topTrailing) {
                    if loaded {
                        Button { app.paywall = true } label: {
                            Text(lib.ui("ad_remove")).font(.system(size: 11, weight: .semibold)).foregroundStyle(Color(hex: "#2a1416"))
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(Color(hex: "#e8c890"), in: Capsule())
                        }
                        .buttonStyle(.plain).offset(y: -17)
                    }
                }
                .padding(.top, failed ? 0 : 18)
            }
        }
        .onAppear { Ads.shared.start() }
        .onChange(of: pro.isPro) { _, v in if !v { Ads.shared.start() } }
    }
}

private struct BannerView: UIViewRepresentable {
    let width: CGFloat
    @Binding var loaded: Bool
    @Binding var failed: Bool
    @Binding var height: CGFloat

    func makeCoordinator() -> Coordinator { Coordinator(loaded: $loaded, failed: $failed, height: $height) }

    func makeUIView(context: Context) -> GADBannerView {
        let v = GADBannerView(adSize: GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(max(width, 320)))
        v.adUnitID = Ads.bannerID
        v.delegate = context.coordinator
        v.rootViewController = Ads.topViewController()
        v.load(GADRequest())
        context.coordinator.width = width
        return v
    }

    func updateUIView(_ v: GADBannerView, context: Context) {
        guard width > 0, abs(context.coordinator.width - width) > 1 else { return }
        context.coordinator.width = width
        v.adSize = GADCurrentOrientationAnchoredAdaptiveBannerAdSizeWithWidth(width)
        v.load(GADRequest())
    }

    final class Coordinator: NSObject, GADBannerViewDelegate {
        var loaded: Binding<Bool>
        var failed: Binding<Bool>
        var height: Binding<CGFloat>
        var width: CGFloat = 0
        init(loaded: Binding<Bool>, failed: Binding<Bool>, height: Binding<CGFloat>) { self.loaded = loaded; self.failed = failed; self.height = height }
        func bannerViewDidReceiveAd(_ bannerView: GADBannerView) {
            MainActor.assumeIsolated { Ads.shared.bannerStatus = "loaded" }
            height.wrappedValue = max(32, bannerView.adSize.size.height)
            loaded.wrappedValue = true
            failed.wrappedValue = false
        }
        func bannerView(_ bannerView: GADBannerView, didFailToReceiveAdWithError error: Error) {
            let msg = error.localizedDescription
            MainActor.assumeIsolated { Ads.shared.bannerStatus = "failed: \(msg)" }
            loaded.wrappedValue = false
            failed.wrappedValue = true
        }
    }
}
