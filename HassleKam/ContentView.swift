// zcam v1.3 — 五机身皮肤（柯达/徕卡/哈苏/法新社/富士）独立预设，UI 对照安卓实机，clean-room 自绘。
// All artwork below is drawn in code (gradients, Canvas grain, shapes).
// No third-party images, fonts or trademark assets are used.
import SwiftUI
import AVFoundation
import Photos
import CoreMotion
import CoreImage
import UIKit
import UniformTypeIdentifiers
import Speech
import ImageIO

// MARK: - Palette

extension Color {
    init(hk hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0
        )
    }
}

struct HKPalette {
    let bodyTop: Color      // leather gradient, top
    let bodyBottom: Color   // leather gradient, bottom
    let plateTop: Color     // metal top plate
    let plateMid: Color
    let plateBottom: Color
    let plateText: Color    // engraving on the plate
    let bodyText: Color     // engraving on the leather
    let dimText: Color
    let accent: Color       // shutter orange
    let hairline: Color
    let readoutBG: Color
    let readoutText: Color
    let deckBG: Color       // filter strip / bottom deck wash over the leather
}

func hkPalette(for mode: XCamMode) -> HKPalette {
    switch mode {
    case .kodak: // 黄黑
        return HKPalette(
            bodyTop: Color(hk: 0x26241F), bodyBottom: Color(hk: 0x121110),
            plateTop: Color(hk: 0xFFD23F), plateMid: Color(hk: 0xF2B705), plateBottom: Color(hk: 0xC78F00),
            plateText: Color(hk: 0x1C1A12), bodyText: Color(hk: 0xF5EED8),
            dimText: Color(hk: 0xA79E88), accent: Color(hk: 0xFFC72C),
            hairline: Color.white.opacity(0.14),
            readoutBG: Color(hk: 0x141310), readoutText: Color(hk: 0xFFD23F),
            deckBG: Color.black.opacity(0.30)
        )
    case .leica: // 黑银红点
        return HKPalette(
            bodyTop: Color(hk: 0x232427), bodyBottom: Color(hk: 0x0E0F10),
            plateTop: Color(hk: 0xECEDEF), plateMid: Color(hk: 0xB9BBBD), plateBottom: Color(hk: 0x83868A),
            plateText: Color(hk: 0x1C1D1F), bodyText: Color(hk: 0xE8E6E0),
            dimText: Color(hk: 0x8E8C86), accent: Color(hk: 0xE30613),
            hairline: Color.white.opacity(0.14),
            readoutBG: Color(hk: 0x0B0C0D), readoutText: Color(hk: 0xFFFFFF),
            deckBG: Color.black.opacity(0.30)
        )
    case .hassel: // 原版黑橙
        return HKPalette(
            bodyTop: Color(hk: 0x24211E), bodyBottom: Color(hk: 0x100E0C),
            plateTop: Color(hk: 0x3A3632), plateMid: Color(hk: 0x262320), plateBottom: Color(hk: 0x161412),
            plateText: Color(hk: 0xF2E9DC), bodyText: Color(hk: 0xF2E9DC),
            dimText: Color(hk: 0xA79B8A), accent: Color(hk: 0xFF6A00),
            hairline: Color.white.opacity(0.16),
            readoutBG: Color(hk: 0x171310), readoutText: Color(hk: 0xFFB25E),
            deckBG: Color.black.opacity(0.30)
        )
    case .afp: // 午夜蓝电讯
        return HKPalette(
            bodyTop: Color(hk: 0x10294D), bodyBottom: Color(hk: 0x060F22),
            plateTop: Color(hk: 0x1B3A66), plateMid: Color(hk: 0x122A4D), plateBottom: Color(hk: 0x0A1B33),
            plateText: Color(hk: 0xEAF2FC), bodyText: Color(hk: 0xEAF2FC),
            dimText: Color(hk: 0x8FA8C4), accent: Color(hk: 0x3D8BDB),
            hairline: Color.white.opacity(0.16),
            readoutBG: Color(hk: 0x081831), readoutText: Color(hk: 0xFFFFFF),
            deckBG: Color.black.opacity(0.28)
        )
    case .fuji: // 经典红银
        return HKPalette(
            bodyTop: Color(hk: 0x26262A), bodyBottom: Color(hk: 0x111113),
            plateTop: Color(hk: 0xF0F1F2), plateMid: Color(hk: 0xC7C9CC), plateBottom: Color(hk: 0x8F9296),
            plateText: Color(hk: 0x1B1B1E), bodyText: Color(hk: 0xEDEEF0),
            dimText: Color(hk: 0x9B9DA1), accent: Color(hk: 0xE60012),
            hairline: Color.white.opacity(0.15),
            readoutBG: Color(hk: 0x101012), readoutText: Color(hk: 0xFFFFFF),
            deckBG: Color.black.opacity(0.30)
        )
    case .ricoh: // GR 哑光黑 + 绿环
        return HKPalette(
            bodyTop: Color(hk: 0x1E1F21), bodyBottom: Color(hk: 0x0B0C0D),
            plateTop: Color(hk: 0x2C2E30), plateMid: Color(hk: 0x1D1F21), plateBottom: Color(hk: 0x121314),
            plateText: Color(hk: 0xE8EAE6), bodyText: Color(hk: 0xE8EAE6),
            dimText: Color(hk: 0x8A8F8A), accent: Color(hk: 0x3FAE6A),
            hairline: Color.white.opacity(0.13),
            readoutBG: Color(hk: 0x0A0B0A), readoutText: Color(hk: 0x7FE0A8),
            deckBG: Color.black.opacity(0.34)
        )
    case .pana: // LUMIX 石墨青
        return HKPalette(
            bodyTop: Color(hk: 0x1C3036), bodyBottom: Color(hk: 0x0A181C),
            plateTop: Color(hk: 0x3E5E66), plateMid: Color(hk: 0x27444B), plateBottom: Color(hk: 0x162B31),
            plateText: Color(hk: 0xE6F4F6), bodyText: Color(hk: 0xE6F4F6),
            dimText: Color(hk: 0x8FB0B6), accent: Color(hk: 0x28C8D2),
            hairline: Color.white.opacity(0.15),
            readoutBG: Color(hk: 0x08161A), readoutText: Color(hk: 0x9BE8EE),
            deckBG: Color.black.opacity(0.30)
        )
    }
}

// MARK: - 品牌皮肤元数据（对照安卓实机文案）

extension XCamMode {
    /// 皮肤弹窗副标题
    var skinSubtitle: String {
        switch self {
        case .kodak: return "经典黄黑 · Kodak"
        case .leica: return "黑机身红点 · Leica"
        case .hassel: return "原版黑橙 · Hasselblad"
        case .afp: return "午夜蓝电讯 · AFP NEWSWIRE"
        case .fuji: return "经典红银 · FUJIFILM"
        case .ricoh: return "哑光黑绿环 · GR 街头"
        case .pana: return "石墨青 · LUMIX 电影"
        }
    }
    var skinTitle: String { name }
    /// 取景品牌大字 + 副刻字
    var brandTitle: String {
        switch self {
        case .kodak: return "KODAK"
        case .leica: return "LEICA"
        case .hassel: return "HASSELBLAD"
        case .afp: return "AFP NEWSWIRE"
        case .fuji: return "FUJIFILM"
        case .ricoh: return "RICOH GR"
        case .pana: return "LUMIX"
        }
    }
    var brandSubtitle: String {
        switch self {
        case .kodak: return "FILM LAB · zcam"
        case .leica: return "RANGEFINDER · WETZLAR"
        case .hassel: return "XPAN OPTICS · zcam"
        case .afp: return "PARIS · AGENCE FRANCE-PRESSE"
        case .fuji: return "FILM SIMULATION · zcam"
        case .ricoh: return "SNAP FOCUS · STREET"
        case .pana: return "V-LOG · CINEMA COLOR"
        }
    }
    var brandTitleColor: Color {
        switch self {
        case .kodak: return Color(hk: 0xFFC72C)
        case .leica: return Color(hk: 0xE30613)
        case .hassel: return Color(hk: 0xFF6A00)
        case .afp: return .white
        case .fuji: return Color(hk: 0xE60012)
        case .ricoh: return Color(hk: 0xE8EAE6)
        case .pana: return Color(hk: 0xE6F4F6)
        }
    }
    /// 顶部「质感」胶囊
    var textureChip: String {
        switch self {
        case .kodak: return "K质感"
        case .leica: return "L质感"
        case .hassel: return "H质感"
        case .afp: return "快讯"
        case .fuji: return "F质感"
        case .ricoh: return "GR质感"
        case .pana: return "L质感"
        }
    }
    /// 底部三模式胶囊（显影开关 / 滤镜 / 高像素）
    var modeCapsules: [String] {
        switch self {
        case .kodak, .leica: return ["冲洗", "胶片", "高像素"]
        case .hassel: return ["过场", "色彩", "高像素"]
        case .afp: return ["显影", "电传", "高像素"]
        case .fuji: return ["胶片", "模拟", "高像素"]
        case .ricoh: return ["快拍", "正片", "高像素"]
        case .pana: return ["V-Log", "色彩", "高像素"]
        }
    }
    /// 快门钮中央刻字
    var shutterMark: String {
        switch self {
        case .kodak: return "K"
        case .leica: return ""
        case .hassel: return "H"
        case .afp: return "AFP"
        case .fuji: return "FUJI"
        case .ricoh: return "GR"
        case .pana: return "S"
        }
    }
    /// 底部右侧小刻字
    var filterNote: String {
        switch self {
        case .kodak: return "暖黄胶片 · 日常人像"
        case .leica: return "高反差 · 街头人文"
        case .hassel: return "自然肤色 · 通透日常"
        case .afp: return "强红纪实 · 新闻现场"
        case .fuji: return "胶片模拟 · 清新日常"
        case .ricoh: return "高反差正片 · 街头快拍"
        case .pana: return "电影色彩 · 视频感"
        }
    }
    var deckEngraving: String {
        switch self {
        case .kodak: return "KODAK\nFILM LAB"
        case .leica: return "LEICA\nWETZLAR"
        case .hassel: return "HASSELBLAD\nMASTER · HNCS"
        case .afp: return "AFP\nPARIS"
        case .fuji: return "FUJIFILM\nFILM SIMULATION"
        case .ricoh: return "RICOH GR\nSNAP FOCUS"
        case .pana: return "LUMIX\nV-LOG CINEMA"
        }
    }
}

/// 皮肤图标（代码自绘，文字致敬）：黄方块红K / 红圆点 / 黑方H / 蓝地球AFP / 红圆FUJI
struct SkinIcon: View {
    let mode: XCamMode
    var size: CGFloat = 44
    var body: some View {
        ZStack {
            switch mode {
            case .kodak:
                RoundedRectangle(cornerRadius: size * 0.22).fill(Color(hk: 0xFFC72C))
                Text("K").font(.system(size: size * 0.52, weight: .heavy))
                    .foregroundColor(Color(hk: 0xE31837))
            case .leica:
                RoundedRectangle(cornerRadius: size * 0.22).fill(Color(hk: 0x17181A))
                Circle().fill(Color(hk: 0xE30613)).frame(width: size * 0.62, height: size * 0.62)
                Text("Leica").font(.system(size: size * 0.20, weight: .bold, design: .serif))
                    .foregroundColor(.white)
            case .hassel:
                RoundedRectangle(cornerRadius: size * 0.22).fill(Color(hk: 0x1C1A18))
                    .overlay(RoundedRectangle(cornerRadius: size * 0.22)
                        .stroke(Color(hk: 0xFF6A00).opacity(0.55), lineWidth: 1))
                Text("H").font(.system(size: size * 0.5, weight: .bold, design: .serif))
                    .foregroundColor(.white)
            case .afp:
                RoundedRectangle(cornerRadius: size * 0.22).fill(Color(hk: 0x0B2A5B))
                Circle().stroke(Color(hk: 0x7FB3E8), lineWidth: 1.2)
                    .frame(width: size * 0.72, height: size * 0.72)
                Ellipse().stroke(Color(hk: 0x7FB3E8).opacity(0.8), lineWidth: 0.9)
                    .frame(width: size * 0.36, height: size * 0.72)
                Rectangle().fill(Color(hk: 0x7FB3E8).opacity(0.8))
                    .frame(width: size * 0.72, height: 0.9)
                Text("AFP").font(.system(size: size * 0.30, weight: .heavy))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.8), radius: 2, x: 0, y: 1)
            case .fuji:
                RoundedRectangle(cornerRadius: size * 0.22).fill(Color(hk: 0xE8E9EA))
                Circle().fill(Color(hk: 0xE60012)).frame(width: size * 0.66, height: size * 0.66)
                Text("FUJI").font(.system(size: size * 0.21, weight: .heavy))
                    .foregroundColor(.white)
            case .ricoh:
                RoundedRectangle(cornerRadius: size * 0.22).fill(Color(hk: 0x141516))
                Circle().stroke(Color(hk: 0x3FAE6A), lineWidth: size * 0.055)
                    .frame(width: size * 0.58, height: size * 0.58)
                Text("GR").font(.system(size: size * 0.30, weight: .heavy, design: .monospaced))
                    .foregroundColor(.white)
            case .pana:
                RoundedRectangle(cornerRadius: size * 0.22).fill(Color(hk: 0x14343A))
                Circle().stroke(Color(hk: 0x28C8D2), lineWidth: size * 0.05)
                    .frame(width: size * 0.62, height: size * 0.62)
                Text("S").font(.system(size: size * 0.34, weight: .bold, design: .serif))
                    .foregroundColor(Color(hk: 0xE6F4F6))
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Small drawn components

/// Small-caps engraved label with letter spacing and a cut-in shadow.
struct EngravedLabel: View {
    let text: String
    var size: CGFloat = 10
    var color: Color = .white
    var weight: Font.Weight = .semibold
    var tracking: CGFloat = 2.2
    var body: some View {
        Text(text)
            .font(.system(size: size, weight: weight))
            .tracking(tracking)
            .foregroundColor(color)
            .shadow(color: Color.black.opacity(0.55), radius: 0, x: 0, y: 0.6)
            .lineLimit(1)
    }
}

/// Leatherette body covering: vertical gradient + fine deterministic grain.
struct LeatherView: View {
    let palette: HKPalette
    var mode: XCamMode = .kodak
    /// 滚动页（设置/机身选择/专业面板）传 false：整页统一机身底色，
    /// 不再有固定不动的顶盖分界线横切滚动内容。
    var plate: Bool = true
    /// 顶盖下沿品牌条：柯达红条、徕卡黑条+红点、哈苏橙、法新社蓝、
    /// 富士红、理光绿、松下青 —— 每品牌各自机身风格，按钮位置不变。
    private var stripe: Color {
        switch mode {
        case .kodak: return Color(hk: 0xE31837)
        case .leica: return Color(hk: 0x101112)
        case .hassel: return Color(hk: 0xFF6A00)
        case .afp: return Color(hk: 0x3D8BDB)
        case .fuji: return Color(hk: 0xE60012)
        case .ricoh: return Color(hk: 0x3FAE6A)
        case .pana: return Color(hk: 0x28C8D2)
        }
    }
    var body: some View {
        ZStack {
            LinearGradient(colors: [palette.bodyTop, palette.bodyBottom],
                           startPoint: .top, endPoint: .bottom)
            if plate {
                VStack(spacing: 0) {
                    ZStack(alignment: .topTrailing) {
                        LinearGradient(colors: [palette.plateTop, palette.plateMid, palette.plateBottom],
                                       startPoint: .top, endPoint: .bottom)
                        if mode == .leica {
                            Circle().fill(Color(hk: 0xE30613))
                                .frame(width: 13, height: 13)
                                .padding(.top, 20).padding(.trailing, 80)
                                .shadow(color: .black.opacity(0.35), radius: 1.5, y: 1)
                        }
                    }
                    .frame(height: UIScreen.main.bounds.width > UIScreen.main.bounds.height ? 92 : 76)
                    Spacer()
                }
            }
            Canvas { ctx, size in
                let step: CGFloat = 6.5
                var y: CGFloat = 3
                while y < size.height {
                    var x: CGFloat = 3
                    while x < size.width {
                        let seed = sin(Double(x) * 12.9898 + Double(y) * 78.233) * 43758.5453
                        let frac = seed - floor(seed)
                        let jx = CGFloat(frac - 0.5) * 3.2
                        let jy = CGFloat((frac * 7.13).truncatingRemainder(dividingBy: 1) - 0.5) * 3.2
                        let r: CGFloat = 0.75 + CGFloat(frac) * 0.8
                        let light = frac > 0.5
                        ctx.fill(
                            Path(ellipseIn: CGRect(x: x + jx - r, y: y + jy - r, width: r * 2, height: r * 2)),
                            with: .color(light ? Color.white.opacity(0.055) : Color.black.opacity(0.16))
                        )
                        x += step
                    }
                    y += step
                }
            }
        }
        .drawingGroup()
    }
}

/// Brushed-metal top plate.
struct MetalPlateView: View {
    let palette: HKPalette
    var body: some View {
        ZStack {
            LinearGradient(colors: [palette.plateTop, palette.plateMid, palette.plateBottom],
                           startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in
                var y: CGFloat = 1
                var i = 0
                while y < size.height {
                    let alpha = (i % 2 == 0) ? 0.05 : 0.10
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 0.6)),
                             with: .color(i % 2 == 0 ? Color.white.opacity(alpha) : Color.black.opacity(alpha)))
                    y += 2.2
                    i += 1
                }
            }
            VStack {
                Rectangle().fill(Color.white.opacity(0.35)).frame(height: 0.7)
                Spacer()
                Rectangle().fill(Color.black.opacity(0.45)).frame(height: 1)
            }
        }
        .drawingGroup()
    }
}

/// Tiny slotted screw head, drawn.
struct ScrewView: View {
    var size: CGFloat = 9
    var angle: Double = 35
    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Color(hk: 0xC9CBCD), Color(hk: 0x6E7174)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().stroke(Color.black.opacity(0.5), lineWidth: 0.6)
            Rectangle().fill(Color.black.opacity(0.65))
                .frame(width: size * 0.78, height: 1.3)
                .rotationEffect(.degrees(angle))
        }
        .frame(width: size, height: size)
    }
}

/// Mechanical rotary dial: knurled tick ring, drag to rotate, snaps to steps.
struct RotaryDial: View {
    let title: String
    let valueLabel: String
    let index: Int
    let count: Int
    let palette: HKPalette
    var diameter: CGFloat = 58
    let onSelect: (Int) -> Void

    @State private var dragRotation: Double = 0
    @State private var startAngle: Double? = nil

    private var step: Double { count > 0 ? 360.0 / Double(count) : 30 }
    private var rotation: Double { Double(index) * step + dragRotation }

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                // fixed index marker at 12 o'clock
                TriangleShape()
                    .fill(palette.accent)
                    .frame(width: 8, height: 6)
                    .offset(y: -diameter / 2 - 4)
                // rotating knurled ring
                ZStack {
                    Circle().fill(LinearGradient(colors: [Color(hk: 0x3A3C3E), Color(hk: 0x17181A)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                    Circle().stroke(Color.black.opacity(0.7), lineWidth: 1)
                    ForEach(0..<36, id: \.self) { i in
                        Rectangle()
                            .fill(i % 3 == 0 ? Color.white.opacity(0.85) : Color.white.opacity(0.35))
                            .frame(width: i % 3 == 0 ? 1.8 : 1.1, height: i % 3 == 0 ? 7 : 4.5)
                            .offset(y: -diameter / 2 + 5)
                            .rotationEffect(.degrees(Double(i) * 10))
                    }
                    Circle().fill(LinearGradient(colors: [Color(hk: 0xD6D8DA), Color(hk: 0x8B8E91)],
                                                 startPoint: .top, endPoint: .bottom))
                        .frame(width: diameter * 0.52, height: diameter * 0.52)
                    Rectangle().fill(palette.accent)
                        .frame(width: 2.4, height: diameter * 0.20)
                        .offset(y: -diameter * 0.16)
                }
                .frame(width: diameter, height: diameter)
                .rotationEffect(.degrees(rotation))
                .shadow(color: Color.black.opacity(0.5), radius: 3, x: 0, y: 2)
            }
            .frame(width: diameter + 8, height: diameter + 10)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 2)
                    .onChanged { value in
                        let c = CGPoint(x: (diameter + 8) / 2, y: (diameter + 10) / 2)
                        let ang = atan2(Double(value.location.y - c.y), Double(value.location.x - c.x)) * 180 / .pi
                        if let s = startAngle {
                            var d = ang - s
                            while d > 180 { d -= 360 }
                            while d < -180 { d += 360 }
                            dragRotation = d
                        } else {
                            startAngle = ang
                        }
                    }
                    .onEnded { _ in
                        let steps = Int((dragRotation / step).rounded())
                        dragRotation = 0
                        startAngle = nil
                        if steps != 0 && count > 0 {
                            UISelectionFeedbackGenerator().selectionChanged()
                            let next = ((index + steps) % count + count) % count
                            onSelect(next)
                        }
                    }
            )
            EngravedLabel(text: title, size: 8, color: palette.plateText.opacity(0.75), tracking: 1.8)
            Text(valueLabel)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundColor(palette.plateText)
                .lineLimit(1)
        }
    }
}

struct TriangleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        p.closeSubpath()
        return p
    }
}

/// Corner brackets (viewfinder / focus reticle), drawn as one path.
struct CornerBrackets: Shape {
    var arm: CGFloat = 18
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let a = min(arm, min(rect.width, rect.height) / 2)
        // top-left
        p.move(to: CGPoint(x: rect.minX, y: rect.minY + a)); p.addLine(to: CGPoint(x: rect.minX, y: rect.minY)); p.addLine(to: CGPoint(x: rect.minX + a, y: rect.minY))
        // top-right
        p.move(to: CGPoint(x: rect.maxX - a, y: rect.minY)); p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY)); p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + a))
        // bottom-right
        p.move(to: CGPoint(x: rect.maxX, y: rect.maxY - a)); p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY)); p.addLine(to: CGPoint(x: rect.maxX - a, y: rect.maxY))
        // bottom-left
        p.move(to: CGPoint(x: rect.minX + a, y: rect.maxY)); p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY)); p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - a))
        return p
    }
}

/// Custom engraved toggle (no system green switch anywhere).
struct EngravedToggle: View {
    let title: String
    @Binding var isOn: Bool
    let palette: HKPalette
    var body: some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) { isOn.toggle() }
        } label: {
            HStack(spacing: 10) {
                EngravedLabel(text: title, size: 11, color: palette.bodyText, tracking: 1.6)
                Spacer()
                Text(isOn ? "ON" : "OFF")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundColor(isOn ? palette.accent : palette.dimText)
                ZStack(alignment: isOn ? .trailing : .leading) {
                    // 开关图标本身颜色区分：开=品牌色填充轨道+亮钮，关=灰轨道+灰钮
                    Capsule().fill(isOn
                        ? LinearGradient(colors: [palette.accent, palette.accent.opacity(0.75)],
                                         startPoint: .top, endPoint: .bottom)
                        : LinearGradient(colors: [Color(hk: 0x3A3A3C), Color(hk: 0x2A2A2C)],
                                         startPoint: .top, endPoint: .bottom))
                        .overlay(Capsule().stroke(isOn ? palette.accent : Color.white.opacity(0.22), lineWidth: 1))
                    Circle().fill(LinearGradient(colors: isOn
                                                 ? [Color.white, Color(hk: 0xE8E8E8)]
                                                 : [Color(hk: 0x8E8E93), Color(hk: 0x636366)],
                                                 startPoint: .top, endPoint: .bottom))
                        .overlay(Circle().stroke(Color.black.opacity(0.5), lineWidth: 0.6))
                        .frame(width: 20, height: 20)
                        .padding(2)
                }
                .frame(width: 46, height: 24)
            }
            .padding(.vertical, 7)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Engraved segmented selector: text items, orange underline for the active one.
struct EngravedSegmented: View {
    let title: String
    let items: [String]
    @Binding var selection: Int
    let palette: HKPalette
    var body: some View {
        HStack(spacing: 10) {
            EngravedLabel(text: title, size: 11, color: palette.bodyText, tracking: 1.6)
            Spacer()
            HStack(spacing: 14) {
                ForEach(Array(items.enumerated()), id: \.offset) { pair in
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        selection = pair.offset
                    } label: {
                        VStack(spacing: 3) {
                            Text(pair.element)
                                .font(.system(size: 12, weight: selection == pair.offset ? .bold : .regular, design: .monospaced))
                                .foregroundColor(selection == pair.offset ? palette.accent : palette.dimText)
                            Rectangle()
                                .fill(selection == pair.offset ? palette.accent : Color.clear)
                                .frame(width: 16, height: 2)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 7)
    }
}

/// Thin engraved slider row (tinted, mono readout).
struct EngravedSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let valueText: String
    let palette: HKPalette
    var onCommit: () -> Void = {}
    var body: some View {
        VStack(spacing: 2) {
            HStack {
                EngravedLabel(text: title, size: 11, color: palette.bodyText, tracking: 1.6)
                Spacer()
                Text(valueText)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.accent)
            }
            Slider(value: $value, in: range) { editing in
                if !editing { onCommit() }
            }
            .tint(palette.accent)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Shutter button

struct ShutterButton: View {
    let palette: HKPalette
    var mode: XCamMode = .kodak
    let isCapturing: Bool
    let onTap: () -> Void
    let onBurstStart: () -> Void
    let onBurstStop: () -> Void
    @State private var pressed = false
    @State private var bursting = false

    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Color(hk: 0x2C2D2F), Color(hk: 0x0E0F10)],
                                         startPoint: .top, endPoint: .bottom))
                .frame(width: 82, height: 82)
                .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 1))
            ForEach(0..<48, id: \.self) { i in
                Rectangle().fill(Color.white.opacity(0.22))
                    .frame(width: 1.2, height: 5)
                    .offset(y: -37)
                    .rotationEffect(.degrees(Double(i) * 7.5))
            }
            // 品牌快门钮：K金币 / 徕卡红点 / H橙 / AFP蓝 / FUJI红银
            Circle().fill(RadialGradient(colors: shutterColors,
                                         center: .init(x: 0.38, y: 0.32), startRadius: 2, endRadius: 34))
                .frame(width: 60, height: 60)
                .overlay(Circle().stroke(Color.black.opacity(0.45), lineWidth: 1))
                .overlay(Circle().stroke(shutterRing, lineWidth: 1.4).padding(3))
                .overlay(
                    Text(mode.shutterMark)
                        .font(.system(size: mode.shutterMark.count > 2 ? 11 : 20,
                                      weight: .heavy, design: mode == .hassel ? .serif : .default))
                        .foregroundColor(shutterMarkColor)
                        .shadow(color: Color.black.opacity(0.35), radius: 1, x: 0, y: 1)
                )
                .scaleEffect(pressed ? 0.92 : 1)
                .shadow(color: Color.black.opacity(0.55), radius: 4, x: 0, y: 3)
            if isCapturing {
                Circle().stroke(palette.accent, lineWidth: 2.5)
                    .frame(width: 72, height: 72)
                    .opacity(0.9)
            }
        }
        .frame(width: 86, height: 86)
        .contentShape(Circle())
        .gesture(
            LongPressGesture(minimumDuration: 0.45)
                .onEnded { _ in
                    bursting = true
                    onBurstStart()
                }
                .simultaneously(with: DragGesture(minimumDistance: 0)
                    .onChanged { _ in if !pressed { pressed = true } }
                    .onEnded { _ in
                        pressed = false
                        if bursting {
                            bursting = false
                            onBurstStop()
                        } else {
                            onTap()
                        }
                    }
                )
        )
        .animation(.easeOut(duration: 0.12), value: pressed)
    }
    private var shutterColors: [Color] {
        switch mode {
        case .kodak, .leica, .hassel, .afp, .fuji, .ricoh, .pana: return [Color(hk: 0xFFFFFF), Color(hk: 0xD8DADC), Color(hk: 0x8F9296)]
        }
    }
    private var shutterRing: Color {
        palette.accent
    }
    private var shutterMarkColor: Color { palette.accent }
}

// MARK: - Histogram / level

struct HistogramView: View {
    let bins: [Float]
    let palette: HKPalette
    var body: some View {
        Canvas { ctx, size in
            guard !bins.isEmpty else { return }
            let maxV = max(bins.max() ?? 1, 0.0001)
            let bw = size.width / CGFloat(bins.count)
            for (i, v) in bins.enumerated() {
                let h = max(1, CGFloat(v / maxV) * size.height)
                let rect = CGRect(x: CGFloat(i) * bw, y: size.height - h, width: max(1, bw - 0.5), height: h)
                ctx.fill(Path(rect), with: .color(Color.white.opacity(0.82)))
            }
            ctx.stroke(Path(CGRect(x: 0.5, y: 0.5, width: size.width - 1, height: size.height - 1)),
                       with: .color(palette.hairline), lineWidth: 1)
        }
        .background(Color.black.opacity(0.45))
    }
}

final class LevelManager: ObservableObject {
    @Published var rollDegrees: Double = 0
    @Published var pitchDegrees: Double = 0
    private let motion = CMMotionManager()
    func start() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 30.0
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let data else { return }
            // 水平仪倾角必须用重力向量算：attitude.roll 是绕机身长轴的
            // 欧拉角（屏幕左右边前后倾），不是取景画面里的地平线倾斜，
            // 竖握时还会串入俯仰，读数明显不对（实机 -60°）。
            // a=机身相对竖直的转角（0 竖屏 / ±90 横屏 / 180 倒置），
            // 再折到最近的 90° 整数倍，得到当前朝向下地平线偏差，
            // 竖屏横屏同一公式，不再靠 isLandscape 猜符号。
            let g = data.gravity
            let a = atan2(g.x, -g.y) * 180 / .pi
            self.rollDegrees = a - (a / 90).rounded() * 90
            // 俯仰：光轴相对水平面的仰角（平放屏幕朝上 +90，竖握 0，
            // 屏幕朝下平放 -90），供水平仪线上下偏移。
            let horiz = (g.x * g.x + g.y * g.y).squareRoot()
            self.pitchDegrees = atan2(-g.z, horiz) * 180 / .pi
        }
    }
    func stop() { motion.stopDeviceMotionUpdates() }
}

/// 取景帧小视图：唯一观察 PreviewFrameStore 的视图，30fps 只重绘这一层。
struct PreviewFrameView: View {
    @ObservedObject var store: PreviewFrameStore
    let authorized: Bool
    var permissionDenied: Bool = false
    let statusText: String
    let width: CGFloat
    let height: CGFloat
    var body: some View {
        ZStack {
            if let img = store.image {
                // 预览随整套 UI 一起转：连接角（RotationCoordinator）已把
                // 帧摆正到当前内容方向，景物不动靠连接角，不靠 UI 抵消。
                Image(uiImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: width, height: height)
                    .clipped()
                if !statusText.isEmpty {
                    Text(statusText)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Capsule().fill(Color.black.opacity(0.55)))
                        .offset(y: -height / 2 + 30)
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 26)).foregroundColor(Color.white.opacity(0.35))
                    Text(authorized ? "取景启动中…" : "需要相机权限")
                        .font(.system(size: 12)).foregroundColor(Color.white.opacity(0.55))
                    if permissionDenied {
                        Button("去系统设置开启") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16).padding(.vertical, 8)
                        .background(Capsule().fill(Color.white.opacity(0.18)))
                    }
                    if !statusText.isEmpty {
                        Text(statusText)
                            .font(.system(size: 11)).foregroundColor(Color.white.opacity(0.4))
                            .multilineTextAlignment(.center).padding(.horizontal, 18)
                    }
                }
            }
        }
        .frame(width: width, height: height)
    }
}

/// 意境水平仪小视图：唯一观察 LevelManager 的视图。
struct LevelOverlayView: View {
    @ObservedObject var level: LevelManager
    let isLandscape: Bool
    var body: some View {
        // rollDegrees 已是相对当前朝向的地平线偏差（见 LevelManager），
        // 横竖屏通用；俯仰把水平线上下推（仰拍线下移、俯拍线上移，
        // 同姿态仪），钳制 ±26pt 防冲出取景。
        let roll = level.rollDegrees
        let pitchOffset = CGFloat(max(-26, min(26, level.pitchDegrees * 0.55)))
        let aligned = abs(roll) < 1.0 && abs(level.pitchDegrees) < 2.0
        let lineColor = aligned ? Color(hk: 0x7ED957) : Color(hk: 0xFFD23F)
        VStack(spacing: 6) {
            ZStack {
                HStack(spacing: 34) {
                    Capsule().fill(lineColor).frame(width: 44, height: 2.4)
                    Capsule().fill(lineColor).frame(width: 44, height: 2.4)
                }
                .rotationEffect(.degrees(-roll))
                .offset(y: pitchOffset)
                .shadow(color: .black.opacity(0.6), radius: 3, y: 1)
                VStack(spacing: 3) {
                    Capsule().fill(Color.white.opacity(0.9)).frame(width: 2, height: 7)
                    Circle().stroke(aligned ? lineColor : Color.white.opacity(0.9), lineWidth: 1.8)
                        .frame(width: 9, height: 9)
                    Capsule().fill(Color.white.opacity(0.9)).frame(width: 2, height: 7)
                }
                .shadow(color: .black.opacity(0.6), radius: 3, y: 1)
            }
            .frame(width: 130, height: 34)
            Text(String(format: "%.1f°", roll))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(aligned ? Color(hk: 0x7ED957) : .white)
                .padding(.horizontal, 7).padding(.vertical, 2)
                .background(Capsule().fill(Color.black.opacity(0.45)))
        }
        .offset(y: 14)
        .allowsHitTesting(false)
    }
}

/// 设备方向监听（加速度计）：iPhone 屏幕旋转锁定时 UIDevice 方向通知
/// 不再更新界面，相机 App 需靠重力方向手动旋转 UI（同原相机取景）。
final class MotionOrientationMonitor: ObservableObject {
    @Published var orientation: UIDeviceOrientation = .portrait
    private let motion = CMMotionManager()
    private var pending: UIDeviceOrientation? = nil
    private var pendingCount = 0
    private var hasInitialOrientation = false
    // 30Hz 下连续 5 帧约 170ms，过滤临界角度的短暂抖动。
    private let requiredStableSamples = 5

    func start() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        pending = nil
        pendingCount = 0
        hasInitialOrientation = false
        motion.deviceMotionUpdateInterval = 1.0 / 30.0
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let g = data?.gravity else { return }
            // 平放时重力主要沿 z，保持上一方向，避免桌面误触发。
            guard (g.x * g.x + g.y * g.y).squareRoot() > 0.40 else { return }
            let angle = atan2(g.x, -g.y) * 180 / .pi
            let candidate: UIDeviceOrientation
            // 50° 才进入横屏，给 45° 分界留出缓冲区。
            // CoreMotion 重力坐标与 UIDeviceOrientation 的 left/right 命名相反：
            // 设备向左转时 g.x 为正，因此映射到 landscapeLeft。
            // 本 App 不支持倒置 UI，接近 ±180° 时保持竖屏，不把预览单独转 180°。
            switch angle {
            case 50..<130: candidate = .landscapeLeft
            case -130 ..< -50: candidate = .landscapeRight
            default: candidate = .portrait
            }
            // 首帧直接确定初始握持方向，避免横屏启动时先显示一帧竖屏。
            if !self.hasInitialOrientation {
                self.hasInitialOrientation = true
                self.orientation = candidate
                self.pending = nil
                self.pendingCount = 0
                return
            }
            if candidate == self.orientation {
                self.pending = nil
                self.pendingCount = 0
                return
            }
            if self.pending == candidate {
                self.pendingCount += 1
            } else {
                self.pending = candidate
                self.pendingCount = 1
            }
            if self.pendingCount >= self.requiredStableSamples {
                self.orientation = candidate
                self.pending = nil
                self.pendingCount = 0
            }
        }
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
        pending = nil
        pendingCount = 0
    }
}

/// Watches hardware volume buttons via AVAudioSession KVO.
final class VolumeShutterMonitor: NSObject, ObservableObject {
    @Published var triggerCount = 0
    private var observation: NSKeyValueObservation?
    private var lastFire: Date = .distantPast
    var enabled = false {
        didSet { enabled ? start() : stop() }
    }
    private func start() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.mixWithOthers])
        try? session.setActive(true)
        observation?.invalidate()
        observation = session.observe(\.outputVolume, options: [.new]) { [weak self] _, _ in
            guard let self, self.enabled else { return }
            let now = Date()
            guard now.timeIntervalSince(self.lastFire) > 0.35 else { return }
            self.lastFire = now
            DispatchQueue.main.async { self.triggerCount += 1 }
        }
    }
    private func stop() {
        observation?.invalidate()
        observation = nil
    }
}


/// 语音识别快门：Speech 中文识别，听到「拍照」或「茄子」触发快门。
/// 防重复触发间隔 2.5 秒；触发/出错后重启识别会话清空上下文，
/// 避免同一句被 partial 结果反复命中。
final class VoiceShutterMonitor: NSObject, ObservableObject {
    @Published var triggerCount = 0
    @Published var statusText: String? = nil
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var lastFire: Date = .distantPast
    private(set) var running = false

    func start() {
        guard !running else { return }
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard let self else { return }
                guard status == .authorized else {
                    self.statusText = "语音识别未授权，请在系统设置里允许"
                    return
                }
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        if granted { self.beginSession() }
                        else { self.statusText = "麦克风未授权，语音快门不可用" }
                    }
                }
            }
        }
    }

    private func beginSession() {
        guard !running, let recognizer, recognizer.isAvailable else {
            if recognizer?.isAvailable == false { statusText = "中文语音识别暂不可用" }
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement,
                                    options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            if recognizer.supportsOnDeviceRecognition {
                req.requiresOnDeviceRecognition = true
            }
            request = req
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.removeTap(onBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                self?.request?.append(buffer)
            }
            engine.prepare()
            try engine.start()
            running = true
            statusText = "语音快门监听中，说「拍照」或「茄子」"
            task = recognizer.recognitionTask(with: req) { [weak self] result, error in
                guard let self else { return }
                if let text = result?.bestTranscription.formattedString,
                   text.contains("拍照") || text.contains("茄子") {
                    let now = Date()
                    if now.timeIntervalSince(self.lastFire) > 2.5 {
                        self.lastFire = now
                        DispatchQueue.main.async { self.triggerCount += 1 }
                    }
                    self.restart()  // 清空上下文，防同一句重复触发
                    return
                }
                if error != nil || result?.isFinal == true {
                    self.restart()
                }
            }
        } catch {
            statusText = "语音快门启动失败"
            stop()
        }
    }

    private func restart() {
        let wasRunning = running
        stop()
        guard wasRunning else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            self?.beginSession()
        }
    }

    func stop() {
        running = false
        task?.cancel(); task = nil
        request?.endAudio(); request = nil
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
    }
}

/// Per-mode shutter sounds: real wav recordings embedded in XCamData
/// (Kodak wind-on / Leica crisp / Hasselblad mirror slap; AFP borrows Leica).
/// Falls back to a synthesized click if decoding ever fails.
final class ShutterSound {
    static let shared = ShutterSound()
    private var players: [String: AVAudioPlayer] = [:]
    private var fallback: AVAudioPlayer?
    private init() {
        for mode in XCamMode.allCases {
            if let data = XCamAssets.shutterWAV(key: mode.rawValue),
               let player = try? AVAudioPlayer(data: data) {
                player.prepareToPlay()
                players[mode.rawValue] = player
            }
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("xcam_click.wav")
        if !FileManager.default.fileExists(atPath: url.path) {
            try? Self.makeClickWAV().write(to: url)
        }
        fallback = try? AVAudioPlayer(contentsOf: url)
        fallback?.prepareToPlay()
    }
    private var stylePlayers: [String: AVAudioPlayer] = [:]
    /// style: classic=机身原声 / hassel=哈苏镜间 / leica=徕卡布帘 / fuji=富士轻脆
    ///        kodak=柯达胶片机 / afp=新闻连拍感 / off=关闭（合成拟真各品牌特征）
    func play(mode: XCamMode, style: String = "classic") {
        guard style != "off" else { return }
        // v1.4.4：真实相机快门录音（CC0，见 XCamShutterData 来源标注），
        // 干脆利落咔嚓；解码失败才回退合成/机身原声。
        if stylePlayers[style] == nil, style.hasPrefix("orig_"),
           let data = XCamAssets.shutterWAV(key: String(style.dropFirst("orig_".count))),
           let player = try? AVAudioPlayer(data: data) {
            player.prepareToPlay()
            stylePlayers[style] = player
        }
        if stylePlayers[style] == nil,
           let data = XCamShutterData.wav(style: style),
           let player = try? AVAudioPlayer(data: data) {
            player.prepareToPlay()
            stylePlayers[style] = player
        }
        if let player = stylePlayers[style] {
            player.currentTime = 0
            player.play()
            return
        }
        if style != "classic" {
            if stylePlayers[style] == nil,
               let player = try? AVAudioPlayer(data: Self.makeStyleWAV(style)) {
                player.prepareToPlay()
                stylePlayers[style] = player
            }
            if let player = stylePlayers[style] {
                player.currentTime = 0
                player.play()
                return
            }
        }
        if let player = players[mode.rawValue] {
            player.currentTime = 0
            player.play()
        } else {
            fallback?.currentTime = 0
            fallback?.play()
        }
    }
    // 真实相机快门声合成（查证特征）：宽带机械噪声峰值 1.2–4.8kHz、
    // 起音 <5ms、总时长 28–52ms 量级、帘幕开/合两声咔嚓（第二声略低）、
    // 单反另有反光板撞击的短促宽带 thud（非低频正弦）。禁止乐器感
    // 低频正弦共振（旧版 bodyFreq 105–620Hz 正弦 = 咚咚声根因）。
    // 实现：高通滤波白噪声瞬态（咔）+ 带通噪声短尾（嚓）+ 极短金属
    // 噪声共振（2–3.5kHz 带通噪声，非正弦），品牌差异只在两声间隔、
    // 亮度（高通截止）、反光板有无与尾巴长度。
    private static func makeStyleWAV(_ style: String) -> Data {
        let sampleRate = 44100
        // 两声间隔(s) / 亮度0-1 / 反光板强度 / 总时长
        let gap: Double, bright: Double, mirror: Double, duration: Double
        switch style {
        case "hassel": gap = 0.055; bright = 0.45; mirror = 0.9; duration = 0.30 // 镜间+反光板，沉但咔嚓分明
        case "leica":  gap = 0.070; bright = 0.55; mirror = 0;   duration = 0.24 // 布帘两声柔和
        case "fuji":   gap = 0.042; bright = 0.85; mirror = 0;   duration = 0.20 // 轻脆短促
        case "kodak":  gap = 0.060; bright = 0.65; mirror = 0.2; duration = 0.34 // 胶片机+过片摩擦尾
        case "afp":    gap = 0.038; bright = 0.80; mirror = 0.5; duration = 0.26 // 新闻机干脆
        case "nikon":  gap = 0.048; bright = 0.70; mirror = 1.0; duration = 0.32 // 单反反光板+帘幕
        case "canon":  gap = 0.058; bright = 0.60; mirror = 0.7; duration = 0.30
        case "sony":   gap = 0.040; bright = 0.75; mirror = 0;   duration = 0.20 // 微单帘幕干净
        case "rollei": gap = 0.052; bright = 0.50; mirror = 0;   duration = 0.32 // 双反镜间+摇把尾
        default:       gap = 0.050; bright = 0.65; mirror = 0.3; duration = 0.24
        }
        let frames = Int(Double(sampleRate) * duration)
        var raw = [Double](repeating: 0, count: frames)
        var rng: UInt64 = 0x9E3779B97F4A7C15
        func noise() -> Double {
            rng ^= rng << 13; rng ^= rng >> 7; rng ^= rng << 17
            return Double(Int64(bitPattern: rng % 20000)) / 10000.0 - 1.0
        }
        // 一声咔嚓：高通噪声瞬态(起音<2ms) + 带通噪声短尾；全程无正弦
        // 状态在闭包外按声独立维护，避免跨声串扰
        func click(start: Double, amp: Double, brightScale: Double, tail: Double) {
            let s0 = Int(start * Double(sampleRate))
            var hpPrevIn = 0.0, hpPrevOut = 0.0
            var bp1 = 0.0, bp2 = 0.0
            // 高通系数：bright 越高截止越高、声音越亮脆
            let hpA = 0.72 + 0.24 * bright * brightScale
            let bpF = 0.32 + 0.30 * bright * brightScale  // 带通中心 ~2-3.5kHz
            let n = Int(0.09 * Double(sampleRate))
            for k in 0..<n {
                let idx = s0 + k
                guard idx < frames else { break }
                let t = Double(k) / Double(sampleRate)
                let w = noise()
                let hp = hpA * (hpPrevOut + w - hpPrevIn)
                hpPrevIn = w; hpPrevOut = hp
                // 二阶带通（噪声共振，金属帘幕质感）
                bp1 += bpF * (w - bp1)
                bp2 += bpF * (bp1 - bp2)
                let band = (bp1 - bp2) * 2.2
                let env = exp(-t * tail) * (t < 0.0015 ? t / 0.0015 : 1.0)
                raw[idx] += (hp * 0.85 + band * 0.55) * env * amp
            }
        }
        // 反光板撞击：宽带噪声短 thud（低通噪声，仍非正弦咚声）
        func mirrorSlap(start: Double, amp: Double) {
            guard amp > 0 else { return }
            let s0 = Int(start * Double(sampleRate))
            var lp = 0.0
            let n = Int(0.05 * Double(sampleRate))
            for k in 0..<n {
                let idx = s0 + k
                guard idx < frames else { break }
                let t = Double(k) / Double(sampleRate)
                lp += 0.16 * (noise() - lp)
                raw[idx] += lp * 2.4 * exp(-t * 95) * amp
            }
        }
        mirrorSlap(start: 0, amp: mirror * 0.55)
        click(start: mirror > 0 ? 0.012 : 0, amp: 1.0, brightScale: 1.0, tail: 150)
        click(start: gap, amp: 0.82, brightScale: 0.82, tail: 175)  // 第二声略低略弱
        if mirror > 0 { mirrorSlap(start: gap + 0.055, amp: mirror * 0.38) } // 反光板落下
        if style == "kodak" || style == "rollei" {
            // 过片摩擦尾：带通噪声扫动（非乐器音）
            let s0 = Int(0.17 * Double(sampleRate))
            var bp = 0.0
            for k in 0..<Int(0.13 * Double(sampleRate)) {
                let idx = s0 + k
                guard idx < frames else { break }
                let t = Double(k) / Double(sampleRate)
                bp += (0.10 + 0.25 * t) * (noise() - bp)
                raw[idx] += bp * 0.55 * exp(-t * 16) * (0.6 + 0.4 * sin(2 * .pi * 22 * t))
            }
            click(start: duration - 0.045, amp: 0.4, brightScale: 0.9, tail: 200)
        }
        if style == "afp" { click(start: 0.15, amp: 0.9, brightScale: 1.0, tail: 160)
                            click(start: 0.15 + gap, amp: 0.75, brightScale: 0.85, tail: 180) }
        // 软限幅 + 淡出，不做低通闷化（保留咔嚓高频）
        var samples = [Int16](repeating: 0, count: frames)
        for i in 0..<frames {
            var v = tanh(raw[i] * 1.25) * 0.94
            let fadeOut = min(1.0, Double(frames - i) / 1200.0)
            v *= fadeOut
            samples[i] = Int16(max(-1.0, min(1.0, v)) * 30000)
        }
        var data = Data()
        func append32(_ x: UInt32) { var y = x.littleEndian; data.append(Data(bytes: &y, count: 4)) }
        func append16(_ x: UInt16) { var y = x.littleEndian; data.append(Data(bytes: &y, count: 2)) }
        let byteCount = UInt32(frames * 2)
        data.append("RIFF".data(using: .ascii)!); append32(36 + byteCount)
        data.append("WAVEfmt ".data(using: .ascii)!); append32(16); append16(1); append16(1)
        append32(UInt32(sampleRate)); append32(UInt32(sampleRate * 2)); append16(2); append16(16)
        data.append("data".data(using: .ascii)!); append32(byteCount)
        for sample in samples { var x = sample.littleEndian; data.append(Data(bytes: &x, count: 2)) }
        return data
    }
    private static func makeClickWAV() -> Data {
        let sampleRate = 44100
        let duration = 0.14
        let frames = Int(Double(sampleRate) * duration)
        var samples = [Int16](repeating: 0, count: frames)
        var rng: UInt64 = 0x9E3779B97F4A7C15
        func noise() -> Double {
            rng ^= rng << 13; rng ^= rng >> 7; rng ^= rng << 17
            return Double(Int64(bitPattern: rng % 20000)) / 10000.0 - 1.0
        }
        for i in 0..<frames {
            let t = Double(i) / Double(sampleRate)
            var v = 0.0
            for start in [0.0, 0.055] where t >= start {
                let dt = t - start
                v += noise() * exp(-dt * 260) * 0.85
                v += sin(2 * .pi * 2100 * dt) * exp(-dt * 180) * 0.35
                v += sin(2 * .pi * 340 * dt) * exp(-dt * 90) * 0.30
            }
            let clamped = max(-1.0, min(1.0, v))
            samples[i] = Int16(clamped * 30000)
        }
        var data = Data()
        func append32(_ v: UInt32) { var x = v.littleEndian; data.append(Data(bytes: &x, count: 4)) }
        func append16(_ v: UInt16) { var x = v.littleEndian; data.append(Data(bytes: &x, count: 2)) }
        let byteCount = UInt32(frames * 2)
        data.append("RIFF".data(using: .ascii)!)
        append32(36 + byteCount)
        data.append("WAVEfmt ".data(using: .ascii)!)
        append32(16); append16(1); append16(1)
        append32(UInt32(sampleRate)); append32(UInt32(sampleRate * 2)); append16(2); append16(16)
        data.append("data".data(using: .ascii)!)
        append32(byteCount)
        for sample in samples { var x = sample.littleEndian; data.append(Data(bytes: &x, count: 2)) }
        return data
    }
}

// MARK: - Drawn camera body illustration (picker cards)

struct BodyIllustration: View {
    let theme: XCamMode
    let palette: HKPalette
    var height: CGFloat = 150
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let lensD = min(w * 0.46, h * 0.72)
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(LinearGradient(colors: [palette.bodyTop, palette.bodyBottom],
                                         startPoint: .top, endPoint: .bottom))
                // top plate strip
                VStack(spacing: 0) {
                    ZStack {
                        LinearGradient(colors: [palette.plateTop, palette.plateMid, palette.plateBottom],
                                       startPoint: .top, endPoint: .bottom)
                        HStack(spacing: 6) {
                            badge
                            EngravedLabel(text: theme.englishName, size: theme == .hassel ? 8 : 10,
                                          color: palette.plateText, tracking: 0.8)
                            Spacer()
                            // drawn dial on the plate
                            ZStack {
                                Circle().fill(Color(hk: 0x1B1C1E))
                                ForEach(0..<24, id: \.self) { i in
                                    Rectangle().fill(Color.white.opacity(0.5))
                                        .frame(width: 1, height: 3.2)
                                        .offset(y: -10)
                                        .rotationEffect(.degrees(Double(i) * 15))
                                }
                                Circle().fill(Color(hk: 0xC9CBCD)).frame(width: 11, height: 11)
                            }
                            .frame(width: 25, height: 25)
                            Circle().fill(palette.accent).frame(width: 12, height: 12)
                                .overlay(Circle().stroke(Color.black.opacity(0.4), lineWidth: 1))
                        }
                        .padding(.horizontal, 10)
                    }
                    .frame(height: h * 0.27)
                    if theme == .kodak || theme == .afp || theme == .fuji {
                        Rectangle().fill(theme == .kodak ? Color(hk: 0xE31837)
                                         : (theme == .fuji ? Color(hk: 0xE60012) : Color(hk: 0x3D8BDB)))
                            .frame(height: 3)
                    }
                    Spacer()
                }
                // lens: concentric drawn rings
                ZStack {
                    Circle().fill(Color(hk: 0x141516)).frame(width: lensD, height: lensD)
                    Circle().stroke(Color.white.opacity(0.20), lineWidth: 1).frame(width: lensD, height: lensD)
                    ForEach(0..<60, id: \.self) { i in
                        Rectangle().fill(Color.white.opacity(0.30))
                            .frame(width: 1, height: lensD * 0.045)
                            .offset(y: -lensD * 0.45)
                            .rotationEffect(.degrees(Double(i) * 6))
                    }
                    Circle().fill(LinearGradient(colors: [Color(hk: 0x33363A), Color(hk: 0x101214)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: lensD * 0.75, height: lensD * 0.75)
                    Circle().fill(RadialGradient(colors: [Color(hk: 0x2E4A5E), Color(hk: 0x0A1218), Color.black],
                                                 center: .init(x: 0.38, y: 0.34), startRadius: 2, endRadius: lensD * 0.3))
                        .frame(width: lensD * 0.53, height: lensD * 0.53)
                    Circle().fill(Color.white.opacity(0.28)).frame(width: lensD * 0.11, height: lensD * 0.11)
                        .offset(x: -lensD * 0.12, y: -lensD * 0.14).blur(radius: 2)
                    Text(theme == .hassel ? "45" : (theme == .leica ? "35" : (theme == .fuji ? "23" : "50")))
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(Color.white.opacity(0.75))
                        .offset(y: lensD * 0.40)
                }
                .position(x: w * 0.36, y: h * 0.63)
                // grip ridges
                VStack(spacing: 4) {
                    ForEach(0..<6, id: \.self) { _ in
                        Capsule().fill(Color.black.opacity(0.35))
                            .frame(width: w * 0.16, height: 3)
                    }
                }
                .position(x: w * 0.86, y: h * 0.66)
                ScrewView(angle: 24).position(x: 12, y: h - 12)
                ScrewView(angle: 71).position(x: w - 12, y: h - 12)
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.14), lineWidth: 1))
    }

    @ViewBuilder
    private var badge: some View {
        switch theme {
        case .kodak:
            Text("K").font(.system(size: 13, weight: .heavy))
                .foregroundColor(Color(hk: 0xE31837))
                .frame(width: 22, height: 22)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.85)))
        case .leica:
            Circle().fill(Color(hk: 0xE30613)).frame(width: 17, height: 17)
                .overlay(Circle().stroke(Color.black.opacity(0.25), lineWidth: 0.8))
        case .hassel:
            Text("H").font(.system(size: 13, weight: .bold, design: .serif))
                .foregroundColor(palette.plateText)
                .frame(width: 22, height: 22)
                .overlay(Circle().stroke(palette.plateText.opacity(0.7), lineWidth: 1.2))
        case .afp:
            Text("AFP").font(.system(size: 10, weight: .heavy))
                .foregroundColor(.white)
                .padding(.horizontal, 5).frame(height: 20)
                .background(RoundedRectangle(cornerRadius: 4).fill(Color(hk: 0x1B5FA8)))
        case .fuji:
            Text("FUJI").font(.system(size: 8.5, weight: .heavy))
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Color(hk: 0xE60012)))
        case .ricoh:
            Text("GR").font(.system(size: 11, weight: .heavy, design: .monospaced))
                .foregroundColor(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color(hk: 0x141516)))
                .overlay(Circle().stroke(Color(hk: 0x3FAE6A), lineWidth: 1.6))
        case .pana:
            Text("S").font(.system(size: 12, weight: .bold, design: .serif))
                .foregroundColor(Color(hk: 0xE6F4F6))
                .frame(width: 26, height: 26)
                .background(Circle().fill(Color(hk: 0x14343A)))
                .overlay(Circle().stroke(Color(hk: 0x28C8D2), lineWidth: 1.4))
        }
    }
}

// MARK: - Main view


/// 焦段刻度线：靠近当前变焦位置的刻度变长变亮（高斯权重），
/// 捏合连续变焦时高亮带随 frac 滚动。独立视图避免类型检查超时。
struct FocalTicksView: View {
    let frac: Double
    let accent: Color
    var body: some View {
        Canvas { ctx, size in
            let centerX: CGFloat = size.width * CGFloat(frac)
            var x: CGFloat = 4
            var i = 0
            while x < size.width - 3 {
                let d = Double(x - centerX)
                let w: Double = exp(-d * d / 1352.0)
                let long = i % 5 == 0
                let len: CGFloat = (long ? 5 : 3) + CGFloat(w) * 6
                var top = Path()
                top.move(to: CGPoint(x: x, y: 1))
                top.addLine(to: CGPoint(x: x, y: 1 + len))
                var bot = Path()
                bot.move(to: CGPoint(x: x, y: size.height - 1))
                bot.addLine(to: CGPoint(x: x, y: size.height - 1 - len))
                let color: Color = w > 0.45 ? accent.opacity(0.45 + 0.55 * w)
                    : (long ? accent.opacity(0.45) : Color.white.opacity(0.30))
                let lw: CGFloat = w > 0.45 ? 1.2 : 0.8
                ctx.stroke(top, with: .color(color), lineWidth: lw)
                ctx.stroke(bot, with: .color(color), lineWidth: lw)
                x += 6
                i += 1
            }
        }
    }
}

struct TopItemDropDelegate: DropDelegate {
    let target: String
    @Binding var dragging: String?
    let move: (String, String) -> Void
    func dropEntered(info: DropInfo) {
        guard let dragging, dragging != target else { return }
        withAnimation(.easeInOut(duration: 0.18)) { move(dragging, target) }
    }
    func performDrop(info: DropInfo) -> Bool { dragging = nil; return true }
    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .move) }
}

/// sheet 背景（presentationBackground 需 iOS 16.4+，低版本靠内容底色铺满）。
/// 必须与内容同为 bodyTop→bodyBottom 渐变：此前纯色 bodyBottom，
/// 内容渐变没铺到的右边露出一条异色竖条（双层边框观感）。
struct SheetBackground: ViewModifier {
    let palette: HKPalette
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content.presentationBackground(LinearGradient(
                colors: [palette.bodyTop, palette.bodyBottom],
                startPoint: .top, endPoint: .bottom))
        } else {
            content
        }
    }
}

/// 在应用固定竖屏的前提下，让全屏子页面与相机握持方向一致。
/// 只旋转页面容器，不改变系统 scene orientation，避免 sheet/fullScreenCover
/// 与相机预览各自触发一套系统旋转。
struct OrientationRotatedContainer<Content: View>: View {
    let orientation: UIDeviceOrientation
    let content: (CGSize) -> Content

    var body: some View {
        GeometryReader { geo in
            let landscape = orientation.isLandscape
            let angle: Double = orientation == .landscapeLeft ? -90
                : (orientation == .landscapeRight ? 90 : 0)
            content(geo.size)
                .frame(width: landscape ? geo.size.height : geo.size.width,
                       height: landscape ? geo.size.width : geo.size.height)
                .rotationEffect(.degrees(angle), anchor: .center)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
                .clipped()
        }
        .background(Color.black.ignoresSafeArea())
    }
}

struct ContentView: View {
    @StateObject private var camera = CameraManager()
    // 水平仪 30Hz 发布：只让水平仪小视图观察，父视图用 @State 存引用不订阅，
    // 否则整个拍摄页每帧重绘（取景卡顿）。
    @State private var level = LevelManager()
    @StateObject private var volumeMonitor = VolumeShutterMonitor()
    @StateObject private var motionOrientation = MotionOrientationMonitor()
    @StateObject private var voiceShutter = VoiceShutterMonitor()

    private enum Phase { case picker, camera }
    @State private var phase: Phase = .camera  // 冷启动直接进上次机身取景（currentModeKey 持久化），选择机身页只从左上入口手动进

    // 当前机身模式 + 该模式独立设置（每模式一份 ModeSettings，UserDefaults 按模式存）
    @AppStorage("xcam.currentMode") private var currentModeKey = "kodak"
    @State private var settings = ModeSettings.load(for: .kodak)

    // 全局设置（不随模式变）
    @AppStorage("hk.grid") private var gridMode = 1          // 0 off, 1 thirds, 2 golden
    @AppStorage("hk.level") private var showLevel = true
    @AppStorage("hk.histogram") private var showHistogram = false
    @AppStorage("hk.volumeShutter") private var volumeShutter = false
    @AppStorage("hk.timer") private var timerSeconds = 0
    @AppStorage("hk.peaking") private var peaking = false
    @AppStorage("hk.zebra") private var zebra = false
    @AppStorage("hk.proRAW") private var useProRAWStored = false
    @AppStorage("hk.heif") private var useHEIFStored = true
    @AppStorage("hk.jpegQuality") private var jpegQualityStored = 0.92
    @AppStorage("xcam.developAnim") private var developAnim = true
    @AppStorage("xcam.developSpeed") private var developSpeed = 2.2
    @AppStorage("xcam.shutterSound") private var shutterSoundOn = true
    @AppStorage("xcam.shutterStyle") private var shutterStyle = "classic"  // classic/hassel/leica/fuji/kodak/afp/nikon/canon/sony/rollei/off
    @AppStorage("xcam.voiceShutter") private var voiceShutterOn = false  // 语音识别快门：拍照/茄子
    @AppStorage("xcam.autoLandscape") private var autoLandscape = true  // 关：界面不随握持旋转（躺床上用）
    @AppStorage("xcam.saveOriginal") private var saveOriginal = false
    @AppStorage("xcam.livePhoto") private var livePhotoOn = false  // Live 图开关  // 成片外同时保存原图
    @AppStorage("xcam.locationOff") private var locationOff = false  // 关闭地理位置总开关
    @AppStorage("xcam.portraitBlur") private var portraitBlurStored = false
    @State private var developProgress: Double = 1
    @State private var showDevelop = false
    @State private var developSnapshot: UIImage? = nil
    @State private var developMode: XCamMode = .kodak

    @AppStorage("xcam.hdrOn") private var hdrOn = true
    @State private var showSkinPicker = false
    @State private var showFilterPicker = false
    @State private var filterCategory = "全部"
    @State private var showDarkroom = false
    @State private var showTopPanel = false
    @AppStorage("xcam.topOrder") private var topOrderRaw = "flash,format,hdr,live,night,texture,grid,level,histogram,peaking,zebra"
    @AppStorage("xcam.topPinned") private var topPinnedRaw = ""
    @State private var draggingTopItem: String? = nil
    @State private var showFramePicker = false
    @State private var framePreviews: [FrameStyle: UIImage] = [:]
    @State private var showFrameTextInPicker = false
    @State private var frameTab = "Logo"
    @State private var frameTextLocal = FrameTextSettings.load()
    @State private var pinchBaseZoom: CGFloat = 1
    @State private var zoomHUDUntil: Date = .distantPast
    @State private var evDragBase: Double? = nil
    @State private var evHUDUntil: Date = .distantPast
    @State private var isPinching = false
    @State private var selectedFocal = "1×"
    @State private var showPro = false
    @State private var showSettings = false
    @State private var showGallery = false
    @State private var importingLUT = false
    @State private var luts: [CubeLUT] = []
    @State private var customPresets: [FilmPreset] = []
    /// 长按删除（隐藏）的内置滤镜 key 集合，持久保存，可恢复
    @State private var hiddenLUTs: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "xcam.hiddenLUTs") ?? [])
    @State private var logOn = false
    @State private var focusPoint: CGPoint? = nil
    @State private var focusScale: CGFloat = 1.6
    @State private var intervalCount = 10
    @State private var intervalSeconds = 5
    @State private var manualFocusOn = false
    @State private var manualFocusValue = 0.5
    @State private var showManualParams = false
    @State private var deviceOrientation: UIDeviceOrientation = .portrait
    @Environment(\.scenePhase) private var scenePhase
    @State private var interfaceIsLandscape = false
    /// 横屏布局：设备横握或界面已横屏都走左取景右控制列
    // 界面恒竖屏（同系统相机）：横屏靠手动旋转整套内容，
    // 不再让系统转界面——两套旋转叠加正是横屏取景错位根因。
    private var isLandscapeUI: Bool { autoLandscape && deviceOrientation.isLandscape }
    /// 是否在拍摄界面：进机身选择/设置/暗房/相册时停 session，绿灯熄灭
    private var cameraSurfaceActive: Bool {
        phase == .camera && !showSettings && !showDarkroom && !showGallery
    }
    private func syncCameraSession() {
        if cameraSurfaceActive {
            camera.resumeSession()
            if showLevel { level.start() }
        } else {
            camera.suspendSession()
            level.stop()
        }
    }
    /// 界面未随握持旋转（方向锁定等）时，整套取景 UI 手动旋转的角度；
    /// 界面已横屏时为 0，避免双重旋转。landscapeLeft 机顶朝左，
    /// 内容顶边须朝左 = 逆时针 -90°（SwiftUI 正角为顺时针）；
    /// 此前符号反了，横屏控件与取景横竖错位（录屏实证）。
    private var controlRotation: Double {
        guard autoLandscape else { return 0 }
        switch deviceOrientation {
        case .landscapeLeft: return -90
        case .landscapeRight: return 90
        default: return 0  // 倒置不转（同系统相机）
        }
    }

    private let bodies: [XCamMode] = [.kodak, .leica, .hassel, .afp, .fuji, .ricoh, .pana]
    private let aspects: [AspectMode] = [.portrait34, .film32, .x2d, .wide, .xpan, .square]
    private let modes: [ShootMode] = [.normal, .hq, .hqRaw, .up, .fast, .night, .live, .doubleExp, .pano, .halfFrame]
    private let frameStyles: [FrameStyle] = [.kodak, .leica, .hasselWide, .afp, .fuji, .ricoh, .pana, .kodakMarkTL, .kodakMarkBL, .classic, .params, .luna, .noel, .none]

    private var xcamMode: XCamMode { XCamMode(rawValue: currentModeKey) ?? .kodak }
    private var palette: HKPalette { hkPalette(for: xcamMode) }
    private var aspect: AspectMode { AspectMode.fromStorageKey(settings.aspectKey) ?? .film32 }
    private var shootMode: ShootMode { ShootMode.fromStorageKey(settings.shootModeKey) ?? .normal }
    /// 设置里选中的边框样式（frameOn=false 时成片不加框，但样式仍记住）
    private var frameStyle: FrameStyle { FrameStyle.fromStorageKey(settings.frameKey) ?? .classic }
    private var modeIndex: Int { modes.firstIndex(of: shootMode) ?? 0 }
    /// 全景按机身命名（对齐原版：KODAK 全景 / 全景 AFP / 哈苏宽幅全景）
    private func shootModeName(_ m: ShootMode) -> String {
        guard m == .pano else { return m.name }
        switch xcamMode {
        case .kodak: return "柯达全景"
        case .afp: return "法新社全景"
        case .hassel: return "哈苏宽幅全景"
        case .leica: return "徕卡全景"
        case .fuji: return "富士全景"
        case .ricoh: return "GR全景"
        case .pana: return "LUMIX全景"
        }
    }
    private var shootModeDisplayName: String { shootModeName(shootMode) }
    private var bodyIndex: Int { bodies.firstIndex(of: xcamMode) ?? 0 }
    private var aspectIndex: Int { aspects.firstIndex(of: aspect) ?? 0 }
    private var currentPresetName: String {
        if logOn { return "Log" }
        if settings.lutChoice.hasPrefix("builtin:"),
           let m = XCamMode(rawValue: String(settings.lutChoice.dropFirst("builtin:".count))) {
            return m.lutName
        }
        if settings.lutChoice.hasPrefix("imported:") {
            let id = String(settings.lutChoice.dropFirst("imported:".count))
            if let lut = luts.first(where: { $0.id == id }) { return lut.name }
        }
        if settings.lutChoice.hasPrefix("bin:") {
            let id = String(settings.lutChoice.dropFirst("bin:".count))
            if let e = BinLUTs.entry(id) { return e.name }
        }
        return camera.preset.name
    }

    /// 顶部质感胶囊：随当前滤镜变化（机身字母 + 当前滤镜短名），
    /// 换滤镜立即更新，不再是写死的「F质感」。
    private var textureChipLabel: String {
        let letter: String
        switch xcamMode {
        case .kodak: letter = "K"
        case .leica: letter = "L"
        case .hassel: letter = "H"
        case .afp: letter = "AFP"
        case .fuji: letter = "F"
        case .ricoh: letter = "GR"
        case .pana: letter = "L"
        }
        var name = currentPresetName
        for prefix in ["★ iPhone·", "★ 人像·", "★ ", "法新社-", "徕卡-", "理光 ", "松下 "] {
            if name.hasPrefix(prefix) { name = String(name.dropFirst(prefix.count)) }
        }
        if name.count > 9 { name = String(name.prefix(9)) }
        return "\(letter)·\(name)"
    }

    var body: some View {
        GeometryReader { geo in
        ZStack {
            Color.black.ignoresSafeArea()
            switch phase {
            case .picker:
                pickerView.transition(.opacity)
            case .camera:
                cameraView.transition(.opacity)
            }
        }
        .onAppear {
            phase = .camera  // 大退重开也直进上次机身取景，不回选择机身页
            UIDevice.current.beginGeneratingDeviceOrientationNotifications()
            motionOrientation.start()
            deviceOrientation = autoLandscape ? motionOrientation.orientation : .portrait
            camera.setDeviceOrientation(deviceOrientation)
            camera.setRotationLocked(!autoLandscape)
            loadCustomPresets()
            loadStoredLUTs()
            applyStoredConfig()
            camera.start()
            volumeMonitor.enabled = volumeShutter
            if voiceShutterOn { voiceShutter.start() }
            if showLevel { level.start() }
        }
        .onChange(of: motionOrientation.orientation) { o in
            // 加速度计方向：旋转锁定下同样生效，横屏时文字图标手动跟随旋转
            // 自动横屏关闭时界面与取景方向都锁定竖屏（躺床上转来转去不跟随）
            let effective: UIDeviceOrientation = (autoLandscape && o != .portraitUpsideDown) ? o : .portrait
            deviceOrientation = effective
            camera.setDeviceOrientation(effective)
        }
        .onChange(of: autoLandscape) { on in
            let effective: UIDeviceOrientation = on ? motionOrientation.orientation : .portrait
            // 方向切换时宽高和旋转角必须同一事务更新，禁止插值动画造成黑边/闪帧。
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { deviceOrientation = effective }
            camera.setDeviceOrientation(effective)
            camera.setRotationLocked(!on)
            // 界面方向也同步：关时只允许竖屏，开时恢复横竖屏
            if #available(iOS 16.0, *) {
                let scene = UIApplication.shared.connectedScenes
                    .compactMap { $0 as? UIWindowScene }.first
                scene?.requestGeometryUpdate(
                    .iOS(interfaceOrientations: [.portrait]))
                scene?.keyWindow?.rootViewController?
                    .setNeedsUpdateOfSupportedInterfaceOrientations()
            }
        }
        .onChange(of: shutterStyle) { style in
            shutterSoundOn = style != "off"
            camera.shutterSoundOn = style != "off"
        }
        .onChange(of: volumeShutter) { on in volumeMonitor.enabled = on }
        .onChange(of: shutterSoundOn) { on in
            camera.shutterSoundOn = on
            if on && shutterStyle == "off" { shutterStyle = "classic" }
            if !on && shutterStyle != "off" { shutterStyle = "off" }
        }
        .onChange(of: volumeMonitor.triggerCount) { _ in
            if volumeShutter && phase == .camera { doCapture() }
        }
        .onChange(of: voiceShutterOn) { on in
            if on { voiceShutter.start() } else { voiceShutter.stop() }
        }
        .onChange(of: voiceShutter.triggerCount) { _ in
            if voiceShutterOn && phase == .camera { doCapture() }
        }
        .onChange(of: voiceShutter.statusText) { text in
            if let text { camera.statusText = text }
        }
        .onChange(of: camera.developToken) { _ in
            guard developAnim, phase == .camera, let img = camera.developImage else { return }
            developSnapshot = img
            developMode = xcamMode
            developProgress = 0
            withAnimation(.easeOut(duration: 0.25)) { showDevelop = true }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                motionOrientation.start()
                syncCameraSession()
            } else {
                motionOrientation.stop()
                camera.suspendSession()
                level.stop()
            }
        }
        .onChange(of: phase) { _ in syncCameraSession() }
        .onChange(of: livePhotoOn) { on in
            camera.livePhotoEnabled = on
            if !on, shootMode == .live { setMode(.normal) }
        }
        .onChange(of: showSettings) { _ in syncCameraSession() }
        .onChange(of: showDarkroom) { _ in syncCameraSession() }
        .onChange(of: showGallery) { _ in syncCameraSession() }
        .onChange(of: showLevel) { on in
            if on && phase == .camera { level.start() } else { level.stop() }
        }
                .fullScreenCover(isPresented: $showSettings) { settingsSheet }
        .fullScreenCover(isPresented: $showGallery) {
            OrientationRotatedContainer(orientation: deviceOrientation) { _ in gallerySheet }
        }
        .fullScreenCover(isPresented: $showDarkroom) {
            OrientationRotatedContainer(orientation: deviceOrientation) { _ in DarkroomView() }
        }
        .fileImporter(isPresented: $importingLUT,
                      allowedContentTypes: [UTType(filenameExtension: "cube") ?? .data, UTType(filenameExtension: "bin") ?? .data],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { importLUTs(urls) }
        }
        .onAppear { interfaceIsLandscape = geo.size.width > geo.size.height }
        .onChange(of: geo.size) { size in
            interfaceIsLandscape = size.width > size.height
        }
        }
    }

    // MARK: config sync（五皮肤独立预设）

    private func applyStoredConfig() {
        settings = ModeSettings.load(for: xcamMode)
        camera.showPeaking = peaking
        camera.showZebra = zebra
        camera.useProRAW = useProRAWStored
        // 旧版快门声命名迁移到品牌快门声
        switch shutterStyle {
        case "mechanical": shutterStyle = "hassel"
        case "electronic": shutterStyle = "fuji"
        case "soft": shutterStyle = "leica"
        default: break
        }
        camera.shutterSoundOn = shutterSoundOn
        camera.useHEIF = useHEIFStored
        camera.jpegQuality = jpegQualityStored
        camera.portraitBlur = portraitBlurStored
        camera.frameText = FrameTextSettings.load()
        applySettingsToCamera()
        camera.syncPreviewConfig()
        // 相机设备异步就绪，EV 稍后再补一次
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { camera.applyExposure() }
    }

    /// 把当前模式 settings 全部写进 CameraManager（预览与成片同源）。
    private func applySettingsToCamera() {
        camera.aspect = aspect
        camera.mode = shootMode
        camera.frameStyle = settings.frameOn ? frameStyle : .none
        camera.lutIntensity = settings.lutIntensity
        camera.evBias = Float(settings.evBias)
        camera.grainAmount = settings.grainOn ? settings.grainAmount : 0
        camera.modeName = xcamMode.name
        camera.livePhotoEnabled = livePhotoOn
        if !logOn {
            if settings.lutChoice.hasPrefix("builtin:"),
               let m = XCamMode(rawValue: String(settings.lutChoice.dropFirst("builtin:".count))),
               let lut = m.builtinLUT {
                camera.lut = lut
                camera.preset = xcamMode.companionPreset
                camera.postAdjustLUT = true
            } else if settings.lutChoice.hasPrefix("bin:"),
                      let cube = BinLUTs.cube(String(settings.lutChoice.dropFirst("bin:".count))) {
                camera.lut = cube
                camera.preset = xcamMode.companionPreset
                camera.postAdjustLUT = false
            } else if settings.lutChoice.hasPrefix("imported:") {
                let id = String(settings.lutChoice.dropFirst("imported:".count))
                if let lut = luts.first(where: { $0.id == id }) {
                    camera.lut = lut
                    camera.preset = xcamMode.companionPreset
                    camera.postAdjustLUT = false
                } else {
                    // 导入文件不见了：回退模式 LUT，不改用户保存的选择
                    camera.lut = xcamMode.builtinLUT
                    camera.preset = xcamMode.companionPreset
                    camera.postAdjustLUT = true
                }
            } else {
                camera.lut = nil
                camera.postAdjustLUT = false
                camera.preset = customPresets.first(where: { $0.id == settings.presetId })
                    ?? FilmPreset.lookup(id: settings.presetId)
                    ?? xcamMode.companionPreset
            }
        }
        camera.applyExposure()
    }

    /// 改当前模式设置：落盘 + 同步相机，一处入口防漏。
    private func updateSettings(_ mutate: (inout ModeSettings) -> Void) {
        var next = settings
        mutate(&next)
        settings = next
        next.save(for: xcamMode)
        applySettingsToCamera()
    }

    /// 切机身模式：先把当前模式（含实时 EV）存好，再载入目标模式自己的设置。
    private func setBody(_ mode: XCamMode, enterCamera: Bool) {
        // 记住上次机身：立即落盘，冷启动直进该机身取景
        currentModeKey = mode.rawValue
        UserDefaults.standard.set(mode.rawValue, forKey: "xcam.currentMode")
        if mode != xcamMode {
            var outgoing = settings
            outgoing.evBias = Double(camera.evBias)
            outgoing.save(for: xcamMode)
            currentModeKey = mode.rawValue
            settings = ModeSettings.load(for: mode)
            logOn = false
            applySettingsToCamera()
            camera.statusText = "\(mode.name) · \(mode.lutName)"
        }
        if enterCamera {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.easeInOut(duration: 0.4)) { phase = .camera }
            if showLevel { level.start() }
        } else {
            UISelectionFeedbackGenerator().selectionChanged()
        }
    }
    private func setAspect(_ a: AspectMode) {
        updateSettings { $0.aspectKey = a.storageKey }
    }
    private func setMode(_ m: ShootMode) {
        updateSettings { $0.shootModeKey = m.storageKey }
    }
    private func setFrameStyle(_ f: FrameStyle) {
        updateSettings {
            $0.frameKey = f.storageKey
            $0.frameOn = f != .none
        }
    }
    private func selectPreset(_ preset: FilmPreset) {
        logOn = false
        updateSettings {
            // 有真实 bin LUT 的系列预设直接用原版 LUT 数据
            $0.lutChoice = preset.binLUTId.map { "bin:\($0)" } ?? "none"
            $0.presetId = preset.id
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }
    private func selectLUT(_ lut: CubeLUT) {
        logOn = false
        updateSettings { $0.lutChoice = "imported:\(lut.id)" }
        UISelectionFeedbackGenerator().selectionChanged()
    }
    private func selectBinLUT(_ entry: BinLUTs.Entry) {
        logOn = false
        updateSettings { $0.lutChoice = "bin:\(entry.id)"; $0.presetId = "" }
        UISelectionFeedbackGenerator().selectionChanged()
    }
    private func selectBuiltinLUT(_ mode: XCamMode) {
        logOn = false
        if mode.builtinLUT == nil {
            // 富士/理光/松下无内置 cube：走各自参数链核心预设
            updateSettings { $0.lutChoice = "none"; $0.presetId = mode.companionPreset.id }
        } else {
            updateSettings { $0.lutChoice = "builtin:\(mode.rawValue)" }
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }
    private func setLog(_ on: Bool) {
        logOn = on
        if on {
            camera.lut = nil
            camera.postAdjustLUT = false
            let flat = FilmPreset.all.first(where: {
                $0.id.lowercased().contains("log") || $0.name.lowercased().contains("log")
                    || $0.name.contains("平坦")
            }) ?? FilmPreset.all.last
            if let flat { camera.preset = flat }
        } else {
            applySettingsToCamera()
        }
    }
    private func resetCurrentMode() {
        settings = xcamMode.defaultSettings
        settings.save(for: xcamMode)
        logOn = false
        applySettingsToCamera()
        camera.statusText = "\(xcamMode.name)模式已恢复默认预设"
    }

    private func doCapture() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        if shutterSoundOn { ShutterSound.shared.play(mode: xcamMode, style: shutterStyle) }
        camera.capture(timerSeconds: timerSeconds)
    }

    private func finishDevelop() {
        withAnimation(.easeInOut(duration: 0.3)) { showDevelop = false }
    }

    // MARK: - Picker（七机身卡 + 拍摄模式）

    private var pickerView: some View {
        ZStack {
            LeatherView(palette: hkPalette(for: .leica), mode: .leica, plate: false).ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        EngravedLabel(text: "ZCAM", size: 13, color: Color(hk: 0xD9D7D0), tracking: 5)
                        Text("zcam · 选择机身")
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundColor(.white)
                        EngravedLabel(text: "柯达 · 徕卡 · 哈苏 · 法新社 · 富士 · 理光 · 松下 — 七套完整皮肤，每台独立预设",
                                      size: 10, color: Color(hk: 0xA9A79F), tracking: 1.6)
                    }
                    .padding(.top, 24)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                                        GridItem(.flexible(), spacing: 12)], spacing: 12) {
                        ForEach(bodies, id: \.self) { mode in
                            let modePalette = hkPalette(for: mode)
                            Button { setBody(mode, enterCamera: true) } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    BodyIllustration(theme: mode, palette: modePalette, height: 118)
                                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                                        Text(mode.name)
                                            .font(.system(size: 18, weight: .bold, design: .serif))
                                            .foregroundColor(.white)
                                        if xcamMode == mode {
                                            Circle().fill(modePalette.accent).frame(width: 8, height: 8)
                                        }
                                        Spacer()
                                        Text(mode.englishName)
                                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                                            .foregroundColor(Color(hk: 0x8E8C86))
                                    }
                                    Text(mode.tagline)
                                        .font(.system(size: 11.5))
                                        .foregroundColor(Color(hk: 0xA9A79F))
                                        .lineLimit(1)
                                    Text(mode.desc)
                                        .font(.system(size: 10.5))
                                        .foregroundColor(Color(hk: 0x7E7C74))
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                        .frame(minHeight: 28, alignment: .topLeading)
                                }
                                .padding(10)
                                .background(RoundedRectangle(cornerRadius: 20).fill(Color.white.opacity(0.045)))
                                .overlay(RoundedRectangle(cornerRadius: 20)
                                    .stroke(xcamMode == mode ? modePalette.accent : Color.white.opacity(0.10),
                                            lineWidth: xcamMode == mode ? 1.8 : 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        EngravedLabel(text: "SHOOTING MODE", size: 9, color: Color(hk: 0x8E8C86), tracking: 2.6)
                        Text("拍摄模式（随当前机身独立记忆）")
                            .font(.system(size: 18, weight: .bold, design: .serif))
                            .foregroundColor(.white)
                    }
                    .padding(.top, 4)

                    VStack(spacing: 0) {
                        ForEach(Array(modes.enumerated()), id: \.offset) { pair in
                            let m = pair.element
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                setMode(m)
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: m.symbol)
                                        .font(.system(size: 17, weight: .medium))
                                        .foregroundColor(shootMode == m ? palette.accent : Color(hk: 0xCFCdc6))
                                        .frame(width: 30)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(shootModeName(m))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundColor(.white)
                                        Text(m.desc)
                                            .font(.system(size: 12))
                                            .foregroundColor(Color(hk: 0x9B998F))
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                    if shootMode == m {
                                        Rectangle().fill(palette.accent).frame(width: 3, height: 30)
                                    }
                                }
                                .padding(.vertical, 11)
                                .padding(.horizontal, 6)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if pair.offset < modes.count - 1 {
                                Rectangle().fill(Color.white.opacity(0.07)).frame(height: 1)
                                    .padding(.leading, 50)
                            }
                        }
                    }
                    .padding(.horizontal, 8)
                    .background(RoundedRectangle(cornerRadius: 18).fill(Color.white.opacity(0.04)))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.white.opacity(0.09), lineWidth: 1))

                    Button { setBody(xcamMode, enterCamera: true) } label: {
                        HStack(spacing: 10) {
                            Circle().fill(palette.accent).frame(width: 12, height: 12)
                            EngravedLabel(text: "以\(xcamMode.name)进入取景", size: 14, color: .white, tracking: 3)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.07)))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.16), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .padding(.bottom, 30)
                }
                .padding(.horizontal, 18)
            }
        }
    }

    // MARK: - Camera screen

    private var cameraView: some View {
        GeometryReader { geo in
            cameraContent
                .frame(width: abs(controlRotation) == 90 ? geo.size.height : geo.size.width,
                       height: abs(controlRotation) == 90 ? geo.size.width : geo.size.height)
                .rotationEffect(.degrees(controlRotation))
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
                // 不做旋转动画：frame 宽高瞬时互换而旋转角插值，
                // 中途内容转出屏幕露黑边闪烁（录屏 5.5/15.5s 黑闪）。
        }
    }

    private var cameraContent: some View {
        ZStack(alignment: .bottom) {
            LeatherView(palette: palette, mode: xcamMode).ignoresSafeArea()
            // 安卓实机布局：顶部胶囊栏 → 品牌刻字 → 取景框 → 模式胶囊+焦段
            // → 胶片强度/颗粒 → 参数条 → 相册/品牌快门/刻字
            if isLandscapeUI {
                // 横屏（对照安卓版重排）：左取景、右控制列宽裕分行——
                // 品牌刻字 / 焦段一行 / 模式胶囊一行 / 强度颗粒 / 参数条 / 快门区，
                // 不再把胶囊与焦段挤在同一行（旧版竖排挤压、0.5× 换行、品牌截断）
                HStack(spacing: 0) {
                    // 左侧边栏：返回在上、拍摄选项在下、固定项竖排中间，
                    // 取景占满剩余空间做大
                    VStack(spacing: 8) {
                        topChip("", systemImage: "chevron.left", large: true) {
                            level.stop()
                            withAnimation(.easeInOut(duration: 0.35)) { phase = .picker }
                        }
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: 6) {
                                ForEach(topPinned, id: \.self) { id in
                                    let info = topItemLabel(id)
                                    topChip(info.0, systemImage: info.1, active: info.2) { topItemAction(id) }
                                }
                            }
                        }
                        Spacer(minLength: 0)
                        topChip("", systemImage: "slider.horizontal.3", active: showTopPanel, large: true) {
                            showTopPanel.toggle()
                        }
                        .simultaneousGesture(LongPressGesture(minimumDuration: 0.6).onEnded { _ in
                            showPro = true
                        })
                    }
                    .frame(width: 50)
                    .padding(.vertical, 8).padding(.leading, 2)
                    VStack(spacing: 0) {
                        viewfinderArea
                        if manualFocusOn { manualFocusBar }
                    }
                    // 右控制列全高均匀分布：各组之间弹性间隔填满，
                    // 不再底部空一大片（安卓原版横屏无实机对照，按其竖屏
                    // 满幅排布推断同样是满幅，此处按满幅优化）
                    VStack(spacing: 0) {
                        brandEngraving
                        Spacer(minLength: 2)
                        focalRow
                        Spacer(minLength: 2)
                        intensityGrainRow
                        Spacer(minLength: 2)
                        paramBar
                        Spacer(minLength: 2)
                        shutterDeck
                    }
                    .frame(width: 300)
                    .padding(.vertical, 4)
                }
            } else {
                VStack(spacing: 0) {
                    topCapsuleBar
                        .zIndex(2)
                    viewfinderArea
                    if manualFocusOn { manualFocusBar }
                    modeCapsuleRow
                    intensityGrainRow
                    paramBar
                    shutterDeck
                }
                // 竖屏顶栏进刘海/灵动岛两侧空白，不再在安全区下另占一行
                .ignoresSafeArea(.container, edges: .top)
            }
            if showPro {
                // 点击面板外任意地方收起专业面板，不用点 ❌
                Color.black.opacity(0.38).ignoresSafeArea()
                    .onTapGesture { showPro = false }
                    .transition(.opacity)
                proPanel.transition(.move(edge: .bottom))
            }
            if showTopPanel { topPanelOverlay.transition(.opacity) }
            if showSkinPicker { skinPickerOverlay.transition(.opacity) }
            if showFilterPicker { filterPickerOverlay.transition(.opacity) }
            if showFramePicker { framePickerOverlay.transition(.opacity) }
            if showDevelop, let img = developSnapshot {
                DevelopingCard(image: img, mode: developMode, duration: developSpeed) { finishDevelop() }
                    .transition(.opacity)
                    .onTapGesture { finishDevelop() }
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.86), value: showPro)
        .animation(.easeInOut(duration: 0.22), value: showTopPanel)
        .animation(.easeInOut(duration: 0.22), value: showSkinPicker)
        .animation(.easeInOut(duration: 0.22), value: showFilterPicker)
        .animation(.easeInOut(duration: 0.22), value: showFramePicker)
        .statusBarHidden(true)
    }

    // MARK: - 安卓式取景 UI（顶部胶囊 / 品牌刻字 / 模式胶囊+焦段 / 强度颗粒 / 参数条 / 快门区）

    private func topChip(_ label: String, systemImage: String? = nil,
                         active: Bool = false, large: Bool = false,
                         action: @escaping () -> Void) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        } label: {
            HStack(spacing: 3) {
                if let systemImage {
                    Image(systemName: systemImage).font(.system(size: large ? 16 : 11, weight: .semibold))
                }
                if !label.isEmpty {
                    Text(label).font(.system(size: 11, weight: .semibold)).lineLimit(1)
                }
            }
            .foregroundColor(active ? Color.black.opacity(0.85) : .white)
            .padding(.horizontal, large ? 14 : 10).padding(.vertical, large ? 10 : 6)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Capsule())
            .background(Capsule().fill(active
                ? LinearGradient(colors: [palette.accent, palette.accent.opacity(0.82)],
                                 startPoint: .top, endPoint: .bottom)
                : LinearGradient(colors: [Color.black.opacity(0.55), palette.bodyTop.opacity(0.85)],
                                 startPoint: .top, endPoint: .bottom)))
            .overlay(Capsule().stroke(active ? palette.accent : Color.white.opacity(0.30), lineWidth: 0.8))
            .shadow(color: Color.black.opacity(0.45), radius: 2, x: 0, y: 1)
        }
        .buttonStyle(.plain)
    }

    // 顶部集合：红圈项+辅助线收进右上角按钮弹窗；弹窗内长按拖拽排序，
    // 点图钉固定到顶部栏（持久保存）
    private var topItems: [String] {
        let all = ["flash", "format", "hdr", "live", "night", "texture",
                   "grid", "level", "histogram", "peaking", "zebra"]
        var order = topOrderRaw.split(separator: ",").map(String.init).filter { all.contains($0) }
        for a in all where !order.contains(a) { order.append(a) }
        return order
    }
    private var topPinned: [String] {
        topPinnedRaw.split(separator: ",").map(String.init).filter { topItems.contains($0) }
    }
    private func topItemLabel(_ id: String) -> (String, String, Bool) {
        switch id {
        case "flash": return ("闪光灯", camera.flashOn ? "bolt.fill" : "bolt", camera.flashOn)
        case "format": return (useHEIFStored ? "HEIF" : "JPG", "photo", useHEIFStored)
        case "hdr": return (hdrOn ? "HDR开" : "HDR自动", "sun.max", hdrOn)
        case "live": return (livePhotoOn ? "LIVE开" : "LIVE", "livephoto", livePhotoOn)
        case "night": return ("夜景", "moon.stars", shootMode == .night)
        case "texture": return (textureChipLabel, "camera.filters", true)
        case "grid": return ("辅助线", "square.grid.3x3", gridMode != 0)
        case "level": return ("水平仪", "airplane", showLevel)
        case "histogram": return ("直方图", "chart.bar.xaxis", showHistogram)
        case "peaking": return ("峰值对焦", "scope", peaking)
        default: return ("斑马纹", "line.diagonal", zebra)
        }
    }
    private func topItemAction(_ id: String) {
        switch id {
        case "flash": camera.toggleFlash()
        case "format": useHEIFStored.toggle(); camera.useHEIF = useHEIFStored
        case "hdr": hdrOn.toggle()
        case "live":
            livePhotoOn.toggle(); camera.livePhotoEnabled = livePhotoOn
            camera.statusText = livePhotoOn ? "Live 图开：静态图 + 3 秒视频（带滤镜）" : "Live 图关"
        case "night": setMode(shootMode == .night ? .normal : .night)
        case "texture": showTopPanel = false; showFilterPicker = true
        case "grid": gridMode = (gridMode + 1) % 3
        case "level": showLevel.toggle()
        case "histogram": showHistogram.toggle()
        case "peaking": peaking.toggle(); camera.showPeaking = peaking
        default: zebra.toggle(); camera.showZebra = zebra
        }
    }
    private func togglePin(_ id: String) {
        var pins = topPinned
        if pins.contains(id) { pins.removeAll { $0 == id } } else { pins.append(id) }
        topPinnedRaw = pins.joined(separator: ",")
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    private func moveTopItem(_ from: String, to target: String) {
        guard from != target else { return }
        var order = topItems
        guard let fi = order.firstIndex(of: from), let ti = order.firstIndex(of: target) else { return }
        order.remove(at: fi); order.insert(from, at: ti)
        topOrderRaw = order.joined(separator: ",")
    }

    private var topCapsuleBar: some View {
        // 返回/滑杆移到最上边、与刘海（灵动岛）同高占两侧空白；
        // 品牌 logo 居中贴在刘海底下，取景紧随其后，顶部不留大片空白。
        // 固定项（若有）排在品牌字下一行。
        VStack(spacing: 0) {
            // 两键下移、底边压取景上沿；品牌字做成名牌压在取景上沿中央
            // （带机身顶盖底色，贴刘海底下，不被灵动岛盖住）。
            HStack(spacing: 6) {
                topChip("", systemImage: "chevron.left", large: true) {
                    level.stop()
                    withAnimation(.easeInOut(duration: 0.35)) { phase = .picker }
                }
                Spacer(minLength: 0)
                topChip("", systemImage: "slider.horizontal.3", active: showTopPanel, large: true) {
                    showTopPanel.toggle()
                }
                .simultaneousGesture(LongPressGesture(minimumDuration: 0.6).onEnded { _ in
                    showPro = true
                })
            }
            .padding(.horizontal, 24)
            .padding(.top, 10)
            .offset(y: 14)
            .zIndex(2)
            // 品牌字直接刻在机身上，不再带胶囊名牌背景，
            // 也不再负边距压进取景画面。
            brandEngraving
                .padding(.top, 2)
                .padding(.bottom, 4)
                .zIndex(2)
            if !topPinned.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(topPinned, id: \.self) { id in
                            let info = topItemLabel(id)
                            topChip(info.0, systemImage: info.1, active: info.2) { topItemAction(id) }
                        }
                    }
                    .padding(.horizontal, 10)
                }
                .padding(.top, 2)
            }
        }
    }

    private var topPanelOverlay: some View {
        ZStack(alignment: isLandscapeUI ? .bottomLeading : .topTrailing) {
            Color.black.opacity(0.38).ignoresSafeArea()
                .onTapGesture { showTopPanel = false }
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("拍摄选项").font(.system(size: 13.5, weight: .bold, design: .serif))
                        .foregroundColor(palette.bodyText)
                    Spacer()
                    Text("长按拖拽 · 图钉固定")
                        .font(.system(size: 9)).foregroundColor(palette.dimText)
                }
                .padding(.horizontal, 12).padding(.top, 8).padding(.bottom, 2)
                ForEach(topItems, id: \.self) { id in
                    let info = topItemLabel(id)
                    HStack(spacing: 8) {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 11)).foregroundColor(palette.dimText)
                        Button { topItemAction(id) } label: {
                            HStack(spacing: 8) {
                                Image(systemName: info.1)
                                    .font(.system(size: 13))
                                    .foregroundColor(info.2 ? palette.accent : palette.bodyText)
                                    .frame(width: 20)
                                Text(info.0).font(.system(size: 13, weight: info.2 ? .bold : .regular))
                                    .foregroundColor(palette.bodyText).lineLimit(1)
                                Spacer(minLength: 4)
                                if info.2 {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(palette.accent)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Button { togglePin(id) } label: {
                            Image(systemName: topPinned.contains(id) ? "pin.fill" : "pin")
                                .font(.system(size: 13))
                                .foregroundColor(topPinned.contains(id) ? palette.accent : palette.dimText)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 12).frame(minHeight: 44)
                    .contentShape(Rectangle())
                    .background(draggingTopItem == id ? Color.white.opacity(0.10) : Color.clear)
                    .onDrag {
                        draggingTopItem = id
                        return NSItemProvider(object: id as NSString)
                    }
                    .onDrop(of: [.text], delegate: TopItemDropDelegate(
                        target: id,
                        dragging: $draggingTopItem,
                        move: { from, to in moveTopItem(from, to: to) }))
                    if id != topItems.last {
                        Rectangle().fill(Color.white.opacity(0.07)).frame(height: 0.7)
                            .padding(.leading, 40)
                    }
                }
                .padding(.bottom, 6)
            }
            .frame(width: isLandscapeUI ? 300 : UIScreen.main.bounds.width * 0.62)
            .background(RoundedRectangle(cornerRadius: 16)
                .fill(Color(hk: 0x17181A).opacity(0.97)))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.14), lineWidth: 1))
            // 锚定箭头：竖屏指向右上角滑杆按钮，横屏指向左下按钮
            .overlay(alignment: isLandscapeUI ? .bottomLeading : .topTrailing) {
                TriangleShape()
                    .fill(Color(hk: 0x17181A).opacity(0.97))
                    .frame(width: 16, height: 9)
                    .rotationEffect(.degrees(isLandscapeUI ? 0 : 180))
                    .offset(x: isLandscapeUI ? 18 : -26,
                            y: isLandscapeUI ? 8 : -8)
            }
            .shadow(color: .black.opacity(0.6), radius: 24, y: 10)
            // 贴着按钮弹出：竖屏右上角按钮底边约 66pt，菜单紧随其下、右缘对齐按钮；
            // 此前安全区叠加 padding 58，菜单悬在半空离按钮老远。
            .padding(.top, isLandscapeUI ? 0 : 72)
            .padding(.trailing, isLandscapeUI ? 0 : 16)
            .padding(.leading, isLandscapeUI ? 58 : 0)
            .padding(.bottom, isLandscapeUI ? 8 : 0)
        }
        .ignoresSafeArea(.container, edges: .top)
    }

    private var brandEngraving: some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            showSkinPicker = true
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(xcamMode.brandTitle)
                    .font(xcamMode == .leica
                          ? .system(size: 15, weight: .semibold, design: .serif)
                          : .system(size: 15, weight: .heavy))
                    .tracking(xcamMode == .leica ? 4 : 2)
                    .foregroundColor(palette.bodyText)
                    .lineLimit(1)
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var modeCapsuleRow: some View {
        // v1.4.8 固定布局：取景框下焦段胶囊居中一行，模式胶囊居中一行（全品牌同位）
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                focalRuler
                flipCameraButton
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 10)
        .padding(.top, 4).padding(.bottom, 0)
    }

    /// 横屏：模式胶囊独占一行居中
    private var capsuleRow: some View {
        HStack(spacing: 10) { capsuleButtons }
            .frame(maxWidth: .infinity)
            .padding(.top, 6).padding(.bottom, 2)
    }

    /// 横屏：焦段倍率独占一行居中（0.5×/1×/3×/5×/25× + 前后摄）
    private var focalRow: some View {
        HStack(spacing: 8) {
            focalRuler
            flipCameraButton
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 14)
        .padding(.top, 4).padding(.bottom, 2)
    }

    @ViewBuilder
    private var capsuleButtons: some View {
        ForEach(Array(xcamMode.modeCapsules.enumerated()), id: \.offset) { pair in
            let active = pair.offset == 0 ? developAnim
                : (pair.offset == 1 ? true : shootMode == .up)
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                switch pair.offset {
                case 0: developAnim.toggle()
                case 1: showFilterPicker = true
                default: setMode(shootMode == .up ? .normal : .up)
                }
            } label: {
                Text(pair.element)
                    .font(.system(size: 11.5, weight: .bold))
                    .lineLimit(1).fixedSize()
                    .foregroundColor(active ? Color.black.opacity(0.85) : palette.bodyText.opacity(0.85))
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .frame(minHeight: 36).contentShape(Capsule())
                    .background(Capsule().fill(active
                        ? LinearGradient(colors: [palette.accent, palette.accent.opacity(0.82)],
                                         startPoint: .top, endPoint: .bottom)
                        : LinearGradient(colors: [Color.black.opacity(0.58), palette.bodyTop.opacity(0.9)],
                                         startPoint: .top, endPoint: .bottom)))
                    .overlay(Capsule().stroke(active ? palette.accent : Color.white.opacity(0.28), lineWidth: 0.8))
                    .shadow(color: Color.black.opacity(0.45), radius: 2, x: 0, y: 1)
            }
            .buttonStyle(.plain)
        }
    }

    /// 焦段刻度尺（抄安卓原版）：深色描边条 + 上下刻度线 + 选中圈。
    /// 固定高度 42，Canvas 不再撑满面板（v1.4.2 中间一大块黑面板的根因）。
    /// 刻度随当前焦段变化：靠近当前变焦位置的刻度变长变亮（高斯权重），
    /// 焦段中心处长刻度，捏合连续变焦时高亮带随之滚动。
    private var focalFrac: Double {
        let zoom = Double(max(0.5, min(25, camera.zoomFactor)))
        let stops = [0.5, 1.0, 3.0, 5.0, 25.0]
        for i in 0..<(stops.count - 1) where zoom <= stops[i + 1] {
            let t = (log(zoom) - log(stops[i])) / (log(stops[i + 1]) - log(stops[i]))
            return (Double(i) + t + 0.5) / Double(stops.count)
        }
        return 0.9
    }

    private var focalRuler: some View {
        ZStack {
            FocalTicksView(frac: focalFrac, accent: palette.accent)
                .frame(height: 40)
            HStack(spacing: 0) {
                ForEach(["0.5×", "1×", "3×", "5×", "25×"], id: \.self) { focal in
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        setFocal(focal)
                    } label: {
                        Text(focal)
                            .font(.system(size: 12, weight: selectedFocal == focal ? .heavy : .semibold,
                                          design: .monospaced))
                            .lineLimit(1).fixedSize()
                            .foregroundColor(selectedFocal == focal ? palette.accent
                                                                    : palette.bodyText.opacity(0.88))
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .overlay(Capsule().stroke(selectedFocal == focal ? palette.accent
                                                                             : Color.clear,
                                                      lineWidth: 1.5))
                            .frame(maxWidth: .infinity, minHeight: 40).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 42)
        .background(RoundedRectangle(cornerRadius: 12)
            .fill(LinearGradient(colors: [Color.black.opacity(0.66), palette.bodyTop.opacity(0.92)],
                                 startPoint: .top, endPoint: .bottom)))
        .overlay(RoundedRectangle(cornerRadius: 12)
            .stroke(palette.accent.opacity(0.40), lineWidth: 0.9))
        .shadow(color: Color.black.opacity(0.5), radius: 3, x: 0, y: 1)
    }

    private var flipCameraButton: some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            camera.toggleFrontBack()
        } label: {
            Image(systemName: "arrow.triangle.2.circlepath.camera.fill")
                .font(.system(size: 14))
                .foregroundColor(camera.isFront ? palette.accent : palette.bodyText.opacity(0.85))
                .frame(width: 44, height: 44)
                .background(Circle().fill(LinearGradient(
                    colors: [Color.black.opacity(0.58), palette.bodyTop.opacity(0.9)],
                    startPoint: .top, endPoint: .bottom)))
                .overlay(Circle().stroke(Color.white.opacity(0.28), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }

    private func setFocal(_ focal: String) {
        selectedFocal = focal
        // 虚拟多摄：切焦段只改变焦倍率，零 session 重配（治切换卡顿），
        // 3×/5× 近距离系统自动切主摄对焦（同原相机）
        let display = CGFloat(Double(focal.replacingOccurrences(of: "×", with: "")) ?? 1)
        pinchBaseZoom = display
        camera.setFocal(display: display, label: focal)
    }

    /// 手动对焦滑块：常驻取景器下方，边看景边滑（不在专业面板里）
    private var manualFocusBar: some View {
        HStack(spacing: 10) {
            Text("手动对焦")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(palette.accent).lineLimit(1).fixedSize()
            Text("近").font(.system(size: 10, weight: .semibold))
                .foregroundColor(palette.dimText)
            Slider(value: Binding(get: { manualFocusValue },
                                  set: { v in
                                      manualFocusValue = v
                                      camera.manualFocus = Float(v)
                                      camera.applyManualFocus()
                                  }), in: 0...1)
                .tint(palette.accent)
            Text("∞").font(.system(size: 13, weight: .semibold))
                .foregroundColor(palette.dimText)
            Text(manualFocusValue < 0.05 ? "近" : (manualFocusValue > 0.95 ? "∞" : "\(Int(manualFocusValue * 100))%"))
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(palette.bodyText)
                .frame(width: 36, alignment: .trailing)
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                manualFocusOn = false
                camera.manualFocus = nil
                camera.applyManualFocus()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 17)).foregroundColor(palette.dimText)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 12)
            .fill(LinearGradient(colors: [Color.black.opacity(0.62), Color.black.opacity(0.45)],
                                 startPoint: .top, endPoint: .bottom)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.accent.opacity(0.55), lineWidth: 0.9))
        .padding(.horizontal, 10).padding(.top, 6)
    }

    private var intensityGrainRow: some View {
        VStack(spacing: 3) {
            HStack(spacing: 10) {
                Text("胶片强度 \(Int(settings.lutIntensity * 100))%")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(palette.bodyText.opacity(0.9))
                    .lineLimit(1)
                Slider(value: Binding(get: { settings.lutIntensity }, set: { v in
                    settings.lutIntensity = v
                    camera.lutIntensity = v
                }), in: 0...1) { editing in
                    if !editing { settings.save(for: xcamMode) }
                }
                .tint(palette.accent)
            }
            HStack(spacing: 6) {
                grainCapsule("细颗粒", coarse: false)
                grainCapsule("粗颗粒", coarse: true)
                manualCapsule("手动对焦", icon: "scope", active: manualFocusOn) {
                    manualFocusOn.toggle()
                    camera.manualFocus = manualFocusOn ? Float(manualFocusValue) : nil
                    camera.applyManualFocus()
                }
                manualCapsule("手动参数", icon: "slider.horizontal.3", active: showManualParams) {
                    showManualParams.toggle()
                }
            }
            if showManualParams { manualParamsPanel }
        }
        .padding(.horizontal, 10)
        .padding(.top, 2).padding(.bottom, 0)
    }

    private func grainCapsule(_ label: String, coarse: Bool) -> some View {
        let active = settings.grainOn && (coarse ? settings.grainAmount >= 0.06
                                                 : settings.grainAmount < 0.06)
        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            updateSettings {
                $0.grainOn = true
                $0.grainAmount = coarse ? 0.085 : 0.035
            }
        } label: {
            Text(label)
                .font(.system(size: 11, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
                .foregroundColor(active ? Color.black.opacity(0.85) : palette.bodyText.opacity(0.85))
                .frame(maxWidth: .infinity, minHeight: 34).padding(.vertical, 2).contentShape(Capsule())
                .background(Capsule().fill(active
                    ? LinearGradient(colors: [palette.accent, palette.accent.opacity(0.82)],
                                     startPoint: .top, endPoint: .bottom)
                    : LinearGradient(colors: [Color.black.opacity(0.58), palette.bodyTop.opacity(0.9)],
                                     startPoint: .top, endPoint: .bottom)))
                .overlay(Capsule().stroke(active ? palette.accent : Color.white.opacity(0.28), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }

    private func manualCapsule(_ label: String, icon: String, active: Bool,
                               action: @escaping () -> Void) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(.easeInOut(duration: 0.2)) { action() }
        } label: {
            HStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 10, weight: .bold))
                Text(label).font(.system(size: 11, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundColor(active ? Color.black.opacity(0.85) : palette.bodyText.opacity(0.9))
            .frame(maxWidth: .infinity, minHeight: 34).padding(.vertical, 2).contentShape(Capsule())
            .background(Capsule().fill(active
                ? LinearGradient(colors: [palette.accent, palette.accent.opacity(0.82)],
                                 startPoint: .top, endPoint: .bottom)
                : LinearGradient(colors: [Color.black.opacity(0.58), palette.bodyTop.opacity(0.9)],
                                 startPoint: .top, endPoint: .bottom)))
            .overlay(Capsule().stroke(active ? palette.accent : Color.white.opacity(0.28), lineWidth: 0.8))
        }
        .buttonStyle(.plain)
    }

    /// 手动参数面板：曝光时间 / ISO / EV 边看取景边调，含恢复自动
    private var manualParamsPanel: some View {
        VStack(spacing: 2) {
            HStack(spacing: 8) {
                Text(camera.manualExposure ? "手动曝光中" : "自动曝光")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(camera.manualExposure ? palette.accent : palette.dimText)
                Spacer()
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    camera.manualExposure = false
                    camera.evBias = 0
                    camera.applyExposure()
                    settings.evBias = 0
                    settings.save(for: xcamMode)
                } label: {
                    Text("恢复自动")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(palette.bodyText)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(Color.black.opacity(0.45)))
                        .overlay(Capsule().stroke(palette.hairline, lineWidth: 0.8))
                }
                .buttonStyle(.plain)
            }
            EngravedSlider(title: "快门",
                           value: Binding(get: { min(max(log2(max(camera.shutterSeconds, 0.0001)), -13), 0) },
                                          set: { camera.shutterSeconds = pow(2.0, $0); camera.manualExposure = true; camera.applyExposure() }),
                           range: -13...0,
                           valueText: shutterText(camera.shutterSeconds),
                           palette: palette) { camera.applyExposure() }
            EngravedSlider(title: "ISO",
                           value: Binding(get: { min(max(log2(max(Double(camera.iso), 1)), log2(50.0)), log2(6400.0)) },
                                          set: { camera.iso = Float(pow(2.0, $0)); camera.manualExposure = true; camera.applyExposure() }),
                           range: log2(50.0)...log2(6400.0),
                           valueText: "\(Int(camera.iso))",
                           palette: palette) { camera.applyExposure() }
            EngravedSlider(title: "曝光补偿 EV",
                           value: Binding(get: { Double(camera.evBias) },
                                          set: { camera.evBias = Float($0) }),
                           range: -3...3,
                           valueText: String(format: "%+.1f", Double(camera.evBias)),
                           palette: palette) {
                if camera.manualExposure { camera.manualExposure = false }
                camera.applyExposure()
                settings.evBias = Double(camera.evBias)
                settings.save(for: xcamMode)
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.5)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.accent.opacity(0.45), lineWidth: 0.9))
    }

    private var paramBar: some View {
        HStack(spacing: 0) {
            paramCell("ISO", "\(Int(camera.iso))")
            paramCell("S", shutterText(camera.shutterSeconds))
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                camera.evBias = 0
                camera.applyExposure()
                settings.evBias = 0
                settings.save(for: xcamMode)
            } label: {
                VStack(spacing: 1) {
                    Text("EV").font(.system(size: 8)).tracking(1)
                        .foregroundColor(palette.dimText)
                    Text(String(format: "%.1f", Double(camera.evBias)))
                        .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(camera.evBias == 0 ? palette.bodyText : palette.accent)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            paramCell("AF", camera.focusDistanceText)
            paramCell("WB", "自动")
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                showFilterPicker = true
            } label: {
                VStack(spacing: 1) {
                    Text("滤镜").font(.system(size: 8)).foregroundColor(palette.dimText)
                    Text(currentPresetName)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(palette.accent).lineLimit(1)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                showPro = true
            } label: {
                VStack(spacing: 1) {
                    Text("自定义").font(.system(size: 8)).foregroundColor(palette.dimText)
                    Text("默认")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(palette.bodyText).lineLimit(1)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.42)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(palette.hairline, lineWidth: 0.8))
        .padding(.horizontal, 10)
        .padding(.top, 3)
    }

    private func paramCell(_ label: String, _ value: String) -> some View {
        VStack(spacing: 1) {
            Text(label).font(.system(size: 8)).tracking(1)
                .foregroundColor(palette.dimText)
            Text(value)
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .foregroundColor(palette.bodyText).lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private var shutterDeck: some View {
        // v1.4.8 底部五等分固定位：相册 / 暗房 / 快门居中 / 画幅 / 设置，基线对齐
        HStack(alignment: .center, spacing: 0) {
            Button { showGallery = true } label: {
                VStack(spacing: 3) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.5))
                        if let thumb = camera.lastThumbnail {
                            Image(uiImage: thumb).resizable().aspectRatio(contentMode: .fill)
                                .frame(width: 46, height: 46).clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        } else {
                            Image(systemName: "photo.on.rectangle")
                                .font(.system(size: 18)).foregroundColor(palette.dimText)
                        }
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.white.opacity(0.25), lineWidth: 1)
                    }
                    .frame(width: 46, height: 46)
                    EngravedLabel(text: "相册", size: 8, color: palette.dimText, tracking: 1.8)
                }
                .frame(maxWidth: .infinity, minHeight: isLandscapeUI ? 72 : 86)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                showDarkroom = true
            } label: {
                VStack(spacing: 3) {
                    Image(systemName: "testtube.2")
                        .font(.system(size: 20))
                        .foregroundColor(palette.accent)
                        .frame(width: 46, height: 46)
                    EngravedLabel(text: "暗房", size: 8, color: palette.dimText, tracking: 1.8)
                }
                .frame(maxWidth: .infinity, minHeight: isLandscapeUI ? 72 : 86)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            ShutterButton(palette: palette, mode: xcamMode, isCapturing: camera.isCapturing,
                          onTap: { doCapture() },
                          onBurstStart: {
                              UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                              if shutterSoundOn { ShutterSound.shared.play(mode: xcamMode, style: shutterStyle) }
                              camera.burstStart()
                          },
                          onBurstStop: { camera.burstStop() })
                .scaleEffect(isLandscapeUI ? 0.82 : 1)
                .frame(maxWidth: .infinity, minHeight: isLandscapeUI ? 72 : 86)
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                setAspect(aspects[(aspectIndex + 1) % aspects.count])
            } label: {
                VStack(spacing: 3) {
                    Image(systemName: "rectangle.dashed")
                        .font(.system(size: 19)).foregroundColor(palette.bodyText)
                        .frame(width: 46, height: 46)
                    Text(aspect == .xpan ? "65:24" : aspect.rawValue)
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundColor(palette.dimText).lineLimit(1)
                }
                .frame(maxWidth: .infinity, minHeight: isLandscapeUI ? 72 : 86)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                showSettings = true
            } label: {
                VStack(spacing: 3) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 20))
                        .foregroundColor(palette.bodyText)
                        .frame(width: 46, height: 46)
                    EngravedLabel(text: "设置", size: 8, color: palette.dimText, tracking: 1.8)
                }
                .frame(maxWidth: .infinity, minHeight: isLandscapeUI ? 72 : 86)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.top, 4).padding(.bottom, 10)
    }

    // MARK: - 机身皮肤弹窗（七套完整皮肤）

    private var skinPickerOverlay: some View {
        ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
                .onTapGesture { showSkinPicker = false }
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("机身皮肤").font(.system(size: 19, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button { showSkinPicker = false } label: {
                        Text("取消").font(.system(size: 14))
                            .foregroundColor(Color.white.opacity(0.75))
                    }
                    .buttonStyle(.plain)
                }
                Text("七套完整皮肤·选中后立即切换整套界面、材质与滤镜")
                    .font(.system(size: 12))
                    .foregroundColor(Color.white.opacity(0.55))
                    .padding(.top, 5).padding(.bottom, 14)
                VStack(spacing: 10) {
                    ForEach(bodies, id: \.self) { mode in
                        let selected = xcamMode == mode
                        let accent = hkPalette(for: mode).accent
                        Button {
                            setBody(mode, enterCamera: false)
                            showSkinPicker = false
                        } label: {
                            HStack(spacing: 13) {
                                SkinIcon(mode: mode, size: 44)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(mode.skinTitle)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(selected ? accent : .white)
                                    Text(mode.skinSubtitle)
                                        .font(.system(size: 12))
                                        .foregroundColor(Color.white.opacity(0.5))
                                }
                                Spacer()
                                ZStack {
                                    Circle().stroke(selected ? accent : Color.white.opacity(0.35),
                                                    lineWidth: 1.6)
                                        .frame(width: 24, height: 24)
                                    if selected {
                                        Circle().fill(accent).frame(width: 24, height: 24)
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 12, weight: .heavy))
                                            .foregroundColor(.white)
                                    }
                                }
                            }
                            .padding(.horizontal, 14).padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 14)
                                .fill(Color.white.opacity(selected ? 0.07 : 0.03)))
                            .overlay(RoundedRectangle(cornerRadius: 14)
                                .stroke(selected ? accent : Color.white.opacity(0.14),
                                        lineWidth: selected ? 1.8 : 1))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color(hk: 0x17181C)))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.12), lineWidth: 1))
            .padding(.horizontal, 18)
        }
    }

    // MARK: - 边框选择弹窗（设置里入口）

    private var framePickerOverlay: some View {
        // 水印边框面板：顶部样式横滑缩略图 + Logo/参数两页签
        ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
                .onTapGesture { showFramePicker = false }
            VStack(spacing: 10) {
                HStack {
                    Text("水印边框（\(xcamMode.name)独立）")
                        .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                    Spacer()
                    Button { showFramePicker = false } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 21)).foregroundColor(Color.white.opacity(0.5))
                            .frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                // 顶部边框样式横滑缩略图
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(frameStyles, id: \.self) { f in
                            let selected = settings.frameOn && frameStyle == f
                                || (!settings.frameOn && f == .none)
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                setFrameStyle(f)
                            } label: {
                                VStack(spacing: 4) {
                                    if let img = framePreviews[f] {
                                        Image(uiImage: img).resizable().scaledToFit()
                                            .frame(width: 134, height: 114)
                                            .clipShape(RoundedRectangle(cornerRadius: 6))
                                    } else {
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color.white.opacity(0.08))
                                            .frame(width: 134, height: 114)
                                    }
                                    Text(f.name).font(.system(size: 11, weight: selected ? .bold : .regular))
                                        .foregroundColor(selected ? palette.accent : Color.white.opacity(0.65))
                                        .lineLimit(1).frame(width: 138)
                                }
                                .padding(5)
                                .background(RoundedRectangle(cornerRadius: 10)
                                    .fill(selected ? palette.accent.opacity(0.16) : Color.white.opacity(0.04)))
                                .overlay(RoundedRectangle(cornerRadius: 10)
                                    .stroke(selected ? palette.accent : Color.white.opacity(0.12),
                                            lineWidth: selected ? 1.8 : 1))
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)
                }
                // 三页签
                HStack(spacing: 0) {
                    ForEach(["Logo", "参数"], id: \.self) { tab in
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            frameTab = tab
                        } label: {
                            Text(tab).font(.system(size: 13.5, weight: .bold))
                                .foregroundColor(frameTab == tab ? Color.black.opacity(0.88) : Color.white.opacity(0.75))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(Capsule().fill(frameTab == tab ? palette.accent : Color.clear))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(Capsule().fill(Color.white.opacity(0.07)))
                ScrollView(showsIndicators: false) {
                    Group {
                        if frameTab == "参数" { paramsTab }
                        else { logoTab }
                    }
                    .padding(.bottom, 6)
                }
                .frame(maxHeight: 350)
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color(hk: 0x17181C)))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.12), lineWidth: 1))
            .padding(.horizontal, 14)
        }
        .onAppear { frameTextLocal = FrameTextSettings.load(); buildFramePreviews() }
    }

    private func saveFrameTextLocal() {
        frameTextLocal.save()
        camera.frameText = frameTextLocal
        buildFramePreviews()
    }

    private var logoTab: some View {
        VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 7)], spacing: 7) {
                logoCell("")
                ForEach(["SONY", "SIGMA", "Apple", "Kodak", "Panasonic", "Insta360",
                         "DJI", "Leica", "FUJIFILM", "RICOH", "GoPro", "Nikon",
                         "ZEISS", "OLYMPUS", "Polaroid", "Canon", "ARRI", "HASSELBLAD",
                         "LUMIX", "AFP"], id: \.self) { name in
                    logoCell(name)
                }
            }
            HStack(spacing: 10) {
                Text("大小").font(.system(size: 12.5, weight: .semibold)).foregroundColor(.white)
                Slider(value: Binding(get: { frameTextLocal.logoScale },
                                      set: { frameTextLocal.logoScale = $0 }),
                       in: 0.7...1.5) { editing in if !editing { saveFrameTextLocal() } }
                    .tint(palette.accent)
                Text(String(format: "%.1fx", frameTextLocal.logoScale))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(Color.white.opacity(0.75)).frame(width: 38, alignment: .trailing)
            }
            .frame(minHeight: 44)
            Text("Logo 为文字标自绘近似，仅作个人学习使用，请勿商用。")
                .font(.system(size: 10)).foregroundColor(Color.white.opacity(0.42))
        }
    }

    private func logoCell(_ name: String) -> some View {
        let selected = frameTextLocal.logoChoice == name
        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            frameTextLocal.logoChoice = name
            saveFrameTextLocal()
        } label: {
            Text(name.isEmpty ? "默认" : name)
                .font(Font(FrameTextSettings.logoUIFont(name, size: name.count > 8 ? 10.5 : 12.5)))
                .tracking(FrameTextSettings.logoKern(name, size: 12.5))
                .foregroundColor(selected ? Color.black.opacity(0.88) : logoColor(name))
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 38)
                .background(RoundedRectangle(cornerRadius: 11)
                    .fill(selected ? palette.accent : Color.white.opacity(0.06)))
                .overlay(RoundedRectangle(cornerRadius: 11)
                    .stroke(selected ? palette.accent : Color.white.opacity(0.12), lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func logoColor(_ name: String) -> Color {
        switch name {
        case "Kodak", "Nikon": return Color(hk: 0xFFC72C)
        case "Panasonic", "DJI", "OLYMPUS": return Color(hk: 0x3E8FE0)
        case "Leica", "Canon", "RICOH": return Color(hk: 0xE8444E)
        case "ZEISS": return Color(hk: 0x7FA8E8)
        case "AFP": return Color(hk: 0x9CC4EE)
        default: return .white
        }
    }

    private func frameSegRow(_ title: String, _ options: [String],
                             _ get: @escaping () -> String,
                             _ set: @escaping (String) -> Void) -> some View {
        HStack(spacing: 10) {
            Text(title).font(.system(size: 12.5, weight: .semibold)).foregroundColor(.white)
                .frame(width: 52, alignment: .leading)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(options, id: \.self) { opt in
                        let selected = get() == opt
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            set(opt); saveFrameTextLocal()
                        } label: {
                            Text(opt).font(.system(size: 12, weight: selected ? .bold : .regular))
                                .foregroundColor(selected ? Color.black.opacity(0.88) : Color.white.opacity(0.78))
                                .padding(.horizontal, 13).frame(minHeight: 44)
                                .background(Capsule().fill(selected ? palette.accent : Color.white.opacity(0.07)))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var paramsTab: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text("文字").font(.system(size: 12.5, weight: .semibold)).foregroundColor(.white)
                    .frame(width: 52, alignment: .leading)
                Toggle("", isOn: Binding(get: { frameTextLocal.showBrandText },
                                         set: { frameTextLocal.showBrandText = $0; saveFrameTextLocal() }))
                    .labelsHidden().tint(palette.accent)
                Spacer()
                Text("署名").font(.system(size: 12.5, weight: .semibold)).foregroundColor(.white)
                Toggle("", isOn: Binding(get: { frameTextLocal.showPhotographer },
                                         set: { frameTextLocal.showPhotographer = $0; saveFrameTextLocal() }))
                    .labelsHidden().tint(palette.accent)
            }
            .frame(minHeight: 44)
            frameSegRow("偏好", ["OFF", "参数", "经纬度", "地址", "日期", "滤镜"],
                        { frameTextLocal.prefChoice }, { frameTextLocal.prefChoice = $0 })
            frameSegRow("边距", ["窄", "中", "宽"],
                        { frameTextLocal.marginChoice }, { frameTextLocal.marginChoice = $0 })
            FrameTextSettingsView(palette: palette,
                                  onChange: { t in
                                      var merged = t
                                      merged.logoChoice = frameTextLocal.logoChoice
                                      merged.logoScale = frameTextLocal.logoScale
                                      merged.marginChoice = frameTextLocal.marginChoice
                                      merged.glassOn = frameTextLocal.glassOn
                                      merged.glassTone = frameTextLocal.glassTone
                                      merged.prefChoice = frameTextLocal.prefChoice
                                      merged.showBrandText = frameTextLocal.showBrandText
                                      frameTextLocal = merged; merged.save()
                                      camera.frameText = merged
                                      buildFramePreviews()
                                  })
        }
    }

    private var glassTab: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text("背景模糊").font(.system(size: 12.5, weight: .semibold)).foregroundColor(.white)
                Toggle("", isOn: Binding(get: { frameTextLocal.glassOn },
                                         set: { frameTextLocal.glassOn = $0; saveFrameTextLocal() }))
                    .labelsHidden().tint(palette.accent)
                Spacer()
            }
            .frame(minHeight: 44)
            frameSegRow("色调", ["亮", "中", "暗"],
                        { frameTextLocal.glassTone }, { frameTextLocal.glassTone = $0 })
            Text("玻璃：边框底带用照片高斯模糊打底，亮/中/暗调罩色。")
                .font(.system(size: 10.5)).foregroundColor(Color.white.opacity(0.45))
        }
    }

    /// 边框预览图：用当前预览帧（无则最近照片）按每种边框真实渲染缩略图
    private func buildFramePreviews() {
        guard let src = camera.previewImage ?? camera.lastThumbnail else { return }
        let targetW: CGFloat = 380
        let scale = targetW / max(src.size.width, 1)
        let smallSize = CGSize(width: targetW, height: src.size.height * scale)
        let small = UIGraphicsImageRenderer(size: smallSize).image { _ in
            src.draw(in: CGRect(origin: .zero, size: smallSize))
        }
        var out: [FrameStyle: UIImage] = [:]
        for f in frameStyles {
            out[f] = f == .none ? small : FrameRenderer.render(
                photo: small, style: f, aspectLabel: aspect.rawValue,
                presetName: currentPresetName, iso: camera.iso,
                shutter: camera.shutterSeconds, focal: camera.lensLabel,
                modeName: xcamMode.name, locationText: camera.locationTextForFrame,
                text: camera.frameText)
        }
        framePreviews = out
    }

    // MARK: - 滤镜选择弹窗（行式列表，选中品牌色底）

    private func filterRow(_ name: String, note: String = "", selected: Bool,
                           action: @escaping () -> Void) -> some View {
        Button {
            action()
            showFilterPicker = false
        } label: {
            VStack(spacing: 2) {
                Text(name)
                    .font(.system(size: 13.5, weight: selected ? .bold : .regular))
                    .foregroundColor(selected ? Color.black.opacity(0.85) : Color.white.opacity(0.88))
                if !note.isEmpty {
                    Text(note)
                        .font(.system(size: 10.5))
                        .foregroundColor(selected ? Color.black.opacity(0.55)
                                         : Color.white.opacity(0.45))
                }
            }
            .frame(maxWidth: .infinity).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 10)
                    .fill(selected ? palette.accent : Color.white.opacity(0.045)))
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(selected ? palette.accent : Color.white.opacity(0.10), lineWidth: 1))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func filterSectionTitle(_ title: String) -> some View {
        HStack(spacing: 8) {
            Text(title).font(.system(size: 10, weight: .bold)).tracking(1.6)
                .foregroundColor(palette.accent)
            Rectangle().fill(Color.white.opacity(0.10)).frame(height: 1)
        }
        .padding(.top, 10).padding(.bottom, 2)
    }

    /// 滤镜框打开时要定位到的当前滤镜行 id（与各行 .id 对应，优先级同选中判定）
    private var currentFilterRowId: String? {
        if logOn { return nil }
        if let p = xcamMode.seriesPresets.first(where: {
            settings.presetId == $0.id
                && (settings.lutChoice == "none"
                    || ($0.binLUTId != nil && settings.lutChoice == "bin:\($0.binLUTId!)"))
        }) { return "preset:\(p.id)" }
        if settings.lutChoice.hasPrefix("builtin:") { return settings.lutChoice }
        if settings.lutChoice.hasPrefix("imported:") { return settings.lutChoice }
        if settings.lutChoice.hasPrefix("bin:") { return settings.lutChoice }
        if settings.lutChoice == "none", !settings.presetId.isEmpty {
            if customPresets.contains(where: { $0.id == settings.presetId }) {
                return "custom:\(settings.presetId)"
            }
            return "generic:\(settings.presetId)"
        }
        return nil
    }

    /// 滤镜分类：全部 / 精选 / 品牌 / 场景 / 我的 / 各品牌
    private var filterCategories: [String] {
        ["全部", "精选", "品牌", "场景", "柯达", "徕卡", "哈苏", "法新社", "富士", "理光", "松下", "我的"]
    }
    private var filterCategoryBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(filterCategories, id: \.self) { cat in
                    let selected = filterCategory == cat
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        filterCategory = cat
                    } label: {
                        Text(cat).font(.system(size: 12, weight: selected ? .bold : .regular))
                            .foregroundColor(selected ? Color.black.opacity(0.88) : Color.white.opacity(0.85))
                            .padding(.horizontal, 13).padding(.vertical, 7)
                            .background(Capsule().fill(selected ? palette.accent : Color.white.opacity(0.08)))
                            .overlay(Capsule().stroke(selected ? palette.accent : Color.white.opacity(0.16), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
        .padding(.bottom, 6)
    }
    /// 通用胶片预设是否属于当前分类（品牌按名称/ id，场景按 sceneNote 关键词）
    private func presetInCategory(_ preset: FilmPreset) -> Bool {
        switch filterCategory {
        case "全部", "品牌":
            return !preset.id.hasPrefix("iphone_")
        case "场景":
            let note = preset.sceneNote
            return ["人像", "风光", "夜景", "电影", "日常", "街头", "旅行", "冷调", "黄昏", "复古", "黑白", "通用"]
                .contains { note.localizedCaseInsensitiveContains($0) }
        case "柯达":
            return ["portra", "ektar", "gold", "vision", "cinestill", "trix", "kodak", "ultramax"]
                .contains { preset.id.contains($0) || preset.name.lowercased().contains($0) }
        case "徕卡":
            return preset.id.contains("leica") || preset.name.contains("徕卡")
        case "哈苏":
            return preset.id.contains("hassel") || preset.name.contains("哈苏") || preset.id.contains("xpan")
        case "法新社":
            return preset.id.contains("afp") || preset.name.contains("法新社")
        case "富士":
            return preset.id.contains("fuji") || preset.id.contains("velvia") || preset.name.contains("富士")
        case "理光":
            return preset.id.hasPrefix("ricoh_") || preset.name.contains("理光")
        case "松下":
            return preset.id.hasPrefix("pana_") || preset.name.contains("松下")
        default:
            return false
        }
    }
    private func binInCategory(_ entry: BinLUTs.Entry) -> Bool {
        switch filterCategory {
        case "全部", "品牌":
            return true
        case "柯达", "徕卡", "哈苏", "法新社":
            return entry.group == filterCategory
        default:
            return false
        }
    }

    private var filterPickerOverlay: some View {
        ZStack {
            Color.black.opacity(0.62).ignoresSafeArea()
                .onTapGesture { showFilterPicker = false }
            VStack(spacing: 0) {
                HStack {
                    Text("选择滤镜（预览左右滑动也能切换）")
                        .font(.system(size: 14.5, weight: .bold))
                        .foregroundColor(.white)
                    Spacer()
                    Button { showFilterPicker = false } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 21))
                            .foregroundColor(Color.white.opacity(0.5))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.bottom, 8)
                filterCategoryBar
                ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    LazyVStack(spacing: 7) {
                        if filterCategory == "全部" || filterCategory == "精选" {
                        filterSectionTitle("★ iPhone 精选 / 人像")
                        ForEach(FilmPreset.all.filter { $0.id.hasPrefix("iphone_") && !hiddenLUTs.contains("generic:\($0.id)") }) { preset in
                            filterRow(preset.name, note: preset.sceneNote,
                                      selected: !logOn && settings.lutChoice == "none"
                                          && settings.presetId == preset.id) {
                                selectPreset(preset)
                            }
                            .id("iphone:\(preset.id)")
                            .contextMenu {
                                Button(role: .destructive) { hideLUT("generic:\(preset.id)") } label: {
                                    Label("删除此滤镜", systemImage: "trash")
                                }
                            }
                        }
                        }
                        if filterCategory == "全部" || filterCategory == xcamMode.name || filterCategory == "品牌" {
                        filterSectionTitle("\(xcamMode.name)系列")
                        ForEach(xcamMode.seriesPresets.filter { !hiddenLUTs.contains("preset:\($0.id)") }) { preset in
                            let selected = !logOn && settings.presetId == preset.id
                                && (settings.lutChoice == "none"
                                    || (preset.binLUTId != nil
                                        && settings.lutChoice == "bin:\(preset.binLUTId!)"))
                            filterRow(preset.name, note: preset.sceneNote, selected: selected) { selectPreset(preset) }
                                .id("preset:\(preset.id)")
                                .contextMenu {
                                    Button(role: .destructive) { hideLUT("preset:\(preset.id)") } label: {
                                        Label("删除此滤镜", systemImage: "trash")
                                    }
                                }
                        }
                        }
                        if filterCategory == "全部" || filterCategory == "品牌" {
                        filterSectionTitle("机身内置")
                        ForEach(bodies, id: \.self) { mode in
                            filterRow("\(mode.name) · \(mode.lutName)", note: mode.filterNote,
                                      selected: !logOn && settings.lutChoice == "builtin:\(mode.rawValue)") {
                                selectBuiltinLUT(mode)
                            }
                            .id("builtin:\(mode.rawValue)")
                        }
                        }
                        if (filterCategory == "全部" || filterCategory == "我的") && !customPresets.isEmpty {
                            filterSectionTitle("自定义滤镜")
                            ForEach(customPresets) { preset in
                                filterRow(preset.name, note: "自定义 · 我的色彩配方",
                                          selected: !logOn && settings.lutChoice == "none"
                                              && settings.presetId == preset.id) {
                                    selectPreset(preset)
                                }
                                .id("custom:\(preset.id)")
                                .contextMenu {
                                    Button(role: .destructive) { deleteCustomPreset(preset) } label: {
                                        Label("删除自定义滤镜", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        if filterCategory != "精选" && filterCategory != "我的" {
                        filterSectionTitle(filterCategory == "全部" ? "通用胶片" : "\(filterCategory)胶片")
                        ForEach(FilmPreset.all.filter { !hiddenLUTs.contains("generic:\($0.id)") && presetInCategory($0) }) { preset in
                            filterRow(preset.name, note: preset.sceneNote,
                                      selected: !logOn && settings.lutChoice == "none"
                                          && settings.presetId == preset.id) {
                                selectPreset(preset)
                            }
                            .id("generic:\(preset.id)")
                            .contextMenu {
                                Button(role: .destructive) { hideLUT("generic:\(preset.id)") } label: {
                                    Label("删除此滤镜", systemImage: "trash")
                                }
                            }
                        }
                        }
                        if filterCategory != "精选" && filterCategory != "场景" {
                        filterSectionTitle("品牌 LUT（柯达已精简）")
                        ForEach(BinLUTs.curated.filter { !hiddenLUTs.contains("bin:\($0.id)") && binInCategory($0) }) { entry in
                            filterRow("\(entry.name) · \(entry.group)",
                                      note: FilmPreset.sceneNote(forName: entry.name, id: entry.id),
                                      selected: !logOn && settings.lutChoice == "bin:\(entry.id)"
                                          && settings.presetId.isEmpty) {
                                selectBinLUT(entry)
                            }
                            .id("bin:\(entry.id)")
                            .contextMenu {
                                Button(role: .destructive) { hideLUT("bin:\(entry.id)") } label: {
                                    Label("删除此 LUT", systemImage: "trash")
                                }
                            }
                        }
                        }
                        if (filterCategory == "全部" || filterCategory == "我的") && !luts.isEmpty {
                            filterSectionTitle("导入的 LUT")
                            ForEach(luts) { lut in
                                filterRow(lut.name, note: "导入 LUT · 自定义色彩",
                                          selected: !logOn && settings.lutChoice == "imported:\(lut.id)") {
                                    selectLUT(lut)
                                }
                                .id("imported:\(lut.id)")
                                .contextMenu {
                                    Button(role: .destructive) { deleteImportedLUT(lut) } label: {
                                        Label("删除导入的 LUT", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        filterRow("＋ 导入 .cube / .bin", selected: false) { importingLUT = true }
                        filterRow("胶片冲洗暗房 · 81波段光谱", note: "导入冲洗/片边/观片台", selected: false) {
                            showDarkroom = true
                        }
                        if !hiddenLUTs.isEmpty {
                            filterRow("恢复已删除的内置滤镜（\(hiddenLUTs.count)）", selected: false) {
                                restoreHiddenLUTs()
                            }
                        }
                    }
                    .padding(.bottom, 6)
                }
                .frame(maxHeight: 540)
                .onAppear {
                    // 打开即定位到当前选择的滤镜（LazyVStack 远处行需等布局，补滚一次）
                    guard let target = currentFilterRowId else { return }
                    DispatchQueue.main.async { proxy.scrollTo(target, anchor: .center) }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        proxy.scrollTo(target, anchor: .center)
                    }
                }
                }
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color(hk: 0x17181C)))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.12), lineWidth: 1))
            .padding(.horizontal, 22)
        }
    }

    private func hideLUT(_ key: String) {
        hiddenLUTs.insert(key)
        UserDefaults.standard.set(Array(hiddenLUTs), forKey: "xcam.hiddenLUTs")
        camera.statusText = "已删除该滤镜（滤镜框底部可恢复）"
    }
    private func restoreHiddenLUTs() {
        hiddenLUTs = []
        UserDefaults.standard.removeObject(forKey: "xcam.hiddenLUTs")
        camera.statusText = "已恢复全部内置滤镜"
    }
    private func deleteImportedLUT(_ lut: CubeLUT) {
        try? FileManager.default.removeItem(at: lutDir.appendingPathComponent(lut.id))
        if settings.lutChoice == "imported:\(lut.id)" {
            updateSettings { $0.lutChoice = "none"; $0.presetId = "" }
        }
        loadStoredLUTs()
        camera.statusText = "已删除导入 LUT：\(lut.name)"
    }

    /// 预览左右滑动循环全部滤镜：机身内置 + 当前机身全部系列滤镜
    /// （含全部 bin LUT）+ 自定义滤镜 + 本地导入 LUT，实时预览并显示名称。
    private func cycleFilter(_ direction: Int) {
        var keys: [String] = []
        if xcamMode.builtinLUT != nil { keys.append("builtin:\(xcamMode.rawValue)") }
        keys += xcamMode.seriesPresets.filter { !hiddenLUTs.contains("preset:\($0.id)") }.map { "preset:\($0.id)" }
        // 系列之外的同组 bin LUT（兜底，确保当前机身全部可达）
        let seriesBins = Set(xcamMode.seriesPresets.compactMap { $0.binLUTId })
        keys += BinLUTs.curated.filter { $0.group == xcamMode.name && !seriesBins.contains($0.id) && !hiddenLUTs.contains("bin:\($0.id)") }
            .map { "bin:\($0.id)" }
        keys += FilmPreset.all.filter { ($0.id.hasPrefix("iphone_") || $0.id.hasPrefix("ricoh_") || $0.id.hasPrefix("pana_")) && !hiddenLUTs.contains("generic:\($0.id)") }
            .map { "preset:\($0.id)" }
        keys += customPresets.map { "preset:\($0.id)" }
        keys += luts.map { "imported:\($0.id)" }
        guard !keys.isEmpty else { return }
        // 当前选择在循环表中的位置
        var currentKey: String? = nil
        if settings.lutChoice.hasPrefix("builtin:") || settings.lutChoice.hasPrefix("imported:") {
            currentKey = settings.lutChoice
        } else if settings.lutChoice.hasPrefix("bin:") {
            let binId = String(settings.lutChoice.dropFirst("bin:".count))
            if let p = xcamMode.seriesPresets.first(where: { $0.binLUTId == binId }) {
                currentKey = "preset:\(p.id)"
            } else {
                currentKey = settings.lutChoice
            }
        } else if !settings.presetId.isEmpty {
            currentKey = "preset:\(settings.presetId)"
        }
        let idx = currentKey.flatMap { keys.firstIndex(of: $0) }
        let next = idx.map { ($0 + direction + keys.count) % keys.count }
            ?? (direction > 0 ? 0 : keys.count - 1)
        let key = keys[next]
        if key.hasPrefix("builtin:"),
           let m = XCamMode(rawValue: String(key.dropFirst("builtin:".count))) {
            selectBuiltinLUT(m)
        } else if key.hasPrefix("imported:") {
            let id = String(key.dropFirst("imported:".count))
            if let lut = luts.first(where: { $0.id == id }) { selectLUT(lut) }
        } else if key.hasPrefix("bin:") {
            let id = String(key.dropFirst("bin:".count))
            if let entry = BinLUTs.entry(id) { selectBinLUT(entry) }
        } else if key.hasPrefix("preset:") {
            let id = String(key.dropFirst("preset:".count))
            if let p = xcamMode.seriesPresets.first(where: { $0.id == id })
                ?? customPresets.first(where: { $0.id == id })
                ?? FilmPreset.lookup(id: id) {
                selectPreset(p)
            }
        }
        camera.statusText = "滤镜 \(next + 1)/\(keys.count)：\(currentPresetName)"
    }

    // Viewfinder: bezel, preview, overlays.
    private var viewfinderArea: some View {
        GeometryReader { geo in
            let availW = geo.size.width - 8
            let availH = geo.size.height - 4
            let ratio = camera.effectiveRatio
            // 横屏取景填充整列两端铺满（预览 fill 裁切，成片仍按画幅）
            let w = isLandscapeUI ? availW : min(availW, availH * ratio)
            let h = isLandscapeUI ? availH : w / ratio
            ZStack {
                // 取景框：品牌色细边 + 预览
                ZStack {
                    RoundedRectangle(cornerRadius: 6).fill(Color.black)
                        .frame(width: w + 4, height: h + 4)
                        .overlay(RoundedRectangle(cornerRadius: 6)
                            .stroke(palette.accent.opacity(0.85), lineWidth: 1.2))
                        .shadow(color: Color.black.opacity(0.6), radius: 8, x: 0, y: 4)
                    previewWithOverlays(width: w, height: h)
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .frame(maxHeight: .infinity)
    }

    private func previewWithOverlays(width w: CGFloat, height h: CGFloat) -> some View {
        ZStack {
            Color(hk: 0x0A0B0C)
            PreviewFrameView(store: camera.previewStore, authorized: camera.authorized, permissionDenied: camera.permissionDenied,
                             statusText: camera.statusText, width: w, height: h)

            gridOverlay(width: w, height: h)

            // 四角标记（品牌色）
            CornerBrackets(arm: 18)
                .stroke(palette.accent, lineWidth: 1.8)
                .frame(width: w - 12, height: h - 12)

            VStack {
                HStack(alignment: .top) {
                    if shootMode != .normal {
                        assistBadge(shootModeDisplayName)
                    }
                    Spacer()
                    HStack(spacing: 5) {
                        if peaking { assistBadge("峰值") }
                        if zebra { assistBadge("斑马") }
                        if camera.flashOn { assistBadge("闪光") }
                        if camera.torchOn { assistBadge("常亮") }
                        if timerSeconds > 0 { assistBadge("\(timerSeconds)s") }
                    }
                }
                Spacer()
                HStack(alignment: .bottom) {
                    Spacer()
                    if camera.intervalRemaining > 0 {
                        Text("间隔 剩 \(camera.intervalRemaining)")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.accent)
                    }
                }
            }
            .padding(10)
            .frame(width: w, height: h)

            if showHistogram && !camera.histogram.isEmpty {
                HistogramView(bins: camera.histogram, palette: palette)
                    .frame(width: 108, height: 44)
                    .offset(x: w / 2 - 62, y: -h / 2 + 48)
            }

            if showLevel {
                LevelOverlayView(level: level, isLandscape: isLandscapeUI)
            }

            if let fp = focusPoint {
                CornerBrackets(arm: 9)
                    .stroke(palette.accent, lineWidth: 1.8)
                    .frame(width: 62, height: 62)
                    .scaleEffect(focusScale)
                    .position(x: fp.x * w, y: fp.y * h)
            }

            if camera.doubleExpStage > 0 {
                VStack(spacing: 3) {
                    EngravedLabel(text: "DOUBLE EXPOSURE", size: 8, color: palette.accent, tracking: 2.4)
                    Text("双重曝光 · 第 \(camera.doubleExpStage) 次，再按快门叠加")
                        .font(.system(size: 12, weight: .semibold)).foregroundColor(.white)
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.55)))
                .offset(y: h / 2 - 44)
            }

            if shootMode == .halfFrame {
                Rectangle().fill(Color.white.opacity(0.5)).frame(width: 1.5)
                VStack {
                    Spacer()
                    Text(camera.halfFrameStage == 0 ? "半格组 · 拍第一张" : "半格组 · 第一张已暂存，拍第二张合成")
                        .font(.system(size: 12, weight: .semibold)).foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(Color.black.opacity(0.55)))
                    Spacer().frame(height: 90)
                }
            }
            if Date() < zoomHUDUntil {
                Text(String(format: "%.1f×", Double(camera.zoomFactor)))
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Capsule().fill(Color.black.opacity(0.55)))
                    .overlay(Capsule().stroke(palette.accent.opacity(0.8), lineWidth: 1))
                    .offset(y: h / 2 - 52)
            }
            if Date() < evHUDUntil {
                HStack(spacing: 5) {
                    Image(systemName: "sun.max.fill").font(.system(size: 11))
                    Text(String(format: "EV %+.1f", Double(camera.evBias)))
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 11).padding(.vertical, 6)
                .background(Capsule().fill(Color.black.opacity(0.55)))
                .offset(x: w / 2 - 58, y: 0)
            }
            if camera.countdown > 0 {
                Text("\(camera.countdown)")
                    .font(.system(size: 96, weight: .thin, design: .serif))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.7), radius: 10, x: 0, y: 2)
            }
            if camera.isCapturing && camera.countdown == 0 {
                ProgressView().tint(palette.accent).scaleEffect(1.3)
            }
        }
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onTapGesture { location in
            let nx = min(max(location.x / w, 0), 1)
            let ny = min(max(location.y / h, 0), 1)
            manualFocusOn = false
            camera.focus(at: CGPoint(x: nx, y: ny))
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            focusPoint = CGPoint(x: nx, y: ny)
            focusScale = 1.6
            withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) { focusScale = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                withAnimation(.easeOut(duration: 0.3)) { focusPoint = nil }
            }
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 24)
                .onChanged { value in
                    // 上下滑动调曝光补偿（同原相机点按后滑太阳）
                    let dx = value.translation.width
                    let dy = value.translation.height
                    guard !isPinching, abs(dy) > 24, abs(dy) > abs(dx) * 1.4 else { return }
                    if evDragBase == nil { evDragBase = Double(camera.evBias) }
                    let target = min(max((evDragBase ?? 0) - Double(dy) / 110.0, -3), 3)
                    camera.evBias = Float(target)
                    camera.applyExposure()
                    evHUDUntil = Date().addingTimeInterval(1.2)
                }
                .onEnded { value in
                    let dx = value.translation.width
                    let dy = value.translation.height
                    if evDragBase != nil {
                        settings.evBias = Double(camera.evBias)
                        settings.save(for: xcamMode)
                        evDragBase = nil
                        return
                    }
                    guard abs(dx) > 64, abs(dx) > abs(dy) * 1.6 else { return }
                    cycleFilter(dx < 0 ? 1 : -1)
                }
        )
        .simultaneousGesture(
            MagnificationGesture(minimumScaleDelta: 0.01)
                .onChanged { scale in
                    isPinching = true
                    // 双指缩放连续调节镜头变焦
                    let target = pinchBaseZoom * scale
                    camera.setZoomContinuous(display: target)
                    zoomHUDUntil = Date().addingTimeInterval(1.2)
                    selectedFocal = camera.lensLabel
                }
                .onEnded { _ in
                    isPinching = false
                    pinchBaseZoom = camera.zoomFactor
                    zoomHUDUntil = Date().addingTimeInterval(0.9)
                    UISelectionFeedbackGenerator().selectionChanged()
                }
        )
        .onTapGesture(count: 2) {
            // 双击取景在 1× / 3× 间快速切换
            setFocal(camera.zoomFactor < 2 ? "3×" : "1×")
            zoomHUDUntil = Date().addingTimeInterval(0.9)
        }
    }

    private func assistBadge(_ s: String) -> some View {
        Text(s)
            .font(.system(size: 9, weight: .bold)).tracking(0.8)
            .foregroundColor(palette.accent)
            .padding(.horizontal, 6).padding(.vertical, 2.5)
            .background(RoundedRectangle(cornerRadius: 3).fill(Color.black.opacity(0.55)))
            .overlay(RoundedRectangle(cornerRadius: 3).stroke(palette.accent.opacity(0.7), lineWidth: 0.8))
    }

    private func gridOverlay(width w: CGFloat, height h: CGFloat) -> some View {
        Canvas { ctx, size in
            guard gridMode != 0 else { return }
            let fracs: [CGFloat] = gridMode == 1 ? [1.0 / 3.0, 2.0 / 3.0] : [0.382, 0.618]
            var p = Path()
            for f in fracs {
                p.move(to: CGPoint(x: size.width * f, y: 0))
                p.addLine(to: CGPoint(x: size.width * f, y: size.height))
                p.move(to: CGPoint(x: 0, y: size.height * f))
                p.addLine(to: CGPoint(x: size.width, y: size.height * f))
            }
            ctx.stroke(p, with: .color(Color.white.opacity(0.20)), lineWidth: 0.5)
        }
        .frame(width: w, height: h)
        .allowsHitTesting(false)
    }

    // MARK: - Filter dial strip

    // MARK: 自定义滤镜（保存为滤镜）

    private func loadCustomPresets() {
        if let data = UserDefaults.standard.data(forKey: "xcam.customPresets"),
           let decoded = try? JSONDecoder().decode([FilmPreset].self, from: data) {
            customPresets = decoded
        }
    }
    private func persistCustomPresets() {
        if let data = try? JSONEncoder().encode(customPresets) {
            UserDefaults.standard.set(data, forKey: "xcam.customPresets")
        }
    }
    /// 把当前色彩（模式微调或所选预设）+ 颗粒存为自定义滤镜。
    private func saveAsCustomPreset() {
        var preset = camera.preset
        preset.id = "custom:\(UUID().uuidString)"
        preset.name = "自定义\(customPresets.count + 1)·\(xcamMode.name)"
        if settings.grainOn { preset.grain = settings.grainAmount }
        customPresets.append(preset)
        persistCustomPresets()
        camera.statusText = "已保存为滤镜「\(preset.name)」"
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
    private func deleteCustomPreset(_ preset: FilmPreset) {
        customPresets.removeAll { $0.id == preset.id }
        persistCustomPresets()
        if settings.presetId == preset.id {
            updateSettings { $0.lutChoice = "builtin:\(xcamMode.rawValue)"; $0.presetId = "" }
        }
    }

    // MARK: - Pro panel

    private var proPanel: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color.white.opacity(0.35)).frame(width: 42, height: 4.5)
                .padding(.top, 9).padding(.bottom, 4)
            HStack {
                EngravedLabel(text: "PROFESSIONAL", size: 9, color: palette.dimText, tracking: 2.6)
                Text("专业面板").font(.system(size: 16, weight: .bold, design: .serif))
                    .foregroundColor(palette.bodyText)
                Spacer()
                Button { showPro = false } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 21)).foregroundColor(palette.dimText)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18).padding(.bottom, 4)

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 6) {
                    proSection("机身皮肤 SKIN")
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        showPro = false
                        showSkinPicker = true
                    } label: {
                        HStack(spacing: 12) {
                            SkinIcon(mode: xcamMode, size: 34)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(xcamMode.skinTitle)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(palette.bodyText)
                                Text(xcamMode.skinSubtitle)
                                    .font(.system(size: 11)).foregroundColor(palette.dimText)
                            }
                            Spacer()
                            Text("更换").font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.accent)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(palette.dimText)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.25)))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(palette.hairline, lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    proSection("拍摄模式 SHOOT")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(modes, id: \.self) { m in
                                Button {
                                    UISelectionFeedbackGenerator().selectionChanged()
                                    setMode(m)
                                } label: {
                                    Text(shootModeName(m))
                                        .font(.system(size: 12, weight: shootMode == m ? .bold : .regular))
                                        .foregroundColor(shootMode == m ? Color.black.opacity(0.85) : palette.bodyText)
                                        .padding(.horizontal, 12).padding(.vertical, 7)
                                        .background(Capsule().fill(shootMode == m ? palette.accent : Color.black.opacity(0.35)))
                                        .overlay(Capsule().stroke(shootMode == m ? palette.accent : palette.hairline, lineWidth: 0.8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    Text(shootMode.desc)
                        .font(.system(size: 11.5)).foregroundColor(palette.dimText)
                        .padding(.top, 2)
                    proSection("胶片冲洗暗房 DARKROOM")
                    Button {
                        showPro = false
                        showDarkroom = true
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "testtube.2").foregroundColor(palette.accent)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("81 波段光谱冲洗").font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(palette.bodyText)
                                Text("导入照片 · 胶片×相纸 · 片边 · 观片台")
                                    .font(.system(size: 11)).foregroundColor(palette.dimText)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold))
                                .foregroundColor(palette.dimText)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.25)))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(palette.hairline, lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    proSection("快门声 SHUTTER")
                    shutterStylePicker
                    Text(shutterStyle == "off" ? "已关闭快门声（系统支持时同时抑制系统快门声）。"
                         : "各品牌相机快门声，点选即试听；机身原声随当前皮肤。拍照时自动抑制系统快门声，只响所选声音（系统不支持抑制时可能叠加）。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    proSection("\(xcamMode.name)预设 MODE")
                    EngravedToggle(title: "胶片颗粒", isOn: Binding(
                        get: { settings.grainOn },
                        set: { v in updateSettings { $0.grainOn = v } }
                    ), palette: palette)
                    EngravedSlider(title: "颗粒强度",
                                   value: Binding(get: { settings.grainAmount },
                                                  set: { v in
                                                      settings.grainAmount = v
                                                      camera.grainAmount = settings.grainOn ? v : 0
                                                  }),
                                   range: 0...0.12,
                                   valueText: "\(Int(settings.grainAmount * 1000))",
                                   palette: palette) { settings.save(for: xcamMode) }
                        .opacity(settings.grainOn ? 1 : 0.35)
                        .disabled(!settings.grainOn)
                    EngravedToggle(title: "模式边框（\(frameStyle.name)）", isOn: Binding(
                        get: { settings.frameOn },
                        set: { v in updateSettings { $0.frameOn = v } }
                    ), palette: palette)
                    EngravedSegmented(title: "画幅", items: ["3:4", "3:2", "4:3", "16:9", "65:24", "1:1"],
                                      selection: Binding(get: { aspectIndex },
                                                         set: { setAspect(aspects[$0]) }),
                                      palette: palette)
                    HStack(spacing: 10) {
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            showSettings = true
                        } label: {
                            Text("边框样式 / 文字")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(palette.bodyText)
                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 9).fill(Color.black.opacity(0.25)))
                                .overlay(RoundedRectangle(cornerRadius: 9).stroke(palette.hairline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            resetCurrentMode()
                        } label: {
                            Text("恢复\(xcamMode.name)默认")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(palette.accent)
                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 9).fill(palette.accent.opacity(0.12)))
                                .overlay(RoundedRectangle(cornerRadius: 9).stroke(palette.accent.opacity(0.6), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 4)
                    Button {
                        saveAsCustomPreset()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill").font(.system(size: 14))
                            Text("+ 保存为滤镜（自定义滤镜）")
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        .foregroundColor(palette.bodyText)
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 9).fill(Color.black.opacity(0.25)))
                        .overlay(RoundedRectangle(cornerRadius: 9).stroke(palette.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    Text("LUT 强度、画幅、边框、曝光补偿、颗粒、拍摄模式均按\(xcamMode.name)单独保存，切机身互不干扰。自定义滤镜长按可删除。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)

                    proSection("曝光 EXPOSURE")
                    EngravedToggle(title: "手动曝光", isOn: Binding(
                        get: { camera.manualExposure },
                        set: { v in camera.manualExposure = v; camera.applyExposure() }
                    ), palette: palette)
                    Group {
                        EngravedSlider(title: "ISO",
                                       value: Binding(get: { min(max(log2(max(Double(camera.iso), 1)), log2(50.0)), log2(6400.0)) },
                                                      set: { camera.iso = Float(pow(2.0, $0)) }),
                                       range: log2(50.0)...log2(6400.0),
                                       valueText: "\(Int(camera.iso))",
                                       palette: palette) { camera.applyExposure() }
                        EngravedSlider(title: "快门",
                                       value: Binding(get: { min(max(log2(max(camera.shutterSeconds, 0.0001)), -13), 0) },
                                                      set: { camera.shutterSeconds = pow(2.0, $0) }),
                                       range: -13...0,
                                       valueText: shutterText(camera.shutterSeconds),
                                       palette: palette) { camera.applyExposure() }
                    }
                    .opacity(camera.manualExposure ? 1 : 0.35)
                    .disabled(!camera.manualExposure)
                    EngravedSlider(title: "曝光补偿 EV",
                                   value: Binding(get: { Double(camera.evBias) },
                                                  set: { camera.evBias = Float($0) }),
                                   range: -3...3,
                                   valueText: String(format: "%+.1f", Double(camera.evBias)),
                                   palette: palette) {
                        camera.applyExposure()
                        settings.evBias = Double(camera.evBias)
                        settings.save(for: xcamMode)
                    }

                    proSection("对焦 FOCUS")
                    EngravedToggle(title: "手动对焦", isOn: Binding(
                        get: { manualFocusOn },
                        set: { v in
                            manualFocusOn = v
                            camera.manualFocus = v ? Float(manualFocusValue) : nil
                            camera.applyManualFocus()
                            if v { showPro = false }  // 收起面板，滑块在取景器下方边看边滑
                        }
                    ), palette: palette)
                    Text("开启后对焦滑块出现在取景器下方，边看景边滑动调焦；点按取景画面恢复自动对焦。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)

                    proSection("拍摄 SHOOTING")
                    HStack(spacing: 10) {
                        proActionButton(icon: "bolt.fill", title: "闪光", active: camera.flashOn) {
                            camera.toggleFlash()
                        }
                        proActionButton(icon: "lightbulb.fill", title: "常亮灯", active: camera.torchOn) {
                            camera.toggleTorch()
                        }
                        proActionButton(icon: "arrow.triangle.2.circlepath.camera.fill",
                                        title: camera.isFront ? "前摄" : "后摄", active: camera.isFront) {
                            camera.toggleFrontBack()
                        }
                    }
                    EngravedSegmented(title: "定时器", items: ["关", "3s", "10s"],
                                      selection: Binding(get: { timerSeconds == 3 ? 1 : (timerSeconds == 10 ? 2 : 0) },
                                                         set: { timerSeconds = [0, 3, 10][$0] }),
                                      palette: palette)
                    Text("长按快门连拍，松开停止")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    HStack(spacing: 10) {
                        EngravedLabel(text: "间隔拍摄", size: 11, color: palette.bodyText, tracking: 1.6)
                        Spacer()
                        Stepper(value: $intervalCount, in: 2...99) {
                            Text("\(intervalCount) 张")
                                .font(.system(size: 12, design: .monospaced)).foregroundColor(palette.bodyText)
                        }
                        .tint(palette.accent)
                        .frame(width: 128)
                    }
                    .padding(.vertical, 4)
                    EngravedSegmented(title: "间隔", items: ["2s", "5s", "10s", "30s"],
                                      selection: Binding(get: { [2, 5, 10, 30].firstIndex(of: intervalSeconds) ?? 1 },
                                                         set: { intervalSeconds = [2, 5, 10, 30][$0] }),
                                      palette: palette)
                    if camera.intervalRemaining > 0 {
                        Button {
                            camera.intervalStop()
                        } label: {
                            Text("停止间隔拍摄（剩 \(camera.intervalRemaining) 张）")
                                .font(.system(size: 13, weight: .semibold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 11)
                                .background(RoundedRectangle(cornerRadius: 9).fill(Color(hk: 0x8A2A1A)))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            camera.intervalStart(count: intervalCount, seconds: intervalSeconds)
                        } label: {
                            Text("开始间隔拍摄")
                                .font(.system(size: 13, weight: .semibold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 11)
                                .background(RoundedRectangle(cornerRadius: 9).fill(Color.white.opacity(0.10)))
                                .overlay(RoundedRectangle(cornerRadius: 9).stroke(palette.hairline, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    proSection("辅助 ASSIST")
                    EngravedToggle(title: "峰值对焦", isOn: Binding(
                        get: { peaking }, set: { peaking = $0; camera.showPeaking = $0 }), palette: palette)
                    EngravedToggle(title: "斑马纹", isOn: Binding(
                        get: { zebra }, set: { zebra = $0; camera.showZebra = $0 }), palette: palette)
                    EngravedSegmented(title: "网格", items: ["关", "三分", "黄金"],
                                      selection: $gridMode, palette: palette)
                    EngravedToggle(title: "水平仪", isOn: $showLevel, palette: palette)
                    EngravedToggle(title: "直方图", isOn: $showHistogram, palette: palette)
                    EngravedToggle(title: "人像虚化", isOn: Binding(
                        get: { portraitBlurStored },
                        set: { portraitBlurStored = $0; camera.portraitBlur = $0 }), palette: palette)
                    EngravedToggle(title: "显影动画", isOn: $developAnim, palette: palette)

                    proSection("格式 FORMAT")
                    if camera.supportsProRAW {
                        EngravedToggle(title: "ProRAW", isOn: Binding(
                            get: { useProRAWStored },
                            set: { useProRAWStored = $0; camera.useProRAW = $0 }), palette: palette)
                    }
                    EngravedToggle(title: "Log 平坦", isOn: Binding(
                        get: { logOn }, set: { setLog($0) }), palette: palette)
                    EngravedSegmented(title: "编码", items: ["HEIF", "JPEG"],
                                      selection: Binding(get: { useHEIFStored ? 0 : 1 },
                                                         set: { v in
                                                             useHEIFStored = (v == 0)
                                                             camera.useHEIF = useHEIFStored
                                                         }),
                                      palette: palette)
                    if !useHEIFStored {
                        EngravedSlider(title: "JPEG 质量",
                                       value: Binding(get: { jpegQualityStored },
                                                      set: { v in
                                                          jpegQualityStored = v
                                                          camera.jpegQuality = v
                                                      }),
                                       range: 0.5...1.0,
                                       valueText: "\(Int(jpegQualityStored * 100))%",
                                       palette: palette)
                    }
                    Spacer(minLength: 26)
                }
                .padding(.horizontal, 18)
            }
        }
        .frame(maxHeight: isLandscapeUI ? 348 : 560)
        .background(
            ZStack {
                LeatherView(palette: palette, mode: xcamMode, plate: false)
                Color.black.opacity(0.35)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(palette.hairline, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.65), radius: 18, x: 0, y: -6)
        .padding(.horizontal, 8)
        .padding(.bottom, 8)
    }

    /// 品牌快门声选项（专业面板与设置共用同一选择）
    static let shutterStyleOptions: [(key: String, label: String)] = [
        ("classic", "机身原声"), ("hassel", "哈苏·镜间"), ("leica", "徕卡·布帘"),
        ("fuji", "富士·轻脆"), ("kodak", "柯达·胶片机"), ("afp", "新闻·连拍感"),
        ("nikon", "尼康·单反"), ("canon", "佳能·单反"), ("sony", "索尼·微单"),
        ("rollei", "禄来·双反"),
        ("orig_hassel", "原版哈苏"), ("orig_leica", "原版徕卡"), ("orig_kodak", "原版柯达"),
        ("off", "关闭"),
    ]

    private var shutterStylePicker: some View {
        let cols = [GridItem(.adaptive(minimum: 92), spacing: 8)]
        return LazyVGrid(columns: cols, alignment: .leading, spacing: 8) {
            ForEach(Self.shutterStyleOptions, id: \.key) { opt in
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    shutterStyle = opt.key
                    if opt.key != "off" {
                        ShutterSound.shared.play(mode: xcamMode, style: opt.key)
                    }
                } label: {
                    Text(opt.label)
                        .font(.system(size: 12, weight: shutterStyle == opt.key ? .bold : .regular))
                        .lineLimit(1).fixedSize()
                        .foregroundColor(shutterStyle == opt.key ? Color.black.opacity(0.85) : palette.bodyText)
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(Capsule().fill(shutterStyle == opt.key ? palette.accent : Color.black.opacity(0.35)))
                        .overlay(Capsule().stroke(shutterStyle == opt.key ? palette.accent : palette.hairline, lineWidth: 0.8))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func proSection(_ s: String) -> some View {
        HStack(spacing: 10) {
            EngravedLabel(text: s, size: 9, color: palette.accent, tracking: 2.2)
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
        .padding(.top, 14).padding(.bottom, 2)
    }

    private func proActionButton(icon: String, title: String, active: Bool,
                                 action: @escaping () -> Void) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 17))
                    .foregroundColor(active ? palette.accent : palette.bodyText)
                Text(title).font(.system(size: 11))
                    .foregroundColor(active ? palette.accent : palette.dimText)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 10)
                .fill(active ? palette.accent.opacity(0.14) : Color.black.opacity(0.35)))
            .overlay(RoundedRectangle(cornerRadius: 10)
                .stroke(active ? palette.accent.opacity(0.8) : palette.hairline, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Sheets

    private var settingsSheet: some View {
        OrientationRotatedContainer(orientation: deviceOrientation) { size in
            SettingsSheet(palette: palette,
                          contentWidth: deviceOrientation.isLandscape ? size.height : size.width,
                          mode: xcamMode,
                          volumeShutter: $volumeShutter, developAnim: $developAnim, developSpeed: $developSpeed,
                          shutterSoundOn: $shutterSoundOn, shutterStyle: $shutterStyle,
                          autoLandscape: $autoLandscape, voiceShutter: $voiceShutterOn,
                          saveOriginal: $saveOriginal, locationOff: $locationOff,
                          showLevel: $showLevel,
                          importedLUTCount: luts.count,
                          onImportLUT: { importingLUT = true },
                          onLocationOffChange: { camera.updateLocationTracking() },
                          onOpenFrame: {
                              showSettings = false
                              DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                  showFramePicker = true
                              }
                          })
        }
        .background(LinearGradient(colors: [palette.bodyTop, palette.bodyBottom],
                                   startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea())
    }

    private var gallerySheet: some View {
        GallerySheet(camera: camera, palette: palette, aspect: aspect,
                     intensity: settings.lutIntensity, presetName: currentPresetName)
            .presentationDetents([.large])
    }

    // MARK: - LUT storage (Documents/LUTs, same as v1)

    private var lutDir: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("LUTs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func loadStoredLUTs() {
        let files = (try? FileManager.default.contentsOfDirectory(at: lutDir, includingPropertiesForKeys: nil)) ?? []
        luts = files.filter { ["cube", "bin"].contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { url in
                if url.pathExtension.lowercased() == "bin" {
                    guard let data = try? Data(contentsOf: url) else { return nil }
                    return CubeLUT.parseBin(name: url.lastPathComponent, data: data)
                }
                guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
                return CubeLUT.parse(name: url.lastPathComponent, text: text)
            }
    }

    private func importLUTs(_ urls: [URL]) {
        // 对齐原版：最多导入 10 个 3D LUT
        let room = max(0, 10 - luts.count)
        if room == 0 {
            camera.statusText = "LUT 已达上限 10 个"
            return
        }
        var imported = 0
        for url in urls.prefix(room) {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            let dest = lutDir.appendingPathComponent(url.lastPathComponent)
            if url.pathExtension.lowercased() == "bin" {
                guard let data = try? Data(contentsOf: url),
                      CubeLUT.parseBin(name: url.lastPathComponent, data: data) != nil else { continue }
                try? FileManager.default.removeItem(at: dest)
                if (try? data.write(to: dest, options: .atomic)) != nil { imported += 1 }
            } else {
                guard let text = try? String(contentsOf: url, encoding: .utf8),
                      CubeLUT.parse(name: url.lastPathComponent, text: text) != nil else { continue }
                try? FileManager.default.removeItem(at: dest)
                if (try? text.write(to: dest, atomically: true, encoding: .utf8)) != nil {
                    imported += 1
                }
            }
        }
        loadStoredLUTs()
        camera.statusText = imported > 0 ? "已导入 \(imported) 个 LUT（共 \(luts.count)/10）" : "LUT 导入失败"
    }

    private func shutterText(_ seconds: Double) -> String {
        if seconds >= 1 {
            return String(format: seconds.truncatingRemainder(dividingBy: 1) == 0 ? "%.0f\"" : "%.1f\"", seconds)
        }
        let denom = Int((1.0 / max(seconds, 0.00001)).rounded())
        return "1/\(denom)"
    }
}


// MARK: - 边框文字设置（设置 → 边框弹窗内）

struct FrameTextSettingsView: View {
    let palette: HKPalette
    var onChange: (FrameTextSettings) -> Void = { _ in }
    @State private var frameText = FrameTextSettings.load()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("边框文字 FRAME TEXT")
            Text("改边框底边文字的字体、内容与信息项，成片立即生效（各边框通用）。")
                .font(.system(size: 11)).foregroundColor(palette.dimText)
            Text("字体（全部行统一跟随，含地址行）")
                .font(.system(size: 11, weight: .semibold)).foregroundColor(palette.bodyText)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(FrameTextSettings.fontOptions, id: \.0) { opt in
                        let selected = frameText.fontChoice == opt.0
                        Button {
                            frameText.fontChoice = opt.0
                            persistFrameText()
                        } label: {
                            Text(opt.1)
                                .font(Font(FrameTextSettings(fontChoice: opt.0).uiFont(size: 19, weight: .regular)))
                                .foregroundColor(selected ? Color.black.opacity(0.88) : palette.bodyText)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 44).contentShape(Capsule())
                                .background(Capsule().fill(selected ? palette.accent : Color.white.opacity(0.08)))
                                .overlay(Capsule().stroke(selected ? palette.accent : Color.white.opacity(0.18), lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
            frameTextField(title: "品牌行", placeholder: "留空用边框默认品牌字",
                           text: Binding(get: { frameText.brandText },
                                         set: { frameText.brandText = $0; persistFrameText() }))
            frameTextField(title: "副行", placeholder: "留空用默认副行",
                           text: Binding(get: { frameText.subText },
                                         set: { frameText.subText = $0; persistFrameText() }))
            frameTextToggle("画幅", \.showAspect)
            frameTextToggle("滤镜名", \.showPreset)
            frameTextToggle("焦段", \.showFocal)
            frameTextToggle("ISO", \.showISO)
            frameTextToggle("快门", \.showShutter)
            frameTextToggle("日期", \.showDate)
            sectionTitle("拍摄者与地点 PHOTOGRAPHER")
            frameTextField(title: "拍摄者", placeholder: "姓名/署名，写入 EXIF Artist",
                           text: Binding(get: { frameText.photographerName },
                                         set: { frameText.photographerName = $0; persistFrameText() }))
            frameTextField(title: "版权", placeholder: "如 © 2026 Zhao，写入 EXIF Copyright",
                           text: Binding(get: { frameText.copyrightText },
                                         set: { frameText.copyrightText = $0; persistFrameText() }))
            frameTextToggle("边框显示拍摄者", \.showPhotographer)
            frameTextToggle("获取 GPS 写 EXIF", \.locationEnabled)
            frameTextToggle("边框显示地点", \.showLocation)
        }
    }

    private func persistFrameText() {
        frameText.save()
        onChange(frameText)
    }
    private func frameTextToggle(_ title: String,
                                 _ keyPath: WritableKeyPath<FrameTextSettings, Bool>) -> some View {
        EngravedToggle(title: title, isOn: Binding(
            get: { frameText[keyPath: keyPath] },
            set: { frameText[keyPath: keyPath] = $0; persistFrameText() }), palette: palette)
    }
    private func frameTextField(title: String, placeholder: String,
                                text: Binding<String>) -> some View {
        HStack(spacing: 10) {
            EngravedLabel(text: title, size: 11, color: palette.bodyText, tracking: 1.6)
                .frame(width: 52, alignment: .leading)
            TextField(placeholder, text: text)
                .font(.system(size: 14))
                .foregroundColor(palette.bodyText)
                .padding(.horizontal, 10).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.35)))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.hairline, lineWidth: 1))
        }
        .padding(.vertical, 3)
    }
    private func sectionTitle(_ s: String) -> some View {
        HStack(spacing: 10) {
            EngravedLabel(text: s, size: 9, color: palette.accent, tracking: 2.2)
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
        .padding(.top, 14).padding(.bottom, 4)
    }
}

// MARK: - Settings

struct SettingsSheet: View {
    let palette: HKPalette
    var contentWidth: CGFloat? = nil
    var mode: XCamMode = .kodak
    @Binding var volumeShutter: Bool
    @Binding var developAnim: Bool
    @Binding var developSpeed: Double
    @Binding var shutterSoundOn: Bool
    @Binding var shutterStyle: String
    @Binding var autoLandscape: Bool
    @Binding var voiceShutter: Bool
    @Binding var saveOriginal: Bool
    @Binding var locationOff: Bool
    @Binding var showLevel: Bool
    @AppStorage("xcam.livePhoto") private var livePhotoOn = false
    var importedLUTCount: Int = 0
    var onImportLUT: () -> Void = {}
    var onLocationOffChange: () -> Void = {}
    var onOpenFrame: () -> Void = {}
    @Environment(\.dismiss) private var dismiss
    @State private var iconMessage: String? = nil
    @State private var currentIcon: String? = UIApplication.shared.alternateIconName

    private struct IconOption: Identifiable {
        let id: String
        let iconName: String?
        let label: String
        let bg: Color
        let top: Color
        let accent: Color
    }
    private var iconOptions: [IconOption] {
        [
            IconOption(id: "default", iconName: nil, label: "zcam",
                       bg: Color(hk: 0x1B1C20), top: Color(hk: 0xC4C6CA), accent: Color(hk: 0xF28C28)),
            IconOption(id: "moss", iconName: "AppIcon-Moss", label: "哈苏",
                       bg: Color(hk: 0x34402F), top: Color(hk: 0x788070), accent: Color(hk: 0xE87424)),
            IconOption(id: "orange", iconName: "AppIcon-Orange", label: "柯达",
                       bg: Color(hk: 0xF2B705), top: Color(hk: 0xF2B705), accent: Color(hk: 0xE31837)),
            IconOption(id: "noel", iconName: "AppIcon-Noel", label: "法新社",
                       bg: Color(hk: 0x0B2A4A), top: Color(hk: 0xD2DEEC), accent: Color(hk: 0xE30613)),
            IconOption(id: "rouge", iconName: "AppIcon-Rouge", label: "徕卡",
                       bg: Color(hk: 0x17181A), top: Color(hk: 0xCDCFD2), accent: Color(hk: 0xE30613)),
            IconOption(id: "ivory", iconName: "AppIcon-Ivory", label: "富士",
                       bg: Color(hk: 0xEEEAE0), top: Color(hk: 0xD6D8DC), accent: Color(hk: 0xE60012)),
            IconOption(id: "noir", iconName: "AppIcon-Noir", label: "理光",
                       bg: Color(hk: 0x101112), top: Color(hk: 0x34363A), accent: Color(hk: 0x40AA6E)),
            IconOption(id: "pana", iconName: "AppIcon-Pana", label: "松下",
                       bg: Color(hk: 0x14343A), top: Color(hk: 0x608C94), accent: Color(hk: 0x28C8D2)),
        ]
    }

    /// 图标预览：迷你相机（机身+顶盖+镜头光圈），与实际图标同设计语言
    private func iconPreview(_ opt: IconOption) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14).fill(opt.bg)
            VStack(spacing: 0) {
                ZStack {
                    Rectangle().fill(opt.top).frame(height: 13)
                    HStack {
                        RoundedRectangle(cornerRadius: 2).fill(Color.black.opacity(0.75))
                            .frame(width: 11, height: 6)
                        Spacer()
                        Circle().fill(opt.accent).frame(width: 7, height: 7)
                    }
                    .padding(.horizontal, 7)
                }
                ZStack {
                    Circle().fill(Color.black.opacity(0.88)).frame(width: 34, height: 34)
                    Circle().stroke(Color.white.opacity(0.55), lineWidth: 2.5).frame(width: 30, height: 30)
                    Circle().stroke(opt.accent, lineWidth: 1.6).frame(width: 22, height: 22)
                    Circle().fill(Color(red: 0.10, green: 0.18, blue: 0.32)).frame(width: 17, height: 17)
                    Circle().fill(Color.black).frame(width: 8, height: 8)
                    Circle().fill(Color.white.opacity(0.9)).frame(width: 4, height: 4)
                        .offset(x: -6, y: -7)
                }
                .padding(.top, 3)
                Spacer(minLength: 0)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .frame(width: 58, height: 58)
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [palette.bodyTop, palette.bodyBottom],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            LeatherView(palette: palette, mode: mode, plate: false)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            EngravedLabel(text: "SETTINGS", size: 9, color: palette.dimText, tracking: 2.6)
                            Text("设置").font(.system(size: 24, weight: .bold, design: .serif))
                                .foregroundColor(palette.bodyText)
                        }
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 23)).foregroundColor(palette.dimText)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 6)

                    sectionTitle("应用图标 APP ICON", top: 8)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(iconOptions) { opt in
                                Button { setIcon(opt) } label: {
                                    VStack(spacing: 6) {
                                        iconPreview(opt)
                                            .overlay(RoundedRectangle(cornerRadius: 14)
                                                .stroke(currentIcon == opt.iconName ? palette.accent : Color.white.opacity(0.18),
                                                        lineWidth: currentIcon == opt.iconName ? 2 : 1))
                                        Text(opt.label).font(.system(size: 11))
                                            .foregroundColor(currentIcon == opt.iconName ? palette.accent : palette.dimText)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 6).padding(.horizontal, 2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .clipped()
                    Text("点选即切换；切换后 iOS 会弹系统提示，点「好」即可（系统弹窗样式无法更改）。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    if let msg = iconMessage {
                        Text(msg).font(.system(size: 12)).foregroundColor(palette.accent)
                    }

                    sectionTitle("边框 FRAME")
                    Button { onOpenFrame() } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "rectangle.inset.filled")
                                .font(.system(size: 16)).foregroundColor(palette.accent)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("边框样式 / 文字")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundColor(palette.bodyText)
                                Text("选择边框、字体、拍摄者与地点显示")
                                    .font(.system(size: 11)).foregroundColor(palette.dimText)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .bold)).foregroundColor(palette.dimText)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.35)))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.hairline, lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    sectionTitle("拍摄 CAPTURE")
                    EngravedToggle(title: "快门声", isOn: $shutterSoundOn, palette: palette)
                    Text("各品牌相机快门声，点选即试听，与专业面板同步；关闭后不播放（系统支持时同时抑制系统快门声）。边框选择与边框文字在下方「边框 FRAME」里。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)],
                              alignment: .leading, spacing: 8) {
                        ForEach(ContentView.shutterStyleOptions, id: \.key) { opt in
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                shutterStyle = opt.key
                                if opt.key != "off" {
                                    ShutterSound.shared.play(mode: mode, style: opt.key)
                                }
                            } label: {
                                Text(opt.label)
                                    .font(.system(size: 12, weight: shutterStyle == opt.key ? .bold : .regular))
                                    .lineLimit(1).minimumScaleFactor(0.8)
                                    .foregroundColor(shutterStyle == opt.key ? Color.black.opacity(0.85) : palette.bodyText)
                                    .frame(maxWidth: .infinity).padding(.vertical, 8)
                                    .background(Capsule().fill(shutterStyle == opt.key ? palette.accent : Color.black.opacity(0.35)))
                                    .overlay(Capsule().stroke(shutterStyle == opt.key ? palette.accent : palette.hairline, lineWidth: 0.8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    EngravedToggle(title: "水平仪", isOn: $showLevel, palette: palette)
                    Text("取景画面中央的地平线水平仪；关闭后不再显示（拍摄选项与专业面板里也可开关，三处同步）。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    EngravedToggle(title: "自动横屏", isOn: $autoLandscape, palette: palette)
                    Text("开启时横握手机界面文字图标跟随旋转；关闭后锁定竖屏，躺床上玩不会转来转去。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    EngravedToggle(title: "语音识别快门", isOn: $voiceShutter, palette: palette)
                    Text("开启后说「拍照」或「茄子」自动拍照（中文语音识别，需麦克风与语音识别权限）。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    EngravedToggle(title: "音量键快门", isOn: $volumeShutter, palette: palette)
                    EngravedToggle(title: "显影动画", isOn: $developAnim, palette: palette)
                    HStack(spacing: 8) {
                        Text("显影速度").font(.system(size: 13)).foregroundColor(palette.bodyText)
                        Spacer()
                        ForEach([(3.5, "慢"), (2.2, "标准"), (1.25, "快")], id: \.0) { sec, label in
                            Button(label) { developSpeed = sec }
                                .font(.system(size: 12.5, weight: developSpeed == sec ? .bold : .regular))
                                .padding(.horizontal, 14).padding(.vertical, 6)
                                .background(Capsule().fill(developSpeed == sec ? palette.accent : Color.black.opacity(0.35)))
                                .foregroundColor(developSpeed == sec ? Color.black.opacity(0.85) : palette.bodyText)
                        }
                    }
                    Text("拍完品牌专属显影动画；慢 3.5 秒 / 标准 2.2 秒 / 快 1.25 秒，点画面可跳过，不挡快门。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    Text("开启后按任意音量键触发拍摄（系统音量条可能短暂出现）。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    EngravedToggle(title: "保存原图", isOn: $saveOriginal, palette: palette)
                    Text("开启后，保存成片时额外保存一张未加滤镜、未加边框的原始照片。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    EngravedToggle(title: "Live 图（实况照片）", isOn: $livePhotoOn, palette: palette)
                    Text("开启后拍摄实况照片；是否包含完整滤镜效果取决于系统实况照片处理流程。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    EngravedToggle(title: "关闭地理位置", isOn: Binding(
                        get: { locationOff },
                        set: { locationOff = $0; onLocationOffChange() }), palette: palette)
                    Text("开启后不定位：照片不写 GPS 信息，边框也不显示地点。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)

                    sectionTitle("本地 LUT LOCAL LUT")
                    Button { onImportLUT() } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill").font(.system(size: 16))
                            Text("添加本地 LUT（.cube / .bin）")
                                .font(.system(size: 13.5, weight: .semibold))
                            Spacer()
                            Text("已导入 \(importedLUTCount)/10")
                                .font(.system(size: 11.5)).foregroundColor(palette.dimText)
                        }
                        .foregroundColor(palette.bodyText)
                        .padding(.horizontal, 14).padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.35)))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.hairline, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    Text("从文件导入 .cube 或 .bin（33 点）LUT，导入后在滤镜列表「导入的 LUT」里选用，重启不丢失。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)

                    sectionTitle("zcam LAB")
                    VStack(alignment: .leading, spacing: 6) {
                        EngravedLabel(text: "D-76 显影流程", size: 11, color: palette.bodyText, tracking: 2)
                        Text("七套完整皮肤：柯达胶片盒 / 徕卡黄斑 / 哈苏腰平 / 法新社新闻框 / 富士模拟拨盘 / 理光GR快拍 / 松下LUMIX菜单，各自专属显影动画与独立预设；名称与标志仅作主题致敬。")
                            .font(.system(size: 12.5)).foregroundColor(palette.dimText)
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.35)))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.hairline, lineWidth: 1))

                    sectionTitle("关于 ABOUT")
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            EngravedLabel(text: "ZCAM", size: 12, color: palette.bodyText, tracking: 3)
                            Spacer()
                            Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(palette.accent)
                        }
                        Text("zcam v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")（\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "")）：设置面板右边异色竖条修复、边框预览放大 Logo 区调小、顶部品牌字去名牌背景、水平仪改重力倾角并可在设置关闭、前摄旋转角修复。取景流畅度优化、编辑器边框预览与裁切框、暗房去掉放大机。每品牌独立机身皮肤（按钮位置全品牌固定）、旋转时景物不动控件跟手、菜单页背景随滚动、暗房导入居中弹窗与保存按钮、焦段刻度对准。每品牌独立机身皮肤（按钮位置全品牌固定）、旋转时景物不动控件跟手、菜单页背景随滚动、暗房导入居中弹窗与保存按钮、焦段刻度对准。品牌相机图标（哈苏/柯达/法新社/徕卡/富士/理光/松下）、边框移入设置、左下改为冲洗暗房、滤镜分类与柯达精简、暗房红灯 UI 与显影动画、胶片增至 37 款/相纸 9 款（功能参照 SpektraLens/Kromar，GPL-3.0，参数独立近似）、成品灰蒙蒙修复、观片台可删除。柯达 / 徕卡 / 哈苏 / 法新社 / 富士 / 理光 / 松下七机身皮肤，UI 对照安卓实机，各自独立预设（LUT、画幅、边框、曝光补偿、颗粒、快门声）。Clean-room 原创实现：界面、机身、边框与图标均为代码自绘，品牌字样仅为文字致敬，不使用商标 logo 图。滤镜与 LUT 在本机处理，照片只存入你的相册。")
                            .font(.system(size: 12.5)).foregroundColor(palette.dimText)
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.35)))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.hairline, lineWidth: 1))
                    Spacer(minLength: 30)
                }
                .padding(.horizontal, 20)
                // 宽度钳制在屏幕内：横向图标滚动区曾把 VStack 撑宽于
                // sheet，右边内容被裁且露出异色竖边（双层边框观感）
                .frame(width: contentWidth ?? UIScreen.main.bounds.width, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }


    private func sectionTitle(_ s: String, top: CGFloat = 18) -> some View {
        HStack(spacing: 10) {
            EngravedLabel(text: s, size: 9, color: palette.accent, tracking: 2.2)
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
        .padding(.top, top).padding(.bottom, 4)
    }


    private func setIcon(_ opt: IconOption) {
        guard UIApplication.shared.supportsAlternateIcons else {
            iconMessage = "此设备不支持切换应用图标。"
            return
        }
        if UIApplication.shared.alternateIconName == opt.iconName {
            iconMessage = "已是「\(opt.label)」图标。"
            return
        }
        // 预检图标文件确实打包在 App 内，缺失时提示而非让系统崩溃
        if let name = opt.iconName,
           Bundle.main.path(forResource: "\(name)@3x", ofType: "png") == nil,
           Bundle.main.path(forResource: name, ofType: "png") == nil {
            iconMessage = "图标文件未打包，无法切换（签名包问题）。"
            return
        }
        UIApplication.shared.setAlternateIconName(opt.iconName) { error in
            DispatchQueue.main.async {
                if let error {
                    iconMessage = "图标切换失败：\(error.localizedDescription)"
                } else {
                    currentIcon = opt.iconName
                    iconMessage = "已切换为「\(opt.label)」图标。"
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
            }
        }
    }
}

// MARK: - Gallery (recent photos + apply current look)

/// 相册大图：两指缩放 + 拖动 + 双击放大/还原
struct ZoomablePhotoView: View {
    let image: UIImage
    @State private var scale: CGFloat = 1
    @State private var lastScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var lastOffset: CGSize = .zero
    var body: some View {
        GeometryReader { geo in
            Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
                .frame(width: geo.size.width, height: geo.size.height)
                .scaleEffect(scale)
                .offset(offset)
                .gesture(MagnificationGesture()
                    .onChanged { v in scale = min(max(lastScale * v, 1), 6) }
                    .onEnded { _ in
                        lastScale = scale
                        if scale <= 1.01 { withAnimation(.easeOut(duration: 0.2)) { offset = .zero }; lastOffset = .zero }
                    })
                .simultaneousGesture(DragGesture()
                    .onChanged { v in
                        guard scale > 1 else { return }
                        offset = CGSize(width: lastOffset.width + v.translation.width,
                                        height: lastOffset.height + v.translation.height)
                    }
                    .onEnded { _ in lastOffset = offset })
                .onTapGesture(count: 2) {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                        if scale > 1.01 { scale = 1; offset = .zero }
                        else { scale = 2.5 }
                    }
                    lastScale = scale; lastOffset = offset
                }
        }
        .clipped()
        .contentShape(Rectangle())
    }
}

struct GallerySheet: View {
    @ObservedObject var camera: CameraManager
    let palette: HKPalette
    let aspect: AspectMode
    let intensity: Double
    let presetName: String
    @Environment(\.dismiss) private var dismiss

    @State private var assets: [PHAsset] = []
    @State private var thumbs: [String: UIImage] = [:]
    @State private var selected: PHAsset? = nil
    @State private var largeImage: UIImage? = nil
    @State private var status: String = "正在读取相册…"
    @State private var saving = false
    @State private var pendingDelete: PHAsset? = nil
    @State private var editing = false
    @State private var showInfo = false
    @State private var deleting = false

    private let columns = [GridItem(.flexible(), spacing: 3),
                           GridItem(.flexible(), spacing: 3),
                           GridItem(.flexible(), spacing: 3)]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if editing, let asset = selected {
                PhotoEditorView(asset: asset, palette: palette,
                                onClose: { editing = false },
                                onSaved: { loadRecent() })
            } else if let asset = selected {
                detailView(asset)
            } else {
                gridView
            }
        }
        .onAppear { loadRecent() }
        .confirmationDialog("删除这张照片？", isPresented: Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible) {
            Button("删除照片", role: .destructive) {
                if let asset = pendingDelete { deleteAsset(asset) }
                pendingDelete = nil
            }
            Button("取消", role: .cancel) { pendingDelete = nil }
        } message: {
            Text("将从系统相册删除（可在「最近删除」恢复），系统会再确认一次。")
        }
    }

    private func deleteAsset(_ asset: PHAsset) {
        deleting = true
        PHPhotoLibrary.shared().performChanges({
            PHAssetChangeRequest.deleteAssets([asset] as NSArray)
        }) { success, error in
            DispatchQueue.main.async {
                deleting = false
                if success {
                    assets.removeAll { $0.localIdentifier == asset.localIdentifier }
                    thumbs[asset.localIdentifier] = nil
                    if selected?.localIdentifier == asset.localIdentifier {
                        selected = nil
                        largeImage = nil
                    }
                    status = assets.isEmpty ? "相册里还没有照片。" : "已删除。"
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                } else {
                    status = "删除失败：\(error?.localizedDescription ?? "未获得相册权限")"
                }
            }
        }
    }

    private var gridView: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    EngravedLabel(text: "RECENT", size: 9, color: palette.dimText, tracking: 2.6)
                    Text("最近照片").font(.system(size: 22, weight: .bold, design: .serif))
                        .foregroundColor(.white)
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 23)).foregroundColor(palette.dimText)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18).padding(.vertical, 14)
            if assets.isEmpty {
                Spacer()
                Text(status).font(.system(size: 13)).foregroundColor(palette.dimText)
                    .multilineTextAlignment(.center).padding(.horizontal, 30)
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: columns, spacing: 3) {
                        ForEach(assets, id: \.localIdentifier) { asset in
                            Button { openDetail(asset) } label: {
                                GeometryReader { geo in
                                    ZStack {
                                        Rectangle().fill(Color.white.opacity(0.07))
                                        if let img = thumbs[asset.localIdentifier] {
                                            Image(uiImage: img).resizable()
                                                .scaledToFill()
                                                .frame(width: geo.size.width, height: geo.size.width)
                                                .clipped()
                                        }
                                    }
                                    .frame(width: geo.size.width, height: geo.size.width)
                                    .clipped()
                                    .contentShape(Rectangle())
                                }
                                .aspectRatio(1, contentMode: .fit)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) { pendingDelete = asset } label: {
                                    Label("删除照片", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func detailView(_ asset: PHAsset) -> some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    selected = nil
                    largeImage = nil
                    status = ""
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "chevron.left").font(.system(size: 13, weight: .bold))
                        Text("返回").font(.system(size: 14))
                    }
                    .foregroundColor(.white)
                }
                .buttonStyle(.plain)
                Spacer()
                EngravedLabel(text: presetName, size: 10, color: palette.accent, tracking: 1.6)
                Spacer()
                Button { pendingDelete = asset } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 17)).foregroundColor(.red.opacity(0.9))
                }
                .buttonStyle(.plain)
                .disabled(deleting)
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 23)).foregroundColor(palette.dimText)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18).padding(.vertical, 14)

            Spacer()
            if let img = largeImage {
                ZoomablePhotoView(image: img)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, 10)
            } else {
                ProgressView().tint(palette.accent).scaleEffect(1.4)
            }
            Spacer()

            if !status.isEmpty {
                Text(status).font(.system(size: 12.5)).foregroundColor(palette.accent)
                    .padding(.bottom, 8)
            }
            HStack(spacing: 10) {
                Button { editing = true } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "slider.horizontal.3")
                        Text("编辑").font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(hk: 0xFFC72C)))
                }
                .buttonStyle(.plain)
                Button { showInfo = true } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "info.circle")
                        Text("详情").font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.12)))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18).padding(.bottom, 10)
            .sheet(isPresented: $showInfo) {
                PhotoDetailInfoView(asset: asset, image: largeImage, palette: palette) {
                    pendingDelete = asset
                }
            }
            Button { applyAndSave(asset) } label: {
                HStack(spacing: 9) {
                    if saving { ProgressView().tint(.white) }
                    Text("套用「\(presetName)」并按 \(aspect.rawValue) 另存")
                        .font(.system(size: 14, weight: .semibold)).foregroundColor(.white)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 15)
                .background(RoundedRectangle(cornerRadius: 12).fill(palette.accent.opacity(saving ? 0.55 : 1)))
            }
            .buttonStyle(.plain)
            .disabled(saving)
            .padding(.horizontal, 18).padding(.bottom, 22)
        }
    }

    private func loadRecent() {
        PHPhotoLibrary.requestAuthorization(for: .readWrite) { auth in
            DispatchQueue.main.async {
                guard auth == .authorized || auth == .limited else {
                    status = "未获得相册读取权限，请在系统设置中允许后重试。"
                    return
                }
                let options = PHFetchOptions()
                options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
                options.fetchLimit = 90
                let result = PHAsset.fetchAssets(with: .image, options: options)
                var list: [PHAsset] = []
                result.enumerateObjects { asset, _, _ in list.append(asset) }
                assets = list
                status = list.isEmpty ? "相册里还没有照片。" : ""
                for asset in list { loadThumb(asset) }
            }
        }
    }

    private func loadThumb(_ asset: PHAsset) {
        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.resizeMode = .fast
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: 260, height: 260),
            contentMode: .aspectFill,
            options: options
        ) { image, _ in
            guard let image else { return }
            DispatchQueue.main.async { thumbs[asset.localIdentifier] = image }
        }
    }

    private func openDetail(_ asset: PHAsset) {
        selected = asset
        largeImage = nil
        status = ""
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: 1500, height: 1500),
            contentMode: .aspectFit,
            options: options
        ) { image, _ in
            DispatchQueue.main.async { largeImage = image }
        }
    }

    private func applyAndSave(_ asset: PHAsset) {
        saving = true
        status = "正在处理…"
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { data, _, orientation, _ in
            guard let data, var ci = CIImage(data: data) else {
                DispatchQueue.main.async {
                    saving = false
                    status = "读取原图失败。"
                }
                return
            }
            ci = ci.oriented(forExifOrientation: Int32(orientation.rawValue))
            let styled = ImagePipeline.apply(ci, preset: camera.preset, lut: camera.lut, intensity: intensity,
                                             grain: camera.grainAmount, postAdjust: camera.postAdjustLUT)
            let cropped = ImagePipeline.crop(styled, ratio: aspect.ratio)
            let context = CIContext(options: [.useSoftwareRenderer: false])
            guard let cg = context.createCGImage(cropped, from: cropped.extent) else {
                DispatchQueue.main.async {
                    saving = false
                    status = "滤镜处理失败。"
                }
                return
            }
            let ui = UIImage(cgImage: cg)
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAsset(from: ui)
            }) { success, error in
                DispatchQueue.main.async {
                    saving = false
                    if success {
                        status = "已另存到相册。"
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    } else {
                        status = "保存失败：\(error?.localizedDescription ?? "未知错误")"
                    }
                }
            }
        }
    }
}

// MARK: - 显影动画（五品牌专属，约 1.4 秒，可点跳过）

/// 柯达=黄框齿孔胶片卡、米色负片自下而上渐显；徕卡=暗红框+红扫描线+黑白负片；
/// 哈苏=光圈叶片圆环收缩；法新社=深蓝电讯框+横扫描线+底部 ticker；
/// 富士=红银框胶片模拟渐显。
struct DevelopingCard: View {
    let image: UIImage
    let mode: XCamMode
    var duration: Double = 2.2
    var onFinish: () -> Void = {}
    // 流畅度：TimelineView 按显示刷新率驱动（60/120fps），进度由时间推导，
    // 不再用 30fps Timer 刷 @State；底图/负片开场预渲染一次，逐帧只做图层合成。
    @State private var startDate = Date()
    @State private var baseImage: UIImage? = nil
    @State private var negImage: UIImage? = nil
    @State private var finished = false
    private var progress: Double {
        min(1, max(0, Date().timeIntervalSince(startDate) / max(0.4, duration)))
    }

    private var accent: Color { hkPalette(for: mode).accent }
    private var bgColors: [Color] {
        switch mode {
        case .kodak: return [Color(hk: 0x3A1E08), Color(hk: 0x140B04)]
        case .leica: return [Color(hk: 0x2E0508), Color(hk: 0x0D0203)]
        case .hassel: return [Color(hk: 0x26221E), Color(hk: 0x0E0C0A)]
        case .afp: return [Color(hk: 0x0E2A52), Color(hk: 0x04101F)]
        case .fuji: return [Color(hk: 0x2A2A2E), Color(hk: 0x101012)]
        case .ricoh: return [Color(hk: 0x141A15), Color(hk: 0x060807)]
        case .pana: return [Color(hk: 0x0E2A30), Color(hk: 0x041114)]
        }
    }
    private var frameColor: Color {
        switch mode {
        case .kodak: return Color(hk: 0xFFC72C)
        case .leica: return Color(hk: 0x8E0A12)
        case .hassel: return Color(hk: 0xFF6A00)
        case .afp: return Color(hk: 0x3D8BDB)
        case .fuji: return Color(hk: 0xC7C9CC)
        case .ricoh: return Color(hk: 0x3FAE6A)
        case .pana: return Color(hk: 0x28C8D2)
        }
    }
    private var dots: String {
        progress < 0.34 ? "·" : (progress < 0.67 ? "··" : "···")
    }
    private var title: String {
        switch mode {
        case .kodak: return "胶片冲洗中\(dots)"
        case .leica: return "成像中\(dots)"
        case .hassel: return "光学成像中\(dots)"
        case .afp: return "电讯显影中\(dots)"
        case .fuji: return "胶片模拟中\(dots)"
        case .ricoh: return "快拍显影中\(dots)"
        case .pana: return "V-Log 还原中\(dots)"
        }
    }
    private var subtitle: String {
        switch mode {
        case .kodak: return "D-76显影 · 停显 · 定影 · 水洗"
        case .leica: return "旁轴取景 · 光圈曝光 · 色彩还原"
        case .hassel:
            if progress < 0.55 { return "光圈收束 · 镜间快门 · 光学解析" }
            if progress < 0.75 { return "光圈收束 · 镜间快门 · 光学解析" }
            return "光圈收束 · 镜间快门 · 光学解析"
        case .afp: return "SATELLITE LINK · 色彩还原 · 高保真输出"
        case .fuji: return "色彩科学 · 颗粒还原 · 经典负片"
        case .ricoh: return "GR 正片 · 高反差 · 街头颗粒"
        case .pana: return "V-Log → 709 · 电影色彩还原"
        }
    }
    private var titleColor: Color {
        mode == .afp || mode == .fuji ? .white : accent
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 120.0)) { _ in
        ZStack {
            LinearGradient(colors: bgColors, startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                VStack(spacing: 3) {
                    Text(mode.brandTitle)
                        .font(.system(size: mode == .afp || mode == .hassel ? 20 : 25, weight: .heavy))
                        .tracking(3)
                        .foregroundColor(mode.brandTitleColor)
                        .lineLimit(1)
                    Text(mode.brandSubtitle)
                        .font(.system(size: 8.5, weight: .semibold)).tracking(2.6)
                        .foregroundColor(Color.white.opacity(0.55))
                        .lineLimit(1)
                }
                .padding(.top, 18)

                photoCard

                VStack(spacing: 5) {
                    Text(title)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(titleColor)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(Color.white.opacity(0.65))
                    // 进度线
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.18)).frame(height: 3)
                            Capsule().fill(accent)
                                .frame(width: geo.size.width * CGFloat(min(max(progress, 0), 1)), height: 3)
                        }
                    }
                    .frame(height: 3)
                    .padding(.horizontal, 26)
                    .padding(.top, 4)
                    Text("点按跳过")
                        .font(.system(size: 10))
                        .foregroundColor(Color.white.opacity(0.35))
                }

                if mode == .afp {
                    ticker
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 28)
        }
        .contentShape(Rectangle())
        }
        .onAppear {
            startDate = Date()
            prerender()
            DispatchQueue.main.asyncAfter(deadline: .now() + max(0.4, duration) + 0.17) {
                if !finished { finished = true; onFinish() }
            }
        }
    }

    /// 预渲染：底图降到 720 长边、负片（反色+色罩）一次 CI 渲染，逐帧零 CI。
    private func prerender() {
        let src = image
        let m = mode
        DispatchQueue.global(qos: .userInitiated).async {
            let base = src.downscaled(maxDimension: 720)
            var neg: UIImage? = nil
            if m == .kodak || m == .leica || m == .afp || m == .fuji,
               let ci = CIImage(image: base) {
                var img = ci.applyingFilter("CIColorInvert")
                let sat: Double = m == .kodak ? 0.8 : (m == .leica ? 0 : (m == .afp ? 0.7 : 0.55))
                let hue: Double = m == .kodak ? -16 : (m == .afp ? 22 : (m == .fuji ? 10 : 0))
                img = img.applyingFilter("CIColorControls",
                                         parameters: [kCIInputSaturationKey: sat,
                                                      kCIInputBrightnessKey: -0.05])
                if hue != 0 {
                    img = img.applyingFilter("CIHueAdjust",
                                             parameters: [kCIInputAngleKey: hue * .pi / 180])
                }
                let tint: (Double, Double, Double) = m == .kodak ? (0.91, 0.69, 0.42)
                    : (m == .leica ? (0.23, 0.02, 0.03)
                    : (m == .afp ? (0.08, 0.27, 0.49) : (0.60, 0.72, 0.66)))
                let color = CIImage(color: CIColor(red: tint.0, green: tint.1, blue: tint.2, alpha: 0.36))
                    .cropped(to: img.extent)
                img = color.applyingFilter("CIMultiplyBlendMode",
                                           parameters: [kCIInputBackgroundImageKey: img])
                let ctx = CIContext(options: [.cacheIntermediates: false])
                if let cg = ctx.createCGImage(img, from: img.extent) {
                    neg = UIImage(cgImage: cg, scale: base.scale, orientation: base.imageOrientation)
                }
            }
            DispatchQueue.main.async {
                baseImage = base
                negImage = neg
            }
        }
    }

    private var ticker: some View {
        GeometryReader { geo in
            Text("WORLD · ECONOMY · SPORT · CULTURE · AFP WIRE PARIS · BULLETIN · WORLD · ECONOMY · SPORT · CULTURE · AFP WIRE PARIS · BULLETIN ·")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(Color(hk: 0x9CC4EE))
                .lineLimit(1)
                .fixedSize()
                .offset(x: -CGFloat(progress) * 260)
                .frame(width: geo.size.width, alignment: .leading)
        }
        .frame(height: 16)
        .clipped()
        .padding(.top, 2)
    }

    private var photoCard: some View {
        ZStack {
            // 正片底层（预渲染图，逐帧只合成；灰雾罩随进度淡出模拟饱和恢复）
            Image(uiImage: baseImage ?? image).resizable().aspectRatio(contentMode: .fit)
            Color(white: 0.45).opacity(0.28 * (1 - progress)).blendMode(.saturation)
            brandOverlay
        }
        .frame(maxHeight: 470)
        .clipped()
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(frameColor, lineWidth: mode == .fuji ? 2.4 : 1.6)
        )
        .overlay(alignment: .bottom) {
            if mode == .fuji {
                Rectangle().fill(Color(hk: 0xE60012)).frame(height: 3)
                    .padding(.horizontal, 10)
            }
        }
        .shadow(color: .black.opacity(0.65), radius: 22, x: 0, y: 10)
        .drawingGroup()
    }

    @ViewBuilder
    private var brandOverlay: some View {
        switch mode {
        case .kodak:
            // 米色负片自下而上消失（正片自下而上渐显）+ 齿孔
            negativeLayer(tint: Color(hk: 0xE8B06A), hue: -16, saturation: 0.8)
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black, location: CGFloat(max(0, 0.92 - progress * 1.08))),
                            .init(color: .clear, location: CGFloat(min(1, 1.08 - progress * 1.08))),
                        ],
                        startPoint: .top, endPoint: .bottom)
                )
            VStack {
                sprockets
                Spacer()
                sprockets
            }
            .padding(.vertical, 5)
        case .leica:
            // 黑白负片整体渐隐 + 红扫描线上下扫 + 四角标记
            negativeLayer(tint: Color(hk: 0x3A0508), hue: 0, saturation: 0)
                .opacity(1 - progress)
            CornerBrackets(arm: 20)
                .stroke(Color.white.opacity(0.9), lineWidth: 2)
                .padding(8)
            GeometryReader { geo in
                let pos = progress < 0.5 ? progress * 2 : 2 - progress * 2
                Rectangle().fill(Color(hk: 0xE30613))
                    .frame(height: 2)
                    .shadow(color: Color(hk: 0xE30613), radius: 6, x: 0, y: 0)
                    .offset(y: geo.size.height * CGFloat(pos))
                    .opacity(progress < 0.97 ? 1 : 0)
            }
            .allowsHitTesting(false)
        case .hassel:
            // 暗场 + 圆形光孔浮现：叶片收束→镜间快门→光孔扩散照片浮现
            GeometryReader { geo in
                let reveal = hasselReveal(progress)
                let maxR = hypot(geo.size.width, geo.size.height) / 2
                let holeR = maxR * CGFloat(0.18 + 0.82 * reveal)
                Path { path in
                    path.addRect(CGRect(origin: .zero, size: geo.size))
                    path.addEllipse(in: CGRect(x: geo.size.width / 2 - holeR,
                                               y: geo.size.height / 2 - holeR,
                                               width: holeR * 2, height: holeR * 2))
                }
                .fill(Color.black.opacity(0.62 * (1 - reveal * 0.85)),
                      style: FillStyle(eoFill: true))
                // 光孔边缘暖光晕
                Circle()
                    .stroke(Color(hk: 0xFF6A00).opacity(0.35 * (1 - reveal)),
                            lineWidth: 10)
                    .frame(width: holeR * 2, height: holeR * 2)
                    .blur(radius: 8)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
            .allowsHitTesting(false)
            apertureRing
        case .afp:
            // 深蓝负片，横扫描线自上而下显影
            negativeLayer(tint: Color(hk: 0x14457E), hue: 22, saturation: 0.7)
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: CGFloat(max(0, progress * 1.1 - 0.14))),
                            .init(color: .black, location: CGFloat(min(1, progress * 1.1 + 0.04))),
                        ],
                        startPoint: .top, endPoint: .bottom)
                )
            GeometryReader { geo in
                Rectangle().fill(Color(hk: 0x7FB3E8))
                    .frame(height: 2)
                    .shadow(color: Color(hk: 0x3D8BDB), radius: 6, x: 0, y: 0)
                    .offset(y: geo.size.height * CGFloat(min(1, progress * 1.1)))
                    .opacity(progress < 0.95 ? 1 : 0)
            }
            .allowsHitTesting(false)
            CornerBrackets(arm: 16)
                .stroke(Color(hk: 0x9CC4EE), lineWidth: 1.6)
                .padding(8)
        case .fuji:
            // 青绿胶片模拟色罩渐退，色彩科学还原
            Color(hk: 0x1E4A44).opacity(0.30 * (1 - progress)).blendMode(.multiply)
            negativeLayer(tint: Color(hk: 0x9AB8A8), hue: 10, saturation: 0.55)
                .opacity(0.55 * (1 - progress))
        case .ricoh:
            // 黑白森山式高反差罩渐退 + 快拍距离刻度
            Color.black.opacity(0.45 * (1 - progress)).blendMode(.multiply)
            negativeLayer(tint: Color(hk: 0x8A8F8A), hue: 0, saturation: 0.15)
                .opacity(0.6 * (1 - progress))
            VStack {
                Spacer()
                HStack(spacing: 14) {
                    ForEach(["1m", "1.5", "2", "2.5", "5", "∞"], id: \.self) { t in
                        Text(t).font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(t == "2.5" ? Color(hk: 0x3FAE6A) : Color.white.opacity(0.75))
                    }
                }
                .padding(.bottom, 10)
            }
        case .pana:
            // V-Log 灰片渐还原 + 波形框
            Color(hk: 0x5A6A6E).opacity(0.42 * (1 - progress)).blendMode(.saturation)
            negativeLayer(tint: Color(hk: 0x7FB8BE), hue: 8, saturation: 0.4)
                .opacity(0.5 * (1 - progress))
            CornerBrackets(arm: 18)
                .stroke(Color(hk: 0x28C8D2), lineWidth: 1.6)
                .padding(10)
        }
    }

    private func negativeLayer(tint: Color, hue: Double, saturation: Double) -> some View {
        // 预渲染负片（prerender 里一次 CI），未就绪时退回原图
        Image(uiImage: negImage ?? baseImage ?? image).resizable().aspectRatio(contentMode: .fit)
    }

    private var sprockets: some View {
        HStack(spacing: 9) {
            ForEach(0..<14, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 2)
                    .stroke(Color(hk: 0xFFC72C).opacity(0.9), lineWidth: 1)
                    .frame(width: 11, height: 7)
            }
        }
        .frame(maxWidth: .infinity)
        .clipped()
    }

    /// 哈苏显影节奏：0-0.55 叶片收束，0.55-0.72 镜间快门停顿，0.72-1 张开浮现
    private func hasselReveal(_ p: Double) -> Double {
        if p < 0.72 { return 0 }
        let t = min(1, (p - 0.72) / 0.28)
        return t * t * (3 - 2 * t)
    }
    private func hasselOpening(_ p: Double) -> Double {
        // 开口半径比（相对外环）：1 -> 0.34 收束，停顿，再张开到 1.15 淡出
        if p < 0.55 {
            let t = p / 0.55
            let e = t < 0.5 ? 2 * t * t : 1 - pow(-2 * t + 2, 2) / 2
            return 1 - 0.66 * e
        }
        if p < 0.72 { return 0.34 }
        let t = min(1, (p - 0.72) / 0.28)
        let e = 1 - pow(1 - t, 3)
        return 0.34 + 0.81 * e
    }
    private var hasselFStop: String {
        let stops = ["2.8", "4", "5.6", "8", "11", "16"]
        let idx = min(stops.count - 1, Int(progress / 0.72 * Double(stops.count)))
        return progress >= 0.72 ? "16" : stops[idx]
    }

    private var apertureRing: some View {
        GeometryReader { geo in
            let d = min(geo.size.width, geo.size.height) * 0.86
            let opening = hasselOpening(progress)
            let fade = progress < 0.9 ? 1.0 : max(0, 1 - (progress - 0.9) / 0.1)
            ZStack {
                Canvas { ctx, size in
                    let c = CGPoint(x: size.width / 2, y: size.height / 2)
                    let outerR = d / 2
                    let openR = outerR * 0.92 * CGFloat(opening)
                    let blades = 9
                    let rot = -0.35 + 0.55 * (1 - opening) + progress * 0.12
                    // 叶片：每片为开口弦边到外环弧的曲边扇形，金属深灰渐变+橙色刃口
                    for i in 0..<blades {
                        let a0 = rot + Double(i) / Double(blades) * 2 * .pi
                        let a1 = rot + Double(i + 1) / Double(blades) * 2 * .pi
                        // 弦边两端点（开口多边形顶点，带切向偏移形成叶片弯曲感）
                        let v0 = CGPoint(x: c.x + openR * CGFloat(cos(a0)),
                                         y: c.y + openR * CGFloat(sin(a0)))
                        let v1 = CGPoint(x: c.x + openR * CGFloat(cos(a1)),
                                         y: c.y + openR * CGFloat(sin(a1)))
                        let midA = (a0 + a1) / 2
                        let ctrl = CGPoint(x: c.x + openR * 1.18 * CGFloat(cos(midA)),
                                           y: c.y + openR * 1.18 * CGFloat(sin(midA)))
                        var blade = Path()
                        blade.move(to: v0)
                        blade.addQuadCurve(to: v1, control: ctrl)
                        // 沿外环弧回卷（叶片根部藏到环下）
                        let arcEnd = a1 + 0.9
                        blade.addLine(to: CGPoint(x: c.x + outerR * CGFloat(cos(arcEnd)),
                                                  y: c.y + outerR * CGFloat(sin(arcEnd))))
                        blade.addArc(center: c, radius: outerR,
                                     startAngle: .radians(arcEnd),
                                     endAngle: .radians(a0 + 0.9), clockwise: true)
                        blade.closeSubpath()
                        let shade = 0.10 + 0.05 * Double(i % 3)
                        ctx.fill(blade, with: .linearGradient(
                            Gradient(colors: [Color(white: shade + 0.10), Color(white: shade)]),
                            startPoint: v0, endPoint: c))
                        // 刃口高光
                        var edge = Path()
                        edge.move(to: v0)
                        edge.addQuadCurve(to: v1, control: ctrl)
                        ctx.stroke(edge, with: .color(Color(hk: 0xFF8A3D).opacity(0.85)),
                                   lineWidth: 1.4)
                    }
                    // 外环：双圈金属环 + 刻度
                    for (r, w, col) in [(outerR, 3.0, Color(white: 0.75)),
                                        (outerR * 0.965, 1.0, Color(hk: 0xFF6A00))] {
                        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r,
                                                          width: r * 2, height: r * 2)),
                                   with: .color(col.opacity(0.9)), lineWidth: w)
                    }
                    for i in 0..<60 {
                        let a = Double(i) / 60 * 2 * .pi
                        let major = i % 5 == 0
                        let r0 = outerR * (major ? 1.015 : 1.03)
                        let r1 = outerR * 1.07
                        var tick = Path()
                        tick.move(to: CGPoint(x: c.x + r0 * CGFloat(cos(a)),
                                              y: c.y + r0 * CGFloat(sin(a))))
                        tick.addLine(to: CGPoint(x: c.x + r1 * CGFloat(cos(a)),
                                                 y: c.y + r1 * CGFloat(sin(a))))
                        ctx.stroke(tick, with: .color(Color.white.opacity(major ? 0.9 : 0.4)),
                                   lineWidth: major ? 1.6 : 0.8)
                    }
                    // 橙色进度弧
                    var arc = Path()
                    arc.addArc(center: c, radius: outerR * 1.11,
                               startAngle: .radians(-.pi / 2),
                               endAngle: .radians(-.pi / 2 + progress * 2 * .pi),
                               clockwise: false)
                    ctx.stroke(arc, with: .color(Color(hk: 0xFF6A00)),
                               style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                }
                // 光圈值刻字（环下）+ 阶段字
                VStack(spacing: 2) {
                    Spacer()
                    Text("f/\(hasselFStop)")
                        .font(.system(size: 15, weight: .bold, design: .serif))
                        .foregroundColor(Color(hk: 0xFF8A3D))
                    Text(progress < 0.55 ? "光圈收束" : (progress < 0.72 ? "镜间快门" : "光学解析"))
                        .font(.system(size: 10, weight: .semibold)).tracking(3)
                        .foregroundColor(Color.white.opacity(0.75))
                }
                .padding(.bottom, 6)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .opacity(fade)
        }
        .allowsHitTesting(false)
    }
}

/// 光圈叶片轮廓（正多边形近似叶片收束）。
struct ApertureBlades: Shape {
    var sides: Int = 7
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        for i in 0..<sides {
            let a = Double(i) / Double(sides) * 2 * .pi - .pi / 2
            let pt = CGPoint(x: c.x + r * CGFloat(cos(a)), y: c.y + r * CGFloat(sin(a)))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

extension UIImage {
    /// 降采样到长边上限（显影动画预渲染用，避免全尺寸图逐帧合成）。
    func downscaled(maxDimension: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return self }
        let scale = maxDimension / longest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}

// MARK: - 相册编辑器（构图 / 快速编辑 / 影调 / 胶片 / 色彩）

struct EditParams: Equatable {
    var perspective: Double = 0      // -1...1 透视校正
    var cropRatio: Double = 0        // 0 原始
    var cropLabel: String = "原始"
    var fineRotate: Double = 0       // 度
    var quarterTurns: Int = 0
    var flipH = false
    var flipV = false
    var presetId: String = ""
    var presetIntensity: Double = 1
    var exposure: Double = 0         // EV -2...2
    var fusion: Double = 0           // 阴影/高光融合 0...1
    var localContrast: Double = 0    // -1...1
    var grain: Double = 0
    var halation: Double = 0
    var halationSpread: Double = 0.5
    var mtf: Double = 0
    var mtfFreq: Double = 0.5
    var vignette: Double = 0
    var filmSim = true
    var temperature: Double = 6500
    var tint: Double = 0
    var dehaze: Double = 0
    // Kromar 式扩展：曲线 / 通道 / 柔焦 / 局部蒙版 / 边框印记
    var curveShadow: Double = 0.25
    var curveMid: Double = 0.5
    var curveHigh: Double = 0.75
    var chanR: Double = 1
    var chanG: Double = 1
    var chanB: Double = 1
    var softFocus: Double = 0
    var maskType: String = "无"
    var maskAmount: Double = 0
    var maskRadius: Double = 0.5
    var frameLabel: String = "无边框"
    var ledStamp = false
    var signature: String = ""
    var blendMode: String = "正常"
    var blendOpacity: Double = 0.5
}

enum PhotoEditEngine {
    static let ctx = CIContext(options: [.useSoftwareRenderer: false])

    static func render(_ input: CIImage, _ p: EditParams) -> CIImage {
        var img = input
        let ext = img.extent
        // 构图：翻转 / 90° / 微旋转 / 透视
        if p.flipH { img = img.transformed(by: CGAffineTransform(scaleX: -1, y: 1).translatedBy(x: -ext.width, y: 0)) }
        if p.flipV { img = img.transformed(by: CGAffineTransform(scaleX: 1, y: -1).translatedBy(x: 0, y: -ext.height)) }
        let turns = ((p.quarterTurns % 4) + 4) % 4
        if turns != 0 {
            let angle = CGFloat(turns) * .pi / 2
            img = img.transformed(by: CGAffineTransform(rotationAngle: angle))
            img = img.transformed(by: CGAffineTransform(translationX: -img.extent.origin.x, y: -img.extent.origin.y))
        }
        if abs(p.fineRotate) > 0.01 {
            let c = CGPoint(x: img.extent.midX, y: img.extent.midY)
            let t = CGAffineTransform(translationX: c.x, y: c.y)
                .rotated(by: CGFloat(p.fineRotate) * .pi / 180)
                .translatedBy(x: -c.x, y: -c.y)
            img = img.transformed(by: t)
            // 旋转后居中裁回原画幅，避免黑边
            let w = ext.width, h = ext.height
            let crop = CGRect(x: img.extent.midX - w / 2, y: img.extent.midY - h / 2, width: w, height: h)
            img = img.cropped(to: crop)
            img = img.transformed(by: CGAffineTransform(translationX: -img.extent.origin.x, y: -img.extent.origin.y))
        }
        if abs(p.perspective) > 0.005 {
            let e = img.extent
            let inset = CGFloat(abs(p.perspective)) * e.width * 0.16
            let top = p.perspective > 0
            let f = CIFilter(name: "CIPerspectiveTransform")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(CIVector(x: e.minX + (top ? inset : 0), y: e.maxY), forKey: "inputTopLeft")
            f.setValue(CIVector(x: e.maxX - (top ? inset : 0), y: e.maxY), forKey: "inputTopRight")
            f.setValue(CIVector(x: e.minX + (top ? 0 : inset), y: e.minY), forKey: "inputBottomLeft")
            f.setValue(CIVector(x: e.maxX - (top ? 0 : inset), y: e.minY), forKey: "inputBottomRight")
            if let out = f.outputImage {
                img = out.cropped(to: e)
                img = img.transformed(by: CGAffineTransform(translationX: -img.extent.origin.x, y: -img.extent.origin.y))
            }
        }
        if p.cropRatio > 0 {
            img = ImagePipeline.crop(img, ratio: CGFloat(p.cropRatio))
            img = img.transformed(by: CGAffineTransform(translationX: -img.extent.origin.x, y: -img.extent.origin.y))
        }
        // 快速编辑预设
        if p.filmSim, !p.presetId.isEmpty, let preset = FilmPreset.lookup(id: p.presetId) {
            img = ImagePipeline.apply(img, preset: preset, lut: nil, intensity: p.presetIntensity,
                                      grain: 0, postAdjust: false)
        }
        // 影调
        if abs(p.exposure) > 0.005 {
            let f = CIFilter(name: "CIExposureAdjust")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(p.exposure, forKey: kCIInputEVKey)
            img = f.outputImage ?? img
        }
        if p.fusion > 0.005 {
            let f = CIFilter(name: "CIHighlightShadowAdjust")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(p.fusion * 0.9, forKey: "inputShadowAmount")
            f.setValue(1 - p.fusion * 0.55, forKey: "inputHighlightAmount")
            img = f.outputImage ?? img
        }
        if abs(p.localContrast) > 0.005 {
            let radius = max(4, img.extent.width * 0.012)
            let f = CIFilter(name: "CIUnsharpMask")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(radius, forKey: kCIInputRadiusKey)
            f.setValue(p.localContrast * 0.9, forKey: kCIInputIntensityKey)
            img = f.outputImage ?? img
        }
        // 色彩
        if abs(p.temperature - 6500) > 5 || abs(p.tint) > 0.5 {
            let f = CIFilter(name: "CITemperatureAndTint")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(CIVector(x: 6500, y: 0), forKey: "inputNeutral")
            f.setValue(CIVector(x: CGFloat(p.temperature), y: CGFloat(p.tint)), forKey: "inputTargetNeutral")
            img = f.outputImage ?? img
        }
        if abs(p.dehaze) > 0.005 {
            // 去朦胧近似：对比 + 饱和 + 黑位下压
            let f = CIFilter(name: "CIColorControls")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(1 + p.dehaze * 0.22, forKey: kCIInputContrastKey)
            f.setValue(1 + p.dehaze * 0.18, forKey: kCIInputSaturationKey)
            f.setValue(-p.dehaze * 0.03, forKey: kCIInputBrightnessKey)
            img = f.outputImage ?? img
        }
        // 胶片
        if p.halation > 0.005 {
            let blurR = 2 + p.halationSpread * img.extent.width * 0.02
            let blur = CIFilter(name: "CIGaussianBlur")!
            blur.setValue(img, forKey: kCIInputImageKey)
            blur.setValue(blurR, forKey: kCIInputRadiusKey)
            if var glow = blur.outputImage?.cropped(to: img.extent) {
                let tintF = CIFilter(name: "CIColorMatrix")!
                tintF.setValue(glow, forKey: kCIInputImageKey)
                tintF.setValue(CIVector(x: 1.15, y: 0.25, z: 0, w: 0), forKey: "inputRVector")
                tintF.setValue(CIVector(x: 0, y: 0.45, z: 0, w: 0), forKey: "inputGVector")
                tintF.setValue(CIVector(x: 0, y: 0, z: 0.18, w: 0), forKey: "inputBVector")
                tintF.setValue(CIVector(x: 0, y: 0, z: 0, w: CGFloat(p.halation) * 0.55), forKey: "inputAVector")
                glow = tintF.outputImage ?? glow
                let screen = CIFilter(name: "CIScreenBlendMode")!
                screen.setValue(glow, forKey: kCIInputImageKey)
                screen.setValue(img, forKey: kCIInputBackgroundImageKey)
                img = screen.outputImage?.cropped(to: img.extent) ?? img
            }
        }
        if p.mtf > 0.005 {
            let radius = 0.6 + (1 - p.mtfFreq) * 4.5
            let f = CIFilter(name: "CIUnsharpMask")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(radius, forKey: kCIInputRadiusKey)
            f.setValue(p.mtf * 1.4, forKey: kCIInputIntensityKey)
            img = f.outputImage ?? img
        }
        if p.grain > 0.003, let noise = CIFilter(name: "CIRandomGenerator")?.outputImage {
            let mono = CIFilter(name: "CIColorControls")!
            mono.setValue(noise.cropped(to: img.extent), forKey: kCIInputImageKey)
            mono.setValue(0, forKey: kCIInputSaturationKey)
            if let n = mono.outputImage {
                let alpha = CIFilter(name: "CIColorMatrix")!
                alpha.setValue(n, forKey: kCIInputImageKey)
                alpha.setValue(CIVector(x: 0, y: 0, z: 0, w: CGFloat(min(0.5, p.grain * 2.2))), forKey: "inputAVector")
                if let na = alpha.outputImage {
                    let over = CIFilter(name: "CIOverlayBlendMode")!
                    over.setValue(na, forKey: kCIInputImageKey)
                    over.setValue(img, forKey: kCIInputBackgroundImageKey)
                    img = over.outputImage?.cropped(to: img.extent) ?? img
                }
            }
        }
        if abs(p.curveShadow - 0.25) > 0.005 || abs(p.curveMid - 0.5) > 0.005 || abs(p.curveHigh - 0.75) > 0.005 {
            let f = CIFilter(name: "CIToneCurve")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(CIVector(x: 0, y: 0), forKey: "inputPoint0")
            f.setValue(CIVector(x: 0.25, y: CGFloat(p.curveShadow)), forKey: "inputPoint1")
            f.setValue(CIVector(x: 0.5, y: CGFloat(p.curveMid)), forKey: "inputPoint2")
            f.setValue(CIVector(x: 0.75, y: CGFloat(p.curveHigh)), forKey: "inputPoint3")
            f.setValue(CIVector(x: 1, y: 1), forKey: "inputPoint4")
            img = f.outputImage ?? img
        }
        if abs(p.chanR - 1) > 0.005 || abs(p.chanG - 1) > 0.005 || abs(p.chanB - 1) > 0.005 {
            let f = CIFilter(name: "CIColorMatrix")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(CIVector(x: CGFloat(p.chanR), y: 0, z: 0, w: 0), forKey: "inputRVector")
            f.setValue(CIVector(x: 0, y: CGFloat(p.chanG), z: 0, w: 0), forKey: "inputGVector")
            f.setValue(CIVector(x: 0, y: 0, z: CGFloat(p.chanB), w: 0), forKey: "inputBVector")
            img = f.outputImage ?? img
        }
        if p.softFocus > 0.005 {
            let blur = CIFilter(name: "CIGaussianBlur")!
            blur.setValue(img, forKey: kCIInputImageKey)
            blur.setValue(2 + p.softFocus * 14, forKey: kCIInputRadiusKey)
            if let glow = blur.outputImage?.cropped(to: img.extent) {
                let screen = CIFilter(name: "CIScreenBlendMode")!
                screen.setValue(glow, forKey: kCIInputImageKey)
                screen.setValue(img, forKey: kCIInputBackgroundImageKey)
                if let screened = screen.outputImage?.cropped(to: img.extent) {
                    let mix = CIFilter(name: "CIDissolveTransition")!
                    mix.setValue(img, forKey: kCIInputImageKey)
                    mix.setValue(screened, forKey: kCIInputTargetImageKey)
                    mix.setValue(p.softFocus * 0.75, forKey: kCIInputTimeKey)
                    img = mix.outputImage?.cropped(to: img.extent) ?? img
                }
            }
        }
        if p.maskType != "无", abs(p.maskAmount) > 0.005 {
            // 局部蒙版：径向/线性渐变区域内曝光调整（双阶段中的成片后阶段）
            let e = img.extent
            let bright = CIFilter(name: "CIExposureAdjust")!
            bright.setValue(img, forKey: kCIInputImageKey)
            bright.setValue(p.maskAmount, forKey: kCIInputEVKey)
            if let adjusted = bright.outputImage {
                let mask: CIImage?
                if p.maskType == "径向" {
                    let g = CIFilter(name: "CIRadialGradient")!
                    g.setValue(CIVector(x: e.midX, y: e.midY), forKey: "inputCenter")
                    g.setValue(min(e.width, e.height) * CGFloat(p.maskRadius) * 0.5, forKey: "inputRadius0")
                    g.setValue(min(e.width, e.height) * CGFloat(p.maskRadius) * 0.85, forKey: "inputRadius1")
                    g.setValue(CIColor.white, forKey: "inputColor0")
                    g.setValue(CIColor.black, forKey: "inputColor1")
                    mask = g.outputImage?.cropped(to: e)
                } else {
                    let g = CIFilter(name: "CILinearGradient")!
                    g.setValue(CIVector(x: e.minX, y: e.maxY), forKey: "inputPoint0")
                    g.setValue(CIVector(x: e.minX, y: e.maxY - e.height * CGFloat(p.maskRadius)), forKey: "inputPoint1")
                    g.setValue(CIColor.white, forKey: "inputColor0")
                    g.setValue(CIColor.black, forKey: "inputColor1")
                    mask = g.outputImage?.cropped(to: e)
                }
                if let mask {
                    let blend = CIFilter(name: "CIBlendWithMask")!
                    blend.setValue(adjusted, forKey: kCIInputImageKey)
                    blend.setValue(img, forKey: kCIInputBackgroundImageKey)
                    blend.setValue(mask, forKey: kCIInputMaskImageKey)
                    img = blend.outputImage?.cropped(to: e) ?? img
                }
            }
        }
        if p.vignette > 0.005 {
            let f = CIFilter(name: "CIVignette")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(p.vignette * 1.6, forKey: kCIInputIntensityKey)
            f.setValue(max(img.extent.width, img.extent.height) * 0.72, forKey: kCIInputRadiusKey)
            img = f.outputImage ?? img
        }
        return img
    }

    static func uiImage(_ ci: CIImage) -> UIImage? {
        guard let cg = ctx.createCGImage(ci, from: ci.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

/// 刻度尺控件（竖向/横向拖动，黄色指针）
private struct EditorFGKey: EnvironmentKey { static let defaultValue: Color = .white }
extension EnvironmentValues {
    var editorFG: Color { get { self[EditorFGKey.self] } set { self[EditorFGKey.self] = newValue } }
}

struct RulerControl: View {
    @Environment(\.editorFG) private var fg
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var format: (Double) -> String = { String(format: "%.0f", $0) }
    var vertical = true
    @State private var dragStart: Double? = nil

    var body: some View {
        VStack(spacing: 4) {
            Text(title).font(.system(size: 10.5, weight: .semibold)).foregroundColor(fg.opacity(0.85))
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(format(value)).font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(Color(hk: 0xFFC72C))
            GeometryReader { geo in
                let len = vertical ? geo.size.height : geo.size.width
                let frac = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
                ZStack {
                    Canvas { ctx, size in
                        let ticks = 41
                        for i in 0..<ticks {
                            let t = CGFloat(i) / CGFloat(ticks - 1)
                            let major = i % 5 == 0
                            let tickLen: CGFloat = major ? 14 : 8
                            var path = Path()
                            if vertical {
                                let y = t * size.height
                                path.move(to: CGPoint(x: size.width / 2 - tickLen / 2, y: y))
                                path.addLine(to: CGPoint(x: size.width / 2 + tickLen / 2, y: y))
                            } else {
                                let x = t * size.width
                                path.move(to: CGPoint(x: x, y: size.height / 2 - tickLen / 2))
                                path.addLine(to: CGPoint(x: x, y: size.height / 2 + tickLen / 2))
                            }
                            ctx.stroke(path, with: .color(fg.opacity(major ? 0.75 : 0.35)), lineWidth: 1.2)
                        }
                    }
                    Rectangle().fill(Color(hk: 0xFFC72C))
                        .frame(width: vertical ? 22 : 2.5, height: vertical ? 2.5 : 22)
                        .position(x: vertical ? geo.size.width / 2 : CGFloat(frac) * len,
                                  y: vertical ? CGFloat(1 - frac) * len : geo.size.height / 2)
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        if dragStart == nil { dragStart = value }
                        let delta = vertical ? -Double(g.translation.height) : Double(g.translation.width)
                        let span = range.upperBound - range.lowerBound
                        value = min(range.upperBound, max(range.lowerBound,
                                    (dragStart ?? value) + delta / Double(len) * span))
                    }
                    .onEnded { _ in dragStart = nil })
            }
            .frame(width: vertical ? 44 : nil, height: vertical ? 128 : 36)
        }
        .frame(maxWidth: vertical ? nil : .infinity)
    }
}

struct PhotoEditorView: View {
    let asset: PHAsset
    let palette: HKPalette
    var onClose: () -> Void
    var onSaved: () -> Void

    @State private var tab = "调整"
    @State private var params = EditParams()
    @State private var sourceCI: CIImage? = nil
    @State private var preview: UIImage? = nil
    @State private var rendering = false
    @State private var saving = false
    @State private var status = ""
    @State private var renderBusy = false
    @State private var pendingRender: EditParams? = nil
    @State private var lastUndoPush = Date.distantPast
    private let renderQueue = DispatchQueue(label: "zcam.editor.render", qos: .userInitiated)
    @State private var undoStack: [EditParams] = []
    @State private var redoStack: [EditParams] = []
    @State private var lastParams = EditParams()
    @State private var showHistogram = false
    @State private var comparing = false
    @State private var lightTheme = false
    /// 月亮/太阳切换亮暗主题：整页（含下半截面板）统一跟随，不再半截变色
    private var fg: Color { lightTheme ? Color(hk: 0x1A1A1C) : .white }
    private var panelBg: Color { lightTheme ? Color(hk: 0xE9E4DA) : Color(hk: 0x141416) }
    @State private var exportURL: URL? = nil
    @State private var showExportShare = false
    @State private var blendImage: UIImage? = nil
    @State private var recentAssets: [PHAsset] = []
    @State private var showBlendPicker = false
    @State private var filmCategory = "全部"

    private let tabs = ["调整", "边框", "质感", "裁切"]
    private let cropOptions: [(String, Double)] = [
        ("Insta", 4.0 / 5.0), ("宽屏", 16.0 / 9.0), ("全景", 65.0 / 24.0),
        ("3:2", 3.0 / 2.0), ("正方形", 1), ("原始", 0),
    ]
    private let wbPresets: [(String, Double, Double)] = [
        ("白炽灯", 3200, 0), ("阴影", 8000, 5), ("荧光灯", 4200, 18),
        ("阴天", 6500, 4), ("日光", 5600, 0), ("自动", 6500, 0),
    ]
    private var editorPresets: [FilmPreset] {
        let base = FilmPreset.all.filter { $0.id.hasPrefix("iphone_") || $0.id.hasPrefix("ricoh_") || $0.id.hasPrefix("pana_") }
        switch filmCategory {
        case "彩色负片":
            return Array(base.filter { $0.name.contains("负片") || $0.name.contains("Portra") || $0.name.contains("正片") }.prefix(14))
        case "电影胶片":
            return Array(base.filter { $0.name.contains("电影") || $0.name.contains("V-Log") || $0.name.contains("ETERNA") }.prefix(14))
        case "反转片":
            return Array(base.filter { $0.name.contains("Velvia") || $0.name.contains("反转") || $0.name.contains("鲜艳") }.prefix(14))
        case "黑白":
            return Array(base.filter { $0.name.contains("黑白") || $0.name.contains("ACROS") || $0.name.contains("Mono") }.prefix(14))
        default:
            return Array(base.prefix(14))
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("照片编辑").font(.system(size: 16, weight: .bold)).lineLimit(1)
                    .fixedSize()
                    .foregroundColor(lightTheme ? .black : .white)
                Button { undo() } label: {
                    Image(systemName: "arrow.uturn.backward").foregroundColor(undoStack.isEmpty ? .gray : Color(hk: 0xFFC72C))
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }.buttonStyle(.plain).disabled(undoStack.isEmpty)
                Button { redo() } label: {
                    Image(systemName: "arrow.uturn.forward").foregroundColor(redoStack.isEmpty ? .gray : Color(hk: 0xFFC72C))
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }.buttonStyle(.plain).disabled(redoStack.isEmpty)
                Button {
                    undoStack.append(params); redoStack.removeAll()
                    params = EditParams(); lastParams = params
                } label: {
                    Text("重置").font(.system(size: 13, weight: .semibold))
                        .foregroundColor(lightTheme ? .black : .white)
                        .padding(.horizontal, 16).padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 10).fill(fg.opacity(lightTheme ? 0.7 : 0.12)))
                }.buttonStyle(.plain)
                Button { showHistogram.toggle() } label: {
                    Image(systemName: "chart.bar.xaxis").foregroundColor(showHistogram ? Color(hk: 0xFFC72C) : fg.opacity(0.8))
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }.buttonStyle(.plain)
                Button { lightTheme.toggle() } label: {
                    Image(systemName: lightTheme ? "moon.fill" : "sun.max.fill").foregroundColor(fg.opacity(0.8))
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }.buttonStyle(.plain)
                Menu {
                    Button("导出 3D LUT (.cube 33)") { exportLUT(size: 33) }
                    Button("导出 3D LUT (.cube 65)") { exportLUT(size: 65) }
                    Button("导出 16-bit PNG") { exportLossless(tiff: false) }
                    Button("导出 16-bit TIFF") { exportLossless(tiff: true) }
                    Button("双重曝光：叠加一张") { loadRecentForBlend() }
                } label: {
                    Image(systemName: "square.and.arrow.up").foregroundColor(fg.opacity(0.85))
                }
                Spacer()
                Button { save() } label: {
                    Text(saving ? "导出中" : "导出")
                        .font(.system(size: 14, weight: .bold)).foregroundColor(fg)
                        .lineLimit(1).fixedSize()
                        .padding(.horizontal, 16).padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Color.black))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(fg.opacity(0.25), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(saving || sourceCI == nil)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)

            ZStack {
                fg.opacity(0.04)
                if comparing, let sourceCI, let orig = PhotoEditEngine.uiImage(sourceCI) {
                    Image(uiImage: orig).resizable().aspectRatio(contentMode: .fit).padding(8)
                    VStack { HStack { Text("原图").font(.system(size: 11, weight: .bold))
                        .foregroundColor(.black).padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Capsule().fill(Color(hk: 0xFFC72C))); Spacer() }; Spacer() }
                        .padding(14)
                } else if let preview {
                    GeometryReader { geo in
                        let avail = CGSize(width: geo.size.width - 16, height: geo.size.height - 16)
                        let imgAspect = preview.size.width / max(preview.size.height, 1)
                        let fitW = min(avail.width, avail.height * imgAspect)
                        let fitH = fitW / imgAspect
                        let fitRect = CGRect(x: (geo.size.width - fitW) / 2,
                                             y: (geo.size.height - fitH) / 2,
                                             width: fitW, height: fitH)
                        ZStack {
                            Image(uiImage: preview).resizable().aspectRatio(contentMode: .fit)
                                .frame(width: fitW, height: fitH)
                                .position(x: fitRect.midX, y: fitRect.midY)
                            if let blendImage {
                                Image(uiImage: blendImage).resizable().aspectRatio(contentMode: .fill)
                                    .frame(width: fitW, height: fitH)
                                    .clipped()
                                    .opacity(params.blendOpacity)
                                    .blendMode(params.blendMode == "滤色" ? .screen
                                               : params.blendMode == "正片叠底" ? .multiply
                                               : params.blendMode == "叠加" ? .overlay : .normal)
                                    .position(x: fitRect.midX, y: fitRect.midY)
                            }
                            if tab == "裁切" {
                                cropFrameOverlay(fitRect: fitRect)
                            }
                        }
                    }
                    .transaction { $0.animation = nil }
                    .onLongPressGesture(minimumDuration: 0.25, pressing: { pressing in
                        comparing = pressing
                    }) {}
                    if showHistogram {
                        VStack { HStack { Spacer(); HistogramMini(image: preview) }; Spacer() }
                            .padding(14)
                    }
                } else {
                    ProgressView().tint(palette.accent).scaleEffect(1.4)
                }
                // 状态/渲染指示悬浮显示，不占布局——调参数时照片不再跳动闪烁
                VStack {
                    HStack {
                        if !status.isEmpty {
                            Text(status).font(.system(size: 12, weight: .medium))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10).padding(.vertical, 4)
                                .background(Capsule().fill(Color(hk: 0xFFC72C)))
                        }
                        Spacer()
                        if rendering {
                            ProgressView().tint(Color(hk: 0xFFC72C)).scaleEffect(0.8)
                                .padding(6)
                                .background(Circle().fill(Color.black.opacity(0.45)))
                        }
                    }
                    Spacer()
                }
                .padding(12)
                .allowsHitTesting(false)
            }
            .frame(maxHeight: .infinity)

            tabContent
                .environment(\.editorFG, fg)
                .frame(height: 196)
                .background(panelBg)

            HStack(spacing: 8) {
                Button { onClose() } label: {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .bold))
                        .foregroundColor(fg)
                        .frame(width: 46, height: 46)
                        .background(Circle().fill(fg.opacity(0.12)))
                }
                .buttonStyle(.plain)
                HStack(spacing: 6) {
                    ForEach(tabs, id: \.self) { t in
                        Button { tab = t } label: {
                            Text(t).font(.system(size: 13.5, weight: tab == t ? .heavy : .regular))
                                .foregroundColor(tab == t ? .white : fg.opacity(0.8))
                                .lineLimit(1)
                                .frame(maxWidth: .infinity).padding(.vertical, 9)
                                .background(Capsule().fill(tab == t ? Color(hk: 0xE23A2E) : fg.opacity(0.10)))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button { save() } label: {
                    if saving {
                        ProgressView().tint(.black)
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(Color(hk: 0xFFC72C)))
                    } else {
                        Image(systemName: "checkmark").font(.system(size: 19, weight: .heavy))
                            .foregroundColor(.black)
                            .frame(width: 46, height: 46)
                            .background(Circle().fill(Color(hk: 0xFFC72C)))
                    }
                }
                .buttonStyle(.plain)
                .disabled(saving || sourceCI == nil)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(lightTheme ? Color(hk: 0xF2EFE9) : Color.black)
        }
        .background((lightTheme ? Color(hk: 0xF2EFE9) : Color.black).ignoresSafeArea())
        .onAppear { loadSource() }
        .onChange(of: params) { newValue in
            if newValue != lastParams {
                // 拖动连续变化合并为一步撤销，不再每 tick 入栈刷视图
                if Date().timeIntervalSince(lastUndoPush) > 0.8 {
                    undoStack.append(lastParams)
                    if undoStack.count > 40 { undoStack.removeFirst() }
                    lastUndoPush = Date()
                }
                redoStack.removeAll()
                lastParams = newValue
            }
            scheduleRender()
        }
        .onChange(of: tab) { _ in scheduleRender() }
        .sheet(isPresented: $showExportShare) {
            if let exportURL { ShareSheet(items: [exportURL]) }
        }
        .sheet(isPresented: $showBlendPicker) { blendPicker }
    }

    /// 裁切框：裁切页预览显示未裁全图，框内为保留区，框外压暗 + 三分线 + 四角把手
    private func cropFrameOverlay(fitRect: CGRect) -> some View {
        let ratio = params.cropRatio > 0 ? CGFloat(params.cropRatio)
            : fitRect.width / max(fitRect.height, 1)
        let w = min(fitRect.width, fitRect.height * ratio)
        let h = w / ratio
        let rect = CGRect(x: fitRect.midX - w / 2, y: fitRect.midY - h / 2, width: w, height: h)
        return ZStack {
            Path { p in
                p.addRect(fitRect)
                p.addRect(rect)
            }
            .fill(Color.black.opacity(0.55), style: FillStyle(eoFill: true))
            Path { p in
                for i in 1...2 {
                    let x = rect.minX + rect.width * CGFloat(i) / 3
                    p.move(to: CGPoint(x: x, y: rect.minY)); p.addLine(to: CGPoint(x: x, y: rect.maxY))
                    let y = rect.minY + rect.height * CGFloat(i) / 3
                    p.move(to: CGPoint(x: rect.minX, y: y)); p.addLine(to: CGPoint(x: rect.maxX, y: y))
                }
            }
            .stroke(Color.white.opacity(0.45), lineWidth: 0.8)
            Rectangle().stroke(Color(hk: 0xFFC72C), lineWidth: 2)
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
            ForEach(0..<4, id: \.self) { corner in
                let cx = corner % 2 == 0 ? rect.minX : rect.maxX
                let cy = corner < 2 ? rect.minY : rect.maxY
                Path { p in
                    let dx: CGFloat = corner % 2 == 0 ? 18 : -18
                    let dy: CGFloat = corner < 2 ? 18 : -18
                    p.move(to: CGPoint(x: cx + dx, y: cy))
                    p.addLine(to: CGPoint(x: cx, y: cy))
                    p.addLine(to: CGPoint(x: cx, y: cy + dy))
                }
                .stroke(Color(hk: 0xFFC72C), lineWidth: 4)
            }
            Text(params.cropRatio > 0 ? params.cropLabel : "原始")
                .font(.system(size: 11, weight: .bold)).foregroundColor(.black)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(Capsule().fill(Color(hk: 0xFFC72C)))
                .position(x: rect.midX, y: rect.minY + 16)
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var tabContent: some View {
        switch tab {
        case "裁切":
            VStack(spacing: 8) {
                RulerControl(title: "透视校正", value: $params.perspective, range: -1...1,
                             format: { String(format: "%.0f", $0 * 45) }, vertical: false)
                    .padding(.horizontal, 26)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(cropOptions, id: \.0) { opt in
                            Button {
                                params.cropLabel = opt.0
                                params.cropRatio = opt.1
                            } label: {
                                VStack(spacing: 4) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .stroke(params.cropLabel == opt.0 ? Color(hk: 0xFFC72C) : fg.opacity(0.5), lineWidth: 1.6)
                                        .frame(width: opt.1 > 1.4 ? 34 : (opt.1 == 1 ? 22 : 24),
                                               height: opt.1 > 1.4 ? 16 : 24)
                                    Text(opt.0).font(.system(size: 11, weight: params.cropLabel == opt.0 ? .bold : .regular))
                                        .foregroundColor(params.cropLabel == opt.0 ? Color(hk: 0xFFC72C) : fg.opacity(0.8))
                                }
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 10)
                                    .fill(params.cropLabel == opt.0 ? Color(hk: 0xFFC72C).opacity(0.16) : fg.opacity(0.06)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                }
                HStack(spacing: 10) {
                    composeButton("水平翻转", "arrow.left.and.right") { params.flipH.toggle() }
                    composeButton("垂直翻转", "arrow.up.and.down") { params.flipV.toggle() }
                    composeButton("逆时针", "rotate.left") { params.quarterTurns -= 1 }
                    composeButton("顺时针", "rotate.right") { params.quarterTurns += 1 }
                    VStack(spacing: 2) {
                        Text("旋转 \(String(format: "%.1f°", params.fineRotate))")
                            .font(.system(size: 10.5)).foregroundColor(fg.opacity(0.8))
                        Slider(value: $params.fineRotate, in: -15...15).tint(Color(hk: 0xFFC72C))
                            .frame(width: 110)
                    }
                }
                .padding(.horizontal, 14)
            }
            .padding(.vertical, 10)
        case "调整":
            ScrollView(showsIndicators: false) {
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        RulerControl(title: "曝光", value: $params.exposure, range: -2...2,
                                     format: { String(format: "%+.1f", $0) })
                        RulerControl(title: "FUSION", value: $params.fusion, range: 0...1,
                                     format: { String(format: "%.0f", $0 * 100) })
                        RulerControl(title: "局部对比度", value: $params.localContrast, range: -1...1,
                                     format: { String(format: "%+.0f", $0 * 100) })
                        RulerControl(title: "色温", value: $params.temperature, range: 2500...9000,
                                     format: { String(format: "%.0fK", $0) })
                        RulerControl(title: "去朦胧", value: $params.dehaze, range: -1...1,
                                     format: { String(format: "%+.0f", $0 * 100) })
                    }
                    .frame(maxWidth: .infinity)
                    adjustSlider("曲线·暗部", $params.curveShadow, 0...0.6)
                    adjustSlider("曲线·中间调", $params.curveMid, 0.2...0.8)
                    adjustSlider("曲线·高光", $params.curveHigh, 0.4...1)
                    adjustSlider("通道 R", $params.chanR, 0.5...1.5)
                    adjustSlider("通道 G", $params.chanG, 0.5...1.5)
                    adjustSlider("通道 B", $params.chanB, 0.5...1.5)
                    adjustSlider("柔焦", $params.softFocus, 0...1)
                    HStack(spacing: 8) {
                        Text("局部蒙版").font(.system(size: 12, weight: .semibold)).foregroundColor(fg)
                        ForEach(["无", "径向", "线性"], id: \.self) { m in
                            Button { params.maskType = m } label: {
                                Text(m).font(.system(size: 11.5, weight: params.maskType == m ? .bold : .regular))
                                    .foregroundColor(params.maskType == m ? .black : fg.opacity(0.8))
                                    .padding(.horizontal, 11).padding(.vertical, 6)
                                    .background(Capsule().fill(params.maskType == m ? Color(hk: 0xFFC72C) : fg.opacity(0.10)))
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    adjustSlider("蒙版曝光", $params.maskAmount, -2...2)
                    adjustSlider("蒙版范围", $params.maskRadius, 0.1...1)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(wbPresets, id: \.0) { wb in
                                Button {
                                    params.temperature = wb.1
                                    params.tint = wb.2
                                } label: {
                                    Text(wb.0).font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(fg.opacity(0.85))
                                        .padding(.horizontal, 13).padding(.vertical, 8)
                                        .background(Capsule().fill(fg.opacity(0.10)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 14)
                    }
                }
                .padding(.vertical, 10)
            }
        case "边框":
            frameTab
        case "质感":
            VStack(spacing: 4) {
                HStack(spacing: 2) {
                    RulerControl(title: "颗粒", value: $params.grain, range: 0...0.16,
                                 format: { String(format: "%.0f", $0 / 0.16 * 100) })
                    RulerControl(title: "光晕强度", value: $params.halation, range: 0...1,
                                 format: { String(format: "%.0f", $0 * 100) })
                    RulerControl(title: "光晕扩散", value: $params.halationSpread, range: 0...1,
                                 format: { String(format: "%.0f", $0 * 100) })
                    RulerControl(title: "MTF强度", value: $params.mtf, range: 0...1,
                                 format: { String(format: "%.0f", $0 * 100) })
                    RulerControl(title: "MTF频率", value: $params.mtfFreq, range: 0...1,
                                 format: { String(format: "%.0f", $0 * 100) })
                    RulerControl(title: "暗角", value: $params.vignette, range: 0...1,
                                 format: { String(format: "%.0f", $0 * 100) })
                }
                .frame(maxWidth: .infinity)
                HStack {
                    Text("胶片模拟").font(.system(size: 12.5, weight: .semibold)).foregroundColor(fg)
                    Spacer()
                    Toggle("", isOn: $params.filmSim).labelsHidden().tint(Color(hk: 0xFFC72C))
                }
                .padding(.horizontal, 18)
            }
            .padding(.vertical, 8)
        default: // 色彩
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    RulerControl(title: "色温", value: $params.temperature, range: 2500...9000,
                                 format: { String(format: "%.0fK", $0) })
                    RulerControl(title: "色调", value: $params.tint, range: -60...60,
                                 format: { String(format: "%+.0f", $0) })
                    RulerControl(title: "去朦胧", value: $params.dehaze, range: -1...1,
                                 format: { String(format: "%+.0f", $0 * 100) })
                }
                .frame(maxWidth: .infinity)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(wbPresets, id: \.0) { wb in
                            Button {
                                params.temperature = wb.1
                                params.tint = wb.2
                            } label: {
                                Text(wb.0).font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(abs(params.temperature - wb.1) < 5 && abs(params.tint - wb.2) < 1 ? .black : fg.opacity(0.85))
                                    .padding(.horizontal, 13).padding(.vertical, 8)
                                    .background(Capsule().fill(abs(params.temperature - wb.1) < 5 && abs(params.tint - wb.2) < 1
                                        ? Color(hk: 0xFFC72C) : fg.opacity(0.10)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                }
            }
            .padding(.vertical, 10)
        }
    }


    private func adjustSlider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>) -> some View {
        HStack(spacing: 10) {
            Text(title).font(.system(size: 12)).foregroundColor(fg.opacity(0.85))
                .frame(width: 86, alignment: .leading)
            Slider(value: value, in: range).tint(Color(hk: 0xFFC72C))
            Text(String(format: "%.2f", value.wrappedValue))
                .font(.system(size: 11, design: .monospaced)).foregroundColor(Color(hk: 0xFFC72C))
                .frame(width: 44)
        }
        .padding(.horizontal, 16)
    }

    private func composeButton(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.system(size: 17)).foregroundColor(fg)
                Text(title).font(.system(size: 10.5)).foregroundColor(fg.opacity(0.8))
            }
            .frame(width: 62).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 10).fill(fg.opacity(0.07)))
        }
        .buttonStyle(.plain)
    }

    private func presetChip(id: String, name: String) -> some View {
        Button { params.presetId = id } label: {
            VStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 9)
                    .fill(LinearGradient(colors: [Color(hk: 0x3A3A3E), Color(hk: 0x1A1A1C)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: 58, height: 58)
                    .overlay(Image(systemName: id.isEmpty ? "photo" : "camera.filters")
                        .foregroundColor(params.presetId == id ? Color(hk: 0xFFC72C) : fg.opacity(0.7)))
                    .overlay(RoundedRectangle(cornerRadius: 9)
                        .stroke(params.presetId == id ? Color(hk: 0xFFC72C) : Color.clear, lineWidth: 2))
                Text(name).font(.system(size: 10.5, weight: params.presetId == id ? .bold : .regular))
                    .foregroundColor(params.presetId == id ? Color(hk: 0xFFC72C) : fg.opacity(0.8))
                    .lineLimit(1).frame(width: 66)
            }
        }
        .buttonStyle(.plain)
    }


    private var frameTab: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(["无边框", "135全幅齿孔", "正片夹", "645", "120", "Super 8", "4×5", "白档案卡", "黑档案卡"], id: \.self) { name in
                        Button { params.frameLabel = name } label: {
                            VStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 3)
                                    .stroke(params.frameLabel == name ? Color(hk: 0xFFC72C) : fg.opacity(0.55), lineWidth: 1.8)
                                    .frame(width: 40, height: 28)
                                    .overlay(RoundedRectangle(cornerRadius: 2).fill(fg.opacity(0.18))
                                        .frame(width: 28, height: 18))
                                Text(name).font(.system(size: 10.5, weight: params.frameLabel == name ? .bold : .regular))
                                    .foregroundColor(params.frameLabel == name ? Color(hk: 0xFFC72C) : fg.opacity(0.8))
                            }
                            .padding(.horizontal, 8).padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 10)
                                .fill(params.frameLabel == name ? Color(hk: 0xFFC72C).opacity(0.16) : fg.opacity(0.06)))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
            }
            HStack(spacing: 14) {
                Toggle("LED 日期印记", isOn: $params.ledStamp)
                    .font(.system(size: 12.5)).foregroundColor(fg).tint(Color(hk: 0xFFC72C))
                    .frame(width: 150)
                TextField("签名水印", text: $params.signature)
                    .font(.system(size: 13)).foregroundColor(fg)
                    .padding(.horizontal, 10).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 8).fill(fg.opacity(0.10)))
            }
            .padding(.horizontal, 16)
            HStack(spacing: 8) {
                Text("双重曝光").font(.system(size: 12.5, weight: .semibold)).foregroundColor(fg)
                ForEach(["正常", "滤色", "正片叠底", "叠加"], id: \.self) { mode in
                    Button { params.blendMode = mode } label: {
                        Text(mode).font(.system(size: 11.5, weight: params.blendMode == mode ? .bold : .regular))
                            .foregroundColor(params.blendMode == mode ? .black : fg.opacity(0.8))
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Capsule().fill(params.blendMode == mode ? Color(hk: 0xFFC72C) : fg.opacity(0.10)))
                    }
                    .buttonStyle(.plain)
                }
                Slider(value: $params.blendOpacity, in: 0...1).tint(Color(hk: 0xFFC72C)).frame(width: 90)
            }
            .padding(.horizontal, 16)
            Spacer()
        }
        .padding(.vertical, 10)
    }

    private var blendPicker: some View {
        VStack(spacing: 12) {
            Text("选择叠加照片").font(.system(size: 16, weight: .bold)).foregroundColor(fg)
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 4) {
                    ForEach(recentAssets, id: \.localIdentifier) { a in
                        BlendThumb(asset: a) { img in
                            blendImage = img
                            showBlendPicker = false
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color.black.ignoresSafeArea())
    }

    private func loadRecentForBlend() {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = 60
        let result = PHAsset.fetchAssets(with: .image, options: options)
        var list: [PHAsset] = []
        result.enumerateObjects { a, _, _ in list.append(a) }
        recentAssets = list
        showBlendPicker = true
    }

    private func undo() {
        guard let prev = undoStack.popLast() else { return }
        redoStack.append(params)
        lastParams = prev
        params = prev
    }
    private func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(params)
        lastParams = next
        params = next
    }

    /// 当前调整导出为 3D LUT（.cube）：以预设/影调/色彩参数近似变换恒等网格
    private func exportLUT(size: Int) {
        let p = params
        DispatchQueue.global(qos: .userInitiated).async {
            var lines = ["TITLE \"zcam LUT\"", "LUT_3D_SIZE \(size)", "DOMAIN_MIN 0 0 0", "DOMAIN_MAX 1 1 1"]
            let preset = FilmPreset.lookup(id: p.presetId)
            for b in 0..<size { for g in 0..<size { for r in 0..<size {
                var v = (Double(r) / Double(size - 1), Double(g) / Double(size - 1), Double(b) / Double(size - 1))
                let lum = 0.299 * v.0 + 0.587 * v.1 + 0.114 * v.2
                let sat = (preset?.saturation ?? 1) * (1 + p.dehaze * 0.18)
                v = (lum + (v.0 - lum) * sat, lum + (v.1 - lum) * sat, lum + (v.2 - lum) * sat)
                let con = (preset?.contrast ?? 1) * (1 + p.dehaze * 0.22)
                v = ((v.0 - 0.5) * con + 0.5, (v.1 - 0.5) * con + 0.5, (v.2 - 0.5) * con + 0.5)
                let ev = pow(2.0, p.exposure)
                let warm = (6500 - p.temperature) / 6500 * 0.12
                v = (v.0 * ev * p.chanR * (1 + warm), v.1 * ev * p.chanG, v.2 * ev * p.chanB * (1 - warm))
                func cl(_ x: Double) -> String { String(format: "%.6f", min(1, max(0, x))) }
                lines.append("\(cl(v.0)) \(cl(v.1)) \(cl(v.2))")
            } } }
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("zcam-\(size).cube")
            try? lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
            DispatchQueue.main.async { exportURL = url; showExportShare = true }
        }
    }

    private func exportLossless(tiff: Bool) {
        guard let fullCI else { return }
        let p = params
        status = "正在导出…"
        DispatchQueue.global(qos: .userInitiated).async {
            let rendered = PhotoEditEngine.render(fullCI, p)
            let ctx = CIContext(options: [.workingColorSpace: CGColorSpace(name: CGColorSpace.sRGB)!])
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(tiff ? "zcam-16bit.tiff" : "zcam-16bit.png")
            do {
                if tiff {
                    try ctx.writeTIFFRepresentation(of: rendered, to: url,
                        format: .RGBA16, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
                } else {
                    try ctx.writePNGRepresentation(of: rendered, to: url,
                        format: .RGBA16, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
                }
                DispatchQueue.main.async { status = ""; exportURL = url; showExportShare = true }
            } catch {
                DispatchQueue.main.async { status = "导出失败" }
            }
        }
    }

    private func loadSource() {
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { data, _, orientation, _ in
            guard let data else {
                DispatchQueue.main.async { status = "读取原图失败" }
                return
            }
            var ci: CIImage
            if let raw = CIRAWFilter(imageData: data, identifierHint: nil), let out = raw.outputImage {
                ci = out
            } else if let plain = CIImage(data: data) {
                ci = plain.oriented(forExifOrientation: Int32(orientation.rawValue))
            } else {
                DispatchQueue.main.async { status = "读取原图失败" }
                return
            }
            // 预览用降采样副本，保存时用原图重渲染
            let scale = min(1, 1100 / max(ci.extent.width, ci.extent.height))
            let small = ci.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            DispatchQueue.main.async {
                sourceCI = small
                fullCI = ci
                scheduleRender()
            }
        }
    }
    @State private var fullCI: CIImage? = nil

    /// 串行合并渲染：拖动参数时只渲染最新一帧，不再并发排队互相抢 CPU 闪烁；
    /// 边框/LED/签名直接进预览（此前只在保存时加，换边框只闪一下没效果）；
    /// 裁切页渲染未裁全图，配合裁切框看保留区。
    private func scheduleRender() {
        guard let sourceCI else { return }
        var p = params
        if tab == "裁切" { p.cropRatio = 0 }
        if renderBusy {
            pendingRender = p
            return
        }
        renderBusy = true
        rendering = true
        renderQueue.async {
            let base = PhotoEditEngine.uiImage(PhotoEditEngine.render(sourceCI, p))
            let img = base.map { Self.decorate($0, params: p, blend: nil) }
            DispatchQueue.main.async {
                if let img { preview = img }
                renderBusy = false
                if pendingRender != nil {
                    pendingRender = nil
                    scheduleRender()
                } else {
                    rendering = false
                }
            }
        }
    }

    private func save() {
        guard let fullCI else { return }
        saving = true
        status = "正在保存…"
        let p = params
        DispatchQueue.global(qos: .userInitiated).async {
            let rendered = PhotoEditEngine.render(fullCI, p)
            guard var ui = PhotoEditEngine.uiImage(rendered) else {
                DispatchQueue.main.async { saving = false; status = "处理失败" }
                return
            }
            ui = Self.decorate(ui, params: p, blend: blendImage)
            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAsset(from: ui)
            }) { success, error in
                DispatchQueue.main.async {
                    saving = false
                    if success {
                        status = "已另存到相册"
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        onSaved()
                    } else {
                        status = "保存失败：\(error?.localizedDescription ?? "未知错误")"
                    }
                }
            }
        }
    }
}

/// 照片详情：星级 / 设备 / 焦段 / 光圈 / ISO / 快门 / 格式 / 尺寸 / 大小 / 收藏 / 分享 / 删除
struct PhotoDetailInfoView: View {
    let asset: PHAsset
    let image: UIImage?
    let palette: HKPalette
    var onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var rows: [(String, String)] = []
    @State private var rating: Int = 0
    @State private var isFavorite: Bool = false
    @State private var showShare = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("照片详情").font(.system(size: 18, weight: .bold, design: .serif)).foregroundColor(.white)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 23))
                        .foregroundColor(palette.dimText)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18).padding(.vertical, 14)
            if let image {
                Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 280).padding(.horizontal, 14)
            }
            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { star in
                    Button {
                        rating = rating == star ? 0 : star
                        UserDefaults.standard.set(rating, forKey: "xcam.rating.\(asset.localIdentifier)")
                    } label: {
                        Image(systemName: star <= rating ? "star.fill" : "star")
                            .font(.system(size: 21))
                            .foregroundColor(star <= rating ? Color(hk: 0xFFC72C) : .white.opacity(0.4))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Button {
                    let target = !isFavorite
                    PHPhotoLibrary.shared().performChanges({
                        PHAssetChangeRequest(for: asset).isFavorite = target
                    }) { success, _ in
                        if success { DispatchQueue.main.async { isFavorite = target } }
                    }
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.system(size: 21)).foregroundColor(isFavorite ? .red : .white.opacity(0.7))
                }
                .buttonStyle(.plain)
                Button { showShare = true } label: {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 20))
                        .foregroundColor(.white.opacity(0.85))
                }
                .buttonStyle(.plain)
                Button { dismiss(); onDelete() } label: {
                    Image(systemName: "trash").font(.system(size: 20)).foregroundColor(.red.opacity(0.9))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    ForEach(rows, id: \.0) { row in
                        HStack {
                            Text(row.0).font(.system(size: 13)).foregroundColor(palette.dimText)
                            Spacer()
                            Text(row.1).font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 20).padding(.vertical, 10)
                        Rectangle().fill(Color.white.opacity(0.07)).frame(height: 1)
                            .padding(.leading, 20)
                    }
                }
            }
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear { loadInfo() }
        .sheet(isPresented: $showShare) {
            if let image {
                ShareSheet(items: [image])
            }
        }
    }

    private func loadInfo() {
        rating = UserDefaults.standard.integer(forKey: "xcam.rating.\(asset.localIdentifier)")
        isFavorite = asset.isFavorite
        var list: [(String, String)] = []
        if let date = asset.creationDate {
            let fmt = DateFormatter()
            fmt.dateFormat = "yyyy-MM-dd HH:mm:ss"
            list.append(("拍摄时间", fmt.string(from: date)))
        }
        list.append(("尺寸", "\(asset.pixelWidth) × \(asset.pixelHeight)"))
        if asset.mediaSubtypes.contains(.photoLive) { list.append(("类型", "Live 图")) }
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        PHImageManager.default().requestImageDataAndOrientation(for: asset, options: options) { data, uti, _, _ in
            var extra: [(String, String)] = []
            if let data {
                let mb = Double(data.count) / 1_048_576
                extra.append(("大小", String(format: "%.2f MB", mb)))
                if let src = CGImageSourceCreateWithData(data as CFData, nil),
                   let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any] {
                    let exif = props[kCGImagePropertyExifDictionary as String] as? [String: Any] ?? [:]
                    let tiff = props[kCGImagePropertyTIFFDictionary as String] as? [String: Any] ?? [:]
                    let make = tiff[kCGImagePropertyTIFFMake as String] as? String ?? ""
                    let model = tiff[kCGImagePropertyTIFFModel as String] as? String ?? ""
                    if !make.isEmpty || !model.isEmpty {
                        extra.append(("设备", "\(make) \(model)".trimmingCharacters(in: .whitespaces)))
                    }
                    if let focal = exif[kCGImagePropertyExifFocalLength as String] as? Double {
                        extra.append(("焦段", String(format: "%.0fmm", focal)))
                    }
                    if let fnum = exif[kCGImagePropertyExifFNumber as String] as? Double {
                        extra.append(("光圈", String(format: "f/%.1f", fnum)))
                    }
                    if let iso = (exif[kCGImagePropertyExifISOSpeedRatings as String] as? [Int])?.first {
                        extra.append(("ISO", "\(iso)"))
                    }
                    if let exp = exif[kCGImagePropertyExifExposureTime as String] as? Double, exp > 0 {
                        extra.append(("快门", exp >= 1 ? String(format: "%.1fs", exp)
                                      : "1/\(Int((1 / exp).rounded()))s"))
                    }
                }
            }
            if let uti {
                extra.append(("格式", uti.contains("heic") || uti.contains("heif") ? "HEIF"
                              : (uti.contains("png") ? "PNG" : "JPEG")))
            }
            DispatchQueue.main.async { rows = list + extra }
        }
        rows = list
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}


extension PhotoEditorView {
    /// 边框（物理片门近似）+ LED 日期印记 + 签名水印 + 双重曝光合成
    static func decorate(_ image: UIImage, params p: EditParams, blend: UIImage?) -> UIImage {
        var base = image
        if let blend {
            let size = base.size
            let renderer = UIGraphicsImageRenderer(size: size)
            base = renderer.image { _ in
                base.draw(in: CGRect(origin: .zero, size: size))
                let mode: CGBlendMode = p.blendMode == "滤色" ? .screen
                    : p.blendMode == "正片叠底" ? .multiply
                    : p.blendMode == "叠加" ? .overlay : .normal
                blend.draw(in: CGRect(origin: .zero, size: size), blendMode: mode, alpha: CGFloat(p.blendOpacity))
            }
        }
        let w = base.size.width
        var border: CGFloat = 0
        var bg = UIColor.black
        var sprockets = false
        switch p.frameLabel {
        case "135全幅齿孔": border = w * 0.07; sprockets = true
        case "正片夹": border = w * 0.06; bg = UIColor(white: 0.92, alpha: 1)
        case "645", "120": border = w * 0.05
        case "Super 8": border = w * 0.09; sprockets = true
        case "4×5": border = w * 0.08; bg = UIColor(white: 0.15, alpha: 1)
        case "白档案卡": border = w * 0.06; bg = .white
        case "黑档案卡": border = w * 0.06; bg = UIColor(white: 0.08, alpha: 1)
        default: border = 0
        }
        let bottomExtra = border > 0 ? border * 0.7 : 0
        let canvas = CGSize(width: base.size.width + border * 2,
                            height: base.size.height + border * 2 + bottomExtra)
        let renderer = UIGraphicsImageRenderer(size: canvas)
        return renderer.image { ctx in
            if border > 0 {
                bg.setFill()
                ctx.fill(CGRect(origin: .zero, size: canvas))
            }
            base.draw(in: CGRect(x: border, y: border, width: base.size.width, height: base.size.height))
            if sprockets {
                UIColor(white: 0.85, alpha: 0.9).setFill()
                let holeW = border * 0.42, holeH = border * 0.30, gap = holeW * 1.7
                var x = gap * 0.6
                while x + holeW < canvas.width {
                    ctx.fill(CGRect(x: x, y: border * 0.32, width: holeW, height: holeH))
                    ctx.fill(CGRect(x: x, y: canvas.height - border * 0.32 - holeH, width: holeW, height: holeH))
                    x += gap
                }
            }
            if border > 0 {
                let label = p.frameLabel
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: FrameTextSettings.load().uiFont(size: max(18, w * 0.022), weight: .bold),
                    .foregroundColor: bg == .white || p.frameLabel == "正片夹" ? UIColor.black : UIColor(white: 0.9, alpha: 1),
                ]
                (label as NSString).draw(at: CGPoint(x: border, y: canvas.height - border - bottomExtra + border * 0.18),
                                         withAttributes: attrs)
            }
            if p.ledStamp {
                let fmt = DateFormatter()
                fmt.dateFormat = "'\''yy MM dd"
                let text = fmt.string(from: Date())
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: FrameTextSettings.load().uiFont(size: max(20, w * 0.03), weight: .bold),
                    .foregroundColor: UIColor(red: 1, green: 0.45, blue: 0.1, alpha: 0.95),
                ]
                let size = (text as NSString).size(withAttributes: attrs)
                (text as NSString).draw(at: CGPoint(x: canvas.width - border - size.width - w * 0.02,
                                                    y: canvas.height - border - bottomExtra - size.height - w * 0.02),
                                        withAttributes: attrs)
            }
            if !p.signature.isEmpty {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: FrameTextSettings.load().uiFont(size: max(20, w * 0.028), weight: .regular),
                    .foregroundColor: UIColor.white.withAlphaComponent(0.85),
                ]
                let size = (p.signature as NSString).size(withAttributes: attrs)
                (p.signature as NSString).draw(at: CGPoint(x: border + w * 0.02,
                                                           y: canvas.height - border - bottomExtra - size.height - w * 0.02),
                                               withAttributes: attrs)
            }
        }
    }
}

struct HistogramMini: View {
    let image: UIImage
    var body: some View {
        Canvas { ctx, size in
            let bins = Self.bins(image)
            let maxV = max(bins.max() ?? 1, 1)
            let bw = size.width / CGFloat(bins.count)
            for (i, v) in bins.enumerated() {
                let h = max(1, CGFloat(v) / CGFloat(maxV) * size.height)
                ctx.fill(Path(CGRect(x: CGFloat(i) * bw, y: size.height - h, width: max(1, bw - 0.5), height: h)),
                         with: .color(Color(hk: 0xFFC72C).opacity(0.9)))
            }
        }
        .frame(width: 132, height: 52)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.62)))
    }
    static func bins(_ image: UIImage) -> [Int] {
        guard let cg = image.cgImage else { return [] }
        let w = 64, h = 64
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        guard let ctx = CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8,
                                  bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return [] }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var bins = [Int](repeating: 0, count: 48)
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let r = Double(pixels[i]); let g = Double(pixels[i + 1]); let b = Double(pixels[i + 2])
            let lum: Int = Int(0.299 * r + 0.587 * g + 0.114 * b)
            let idx: Int = min(47, lum * 48 / 256)
            bins[idx] += 1
        }
        return bins
    }
}

struct BlendThumb: View {
    let asset: PHAsset
    var onPick: (UIImage) -> Void
    @State private var thumb: UIImage? = nil
    var body: some View {
        Button {
            let options = PHImageRequestOptions()
            options.deliveryMode = .highQualityFormat
            options.isNetworkAccessAllowed = true
            PHImageManager.default().requestImage(for: asset, targetSize: CGSize(width: 1400, height: 1400),
                                                  contentMode: .aspectFit, options: options) { image, _ in
                if let image { DispatchQueue.main.async { onPick(image) } }
            }
        } label: {
            ZStack {
                Rectangle().fill(Color.white.opacity(0.08))
                if let thumb {
                    Image(uiImage: thumb).resizable().aspectRatio(contentMode: .fill)
                }
            }
            .aspectRatio(1, contentMode: .fit).clipped()
        }
        .buttonStyle(.plain)
        .onAppear {
            PHImageManager.default().requestImage(for: asset, targetSize: CGSize(width: 260, height: 260),
                                                  contentMode: .aspectFill, options: nil) { image, _ in
                if let image { DispatchQueue.main.async { thumb = image } }
            }
        }
    }
}
