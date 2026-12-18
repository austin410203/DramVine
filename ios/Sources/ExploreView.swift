// 圖鑑：紅酒／白酒／威士忌，主視覺、搜尋、各區塊橫向卡片；條目詳細頁
import SwiftUI

struct ExploreView: View {
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @State private var query = ""

    var body: some View {
        NavigationStack(path: $app.explorePath) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    LargeTitle(kicker: "Dram & Vine", title: lib.ui("tab_explore")) {
                        Seg(items: DRINKS.map { ($0, lib.ui($0)) }, value: $app.drink, accent: Theme.accent(app.drink), small: true)
                    }
                    hero.padding(.top, 14)
                    search.padding(.top, 14)
                    if query.trimmingCharacters(in: .whitespaces).isEmpty { sections } else { results }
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

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            Pic(image: Res.image("img/hero-\(app.drink).webp"), drink: app.drink)
            LinearGradient(colors: [.clear, .black.opacity(0.72)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                Text(lib.ui("hero_\(app.drink)_title")).font(.serif(22)).shadow(radius: 6)
                Text(lib.ui("hero_\(app.drink)_sub")).font(.system(size: 12.5)).opacity(0.9)
            }.foregroundStyle(Color(hex: "#fff8ee")).padding(18)
        }
        .aspectRatio(16 / 10, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.15), radius: 12, y: 6)
        .padding(.horizontal, 20)
    }

    private var search: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(Theme.ink3)
            TextField(lib.ui("search"), text: $query).textInputAutocapitalization(.never).autocorrectionDisabled()
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
        .padding(.horizontal, 20)
    }

    private var sections: some View {
        let secs = lib.content.sections[app.drink] ?? []
        return VStack(alignment: .leading, spacing: 26) {
            ForEach(Array(secs.enumerated()), id: \.element.id) { i, s in
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: lib.ui("sec_\(s.id)"), count: s.items.count)
                    ScrollView(.horizontal, showsIndicators: false) {
                        LazyHStack(spacing: 12) {
                            ForEach(s.items, id: \.self) { id in
                                NavigationLink(value: Route.entry(id)) { EntryCard(id: id, style: CardStyle.of(s.id)) }.buttonStyle(.plain)
                            }
                        }.padding(.horizontal, 20).padding(.vertical, 4)
                    }
                }
            }
        }.padding(.top, 26)
    }

    private var results: some View {
        let q = query.lowercased()
        let hits = lib.content.entries.keys.sorted().filter { id in
            let t = lib.entry(id), e = lib.content.entries[id]!
            return ([t.name, t.sub ?? "", t.tagline ?? "", t.intro ?? "", id] + (e.aromas ?? []).map(lib.aroma)).joined(separator: " ").lowercased().contains(q)
        }
        return LazyVStack(spacing: 10) {
            ForEach(hits, id: \.self) { id in
                let t = lib.entry(id), e = lib.content.entries[id]!
                NavigationLink(value: Route.entry(id)) {
                    HStack(spacing: 12) {
                        Pic(image: entryImage(id), drink: e.drink, label: t.sub ?? t.name).frame(width: 56, height: 56).clipShape(RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t.name).font(.serif(15)).foregroundStyle(Theme.ink)
                            Text("\(lib.ui(e.drink)) · \(lib.ui("kind_\(e.kind)")) · \(t.sub ?? "")").font(.system(size: 12.5)).foregroundStyle(Theme.ink3).lineLimit(1)
                        }
                        Spacer()
                    }.padding(10).card(16)
                }.buttonStyle(.plain)
            }
        }.padding(.horizontal, 20).padding(.top, 12)
    }
}

enum CardStyle { case tile, wide, basic
    static func of(_ section: String) -> CardStyle {
        if section.hasSuffix("basics") { return .basic }
        if section.contains("regions") || section == "casks" { return .wide }
        return .tile
    }
    static func of(entry kind: String) -> CardStyle { kind == "region" || kind == "cask" ? .wide : kind == "basic" ? .basic : .tile }
}

struct EntryCard: View {
    let id: String
    let style: CardStyle
    var body: some View {
        let lib = Lib.shared, t = lib.entry(id), e = lib.content.entries[id]
        let w: CGFloat = style == .wide ? 248 : style == .basic ? 210 : 148
        let ratio: CGFloat = style == .wide ? 16 / 10 : style == .basic ? 16 / 9 : 4 / 5
        VStack(alignment: .leading, spacing: 0) {
            Pic(image: entryImage(id), drink: e?.drink ?? "wine", label: t.sub ?? t.name).frame(width: w, height: w / ratio).clipped()
            VStack(alignment: .leading, spacing: 3) {
                Text(t.name).font(.serif(15)).foregroundStyle(Theme.ink).lineLimit(1)
                if style == .basic {
                    Text(t.tagline ?? "").font(.system(size: 12.5)).foregroundStyle(Theme.ink2).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(t.sub ?? "").font(.system(size: 14, weight: .semibold, design: .serif).italic()).foregroundStyle(Theme.ink3).lineLimit(1)
                }
            }.padding(.horizontal, 12).padding(.vertical, 10).frame(width: w, alignment: .leading)
        }
        .frame(width: w).card()
    }
}

// ───────────────────────── 條目頁 ─────────────────────────
struct EntryView: View {
    let id: String
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState

    var body: some View {
        let e = lib.content.entries[id]!, t = lib.entry(id), d = e.drink, accent = Theme.accent(d)
        let ic = lib.content.icons
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottom) {
                    Pic(image: entryImage(id), drink: d, label: t.sub ?? t.name)
                    LinearGradient(colors: [.clear, Theme.paper], startPoint: .center, endPoint: .bottom)
                }.frame(height: 330).clipped()

                VStack(alignment: .leading, spacing: 6) {
                    Text("\(lib.ui(d)) · \(lib.ui("kind_\(e.kind)"))").font(.system(size: 11.5, weight: .bold)).tracking(1)
                        .foregroundStyle(accent).padding(.horizontal, 10).padding(.vertical, 5).background(Theme.accentSoft(d), in: Capsule())
                    Text(t.name).font(.serif(30)).padding(.top, 4)
                    if let s = t.sub { Text(s).font(.system(size: 19, weight: .semibold, design: .serif).italic()).foregroundStyle(Theme.gold) }
                    if let tg = t.tagline { Text(tg).font(.serif(16, .medium)).foregroundStyle(Theme.ink2).padding(.top, 6) }
                }.padding(.horizontal, 22).offset(y: -40).padding(.bottom, -40)

                let facts: [(String, String, String?)] = [e.origin.map { (lib.ui("origin"), lib.country($0), ic["origin"]) }, e.temp.map { (lib.ui("serve_temp"), $0, ic["temp"]) }].compactMap { $0 }
                if !facts.isEmpty {
                    HStack(spacing: 10) {
                        ForEach(facts.indices, id: \.self) { fi in
                            let f = facts[fi]
                            HStack(spacing: 10) {
                                IconImg(name: f.2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(f.0).font(.system(size: 11.5)).foregroundStyle(Theme.ink3)
                                    Text(f.1).font(.serif(15))
                                }
                                Spacer(minLength: 0)
                            }.padding(12).frame(maxWidth: .infinity).card(16)
                        }
                    }.padding(.horizontal, 20).padding(.top, 18)
                }

                if let intro = t.intro { Text(intro).font(.system(size: 15)).lineSpacing(7).padding(.horizontal, 22).padding(.top, 18) }

                if let p = e.profile {
                    Block(title: lib.ui("profile"), icon: ic["profile"]) { ProfileBars(keys: lib.content.structure[d] ?? [], values: p, drink: d) }
                }
                if let ar = e.aromas {
                    Block(title: lib.ui("typical_aromas"), icon: ic["aromas"]) {
                        FlowLayout { ForEach(ar, id: \.self) { AromaChip(id: $0, color: lib.aromaColor($0, d)) } }
                    }
                }
                ForEach(Array((t.notes ?? []).enumerated()), id: \.offset) { i, n in
                    HStack(spacing: 10) {
                        IconImg(name: e.noteIcons?[safe: i], size: 34)
                        Text(n.h).font(.serif(17))
                    }.padding(.horizontal, 22).padding(.top, 22)
                    Text(n.t).font(.system(size: 15)).foregroundStyle(Theme.ink2).lineSpacing(6).padding(.horizontal, 22).padding(.top, 8)
                }
                Color.clear.frame(height: 1).id("grade")
                GradeBlocks(e: e)
                if let steps = t.steps {
                    VStack(spacing: 10) {
                        ForEach(Array(steps.enumerated()), id: \.offset) { i, s in
                            HStack(alignment: .top, spacing: 14) {
                                ZStack(alignment: .bottomTrailing) {
                                    IconImg(name: e.stepIcons?[safe: i], size: 46)
                                    Text("\(i + 1)").font(.system(size: 12, weight: .bold, design: .serif).italic()).foregroundStyle(accent)
                                        .frame(width: 20, height: 20).background(Theme.card, in: Circle()).overlay(Circle().stroke(accent, lineWidth: 1.3)).offset(x: 6, y: 6)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(s.h).font(.serif(15.5))
                                    Text(s.t).font(.system(size: 14)).foregroundStyle(Theme.ink2).lineSpacing(4).fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                            }.padding(14).card(16)
                        }
                    }.padding(.horizontal, 20).padding(.top, 18)
                }
                if let p = t.pairing, !p.isEmpty {
                    Block(title: lib.ui("pairing"), icon: nil) {
                        HStack(spacing: 12) { IconImg(name: ic["pairing"], size: 36); Text(p).font(.system(size: 15)) }
                    }
                }
                if let tip = t.tip {
                    HStack(spacing: 12) {
                        IconImg(name: ic["tip"], size: 34)
                        Text(tip).font(.system(size: 14)).foregroundStyle(Theme.ink2).lineSpacing(4)
                    }
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
                    .background(LinearGradient(colors: [Theme.accentSoft(d), Theme.paper], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.gold.opacity(0.5)))
                    .padding(.horizontal, 20).padding(.top, 22)
                }
                if let rel = e.related?.filter({ lib.content.entries[$0] != nil }), !rel.isEmpty {
                    SectionHeader(title: lib.ui("related")).padding(.top, 26)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(rel, id: \.self) { r in
                                NavigationLink(value: Route.entry(r)) { EntryCard(id: r, style: CardStyle.of(entry: lib.content.entries[r]!.kind)) }.buttonStyle(.plain)
                            }
                        }.padding(.horizontal, 20).padding(.vertical, 8)
                    }
                }
                VStack(spacing: 10) {
                    if e.kind != "basic" {
                        Button { app.record = .init(noteId: nil, from: id, drink: d) } label: {
                            Label(lib.ui("record_this"), systemImage: "plus").font(.system(size: 15, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(accent, in: RoundedRectangle(cornerRadius: 14)).foregroundStyle(.white)
                        }
                    }
                    Button {
                        app.askContext = ("e:\(id)", t.name, "Encyclopedia entry (\(d), \(e.kind)): \(t.name) — \(t.sub ?? ""). \(t.tagline ?? "") \(t.intro ?? "")")
                        app.tab = .ask
                    } label: {
                        Label(lib.ui("ask_about"), systemImage: "wineglass").font(.system(size: 15, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 14)
                            .foregroundStyle(Theme.ink).card(14)
                    }
                }.padding(.horizontal, 20).padding(.top, 26)
                Color.clear.frame(height: 1).id("end")
            }.padding(.bottom, TABBAR_CLEARANCE + 10)
        }
        .onAppear { if SCROLL_END || SCROLL_GRADE { DispatchQueue.main.asyncAfter(deadline: .now() + 1) { proxy.scrollTo(SCROLL_GRADE ? "grade" : "end", anchor: SCROLL_GRADE ? .top : .bottom) } } }
        }
        .background(Theme.paper)
        .ignoresSafeArea(edges: .top)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// ───────────────────────── 等級與參考價 ─────────────────────────
struct TierBadge: View {
    let id: String
    let drink: String
    var body: some View {
        let high = id == "high"
        Text(Lib.shared.ui("tier_\(id)")).font(.system(size: 12, weight: .bold)).lineLimit(1)
            .foregroundStyle(high ? Color.white : Theme.ink)
            .padding(.horizontal, 10).padding(.vertical, 5).frame(minWidth: 64)
            .background(high ? Theme.accent(drink) : id == "mid" ? Theme.gold.opacity(0.22) : Color.clear, in: Capsule())
            .overlay(Capsule().stroke(high ? Color.clear : Theme.gold))
    }
}

/// 條目頁：三級價位與代表酒款、官方分級、公開得獎紀錄
struct GradeBlocks: View {
    let e: EntryDef
    @EnvironmentObject var lib: Lib
    var body: some View {
        if let tiers = e.tiers {
            Block(title: lib.ui("grade_title"), icon: nil) {
                ForEach(tiers) { t in
                    HStack(spacing: 12) {
                        TierBadge(id: t.id, drink: e.drink)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lib.priceRange(t.low, t.high)).font(.serif(16))
                            Text(t.ex.joined(separator: " · ")).font(.system(size: 13)).foregroundStyle(Theme.ink3).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                    }
                }
                Text(lib.ui("price_note")).font(.system(size: 12)).foregroundStyle(Theme.ink3).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            }
        }
        if let ladders = e.ladders {
            Block(title: lib.ui("ladder_title"), icon: nil) {
                ForEach(ladders.indices, id: \.self) { i in ladder(ladders[i]) }
            }
        }
        if let awards = e.awards {
            Block(title: lib.ui("award_title"), icon: nil) {
                ForEach(awards.indices, id: \.self) { i in
                    HStack(alignment: .top, spacing: 12) {
                        Text(String(awards[i].year)).font(.system(size: 15, weight: .bold, design: .serif)).foregroundStyle(Theme.gold)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(awards[i].name).font(.system(size: 14.5, weight: .semibold))
                            Text(awards[i].org).font(.system(size: 12)).foregroundStyle(Theme.ink3)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }
    private func ladder(_ l: LadderDef) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(l.name).font(.serif(15))
                Text(lib.ui("ladder_hint")).font(.system(size: 12)).foregroundStyle(Theme.ink3)
            }
            ForEach(l.steps.indices, id: \.self) { i in
                let k = Double(i + 1) / Double(l.steps.count)
                Text(l.steps[i]).font(.system(size: 13.5)).padding(.horizontal, 12).padding(.vertical, 7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.gold.opacity(0.1 + 0.28 * k), in: RoundedRectangle(cornerRadius: 9))
                    .padding(.trailing, CGFloat((1 - k) * 130))
            }
        }
    }
}

struct Block<C: View>: View {
    let title: String
    let icon: String?
    @ViewBuilder var content: C
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                if let i = icon { IconImg(name: i, size: 30) }
                Text(title.uppercased()).font(.system(size: 13, weight: .bold)).tracking(1.5).foregroundStyle(Theme.ink3)
            }
            content
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).card()
        .padding(.horizontal, 20).padding(.top, 22)
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { i >= 0 && i < count ? self[i] : nil }
}
