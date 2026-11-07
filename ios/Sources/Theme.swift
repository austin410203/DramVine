// 色票與字型：和網頁版一致（紙張米白、墨色、酒紅／橄欖金／琥珀三種重點色），支援深色模式
import SwiftUI
import UIKit

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
    /// 淺色／深色模式各一個顏色
    static func dyn(_ light: String, _ dark: String) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
    }
}

enum Theme {
    static let paper = Color.dyn("#f6f0e6", "#140f0e")
    static let paper2 = Color.dyn("#efe6d8", "#1c1514")
    static let card = Color.dyn("#fffdf9", "#211918")
    static let ink = Color.dyn("#241a17", "#f1e8de")
    static let ink2 = Color.dyn("#5d4f48", "#c4b4a8")
    static let ink3 = Color.dyn("#94857c", "#8d7d73")
    static let line = Color.dyn("#e4d8c6", "#3a2d2a")
    static let gold = Color.dyn("#b59a68", "#c9ad78")
    static let iconBG = Color(hex: "#f3ebdd")

    static func accent(_ drink: String) -> Color {
        switch drink {
        case "whisky": return .dyn("#b26a1c", "#e09a45")
        case "white": return .dyn("#8a7417", "#d8c160")
        default: return .dyn("#7b1e2f", "#c4485c")
        }
    }
    static func accentSoft(_ drink: String) -> Color {
        switch drink {
        case "whisky": return .dyn("#f7e8d2", "#3a2a17")
        case "white": return .dyn("#f3edcf", "#33301a")
        default: return .dyn("#f3e1e1", "#3a1b20")
        }
    }
    static func placeholder(_ drink: String) -> [Color] {
        switch drink {
        case "whisky": return [Color(hex: "#c47a22"), Color(hex: "#5a2c0c")]
        case "white": return [Color(hex: "#c9b45a"), Color(hex: "#6d5c1c")]
        default: return [Color(hex: "#8b2c3c"), Color(hex: "#3c1018")]
        }
    }
}

extension Font {
    static func serif(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font { .system(size: size, weight: weight, design: .serif) }
}

struct CardBG: ViewModifier {
    var radius: CGFloat = 18
    func body(content: Content) -> some View {
        content
            .background(Theme.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(Theme.line, lineWidth: 1))
            .shadow(color: Color.black.opacity(0.08), radius: 10, y: 6)
    }
}
extension View {
    func card(_ radius: CGFloat = 18) -> some View { modifier(CardBG(radius: radius)) }
}
