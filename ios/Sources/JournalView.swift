// 手帳：統計、搜尋、篩選、排序、兩欄卡片；記錄詳細頁（雷達圖、香氣、筆記、情境）
import SwiftUI

struct JournalView: View {
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @EnvironmentObject var store: NoteStore
    @State private var filter = "all"
    @State private var sort = "recent"
    @State private var query = ""

    var body: some View {
        NavigationStack(path: $app.journalPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    LargeTitle(kicker: "Tasting Journal", title: lib.ui("journal_title")) { EmptyView() }
                    if store.notes.isEmpty { empty } else { content }
                    WarnLine()
                }.padding(.bottom, TABBAR_CLEARANCE)
            }
            .background(Theme.paper)
            .navigationDestination(for: Route.self) { r in
                switch r {
                case .entry(let id): EntryView(id: id)
                case .note(let id): NoteDetailView(id: id)
                }
            }
        }
    }

    private var list: [Note] {
        var l = store.notes.filter { filter == "all" || $0.drink == filter }
        let q = query.lowercased().trimmingCharacters(in: .whitespaces)
        if !q.isEmpty {
            l = l.filter { n in ([n.name, n.producer, n.region, n.grape, n.style, n.notes] + n.aromas.map(lib.aroma)).joined(separator: " ").lowercased().contains(q) }
        }
        return sort == "rating" ? l.sorted { $0.rating > $1.rating } : l.sorted { ($0.date, $0.createdAt) > ($1.date, $1.createdAt) }
    }

    private var content: some View {
        let notes = store.notes
        let rated = notes.filter { $0.rating > 0 }
        let avg = rated.isEmpty ? "–" : String(format: "%.1f", rated.map(\.rating).reduce(0, +) / Double(rated.count))
        var freq: [String: Int] = [:]
        notes.forEach { $0.aromas.forEach { freq[$0, default: 0] += 1 } }
        let top = freq.max { $0.value < $1.value }?.key
        let accent = Theme.accent(app.drink)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                stat("\(notes.count)", lib.ui("stat_count"), unit: lib.ui("cups"))
                Divider().frame(height: 36)
                stat(avg, lib.ui("stat_avg"))
                Divider().frame(height: 36)
                stat(top.map(lib.aroma) ?? "–", lib.ui("stat_top"), small: true)
            }.padding(.vertical, 14).card().padding(.horizontal, 20).padding(.top, 14)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.ink3)
                TextField(lib.ui("search"), text: $query)
            }
            .padding(.horizontal, 14).padding(.vertical, 11)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
            .padding(.horizontal, 20).padding(.top, 14)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    Seg(items: [("all", lib.ui("filter_all"))] + DRINKS.map { ($0, lib.ui($0)) }, value: $filter, accent: accent, small: true)
                    Seg(items: [("recent", lib.ui("sort_recent")), ("rating", lib.ui("sort_rating"))], value: $sort, accent: accent, small: true)
                }.padding(.horizontal, 20)
            }.padding(.top, 14)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(list) { n in
                    NavigationLink(value: Route.note(n.id)) { NoteCard(note: n) }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 20).padding(.top, 14)
        }
    }

    private func stat(_ v: String, _ k: String, unit: String? = nil, small: Bool = false) -> some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(v).font(small ? .serif(16) : .system(size: 24, weight: .bold, design: .serif)).lineLimit(1).minimumScaleFactor(0.6)
                if let u = unit { Text(u).font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.ink3) }
            }
            Text(k).font(.system(size: 11.5)).foregroundStyle(Theme.ink3)
        }.frame(maxWidth: .infinity)
    }

    private var empty: some View {
        VStack(spacing: 8) {
            if let i = Res.image("img/empty.webp") {
                Image(uiImage: i).resizable().scaledToFill().frame(width: 240, height: 160).clipShape(RoundedRectangle(cornerRadius: 24))
            }
            Text(lib.ui("journal_empty_title")).font(.serif(20)).padding(.top, 10)
            Text(lib.ui("journal_empty_sub")).font(.system(size: 15)).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
            Button { app.record = .init(noteId: nil, from: nil, drink: app.drink) } label: {
                Label(lib.ui("journal_empty_cta"), systemImage: "camera").font(.system(size: 15, weight: .bold)).padding(.horizontal, 22).padding(.vertical, 14)
                    .background(Theme.accent(app.drink), in: RoundedRectangle(cornerRadius: 14)).foregroundStyle(.white)
            }.padding(.top, 12)
        }.frame(maxWidth: .infinity).padding(30)
    }
}

struct NoteCard: View {
    let note: Note
    @EnvironmentObject var store: NoteStore
    var body: some View {
        let lib = Lib.shared
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Pic(image: store.thumb(note.id), drink: note.drink, label: note.name)
            }
            .aspectRatio(1, contentMode: .fit)
            .clipped()
            .overlay(alignment: .topLeading) {
                Text(lib.ui(note.drink)).font(.system(size: 10.5, weight: .bold)).padding(.horizontal, 8).padding(.vertical, 4)
                    .background(.ultraThinMaterial, in: Capsule()).padding(8)
            }
            .overlay(alignment: .bottomTrailing) {
                if note.rating > 0 {
                    Text("★ \(String(format: "%.1f", note.rating))").font(.system(size: 13, weight: .bold)).foregroundStyle(Color(hex: "#ffd98a"))
                        .padding(.horizontal, 8).padding(.vertical, 5).background(Color.black.opacity(0.55), in: Capsule()).padding(8)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(note.name.isEmpty ? lib.ui("unknown") : note.name).font(.serif(14.5)).foregroundStyle(Theme.ink).lineLimit(2, reservesSpace: true)
                HStack {
                    Text(lib.fmtDate(note.date))
                    Spacer()
                    Text(note.drink == "whisky" ? (note.age.isEmpty ? "" : "\(note.age)Y") : note.vintage)
                }.font(.system(size: 11.5)).foregroundStyle(Theme.ink3)
            }.padding(.horizontal, 12).padding(.vertical, 10)
        }.card()
    }
}

// ───────────────────────── 記錄詳細頁 ─────────────────────────
struct NoteDetailView: View {
    let id: String
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @EnvironmentObject var store: NoteStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    var body: some View {
        if let n = store.note(id) { detail(n) } else { Color.clear.onAppear { dismiss() } }
    }

    private func detail(_ n: Note) -> some View {
        let d = n.drink, accent = Theme.accent(d), keys = lib.content.structure[d] ?? []
        let color = lib.content.colors[d]?.first { $0.id == n.color }
        let w = d == "whisky"
        let tierText: String = n.tier == nil ? "" : lib.ui("tier_\(n.tier!)")
        let refText: String = n.refLow == nil ? "" : lib.priceRange(n.refLow!, n.refHigh)
        let grade: [(String, String)] = [(lib.ui("f_tier"), tierText), (lib.ui("f_official"), n.official), (lib.ui("f_ref"), refText)]
        let base: [(String, String)] = [
            (lib.ui("f_producer"), n.producer), (lib.ui(w ? "f_age" : "f_vintage"), w ? n.age : n.vintage),
            (lib.ui("f_region"), [n.region, n.country].filter { !$0.isEmpty }.joined(separator: ", ")),
            (lib.ui(w ? "f_style" : "f_grape"), w ? n.style : n.grape), (lib.ui("f_cask"), w ? n.cask : ""),
            (lib.ui("f_abv"), n.abv.isEmpty ? "" : n.abv + "%"), (lib.ui("f_price"), n.price),
            (lib.ui("f_serve"), w && n.serve != nil ? lib.ui("serve_\(n.serve!)") : ""),
        ]
        let meta: [(String, String)] = (base + grade).filter { !$0.1.isEmpty }
        let ctx: [(String, String)] = [("mappin.and.ellipse", n.place), ("person.2", n.with), ("fork.knife", n.food)].filter { !$0.1.isEmpty }
        return ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottom) {
                    Pic(image: store.photo(n.id), drink: d, label: n.name)
                    LinearGradient(colors: [.clear, Theme.paper], startPoint: .center, endPoint: .bottom)
                }.frame(height: 340).clipped()
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(lib.ui(d)) · \(lib.fmtDate(n.date))").font(.system(size: 11.5, weight: .bold)).foregroundStyle(accent)
                        .padding(.horizontal, 10).padding(.vertical, 5).background(Theme.accentSoft(d), in: Capsule())
                    Text(n.name.isEmpty ? lib.ui("unknown") : n.name).font(.serif(28))
                    HStack(spacing: 10) {
                        Stars(value: n.rating)
                        Text(n.rating > 0 ? String(format: "%.1f", n.rating) : lib.ui("rating_none")).font(.system(size: 18, weight: .bold, design: .serif))
                        if let a = n.again {
                            Text("\(lib.ui("f_again")) \(lib.ui("again_\(a)"))").font(.system(size: 12)).padding(.horizontal, 9).padding(.vertical, 3).card(10)
                        }
                    }
                }.padding(.horizontal, 22).offset(y: -40).padding(.bottom, -40)

                if !meta.isEmpty {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(meta.indices, id: \.self) { i in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(meta[i].0).font(.system(size: 11.5)).foregroundStyle(Theme.ink3)
                                Text(meta[i].1).font(.serif(15)).lineLimit(3)
                            }.padding(12).frame(maxWidth: .infinity, alignment: .leading).card(16)
                        }
                    }.padding(.horizontal, 20).padding(.top, 18)
                }
                if n.refLow != nil { Text(lib.ui("ref_note")).font(.system(size: 12)).foregroundStyle(Theme.ink3).padding(.horizontal, 22).padding(.top, 8) }
                if keys.contains(where: { (n.structure[$0] ?? 0) > 0 }) {
                    Block(title: lib.ui("step_structure"), icon: lib.content.icons["step_structure"]) {
                        Radar(labels: keys.map { lib.ui("s_\($0)") }, values: keys.map { n.structure[$0] ?? 0 }, color: accent)
                        ProfileBars(keys: keys, values: n.structure, drink: d)
                    }
                }
                if color != nil || !n.aromas.isEmpty {
                    Block(title: "\(lib.ui("step_look")) · \(lib.ui("step_aroma"))", icon: lib.content.icons["step_aroma"]) {
                        if let c = color {
                            HStack(spacing: 10) { Circle().fill(Color(hex: c.hex)).frame(width: 30, height: 30); Text(lib.ui("c_\(c.id)")).font(.system(size: 15, weight: .bold)) }
                        }
                        FlowLayout { ForEach(n.aromas, id: \.self) { AromaChip(id: $0, color: lib.aromaColor($0, d)) } }
                    }
                }
                if !n.notes.isEmpty {
                    Block(title: lib.ui("step_notes"), icon: lib.content.icons["step_notes"]) { Text(n.notes).font(.system(size: 15)).lineSpacing(7) }
                }
                if !ctx.isEmpty {
                    Block(title: lib.ui("step_context"), icon: lib.content.icons["step_context"]) {
                        ForEach(ctx.indices, id: \.self) { i in Label(ctx[i].1, systemImage: ctx[i].0).font(.system(size: 15)) }
                    }
                }
                VStack(spacing: 10) {
                    Button {
                        let st = n.structure.map { "\($0.key) \($0.value)/5" }.joined(separator: ", ")
                        app.askContext = ("n:\(n.id)", n.name, "The user's own tasting note: \(n.drink) \"\(n.name)\" \(n.producer) \(n.vintage)\(n.age.isEmpty ? "" : " \(n.age)y"), region \(n.region), \(n.grape)\(n.style) \(n.cask). Aromas: \(n.aromas.map(lib.aroma).joined(separator: ", ")). Structure: \(st). Rating \(n.rating)/5. Notes: \(n.notes.prefix(600))")
                        app.tab = .ask
                    } label: {
                        Label(lib.ui("ask_about"), systemImage: "wineglass").font(.system(size: 15, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 14).foregroundStyle(Theme.ink).card(14)
                    }
                    Button(role: .destructive) { confirmDelete = true } label: {
                        Label(lib.ui("delete"), systemImage: "trash").font(.system(size: 15, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 14).foregroundStyle(Color(hex: "#b0413e")).card(14)
                    }
                }.padding(.horizontal, 20).padding(.top, 26)
                Color.clear.frame(height: 1).id("end")
            }.padding(.bottom, TABBAR_CLEARANCE + 10)
        }
        .onAppear { if SCROLL_END { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { proxy.scrollTo("end", anchor: .bottom) } } }
        }
        .background(Theme.paper)
        .ignoresSafeArea(edges: .top)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { app.record = .init(noteId: n.id, from: nil, drink: n.drink) } label: { Image(systemName: "pencil") }
            }
        }
        .confirmationDialog(lib.ui("delete_confirm"), isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(lib.ui("delete"), role: .destructive) { store.delete(n.id); dismiss() }
            Button(lib.ui("cancel"), role: .cancel) {}
        }
    }
}
