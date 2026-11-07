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

                    ForEach(chat.msgs) { m in bubble(m, accent) }.padding(.horizontal, 16)

                    if chat.msgs.isEmpty {
                        FlowLayout(spacing: 8) {
                            ForEach(lib.list("ask_suggest"), id: \.self) { q in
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
                try await API.ask(history, context: app.askContext?.text ?? "") { s in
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
