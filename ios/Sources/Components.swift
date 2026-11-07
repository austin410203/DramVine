// 共用元件：自動換行排列、香氣標籤、手繪小圖示、插圖（含佔位）、星等、雷達圖、分段控制
import SwiftUI

/// 標籤自動換行
struct FlowLayout: Layout {
    var spacing: CGFloat = 7
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > w, x > 0 { x = 0; y += row + spacing; row = 0 }
            x += s.width + spacing; row = max(row, s.height)
        }
        return CGSize(width: w, height: y + row)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = b.minX, y = b.minY, row: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > b.maxX, x > b.minX { x = b.minX; y += row + spacing; row = 0 }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing; row = max(row, s.height)
        }
    }
}

/// 手繪說明圖示（img/i/<name>.webp）
struct IconImg: View {
    let name: String?
    var size: CGFloat = 40
    var body: some View {
        Group {
            if let n = name, let ui = Res.image("img/i/\(n).webp") {
                Image(uiImage: ui).resizable().scaledToFill()
            } else { Theme.iconBG }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous).stroke(Theme.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.12), radius: 3, y: 2)
    }
}

/// 插圖：條目圖或使用者照片；沒有圖時顯示漸層＋首字
struct Pic: View {
    var image: UIImage?
    var drink: String = "wine"
    var label: String = ""
    var body: some View {
        GeometryReader { g in
            ZStack {
                LinearGradient(colors: Theme.placeholder(drink), startPoint: .topLeading, endPoint: .bottomTrailing)
                if let i = image {
                    Image(uiImage: i).resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                } else {
                    Text(String(label.first.map { String($0) } ?? "").uppercased())
                        .font(.system(size: min(g.size.width, g.size.height) * 0.35, weight: .semibold, design: .serif).italic())
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
        }
    }
}
func entryImage(_ id: String) -> UIImage? { Res.image("img/e/\(id).webp") }

struct AromaChip: View {
    let id: String
    let color: Color
    var on: Bool = false
    var ai: Bool = false
    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(on ? .white : color).frame(width: 7, height: 7)
            Text(Lib.shared.aroma(id)).font(.system(size: 13.5))
        }
        .padding(.horizontal, 11).padding(.vertical, 6)
        .foregroundStyle(on ? .white : Theme.ink)
        .background(on ? color : Theme.card, in: Capsule())
        .overlay(Capsule().stroke(ai ? Theme.gold : (on ? color : Theme.line), lineWidth: ai ? 2 : 1))
    }
}

struct Pips: View {
    let value: Int
    let accent: Color
    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { i in
                RoundedRectangle(cornerRadius: 4).fill(i <= value ? accent : Theme.paper2)
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(i <= value ? accent : Theme.line, lineWidth: 1))
                    .frame(height: 7)
            }
        }
    }
}

struct ProfileBars: View {
    let keys: [String]
    let values: [String: Int]
    let drink: String
    var body: some View {
        let lib = Lib.shared
        VStack(spacing: 11) {
            ForEach(keys.filter { (values[$0] ?? 0) > 0 }, id: \.self) { k in
                HStack(spacing: 10) {
                    Text(lib.ui("s_\(k)")).font(.system(size: 13)).foregroundStyle(Theme.ink2).frame(width: 78, alignment: .leading)
                    Pips(value: values[k] ?? 0, accent: Theme.accent(drink))
                    Text(lib.level(k, drink, values[k] ?? 0)).font(.system(size: 12)).foregroundStyle(Theme.ink3).frame(width: 66, alignment: .trailing)
                }
            }
        }
    }
}

struct Stars: View {
    let value: Double
    var size: CGFloat = 15
    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { i in
                let d = Double(i)
                Image(systemName: value >= d ? "star.fill" : (value >= d - 0.5 ? "star.leadinghalf.filled" : "star"))
                    .font(.system(size: size)).foregroundStyle(Color(hex: "#d9a640"))
            }
        }
    }
}

/// 口感雷達圖（值 0–5，0 = 未填）
struct Radar: View {
    let labels: [String]
    let values: [Int]
    let color: Color
    var body: some View {
        Canvas { ctx, size in
            let n = labels.count
            let c = CGPoint(x: size.width / 2, y: size.height / 2 + 4)
            let R = min(size.width, size.height) / 2 - 34
            func pt(_ i: Int, _ r: CGFloat) -> CGPoint {
                let a: Double = -Double.pi / 2 + Double(i) * 2 * Double.pi / Double(n)
                return CGPoint(x: c.x + CGFloat(Foundation.cos(a)) * r, y: c.y + CGFloat(Foundation.sin(a)) * r)
            }
            for k in 1...5 {
                var p = Path()
                for i in 0..<n { let q = pt(i, R * CGFloat(k) / 5); if i == 0 { p.move(to: q) } else { p.addLine(to: q) } }
                p.closeSubpath()
                ctx.stroke(p, with: .color(Color.gray.opacity(0.3)), lineWidth: k == 5 ? 1.2 : 0.7)
            }
            for i in 0..<n { var p = Path(); p.move(to: c); p.addLine(to: pt(i, R)); ctx.stroke(p, with: .color(Color.gray.opacity(0.25)), lineWidth: 0.7) }
            var poly = Path()
            for i in 0..<n { let q = pt(i, R * CGFloat(max(0, values[i])) / 5); if i == 0 { poly.move(to: q) } else { poly.addLine(to: q) } }
            poly.closeSubpath()
            ctx.fill(poly, with: .color(color.opacity(0.22)))
            ctx.stroke(poly, with: .color(color), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            for i in 0..<n where values[i] > 0 {
                let q = pt(i, R * CGFloat(values[i]) / 5)
                ctx.fill(Path(ellipseIn: CGRect(x: q.x - 3.2, y: q.y - 3.2, width: 6.4, height: 6.4)), with: .color(color))
            }
            for i in 0..<n {
                let q = pt(i, R + 20)
                ctx.draw(Text(labels[i]).font(.system(size: 11.5, weight: .semibold)).foregroundColor(.secondary), at: q)
            }
        }
        .frame(height: 250)
    }
}

/// 膠囊分段控制（和網頁版一樣的滑動底色）
struct Seg: View {
    let items: [(String, String)]
    @Binding var value: String
    var accent: Color
    var small = false
    @Namespace private var ns
    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { ix in
                let it = items[ix]
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { value = it.0 }
                    UISelectionFeedbackGenerator().selectionChanged()
                } label: {
                    Text(it.1).font(.system(size: small ? 13 : 14, weight: .semibold)).lineLimit(1)
                        .padding(.horizontal, small ? 11 : 14).padding(.vertical, small ? 6 : 8)
                        .foregroundStyle(value == it.0 ? .white : Theme.ink2)
                        .background {
                            if value == it.0 { Capsule().fill(accent).matchedGeometryEffect(id: "knob", in: ns) }
                        }
                }.buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Theme.paper2, in: Capsule())
        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
    }
}

struct SectionHeader: View {
    let title: String
    var count: Int? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.serif(20))
            Spacer()
            if let c = count { Text("\(c)").font(.system(size: 15, weight: .semibold, design: .serif).italic()).foregroundStyle(Theme.gold) }
        }.padding(.horizontal, 20)
    }
}

struct LargeTitle<Trailing: View>: View {
    let kicker: String
    let title: String
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text(kicker).font(.system(size: 17, weight: .semibold, design: .serif).italic()).foregroundStyle(Theme.gold)
                Text(title).font(.serif(32))
            }
            Spacer()
            trailing
        }.padding(.horizontal, 20).padding(.top, 8)
    }
}

/// 頁面最下方的「飲酒過量，有害健康」
struct WarnLine: View {
    var body: some View {
        Text(Lib.shared.ui("warn")).font(.system(size: 11)).foregroundStyle(Theme.ink3).frame(maxWidth: .infinity).padding(.top, 24)
    }
}
