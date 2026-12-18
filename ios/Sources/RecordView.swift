// 新增／編輯品飲記錄：拍照 → AI 辨識酒標 → 基本資料、外觀、香氣、口感拉桿、總評、情境、筆記
import SwiftUI
import PhotosUI

struct RecordView: View {
    let req: AppState.RecordRequest
    @EnvironmentObject var lib: Lib
    @EnvironmentObject var app: AppState
    @EnvironmentObject var store: NoteStore
    @Environment(\.dismiss) private var dismiss

    @State private var n: Note
    @State private var photo: UIImage?
    @State private var photoChanged = false
    @State private var paywall = false   // 免費次數用完時在這個 sheet 上再開訂閱頁
    @State private var aiFields: Set<String> = []
    @State private var aiAromas: Set<String> = []
    @State private var aiStructure: Set<String> = []
    @State private var aiMessage: String?
    @State private var scanning = false
    @State private var writing = false
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var help: Set<String> = []
    @State private var dateValue = Date()
    private let editing: Bool

    init(req: AppState.RecordRequest) {
        self.req = req
        let startDate: String
        if let id = req.noteId, let existing = NoteStore.shared.note(id) {
            _n = State(initialValue: existing)
            _photo = State(initialValue: NoteStore.shared.photo(id))
            editing = true
            startDate = existing.date
        } else {
            var nn = Note(id: NoteStore.newId(), drink: DRINKS.contains(req.drink) ? req.drink : "wine", date: NoteStore.today(), createdAt: Date().timeIntervalSince1970 * 1000)
            if let from = req.from, let e = Lib.shared.content.entries[from] {
                let t = Lib.shared.entry(from)
                nn.drink = e.drink
                let latin = (t.sub ?? "").range(of: #"^[\x00-\x7FÀ-ɏ ,'()/&.\-]+$"#, options: .regularExpression) != nil
                switch e.kind {
                case "grape": nn.grape = latin && e.kind != "region" ? (t.sub ?? t.name) : t.name
                case "region": nn.region = t.name; if let o = e.origin { nn.country = Lib.shared.country(o) }
                case "type": nn.style = t.name
                case "cask": nn.cask = t.name
                default: break
                }
            }
            _n = State(initialValue: nn)
            editing = false
            startDate = nn.date
        }
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        _dateValue = State(initialValue: f.date(from: startDate) ?? Date())
    }

    private var accent: Color { Theme.accent(n.drink) }
    private var fields: [(String, String, Bool, UIKeyboardType)] {
        if n.drink == "whisky" {
            return [("name", "f_name", true, .default), ("producer", "f_producer", true, .default), ("age", "f_age", false, .numberPad), ("abv", "f_abv", false, .decimalPad),
                    ("country", "f_country", false, .default), ("region", "f_region", false, .default), ("style", "f_style", false, .default), ("cask", "f_cask", false, .default), ("official", "f_official", true, .default), ("price", "f_price", true, .default)]
        }
        return [("name", "f_name", true, .default), ("producer", "f_producer", true, .default), ("vintage", "f_vintage", false, .numberPad), ("abv", "f_abv", false, .decimalPad),
                ("country", "f_country", false, .default), ("region", "f_region", false, .default), ("grape", "f_grape", true, .default), ("official", "f_official", true, .default), ("price", "f_price", true, .default)]
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    Seg(items: DRINKS.map { ($0, lib.ui($0)) }, value: Binding(get: { n.drink }, set: { v in
                        n.drink = v
                        if !(lib.content.colors[v] ?? []).contains(where: { $0.id == n.color }) { n.color = nil }
                    }), accent: accent)
                    photoBlock
                    if let m = aiMessage {
                        Text(m).font(.system(size: 13.5)).lineSpacing(4).padding(12).frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.accentSoft(n.drink), in: RoundedRectangle(cornerRadius: 14))
                    }
                    card(1, "step_basic", nil) { basicFields; gradeFields }
                    card(2, "step_look", "help_look_\(n.drink)") { swatches }
                    card(3, "step_aroma", "help_aroma_\(n.drink)") { aromas }
                    card(4, "step_structure", "help_structure_\(n.drink)") { sliders }
                    card(5, "step_verdict", "help_verdict") { verdict }
                    card(6, "step_context", nil) { context }
                    card(7, "step_notes", nil) { notesField }
                    Text(lib.ui("photo_tip")).font(.system(size: 12)).foregroundStyle(Theme.ink3).padding(.top, 4)
                    Color.clear.frame(height: 1).id("end")
                }
                .padding(.horizontal, 20).padding(.vertical, 14).padding(.bottom, 80)
            }
            .onAppear { if SCROLL_END { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { proxy.scrollTo("end", anchor: .bottom) } } }
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.paper)
            .navigationTitle(lib.ui(editing ? "edit_record" : "new_record"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(lib.ui("cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(lib.ui("save"), action: save).fontWeight(.bold) }
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: save) {
                    Text(lib.ui("save")).font(.system(size: 16, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 15)
                        .background(accent, in: RoundedRectangle(cornerRadius: 14)).foregroundStyle(.white)
                        .shadow(color: accent.opacity(0.35), radius: 10, y: 6)
                }.padding(.horizontal, 20).padding(.bottom, 6).background(LinearGradient(colors: [Theme.paper.opacity(0), Theme.paper], startPoint: .top, endPoint: .center))
            }
            .tint(accent)
        }
        .sheet(isPresented: $showCamera) { CameraPicker { img in setPhoto(img) }.ignoresSafeArea() }
        .sheet(isPresented: $paywall) { PaywallView() }
        .onReceive(NotificationCenter.default.publisher(for: .dvPaywall)) { _ in if !ProStore.shared.isPro { paywall = true } }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let d = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: d) { setPhoto(img) }
                else { API.report("photo", "picker"); app.show("\(lib.ui("ai_error"))（photo）") }
                pickerItem = nil
            }
        }
    }

    // ---- 照片與 AI 辨識 ----
    private var photoBlock: some View {
        VStack(spacing: 12) {
            if let p = photo {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: p).resizable().scaledToFill().frame(maxWidth: .infinity).frame(height: 280).clipped()
                        .overlay { if scanning { ScanLine() } }
                    Menu {
                        if UIImagePickerController.isSourceTypeAvailable(.camera) { Button { showCamera = true } label: { Label(lib.ui("photo_add"), systemImage: "camera") } }
                        PhotosPicker(selection: $pickerItem, matching: .images) { Label(lib.ui("photo_change"), systemImage: "photo") }
                    } label: {
                        Text(lib.ui("photo_change")).font(.system(size: 13, weight: .semibold)).padding(.horizontal, 12).padding(.vertical, 8)
                            .background(.ultraThinMaterial, in: Capsule())
                    }.padding(12)
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                Button(action: scan) {
                    HStack(spacing: 8) {
                        if scanning { ProgressView().tint(Color(hex: "#f5dcae")) } else { Image(systemName: "sparkles") }
                        Text(lib.ui(scanning ? "ai_scanning" : "ai_scan"))
                    }
                    .font(.system(size: 15, weight: .bold)).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(LinearGradient(colors: [Color(hex: "#2b1a14"), Color(hex: "#4a2a1c")], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(Color(hex: "#f5dcae"))
                }.disabled(scanning)
            } else {
                VStack(spacing: 12) {
                    IconImg(name: lib.content.icons["photo"], size: 64)
                    Text(lib.ui("photo_add")).font(.system(size: 15, weight: .bold))
                    Text(lib.ui("ai_scan_hint")).font(.system(size: 12)).foregroundStyle(Theme.ink3).multilineTextAlignment(.center)
                    HStack(spacing: 10) {
                        if UIImagePickerController.isSourceTypeAvailable(.camera) {
                            Button { showCamera = true } label: {
                                Label(lib.ui("tab_add"), systemImage: "camera.fill").font(.system(size: 14, weight: .bold)).padding(.horizontal, 16).padding(.vertical, 10)
                                    .background(accent, in: Capsule()).foregroundStyle(.white)
                            }
                        }
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label(lib.ui("photo_change"), systemImage: "photo.on.rectangle").font(.system(size: 14, weight: .bold)).padding(.horizontal, 16).padding(.vertical, 10)
                                .overlay(Capsule().stroke(accent)).foregroundStyle(accent)
                        }
                    }.padding(.top, 4)
                }
                .padding(22).frame(maxWidth: .infinity)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(accent.opacity(0.45), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])))
            }
        }
    }

    private func setPhoto(_ img: UIImage) {
        photo = img.resized(1600)
        photoChanged = true
        if n.name.isEmpty { scan() }
    }

    private func scan() {
        guard let p = photo, !scanning else { return }
        scanning = true
        Task {
            do {
                let r = try await API.scan(p, drink: n.drink)
                apply(r)
            } catch {
                API.report("scan", (error as? API.APIError)?.code ?? "x")
                app.show(API.errorText(error))
            }
            scanning = false
        }
    }

    private func apply(_ r: API.ScanResult) {
        if DRINKS.contains(r.drink) { n.drink = r.drink }
        let map: [(String, String)] = [("name", r.name), ("producer", r.producer), ("vintage", r.vintage), ("age", r.age), ("country", r.country),
                                       ("region", r.region), ("grape", r.grape), ("style", r.style), ("cask", r.cask), ("abv", r.abv), ("official", r.official)]
        for (k, v) in map where !v.isEmpty {
            if get(k).isEmpty || aiFields.contains(k) { set(k, v); aiFields.insert(k) }
        }
        if r.priceLow > 0, r.priceHigh >= r.priceLow { n.refLow = r.priceLow; n.refHigh = r.priceHigh } else { n.refLow = nil; n.refHigh = nil }
        if TIERS.contains(r.tier), n.tier == nil || aiFields.contains("tier") { n.tier = r.tier; aiFields.insert("tier") }
        let allowed = Set(lib.content.aromaGroups.values.flatMap { $0.flatMap(\.items) })
        let ai = r.aromas.filter { allowed.contains($0) }.prefix(8)
        aiAromas = Set(ai)
        for a in ai where !n.aromas.contains(a) { n.aromas.append(a) }
        for k in lib.content.structure[n.drink] ?? [] {
            if let v = r.structure[k], v > 0, (n.structure[k] ?? 0) == 0 { n.structure[k] = min(5, max(1, v)); aiStructure.insert(k) }
        }
        if n.color == nil, (lib.content.colors[n.drink] ?? []).contains(where: { $0.id == r.color }) { n.color = r.color }
        if n.notes.isEmpty, !r.description.isEmpty { n.notes = r.description }
        let msg = r.drink == "other" ? lib.ui("scan_kind_other") : lib.ui("ai_scan_done")
        aiMessage = "✦ \(msg)" + (r.description.isEmpty ? "" : "\n\(r.description)")
        app.show(lib.ui("ai_scan_done"))
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private static let keys: [String: WritableKeyPath<Note, String>] = [
        "name": \.name, "producer": \.producer, "vintage": \.vintage, "age": \.age, "country": \.country, "region": \.region,
        "grape": \.grape, "style": \.style, "cask": \.cask, "abv": \.abv, "official": \.official, "price": \.price, "place": \.place, "with": \.with, "food": \.food,
    ]
    private func get(_ k: String) -> String { RecordView.keys[k].map { n[keyPath: $0] } ?? "" }
    private func set(_ k: String, _ v: String) { if let kp = RecordView.keys[k] { n[keyPath: kp] = v } }
    private func binding(_ k: String) -> Binding<String> {
        Binding(get: { get(k) }, set: { set(k, $0); aiFields.remove(k) })
    }

    // ---- 各區塊 ----
    private func card<C: View>(_ num: Int, _ title: String, _ helpKey: String?, @ViewBuilder _ content: () -> C) -> some View {
        let prefix = ["whisky": "w_", "white": "wh_"][n.drink] ?? ""
        let icon = lib.content.icons[prefix + title] ?? lib.content.icons[title]
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ZStack(alignment: .bottomTrailing) {
                    IconImg(name: icon, size: 36)
                    Text("\(num)").font(.system(size: 11, weight: .bold, design: .serif).italic()).foregroundStyle(accent)
                        .frame(width: 18, height: 18).background(Theme.card, in: Circle()).overlay(Circle().stroke(accent, lineWidth: 1.2)).offset(x: 6, y: 6)
                }
                Text(lib.ui(title)).font(.serif(16.5))
                Spacer()
                if title == "step_aroma", !n.aromas.isEmpty {
                    Text(lib.ui("aroma_selected", ["n": "\(n.aromas.count)"])).font(.system(size: 12, weight: .bold)).foregroundStyle(accent)
                }
                if let h = helpKey {
                    Button { if help.contains(h) { help.remove(h) } else { help.insert(h) } } label: {
                        Label(lib.ui("help"), systemImage: "questionmark.circle").font(.system(size: 12)).foregroundStyle(Theme.ink3)
                            .padding(.horizontal, 8).padding(.vertical, 4).overlay(Capsule().stroke(Theme.line))
                    }.buttonStyle(.plain)
                }
            }
            if let h = helpKey, help.contains(h) {
                Text(lib.ui(h)).font(.system(size: 13)).foregroundStyle(Theme.ink2).lineSpacing(4).padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.paper2, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(alignment: .leading) { Rectangle().fill(Theme.gold).frame(width: 3) }
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            content()
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading).card()
    }

    private var basicFields: some View {
        // 全寬欄位自己一列，其餘兩兩一列
        var rows: [[(String, String, Bool, UIKeyboardType)]] = []
        for f in fields {
            if f.2 || rows.last.map({ $0.count == 2 || $0[0].2 }) ?? true { rows.append([f]) } else { rows[rows.count - 1].append(f) }
        }
        return VStack(spacing: 10) {
            ForEach(rows.indices, id: \.self) { r in
                HStack(spacing: 10) {
                    ForEach(rows[r].indices, id: \.self) { i in fieldBox(rows[r][i]) }
                }
            }
        }
    }
    private var gradeFields: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(lib.ui("f_tier")).font(.system(size: 11.5)).foregroundStyle(Theme.ink3)
                Spacer()
                if aiFields.contains("tier") { Text(lib.ui("ai_filled")).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.gold) }
            }
            Seg(items: TIERS.map { ($0, lib.ui("tier_\($0)")) }, value: Binding(get: { n.tier ?? "" }, set: { n.tier = $0; aiFields.remove("tier") }), accent: accent, small: true)
            if let lo = n.refLow {
                VStack(alignment: .leading, spacing: 3) {
                    Text(lib.ui("f_ref")).font(.system(size: 11.5)).foregroundStyle(Theme.ink3)
                    Text(lib.priceRange(lo, n.refHigh)).font(.serif(17))
                    Text(lib.ui("ref_note")).font(.system(size: 12)).foregroundStyle(Theme.ink3)
                }.padding(12).frame(maxWidth: .infinity, alignment: .leading).background(Theme.paper2, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }
    private func fieldBox(_ f: (String, String, Bool, UIKeyboardType)) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(lib.ui(f.1)).font(.system(size: 11.5)).foregroundStyle(Theme.ink3)
                Spacer()
                if aiFields.contains(f.0) { Text(lib.ui("ai_filled")).font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.gold) }
            }
            TextField("", text: binding(f.0)).keyboardType(f.3).font(.system(size: 15))
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(aiFields.contains(f.0) ? Theme.gold.opacity(0.09) : Theme.paper, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(aiFields.contains(f.0) ? Theme.gold.opacity(0.7) : Theme.line))
        }.frame(maxWidth: .infinity)
    }

    private var swatches: some View {
        HStack(spacing: 4) {
            ForEach(lib.content.colors[n.drink] ?? []) { c in
                Button { n.color = n.color == c.id ? nil : c.id } label: {
                    VStack(spacing: 6) {
                        Circle().fill(Color(hex: c.hex))
                            .overlay(Circle().fill(RadialGradient(colors: [.white.opacity(0.55), .clear], center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: 14)))
                            .frame(width: 44, height: 44)
                            .overlay(Circle().stroke(n.color == c.id ? accent : .clear, lineWidth: 2).padding(-4))
                            .scaleEffect(n.color == c.id ? 1.08 : 1)
                        Text(lib.ui("c_\(c.id)")).font(.system(size: 11.5, weight: n.color == c.id ? .bold : .regular)).foregroundStyle(n.color == c.id ? Theme.ink : Theme.ink2).lineLimit(1).minimumScaleFactor(0.7)
                    }.frame(maxWidth: .infinity)
                }.buttonStyle(.plain)
            }
        }
    }

    private var aromas: some View {
        let groups = lib.content.aromaGroups[n.drink] ?? []
        let inList = Set(groups.flatMap(\.items))
        let extra = n.aromas.filter { !inList.contains($0) }
        return VStack(alignment: .leading, spacing: 12) {
            ForEach(groups) { g in
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 7) { Circle().fill(Color(hex: g.color)).frame(width: 9, height: 9); Text(lib.ui("g_\(g.id)")).font(.system(size: 12.5, weight: .bold)).foregroundStyle(Theme.ink2) }
                    FlowLayout { ForEach(g.items, id: \.self) { a in aromaButton(a, Color(hex: g.color)) } }
                }
            }
            if !extra.isEmpty { FlowLayout { ForEach(extra, id: \.self) { a in aromaButton(a, lib.aromaColor(a, n.drink)) } } }
        }
    }
    private func aromaButton(_ a: String, _ c: Color) -> some View {
        Button {
            if let i = n.aromas.firstIndex(of: a) { n.aromas.remove(at: i) } else { n.aromas.append(a) }
            UISelectionFeedbackGenerator().selectionChanged()
        } label: { AromaChip(id: a, color: c, on: n.aromas.contains(a), ai: aiAromas.contains(a)) }.buttonStyle(.plain)
    }

    private var sliders: some View {
        VStack(spacing: 16) {
            ForEach(lib.content.structure[n.drink] ?? [], id: \.self) { k in
                let v = n.structure[k] ?? 0
                VStack(spacing: 2) {
                    HStack {
                        Text(lib.ui("s_\(k)")).font(.system(size: 14.5, weight: .bold))
                        if aiStructure.contains(k) { Text(lib.ui("ai_filled")).font(.system(size: 11)).foregroundStyle(Theme.gold) }
                        Spacer()
                        Text(v > 0 ? lib.level(k, n.drink, v) : "—").font(.system(size: 13, weight: v > 0 ? .bold : .regular)).foregroundStyle(v > 0 ? accent : Theme.ink3)
                    }
                    Slider(value: Binding(get: { Double(v == 0 ? 3 : v) }, set: { nv in
                        let iv = Int(nv.rounded())
                        if iv != n.structure[k] { UISelectionFeedbackGenerator().selectionChanged() }
                        n.structure[k] = iv; aiStructure.remove(k)
                    }), in: 1...5, step: 1)
                    .tint(v > 0 ? accent : Theme.ink3)
                    .opacity(v > 0 ? 1 : 0.6)
                }
            }
        }
    }

    private var verdict: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                Text(n.rating > 0 ? String(format: "%.1f", n.rating) : "–").font(.system(size: 40, weight: .bold, design: .serif)).frame(minWidth: 60, alignment: .leading)
                Stars(value: n.rating, size: 24)
            }
            Slider(value: $n.rating, in: 0...5, step: 0.5)
            Text(lib.ui("f_again")).font(.system(size: 13)).foregroundStyle(Theme.ink2).padding(.top, 6)
            Seg(items: [("yes", lib.ui("again_yes")), ("maybe", lib.ui("again_maybe")), ("no", lib.ui("again_no"))],
                value: Binding(get: { n.again ?? "" }, set: { n.again = $0 }), accent: accent, small: true)
            if n.drink == "whisky" {
                Text(lib.ui("f_serve")).font(.system(size: 13)).foregroundStyle(Theme.ink2).padding(.top, 6)
                Seg(items: ["neat", "water", "rocks", "highball"].map { ($0, lib.ui("serve_\($0)")) },
                    value: Binding(get: { n.serve ?? "" }, set: { n.serve = $0 }), accent: accent, small: true)
            }
        }
    }

    private var context: some View {
        VStack(alignment: .leading, spacing: 10) {
            DatePicker(lib.ui("f_date"), selection: Binding(get: { dateValue }, set: { d in
                dateValue = d; let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; n.date = f.string(from: d)
            }), displayedComponents: .date).environment(\.locale, lib.dateLocale).font(.system(size: 14))
            ForEach(["place", "with", "food"], id: \.self) { k in
                let l = "f_" + k
                VStack(alignment: .leading, spacing: 4) {
                    Text(lib.ui(l)).font(.system(size: 11.5)).foregroundStyle(Theme.ink3)
                    TextField("", text: binding(k)).font(.system(size: 15)).padding(.horizontal, 12).padding(.vertical, 10)
                        .background(Theme.paper, in: RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
                }
            }
        }
    }

    private var notesField: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topLeading) {
                if n.notes.isEmpty {
                    Text(lib.ui("f_notes_ph")).font(.system(size: 15)).foregroundStyle(Theme.ink3).padding(.horizontal, 14).padding(.vertical, 12)
                }
                TextEditor(text: $n.notes).font(.system(size: 15)).scrollContentBackground(.hidden).frame(minHeight: 130).padding(6)
            }
            .background(Theme.paper, in: RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
            Button(action: writeNote) {
                HStack(spacing: 6) {
                    if writing { ProgressView() } else { Image(systemName: "sparkles") }
                    Text(lib.ui(writing ? "ai_writing" : "ai_write"))
                }.font(.system(size: 13.5, weight: .bold)).padding(.horizontal, 13).padding(.vertical, 9).foregroundStyle(Theme.ink).card(12)
            }.disabled(writing)
        }
    }

    private func writeNote() {
        let d = n.drink
        let st = Dictionary(uniqueKeysWithValues: (lib.content.structure[d] ?? []).compactMap { k -> (String, String)? in
            guard let v = n.structure[k], v > 0 else { return nil }
            return (lib.ui("s_\(k)"), lib.level(k, d, v))
        })
        let payload: [String: Any] = [
            "drink": lib.ui(d), "name": n.name, "producer": n.producer, "vintage": n.vintage, "age": n.age, "region": n.region, "grape": n.grape,
            "style": n.style, "cask": n.cask, "color": n.color.map { lib.ui("c_\($0)") } ?? "", "aromas": n.aromas.map(lib.aroma),
            "structure": st, "rating": n.rating, "serve": n.serve.map { lib.ui("serve_\($0)") } ?? "", "food": n.food, "userNotes": n.notes,
        ]
        writing = true
        Task {
            do { n.notes = try await API.write(payload) }
            catch { API.report("write", (error as? API.APIError)?.code ?? "x"); app.show(API.errorText(error)) }
            writing = false
        }
    }

    private func save() {
        guard !n.name.trimmingCharacters(in: .whitespaces).isEmpty else { app.show(lib.ui("required_name")); return }
        var rec = n
        rec.name = rec.name.trimmingCharacters(in: .whitespaces)
        let keys = Set(lib.content.structure[rec.drink] ?? [])
        rec.structure = rec.structure.filter { keys.contains($0.key) && $0.value > 0 }
        store.save(rec, photo: photoChanged ? photo : nil)
        app.show(lib.ui("saved"))
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        dismiss()
        if !editing {
            app.tab = .journal
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { app.journalPath = NavigationPath(); app.journalPath.append(Route.note(rec.id)) }
        }
    }
}

/// 辨識中的掃描光條
struct ScanLine: View {
    @State private var y: CGFloat = -0.2
    var body: some View {
        GeometryReader { g in
            LinearGradient(colors: [.clear, Color(hex: "#ffd68c").opacity(0.55), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 70).offset(y: g.size.height * y)
                .onAppear { withAnimation(.linear(duration: 1.6).repeatForever(autoreverses: false)) { y = 1.1 } }
        }.allowsHitTesting(false)
    }
}

/// 相機（UIImagePickerController）
struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController(); p.sourceType = .camera; p.delegate = context.coordinator; return p
    }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coord { Coord(self) }
    final class Coord: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ p: CameraPicker) { parent = p }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let i = info[.originalImage] as? UIImage { parent.onPick(i) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.dismiss() }
    }
}
