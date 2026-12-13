// 我的：Pro 訂閱卡片、語言、本月 AI 額度、匯出／匯入、關於與隱私
import SwiftUI
import UniformTypeIdentifiers

struct MeView: View {
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @EnvironmentObject var store: NoteStore
    @AppStorage("lang") private var langPref = "auto"
    @State private var quota = "…"
    @State private var pct: Int?
    @ObservedObject private var pro = ProStore.shared
    @State private var exportURL: URL?
    @State private var importing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                LargeTitle(kicker: "Settings", title: lib.ui("me_title")) { EmptyView() }
                ProCard(pct: pct)

                VStack(spacing: 0) {
                    HStack {
                        Text(lib.ui("me_lang"))
                        Spacer()
                        Picker("", selection: Binding(get: { langPref }, set: { v in langPref = v; lib.setLang(v) })) {
                            Text(lib.ui("me_lang_auto")).tag("auto")
                            ForEach(Lib.langs.indices, id: \.self) { i in Text(Lib.langs[i].1).tag(Lib.langs[i].0) }
                        }.labelsHidden()
                    }.padding(.horizontal, 16).padding(.vertical, 8)
                    Divider()
                    HStack { Text(lib.ui("me_ai_left")); Spacer(); Text(quota).foregroundStyle(Theme.ink3) }.padding(16)
                }.font(.system(size: 15)).card().padding(.horizontal, 20)

                VStack(spacing: 0) {
                    Button { exportURL = store.exportFile() } label: { row(lib.ui("me_export"), "square.and.arrow.up") }
                    Divider()
                    Button { importing = true } label: { row(lib.ui("me_import"), "square.and.arrow.down") }
                }.card().padding(.horizontal, 20)

                VStack(alignment: .leading, spacing: 10) {
                    Text(lib.ui("me_about")).font(.system(size: 12, weight: .bold))
                    Text(lib.ui("me_about_text"))
                    Text(lib.ui("me_privacy"))
                    Text(lib.ui("privacy_journal"))
                    HStack(spacing: 18) {
                        Link(lib.ui("me_privacy_link"), destination: URL(string: "https://dramvine.austin410203.workers.dev/legal/privacy#\(lib.lang)")!)
                        Link(lib.ui("me_support_link"), destination: URL(string: "https://dramvine.austin410203.workers.dev/legal/support#\(lib.lang)")!)
                        if Ads.shared.hasPrivacyOptions { Button(lib.ui("me_ad_privacy")) { Ads.shared.showPrivacyOptions() } }
                    }.font(.system(size: 13, weight: .semibold)).padding(.top, 2)
                }.font(.system(size: 12)).lineSpacing(4).foregroundStyle(Theme.ink3).padding(.horizontal, 24).padding(.top, 6)

                VStack(spacing: 6) {
                    WarnLine()
                    Text("Dram & Vine · v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0") · Empty Office").font(.system(size: 11)).foregroundStyle(Theme.ink3)
                }.frame(maxWidth: .infinity)
            }.padding(.bottom, TABBAR_CLEARANCE)
        }
        .background(Theme.paper)
        .task(id: pro.isPro) {
            if let q = await API.quota(), q.ok, q.ai == true {
                if q.plan == "pro", let p = q.pct { pct = p; quota = "\(p)%" }
                else if let l = q.left { pct = nil; quota = "📷 \(l.scan) · 💬 \(l.ask)" + (l.write.map { " · ✍️ \($0)" } ?? "") }
                else { quota = lib.ui("ai_demo") }
            } else { quota = lib.ui("ai_demo") }
        }
        .sheet(item: Binding(get: { exportURL.map { ShareItem(url: $0) } }, set: { if $0 == nil { exportURL = nil } })) { item in
            ShareSheet(items: [item.url])
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result {
                let n = store.importFile(url)
                app.show(n >= 0 ? lib.ui("me_imported", ["n": "\(n)"]) : lib.ui("ai_error"))
            }
        }
    }

    private func row(_ title: String, _ icon: String) -> some View {
        HStack { Text(title).foregroundStyle(Theme.ink); Spacer(); Image(systemName: icon).foregroundStyle(Theme.ink3) }
            .font(.system(size: 15)).padding(16).contentShape(Rectangle())
    }
}

struct ShareItem: Identifiable { let url: URL; var id: String { url.path } }

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
