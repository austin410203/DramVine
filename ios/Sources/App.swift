// 品飲手帳 Dram & Vine — iOS 原生版（SwiftUI）
// 啟動參數（CI 截圖用）：--ageok 略過年齡確認、--demo 放示範記錄、--lang xx、--tab journal|ask|me、--entry <id>、--record <drink>、--note、--recordnote（編輯第一筆記錄）、--demochat（示範對話）
import SwiftUI

@main
struct DramVineApp: App {
    @StateObject private var lib = Lib.shared
    @StateObject private var store = NoteStore.shared
    @StateObject private var app = AppState()

    init() {
        let a = ProcessInfo.processInfo.arguments
        func arg(_ k: String) -> String? { a.firstIndex(of: k).flatMap { $0 + 1 < a.count ? a[$0 + 1] : nil } }
        if let l = arg("--lang") { Lib.shared.setLang(l) }
        if a.contains("--ageok") { UserDefaults.standard.set(true, forKey: "ageOK") }
        if a.contains("--resetage") { UserDefaults.standard.set(false, forKey: "ageOK") }
        if a.contains("--demo") { NoteStore.shared.seedDemo() }
        if a.contains("--paywall") { AppState.demoPrice = "NT$120" }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(lib)
                .environmentObject(store)
                .environmentObject(app)
                .tint(Theme.accent(app.drink))
                .onAppear(perform: applyLaunchArgs)
                .onAppear { ProStore.shared.start() }
        }
    }

    private func applyLaunchArgs() {
        let a = ProcessInfo.processInfo.arguments
        func arg(_ k: String) -> String? { a.firstIndex(of: k).flatMap { $0 + 1 < a.count ? a[$0 + 1] : nil } }
        if let d = arg("--drink") { app.drink = d }
        switch arg("--tab") { case "journal": app.tab = .journal; case "ask": app.tab = .ask; case "me": app.tab = .me; default: break }
        if let e = arg("--entry") { app.tab = .explore; app.pendingEntry = e }
        if let d = arg("--record") { app.record = .init(noteId: nil, from: nil, drink: d) }
        let pick = store.notes.indices.contains(Int(arg("--pick") ?? "") ?? -1) ? store.notes[Int(arg("--pick")!)!] : store.notes.first   // --pick N：第 N 筆
        if a.contains("--note"), let n = pick { app.tab = .journal; app.journalPath.append(Route.note(n.id)) }
        if a.contains("--recordnote"), let n = pick { app.record = .init(noteId: n.id, from: nil, drink: n.drink) }
        if a.contains("--paywall") { app.paywall = true }
        if a.contains("--demochat") {   // 商店截圖：示範對話（ui.demo_chat）
            app.tab = .ask
            let c = lib.list("demo_chat")
            ChatModel.shared.msgs = c.enumerated().map { ChatMsg(role: $0.offset % 2 == 0 ? "user" : "assistant", content: $0.element) }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @AppStorage("ageOK") private var ageOK = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.paper.ignoresSafeArea()
            Group {
                switch app.tab {
                case .explore: ExploreView()
                case .journal: JournalView()
                case .ask: AskView()
                case .me: MeView()
                }
            }
            .safeAreaInset(edge: .bottom) {   // 分頁列（含凸出的記錄鈕）的高度＋間距；免費版在圖鑑／手帳分頁列上方多一條廣告
                VStack(spacing: 0) {
                    if app.tab == .explore || app.tab == .journal { AdBannerSlot().padding(.bottom, 4) }
                    Color.clear.frame(height: 88)
                }
            }
            TabBar()
            if let t = app.toast {
                Text(t).font(.system(size: 13.5)).foregroundStyle(Color(hex: "#fff4e6"))
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Color(hex: "#1c1210").opacity(0.92), in: Capsule())
                    .padding(.bottom, 100).transition(.opacity).zIndex(5)
            }
            if !ageOK { AgeGate { ageOK = true }.transition(.opacity).zIndex(10) }
        }
        .animation(.easeInOut(duration: 0.25), value: app.toast)
        .animation(.easeInOut(duration: 0.3), value: ageOK)
        .sheet(item: $app.record) { req in RecordView(req: req) }
        .sheet(isPresented: $app.paywall) { PaywallView(demoPrice: AppState.demoPrice) }
        .onReceive(NotificationCenter.default.publisher(for: .dvPaywall)) { _ in if app.record == nil, !ProStore.shared.isPro { app.paywall = true } }
        .id(lib.lang)   // 換語言時整個重畫
    }
}

struct TabBar: View {
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    var body: some View {
        let accent = Theme.accent(app.drink)
        HStack(spacing: 0) {
            item(.explore, "book.closed", "tab_explore")
            item(.journal, "text.book.closed", "tab_journal")
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                app.record = .init(noteId: nil, from: nil, drink: app.drink)
            } label: {
                VStack(spacing: 3) {
                    ZStack {
                        Circle().fill(RadialGradient(colors: [accent.opacity(0.85), accent], center: .topLeading, startRadius: 2, endRadius: 50))
                            .frame(width: 54, height: 54)
                            .shadow(color: accent.opacity(0.45), radius: 10, y: 6)
                            .overlay(Circle().stroke(Theme.paper, lineWidth: 5))
                        Image(systemName: "plus").font(.system(size: 24, weight: .semibold)).foregroundStyle(.white)
                    }.offset(y: -18).padding(.bottom, -18)
                    Text(lib.ui("tab_add")).font(.system(size: 10.5, weight: .semibold)).foregroundStyle(Theme.ink3)
                }.frame(maxWidth: .infinity)
            }.buttonStyle(.plain)
            item(.ask, "wineglass", "tab_ask")
            item(.me, "person", "tab_me")
        }
        .padding(.vertical, 8)
        // 底板與框線都畫在按鈕「後面」：凸出的「記錄」按鈕不會被框線切過
        .background {
            RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Theme.line, lineWidth: 1))
                .shadow(color: .black.opacity(0.15), radius: 14, y: 8)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
    }
    private func item(_ t: AppState.Tab, _ icon: String, _ key: String) -> some View {
        let on = app.tab == t
        return Button { app.tab = t } label: {
            VStack(spacing: 3) {
                Image(systemName: on ? icon + ".fill" : icon).font(.system(size: 20))
                Text(lib.ui(key)).font(.system(size: 10.5, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(on ? Theme.accent(app.drink) : Theme.ink3)
            .frame(maxWidth: .infinity)
        }.buttonStyle(.plain)
    }
}

struct AgeGate: View {
    let onYes: () -> Void
    @State private var blocked = false
    var body: some View {
        let lib = Lib.shared
        ZStack {
            RadialGradient(colors: [Color(hex: "#5b1d29"), Color(hex: "#24100f"), Color(hex: "#140a09")], center: .top, startRadius: 10, endRadius: 700).ignoresSafeArea()
            VStack(spacing: 0) {
                if let i = Res.image("img/sommelier.webp") {
                    Image(uiImage: i).resizable().scaledToFill().frame(width: 124, height: 124).clipShape(Circle())
                        .overlay(Circle().stroke(Color(hex: "#b8935a"), lineWidth: 3)).shadow(color: .black.opacity(0.45), radius: 18, y: 10)
                        .padding(.bottom, 18)
                }
                Text(lib.ui("appName")).font(.serif(34)).foregroundStyle(Color(hex: "#f6e7d2"))
                Text("Dram & Vine").font(.system(size: 22, weight: .semibold, design: .serif).italic()).foregroundStyle(Color(hex: "#e2bd84"))
                Text(lib.ui("tagline")).font(.serif(15, .semibold)).tracking(2).foregroundStyle(Color(hex: "#f1d9ae")).padding(.top, 10)
                Text(lib.ui("age_title")).font(.serif(19)).foregroundStyle(Color(hex: "#f6e7d2")).padding(.top, 34)
                Text(blocked ? lib.ui("age_blocked") : lib.ui("age_sub")).font(.system(size: 13.5)).foregroundStyle(Color(hex: "#cdb39c"))
                    .multilineTextAlignment(.center).padding(.top, 8).padding(.bottom, 22).padding(.horizontal, 30)
                Button(action: onYes) {
                    Text(lib.ui("age_yes")).font(.system(size: 15, weight: .bold)).frame(maxWidth: 300).padding(.vertical, 15)
                        .background(Color(hex: "#e7c48a"), in: RoundedRectangle(cornerRadius: 14)).foregroundStyle(Color(hex: "#2a1416"))
                }
                Button { blocked = true } label: {
                    Text(lib.ui("age_no")).font(.system(size: 15, weight: .bold)).frame(maxWidth: 300).padding(.vertical, 15)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: "#5a3a34"))).foregroundStyle(Color(hex: "#cdb39c"))
                }.padding(.top, 8)
                Text(lib.ui("warn")).font(.system(size: 11)).foregroundStyle(Color(hex: "#a08672")).padding(.top, 28)
            }.padding(.horizontal, 24)
        }
    }
}
