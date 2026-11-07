// 我的：Pro（即將推出）、語言、今日 AI 次數、匯出／匯入、關於與隱私
import SwiftUI
import UniformTypeIdentifiers

struct MeView: View {
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @EnvironmentObject var store: NoteStore
    @AppStorage("lang") private var langPref = "auto"
    @State private var quota = "…"
    @State private var exportURL: URL?
    @State private var importing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                LargeTitle(kicker: "Settings", title: lib.ui("me_title")) { EmptyView() }
                VStack(alignment: .leading, spacing: 8) {
                    Text(lib.ui("me_pro")).font(.serif(20))
                    Text(lib.ui("me_pro_desc")).font(.system(size: 13)).lineSpacing(4).foregroundStyle(Color(hex: "#d9c0a0"))
                    Text(lib.ui("me_pro_soon")).font(.system(size: 11)).tracking(1.5).padding(.horizontal, 10).padding(.vertical, 5)
                        .overlay(Capsule().stroke(Color(hex: "#a07c4e"))).foregroundStyle(Color(hex: "#e8c890")).padding(.top, 4)
                }
                .foregroundStyle(Color(hex: "#f7e3bf")).padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(RadialGradient(colors: [Color(hex: "#5a2a2f"), Color(hex: "#2a1416"), Color(hex: "#1a0d0e")], center: .topLeading, startRadius: 0, endRadius: 420), in: RoundedRectangle(cornerRadius: 20))
                .shadow(color: .black.opacity(0.25), radius: 16, y: 10)
                .padding(.horizontal, 20)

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
                }.font(.system(size: 12)).lineSpacing(4).foregroundStyle(Theme.ink3).padding(.horizontal, 24).padding(.top, 6)

                VStack(spacing: 6) {
                    WarnLine()
                    Text("Dram & Vine · v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0") · Empty Office").font(.system(size: 11)).foregroundStyle(Theme.ink3)
                }.frame(maxWidth: .infinity)
            }.padding(.bottom, TABBAR_CLEARANCE)
        }
        .background(Theme.paper)
        .task {
            if let q = await API.quota(), q.ok, q.ai == true, let l = q.left { quota = "📷 \(l.scan) · 💬 \(l.ask)" } else { quota = lib.ui("ai_demo") }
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
