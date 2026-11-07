// AI 侍酒師：串流問答，可以帶入圖鑑條目或手帳記錄當作上下文；輸入框固定在底部
import SwiftUI

struct ChatMsg: Identifiable, Equatable { let id = UUID(); var role: String; var content: String; var failed = false }

final class ChatModel: ObservableObject {
    static let shared = ChatModel()
    @Published var msgs: [ChatMsg] = []
    @Published var busy = false
    var ctxKey: String?
}

struct AskView: View {
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @EnvironmentObject var store: NoteStore
    @AppStorage("useJournal") private var useJournal = true
    @ObservedObject private var chat = ChatModel.shared
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        let accent = Theme.accent(app.drink)
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    LargeTitle(kicker: "Sommelier", title: lib.ui("ask_title")) {
                        if !chat.msgs.isEmpty {
                            Button(lib.ui("ask_clear")) { chat.msgs = [] }.font(.system(size: 13.5, weight: .semibold)).padding(.horizontal, 12).padding(.vertical, 8).card(12)
                        }
                    }
                    HStack(spacing: 14) {
                        if let i = Res.image("img/sommelier.webp") {
                            Image(uiImage: i).resizable().scaledToFill().frame(width: 64, height: 64).clipShape(Circle())
                                .overlay(Circle().stroke(Theme.gold, lineWidth: 1.5))
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(lib.ui("ask_title")).font(.serif(17))
                            Text(lib.ui("ask_sub")).font(.system(size: 13)).foregroundStyle(Theme.ink2)
                        }
                        Spacer(minLength: 0)
                    }.padding(16).card().padding(.horizontal, 20)

                    if let c = app.askContext {
                        HStack {
                            Text(lib.ui("ask_context", ["name": c.name])).font(.system(size: 13)).lineLimit(1)
                            Spacer()
                            Button { app.askContext = nil } label: { Image(systemName: "xmark").font(.system(size: 12, weight: .bold)) }
                        }.padding(.horizontal, 12).padding(.vertical, 8).background(Theme.accentSoft(app.drink), in: RoundedRectangle(cornerRadius: 12)).padding(.horizontal, 20)
                    }

                    Toggle(isOn: $useJournal) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lib.ui("ask_use_journal")).font(.system(size: 14, weight: .bold))
                            Text(store.notes.isEmpty ? lib.ui("ask_journal_empty") : lib.ui("ask_journal_on", ["n": "\(store.notes.count)"]))
                                .font(.system(size: 12)).foregroundStyle(Theme.ink3)
                        }
                    }
                    .tint(accent).padding(.horizontal, 14).padding(.vertical, 10).card(14).padding(.horizontal, 20)

                    ForEach(chat.msgs) { m in bubble(m, accent) }.padding(.horizontal, 16)

                    if chat.msgs.isEmpty {
                        FlowLayout(spacing: 8) {
                            ForEach((useJournal && !store.notes.isEmpty ? lib.list("ask_suggest_journal") : []) + lib.list("ask_suggest"), id: \.self) { q in
                                Button { send(q) } label: {
                                    Text(q).font(.system(size: 13.5)).multilineTextAlignment(.leading).foregroundStyle(Theme.ink)
                                        .padding(.horizontal, 13).padding(.vertical, 9).card(14)
                                }.buttonStyle(.plain)
                            }
                        }.padding(.horizontal, 20)
                    }
                    Text(lib.ui("ask_disclaimer")).font(.system(size: 11)).foregroundStyle(Theme.ink3).frame(maxWidth: .infinity).padding(.top, 6)
                    Color.clear.frame(height: 1).id("bottom")
                }.padding(.bottom, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.paper)
            .onChange(of: chat.msgs) { _, _ in withAnimation { proxy.scrollTo("bottom", anchor: .bottom) } }
            .safeAreaInset(edge: .bottom) { composer(accent) }
        }
        .onAppear {
            if let c = app.askContext, c.key != chat.ctxKey { chat.msgs = []; chat.ctxKey = c.key }
        }
    }

    private func bubble(_ m: ChatMsg, _ accent: Color) -> some View {
        HStack {
            if m.role == "user" { Spacer(minLength: 50) }
            Group {
                if m.role == "user" {
                    Text(m.content).foregroundStyle(.white)
                } else if m.content.isEmpty {
                    ProgressView().padding(.horizontal, 6)
                } else {
                    Text(md(m.content)).foregroundStyle(m.failed ? Theme.ink3 : Theme.ink)
                }
            }
            .font(.system(size: 15)).lineSpacing(5).textSelection(.enabled)
            .padding(.horizontal, 14).padding(.vertical, 11)
            .background(m.role == "user" ? AnyShapeStyle(accent) : AnyShapeStyle(Theme.card), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(m.role == "user" ? .clear : Theme.line))
            if m.role != "user" { Spacer(minLength: 30) }
        }
    }

    /// 手帳摘要（只有文字，不含照片）：格式和網頁版 ask.js 的 journalSummary 相同
    static func journalSummary(_ notes: [Note]) -> String {
        guard !notes.isEmpty else { return "" }
        let lib = Lib.shared
        let list = Array(notes.sorted { $0.date > $1.date }.prefix(40))
        var lines: [String] = []
        for (i, n) in list.enumerated() {
            let kindName = n.drink == "whisky" ? "whisky" : n.drink == "white" ? "white wine" : "red wine"
            let what = [kindName, n.name, n.vintage.isEmpty ? (n.age.isEmpty ? "" : n.age + "y") : n.vintage].filter { !$0.isEmpty }.joined(separator: " ")
            let whereStr = [n.producer, n.region, n.country].filter { !$0.isEmpty }.joined(separator: ", ")
            let kind = [n.grape, n.style, n.cask].filter { !$0.isEmpty }.joined(separator: ", ")
            let st = n.structure.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: " ")
            var bits: [String] = [what]
            if !whereStr.isEmpty { bits.append("from \(whereStr)") }
            if !kind.isEmpty { bits.append(kind) }
            if !n.abv.isEmpty { bits.append(n.abv + "%") }
            bits.append(n.rating > 0 ? "rated \(n.rating)/5" : "not rated")
            if let a = n.again { bits.append("buy again: \(a)") }
            if !n.aromas.isEmpty { bits.append("aromas: " + n.aromas.map(lib.aroma).joined(separator: ", ")) }
            if !st.isEmpty { bits.append("structure (1-5): \(st)") }
            if !n.food.isEmpty { bits.append("with food: \(n.food)") }
            if !n.price.isEmpty { bits.append("price: \(n.price)") }
            if !n.date.isEmpty { bits.append("on \(n.date)") }
            if !n.notes.isEmpty { bits.append("notes: " + String(n.notes.replacingOccurrences(of: "\n", with: " ").prefix(160))) }
            lines.append("\(i + 1). " + bits.joined(separator: "; "))
        }
        let rated = notes.filter { $0.rating > 0 }
        let avg = rated.isEmpty ? "-" : String(format: "%.1f", rated.map(\.rating).reduce(0, +) / Double(rated.count))
        return "Tasting journal: \(notes.count) entries (showing \(list.count), newest first), average rating \(avg)/5.\n" + lines.joined(separator: "\n")
    }

    /// 極簡 Markdown：粗體、項目符號（AttributedString 只解析行內語法，保留換行）
    private func md(_ s: String) -> AttributedString {
        let lines = s.components(separatedBy: "\n").map { l -> String in
            let t = l.trimmingCharacters(in: .whitespaces)
            if t.hasPrefix("- ") || t.hasPrefix("* ") { return "• " + t.dropFirst(2) }
            if t.hasPrefix("#") { return t.drop(while: { $0 == "#" || $0 == " " }).description }
            return l
        }.joined(separator: "\n")
        return (try? AttributedString(markdown: lines, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(lines)
    }

    private func composer(_ accent: Color) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField(lib.ui("ask_ph"), text: $text, axis: .vertical).lineLimit(1...5).focused($focused)
                .font(.system(size: 15)).padding(.horizontal, 14).padding(.vertical, 11)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 22)).overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line))
                .onSubmit { send(text) }
            Button { send(text) } label: {
                Image(systemName: "paperplane.fill").font(.system(size: 17)).foregroundStyle(.white).frame(width: 44, height: 44)
                    .background(accent, in: Circle()).shadow(color: accent.opacity(0.4), radius: 8, y: 4)
            }.disabled(text.trimmingCharacters(in: .whitespaces).isEmpty || chat.busy).opacity(text.isEmpty || chat.busy ? 0.5 : 1)
        }
        .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 8)
        .background(LinearGradient(colors: [Theme.paper.opacity(0), Theme.paper], startPoint: .top, endPoint: .center))
    }

    private func send(_ raw: String) {
        let q = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, !chat.busy else { return }
        text = ""
        chat.msgs.append(ChatMsg(role: "user", content: q))
        let history = chat.msgs.filter { !$0.failed && !$0.content.isEmpty }.map { ["role": $0.role, "content": $0.content] }
        chat.msgs.append(ChatMsg(role: "assistant", content: ""))
        let idx = chat.msgs.count - 1
        chat.busy = true
        Task {
            do {
                try await API.ask(history, context: app.askContext?.text ?? "", journal: useJournal ? AskView.journalSummary(store.notes) : "") { s in
                    if idx < chat.msgs.count { chat.msgs[idx].content = s }
                }
                if idx < chat.msgs.count, chat.msgs[idx].content.isEmpty { throw API.APIError(code: "empty") }
            } catch {
                API.report("ask", (error as? API.APIError)?.code ?? "x")
                if idx < chat.msgs.count { chat.msgs[idx].content = API.errorText(error); chat.msgs[idx].failed = true }
            }
            chat.busy = false
        }
    }
}
