// X相机 v1.2 — 四机身模式（柯达/徕卡/哈苏/法新社）独立预设，clean-room UI。
// All artwork below is drawn in code (gradients, Canvas grain, shapes).
// No third-party images, fonts or trademark assets are used.
import SwiftUI
import AVFoundation
import Photos
import CoreMotion
import CoreImage
import UIKit
import UniformTypeIdentifiers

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
            dimText: Color(hk: 0xA79E88), accent: Color(hk: 0xE31837),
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
    case .hassel: // 苔绿 / 炭黑
        return HKPalette(
            bodyTop: Color(hk: 0x55614F), bodyBottom: Color(hk: 0x333E33),
            plateTop: Color(hk: 0x6B7862), plateMid: Color(hk: 0x4E5B4A), plateBottom: Color(hk: 0x2C362C),
            plateText: Color(hk: 0xEFEAD9), bodyText: Color(hk: 0xEFEAD9),
            dimText: Color(hk: 0xA9B39E), accent: Color(hk: 0xFF6A00),
            hairline: Color.white.opacity(0.16),
            readoutBG: Color(hk: 0x141A14), readoutText: Color(hk: 0xFFB25E),
            deckBG: Color.black.opacity(0.28)
        )
    case .afp: // 白蓝新闻机身
        return HKPalette(
            bodyTop: Color(hk: 0xF2F5F8), bodyBottom: Color(hk: 0xD7E0EA),
            plateTop: Color(hk: 0xFFFFFF), plateMid: Color(hk: 0xE3ECF5), plateBottom: Color(hk: 0xB9CCDF),
            plateText: Color(hk: 0x0B2A4A), bodyText: Color(hk: 0x14243A),
            dimText: Color(hk: 0x5A6B7D), accent: Color(hk: 0x0057A8),
            hairline: Color.black.opacity(0.14),
            readoutBG: Color(hk: 0x0B2A4A), readoutText: Color(hk: 0xFFFFFF),
            deckBG: Color.white.opacity(0.45)
        )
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
    var body: some View {
        ZStack {
            LinearGradient(colors: [palette.bodyTop, palette.bodyBottom],
                           startPoint: .top, endPoint: .bottom)
            Canvas { ctx, size in
                let step: CGFloat = 6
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
                    Capsule().fill(Color.black.opacity(0.55))
                        .overlay(Capsule().stroke(palette.hairline, lineWidth: 1))
                    Circle().fill(LinearGradient(colors: [Color(hk: 0xE4E5E6), Color(hk: 0x9A9D9F)],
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
            Circle().fill(RadialGradient(colors: [palette.accent.opacity(0.75), palette.accent, Color.black.opacity(0.45)],
                                         center: .init(x: 0.38, y: 0.32), startRadius: 2, endRadius: 34))
                .frame(width: 60, height: 60)
                .overlay(Circle().stroke(Color.black.opacity(0.45), lineWidth: 1))
                .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 0.8).padding(3))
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
    private let motion = CMMotionManager()
    func start() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 30.0
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let data else { return }
            // Portrait: roll about the device's long axis -> horizon tilt.
            self.rollDegrees = data.attitude.roll * 180 / .pi
        }
    }
    func stop() { motion.stopDeviceMotionUpdates() }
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
    func play(mode: XCamMode) {
        if let player = players[mode.rawValue] {
            player.currentTime = 0
            player.play()
        } else {
            fallback?.currentTime = 0
            fallback?.play()
        }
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
                            EngravedLabel(text: theme.englishName, size: theme == .hassel ? 9 : 11,
                                          color: palette.plateText, tracking: 2.0)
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
                    if theme == .kodak || theme == .afp {
                        Rectangle().fill(theme == .kodak ? Color(hk: 0xE31837) : Color(hk: 0x0057A8))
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
                    Text(theme == .hassel ? "45" : (theme == .leica ? "35" : "50"))
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(Color.white.opacity(0.75))
                        .offset(y: lensD * 0.40)
                }
                .position(x: w * 0.36, y: h * 0.63)
                // grip ridges
                VStack(spacing: 4) {
                    ForEach(0..<6, id: \.self) { _ in
                        Capsule().fill(Color.black.opacity(theme == .afp ? 0.18 : 0.35))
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
                .background(RoundedRectangle(cornerRadius: 4).fill(Color(hk: 0x0057A8)))
        }
    }
}

// MARK: - Splash

struct SplashView: View {
    @State private var sweep: CGFloat = -1.2
    @State private var lineWidth: CGFloat = 0
    @State private var subOpacity: Double = 0
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                metalText("X", size: 118, weight: .bold, design: .serif, tracking: 0)
                metalText("X 相 机", size: 27, weight: .semibold, design: .default, tracking: 9)
                Rectangle()
                    .fill(LinearGradient(colors: [.clear, Color(hk: 0xFF6A00), .clear],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: lineWidth, height: 1.2)
                Text("柯达 · 徕卡 · 哈苏 · 法新社")
                    .font(.system(size: 11, weight: .medium))
                    .tracking(5)
                    .foregroundColor(Color.white.opacity(0.55))
                    .opacity(subOpacity)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.25)) { sweep = 1.2 }
            withAnimation(.easeOut(duration: 0.9).delay(0.35)) { lineWidth = 190 }
            withAnimation(.easeIn(duration: 0.6).delay(0.75)) { subOpacity = 1 }
        }
    }
    /// Metallic lettering with a light sweep passing across (gradient mask).
    private func metalText(_ s: String, size: CGFloat, weight: Font.Weight,
                           design: Font.Design, tracking: CGFloat) -> some View {
        Text(s)
            .font(.system(size: size, weight: weight, design: design))
            .tracking(tracking)
            .foregroundColor(Color(hk: 0x2A2B2D))
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        colors: [Color(hk: 0x55575A), Color(hk: 0xF2F3F4), Color.white,
                                 Color(hk: 0x9A9D9F), Color(hk: 0x3A3C3E)],
                        startPoint: .leading, endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 1.6)
                    .offset(x: sweep * geo.size.width)
                    .mask(
                        Text(s)
                            .font(.system(size: size, weight: weight, design: design))
                            .tracking(tracking)
                            .frame(width: geo.size.width, height: geo.size.height)
                    )
                }
            )
    }
}

// MARK: - Main view

struct ContentView: View {
    @StateObject private var camera = CameraManager()
    @StateObject private var level = LevelManager()
    @StateObject private var volumeMonitor = VolumeShutterMonitor()

    private enum Phase { case splash, picker, camera }
    @State private var phase: Phase = .splash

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
    @AppStorage("xcam.portraitBlur") private var portraitBlurStored = false
    @State private var developProgress: Double = 1
    @State private var showDevelop = false
    @State private var developSnapshot: UIImage? = nil
    @State private var developMode: XCamMode = .kodak

    @State private var showPro = false
    @State private var showSettings = false
    @State private var showGallery = false
    @State private var importingLUT = false
    @State private var luts: [CubeLUT] = []
    @State private var customPresets: [FilmPreset] = []
    @State private var logOn = false
    @State private var focusPoint: CGPoint? = nil
    @State private var focusScale: CGFloat = 1.6
    @State private var intervalCount = 10
    @State private var intervalSeconds = 5
    @State private var manualFocusOn = false
    @State private var manualFocusValue = 0.5
    @State private var splashToken = 0

    private let bodies: [XCamMode] = [.kodak, .leica, .hassel, .afp]
    private let aspects: [AspectMode] = [.film32, .x2d, .wide, .xpan, .square]
    private let modes: [ShootMode] = [.normal, .hq, .hqRaw, .up, .fast, .night, .live, .doubleExp, .pano]
    private let frameStyles: [FrameStyle] = [.kodak, .leica, .hasselWide, .afp, .kodakMarkTL, .kodakMarkBL, .classic, .params, .luna, .noel, .none]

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
        case .kodak: return "KODAK 全景"
        case .afp: return "全景 AFP"
        case .hassel: return "哈苏宽幅全景"
        case .leica: return "全景"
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

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch phase {
            case .splash:
                SplashView().id(splashToken)
                    .transition(.opacity)
            case .picker:
                pickerView.transition(.opacity)
            case .camera:
                cameraView.transition(.opacity)
            }
        }
        .onAppear {
            loadCustomPresets()
            loadStoredLUTs()
            applyStoredConfig()
            camera.start()
            volumeMonitor.enabled = volumeShutter
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                if phase == .splash {
                    withAnimation(.easeInOut(duration: 0.45)) { phase = .picker }
                }
            }
        }
        .onChange(of: volumeShutter) { on in volumeMonitor.enabled = on }
        .onChange(of: volumeMonitor.triggerCount) { _ in
            if volumeShutter && phase == .camera { doCapture() }
        }
        .onChange(of: camera.developToken) { _ in
            guard developAnim, phase == .camera, let img = camera.developImage else { return }
            developSnapshot = img
            developMode = xcamMode
            developProgress = 0
            withAnimation(.easeOut(duration: 0.25)) { showDevelop = true }
        }
        .onChange(of: showLevel) { on in
            if on && phase == .camera { level.start() } else { level.stop() }
        }
        .sheet(isPresented: $showSettings) { settingsSheet }
        .sheet(isPresented: $showGallery) { gallerySheet }
        .fileImporter(isPresented: $importingLUT,
                      allowedContentTypes: [UTType(filenameExtension: "cube") ?? .data],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { importLUTs(urls) }
        }
    }

    // MARK: config sync（四模式独立预设）

    private func applyStoredConfig() {
        settings = ModeSettings.load(for: xcamMode)
        camera.showPeaking = peaking
        camera.showZebra = zebra
        camera.useProRAW = useProRAWStored
        camera.useHEIF = useHEIFStored
        camera.jpegQuality = jpegQualityStored
        camera.portraitBlur = portraitBlurStored
        applySettingsToCamera()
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
        updateSettings { $0.lutChoice = "builtin:\(mode.rawValue)" }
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
        ShutterSound.shared.play(mode: xcamMode)
        camera.capture(timerSeconds: timerSeconds)
    }

    private func finishDevelop() {
        withAnimation(.easeInOut(duration: 0.3)) { showDevelop = false }
    }

    private func replaySplash() {
        splashToken += 1
        withAnimation(.easeInOut(duration: 0.35)) { phase = .splash }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            if phase == .splash {
                withAnimation(.easeInOut(duration: 0.45)) { phase = .camera }
            }
        }
    }

    // MARK: - Picker（四机身卡 + 拍摄模式）

    private var pickerView: some View {
        ZStack {
            LeatherView(palette: hkPalette(for: .leica)).ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        EngravedLabel(text: "X CAMERA", size: 13, color: Color(hk: 0xD9D7D0), tracking: 5)
                        Text("X相机 · 选择机身")
                            .font(.system(size: 28, weight: .bold, design: .serif))
                            .foregroundColor(.white)
                        EngravedLabel(text: "柯达 · 徕卡 · 哈苏 · 法新社 — 每台独立预设",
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
        ZStack(alignment: .bottom) {
            LeatherView(palette: palette).ignoresSafeArea()
            VStack(spacing: 0) {
                topPlate
                viewfinderArea
                filterStrip
                bottomDeck
            }
            if showPro { proPanel.transition(.move(edge: .bottom)) }
            if showDevelop, let img = developSnapshot {
                DevelopingCard(image: img, mode: developMode, progress: developProgress)
                    .padding(.horizontal, 34)
                    .padding(.bottom, 210)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .onTapGesture { finishDevelop() }
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.86), value: showPro)
        .onReceive(Timer.publish(every: 1.0 / 30.0, on: .main, in: .common).autoconnect()) { _ in
            guard showDevelop else { return }
            if developProgress < 1 {
                developProgress = min(1, developProgress + (1.0 / 30.0) / 2.8)
                if developProgress >= 1 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        if developProgress >= 1 { finishDevelop() }
                    }
                }
            }
        }
    }

    // Top plate: mode brand engraving, readout window, body + shoot-mode dials.
    private var topPlate: some View {
        ZStack {
            MetalPlateView(palette: palette)
            HStack(alignment: .center, spacing: 6) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        if xcamMode == .leica {
                            Circle().fill(Color(hk: 0xE30613)).frame(width: 15, height: 15)
                                .overlay(Circle().stroke(Color.black.opacity(0.25), lineWidth: 0.8))
                        } else if xcamMode == .hassel {
                            Text("H")
                                .font(.system(size: 13, weight: .bold, design: .serif))
                                .foregroundColor(palette.plateText)
                                .frame(width: 21, height: 21)
                                .overlay(Circle().stroke(palette.plateText.opacity(0.75), lineWidth: 1.2))
                        } else if xcamMode == .kodak {
                            Text("K")
                                .font(.system(size: 13, weight: .heavy))
                                .foregroundColor(Color(hk: 0xE31837))
                                .frame(width: 21, height: 21)
                                .background(RoundedRectangle(cornerRadius: 4).fill(Color.white.opacity(0.9)))
                        } else {
                            Text("AFP")
                                .font(.system(size: 9, weight: .heavy))
                                .foregroundColor(.white)
                                .padding(.horizontal, 4).frame(height: 19)
                                .background(RoundedRectangle(cornerRadius: 4).fill(Color(hk: 0x0057A8)))
                        }
                        EngravedLabel(text: xcamMode.englishName,
                                      size: xcamMode == .hassel ? 10.5 : 12.5,
                                      color: palette.plateText, tracking: 1.6)
                    }
                    EngravedLabel(text: "\(xcamMode.name) · \(xcamMode.lutName)", size: 8,
                                  color: palette.plateText.opacity(0.7), tracking: 0.8)
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        level.stop()
                        withAnimation(.easeInOut(duration: 0.35)) { phase = .picker }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.system(size: 8, weight: .bold))
                            EngravedLabel(text: "四机身", size: 9, color: palette.plateText.opacity(0.85), tracking: 1.4)
                        }
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .overlay(RoundedRectangle(cornerRadius: 4)
                            .stroke(palette.plateText.opacity(0.4), lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                }
                .frame(width: 112, alignment: .leading)
                .onLongPressGesture(minimumDuration: 0.7) { replaySplash() }

                readoutWindow
                Spacer(minLength: 0)

                RotaryDial(title: "机身", valueLabel: xcamMode.name,
                           index: bodyIndex, count: bodies.count, palette: palette, diameter: 44) { i in
                    setBody(bodies[i], enterCamera: false)
                }
                RotaryDial(title: "模式", valueLabel: shootModeDisplayName,
                           index: modeIndex, count: modes.count, palette: palette, diameter: 44) { i in
                    setMode(modes[i])
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 6)
            ScrewView(angle: 18).position(x: 12, y: 12)
        }
        .frame(height: 112)
    }

    private var readoutWindow: some View {
        VStack(spacing: 2) {
            HStack(spacing: 8) {
                readoutCell(label: "ISO", value: "\(Int(camera.iso))")
                readoutCell(label: "快门", value: shutterText(camera.shutterSeconds))
            }
            HStack(spacing: 8) {
                readoutCell(label: "EV", value: String(format: "%+.1f", Double(camera.evBias)))
                readoutCell(label: "模式", value: shootModeDisplayName)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 6).fill(palette.readoutBG))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.black.opacity(0.6), lineWidth: 1))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.white.opacity(0.14), lineWidth: 0.7).padding(1.5))
    }
    private func readoutCell(label: String, value: String) -> some View {
        VStack(spacing: 0) {
            Text(label).font(.system(size: 7, weight: .semibold)).tracking(1.4)
                .foregroundColor(palette.readoutText.opacity(0.55))
            Text(value).font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(palette.readoutText)
                .lineLimit(1)
        }
        .frame(minWidth: 38)
    }

    // Viewfinder: bezel, preview, overlays.
    private var viewfinderArea: some View {
        GeometryReader { geo in
            let availW = geo.size.width - 24
            let availH = geo.size.height - 34
            let ratio = aspect.ratio
            let w = min(availW, availH * ratio)
            let h = w / ratio
            ZStack {
                // engraved markings on the body around the finder
                VStack {
                    HStack {
                        EngravedLabel(text: "\(xcamMode.englishName) · \(aspect.rawValue)",
                                      size: 8, color: palette.dimText, tracking: 2)
                        Spacer()
                        Circle().fill(Color(hk: 0xC8102E)).frame(width: 6, height: 6)
                        EngravedLabel(text: camera.isFront ? "前摄" : camera.lensLabel,
                                      size: 8, color: palette.dimText, tracking: 1.6)
                    }
                    Spacer()
                    HStack {
                        ScrewView(angle: 52)
                        Spacer()
                        EngravedLabel(text: "X CAMERA · \(xcamMode.name)", size: 7.5,
                                      color: palette.dimText.opacity(0.8), tracking: 3)
                        Spacer()
                        ScrewView(angle: 9)
                    }
                }
                .padding(.horizontal, 14).padding(.vertical, 8)

                // bezel + preview
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(Color.black)
                        .frame(width: w + 10, height: h + 10)
                        .overlay(RoundedRectangle(cornerRadius: 10)
                            .stroke(LinearGradient(colors: [Color.white.opacity(0.28), Color.black.opacity(0.6)],
                                                   startPoint: .top, endPoint: .bottom), lineWidth: 1))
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
            if let img = camera.previewImage {
                Image(uiImage: img)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: w, height: h)
                    .clipped()
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 26)).foregroundColor(Color.white.opacity(0.35))
                    Text(camera.authorized ? "取景启动中…" : "需要相机权限")
                        .font(.system(size: 12)).foregroundColor(Color.white.opacity(0.55))
                    if !camera.statusText.isEmpty {
                        Text(camera.statusText)
                            .font(.system(size: 11)).foregroundColor(Color.white.opacity(0.4))
                            .multilineTextAlignment(.center).padding(.horizontal, 18)
                    }
                }
            }

            gridOverlay(width: w, height: h)

            // corner marks + edge scale ticks
            CornerBrackets(arm: 20)
                .stroke(Color.white.opacity(0.85), lineWidth: 1.6)
                .frame(width: w - 14, height: h - 14)
            HStack {
                ForEach(0..<9, id: \.self) { i in
                    Rectangle().fill(Color.white.opacity(i == 4 ? 0.9 : 0.4))
                        .frame(width: 1, height: i == 4 ? 8 : 5)
                    if i < 8 { Spacer() }
                }
            }
            .frame(width: w * 0.72)
            .offset(y: -h / 2 + 12)

            // top-left: mode + film; top-right: assist badges
            VStack {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(shootModeDisplayName)
                            .font(.system(size: 11, weight: .bold)).tracking(1.2)
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.7), radius: 2, x: 0, y: 1)
                        Text(xcamMode.name + " · " + currentPresetName + " · " + aspect.rawValue)
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(Color.white.opacity(0.85))
                            .shadow(color: .black.opacity(0.7), radius: 2, x: 0, y: 1)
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
                    Text("\(Int(camera.iso)) · \(shutterText(camera.shutterSeconds)) · \(String(format: "%+.1f", Double(camera.evBias)))EV")
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(Color.white.opacity(0.92))
                        .shadow(color: .black.opacity(0.8), radius: 2, x: 0, y: 1)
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
                levelOverlay(width: w, height: h)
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

            if camera.countdown > 0 {
                Text("\(camera.countdown)")
                    .font(.system(size: 96, weight: .thin, design: .serif))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.7), radius: 10, x: 0, y: 2)
            }
            if camera.isCapturing && camera.countdown == 0 {
                ProgressView().tint(palette.accent).scaleEffect(1.3)
            }
            if !camera.statusText.isEmpty && camera.previewImage != nil {
                Text(camera.statusText)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(Color.black.opacity(0.55)))
                    .offset(y: -h / 2 + 30)
            }
        }
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onTapGesture { location in
            let nx = min(max(location.x / w, 0), 1)
            let ny = min(max(location.y / h, 0), 1)
            camera.focus(at: CGPoint(x: nx, y: ny))
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            focusPoint = CGPoint(x: nx, y: ny)
            focusScale = 1.6
            withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) { focusScale = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                withAnimation(.easeOut(duration: 0.3)) { focusPoint = nil }
            }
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
            ctx.stroke(p, with: .color(Color.white.opacity(0.34)), lineWidth: 0.7)
        }
        .frame(width: w, height: h)
        .allowsHitTesting(false)
    }

    private func levelOverlay(width w: CGFloat, height h: CGFloat) -> some View {
        let roll = level.rollDegrees
        let aligned = abs(roll) < 1.0
        return ZStack {
            Rectangle().fill(Color.white.opacity(0.35)).frame(width: 46, height: 1)
                .offset(x: -52)
            Rectangle().fill(Color.white.opacity(0.35)).frame(width: 46, height: 1)
                .offset(x: 52)
            Rectangle().fill(aligned ? Color(hk: 0x7ED957) : palette.accent)
                .frame(width: 74, height: 1.8)
                .rotationEffect(.degrees(-roll))
            Text(String(format: "%.1f°", roll))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(aligned ? Color(hk: 0x7ED957) : .white)
                .offset(y: 16)
        }
        .offset(y: h / 2 - 40)
        .allowsHitTesting(false)
    }

    // MARK: - Filter dial strip

    private func presetGradient(_ p: FilmPreset) -> LinearGradient {
        // Deterministic swatch per preset (no image assets).
        var hash = 0
        for u in p.id.unicodeScalars { hash = (hash &* 31) &+ Int(u.value) }
        let hues: [(UInt32, UInt32)] = [
            (0x8FA3B0, 0x3E4A52), (0xE8C9A8, 0x9A6B4A), (0x7FB069, 0x2D4A2E),
            (0xD9D9D9, 0x2B2B2B), (0xF2B880, 0x8A4B2A), (0xEAD9C2, 0xA98B6D),
            (0xE4572E, 0x5E2A1A), (0x3FA7D6, 0x173F5F), (0xB8B8B8, 0x1A1A1A),
            (0x5E8B7E, 0x22332E), (0xA8C3A0, 0x4A5D43), (0xD6C7B2, 0x7A6A55),
            (0xF4E1C1, 0xB08968), (0x6D8EA0, 0x2F3E46), (0xC97B5A, 0x5C3324),
            (0x9DB4C0, 0x46555E), (0xE0B1CB, 0x6D4C5E), (0xBEE3DB, 0x3E6B62),
            (0x555555, 0x111111),
        ]
        let pair = hues[(hash & Int.max) % hues.count]
        return LinearGradient(colors: [Color(hk: pair.0), Color(hk: pair.1)],
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private func presetChip(_ preset: FilmPreset) -> some View {
        let selected = !logOn && ((settings.lutChoice == "none" && settings.presetId == preset.id)
            || (preset.binLUTId != nil && settings.lutChoice == "bin:\(preset.binLUTId!)" && settings.presetId == preset.id))
        return Button { selectPreset(preset) } label: {
            VStack(spacing: 4) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7).fill(presetGradient(preset))
                    if selected, let img = camera.previewImage {
                        Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                            .frame(width: 56, height: 42).clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 7))
                            .opacity(0.92)
                    }
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(selected ? palette.accent : Color.white.opacity(0.16),
                                lineWidth: selected ? 2 : 1)
                    if selected {
                        Circle().fill(palette.accent).frame(width: 7, height: 7)
                            .offset(x: 20, y: -14)
                    }
                }
                .frame(width: 56, height: 42)
                Text(preset.name)
                    .font(.system(size: 10, weight: selected ? .bold : .regular))
                    .foregroundColor(selected ? palette.accent : palette.bodyText.opacity(0.85))
                    .lineLimit(1)
            }
            .frame(width: 60)
            .offset(y: selected ? -3 : 0)
        }
        .buttonStyle(.plain)
    }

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

    private func builtinGradient(_ mode: XCamMode) -> LinearGradient {
        let pair: (UInt32, UInt32)
        switch mode {
        case .kodak: pair = (0xF2B705, 0x8A5A00)
        case .leica: pair = (0x3A3C3E, 0x0E0F10)
        case .hassel: pair = (0x6B7862, 0x2C362C)
        case .afp: pair = (0x2E7FC2, 0x0B2A4A)
        }
        return LinearGradient(colors: [Color(hk: pair.0), Color(hk: pair.1)],
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private var filterStrip: some View {
        VStack(spacing: 5) {
            HStack {
                EngravedLabel(text: "\(xcamMode.name) FILM", size: 8.5, color: palette.dimText, tracking: 1.6)
                Text(currentPresetName)
                    .font(.system(size: 11, weight: .semibold)).foregroundColor(palette.bodyText)
                Spacer()
                EngravedLabel(text: "强度 \(Int(settings.lutIntensity * 100))%", size: 8.5,
                              color: palette.dimText, tracking: 1.2)
                Slider(value: Binding(get: { settings.lutIntensity }, set: { v in
                    settings.lutIntensity = v
                    camera.lutIntensity = v
                }), in: 0...1) { editing in
                    if !editing { settings.save(for: xcamMode) }
                }
                .tint(palette.accent)
                .frame(width: 104)
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    ForEach(bodies, id: \.self) { mode in
                        let selected = !logOn && settings.lutChoice == "builtin:\(mode.rawValue)"
                        Button { selectBuiltinLUT(mode) } label: {
                            VStack(spacing: 4) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 7)
                                        .fill(builtinGradient(mode))
                                    if selected, let img = camera.previewImage {
                                        Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                                            .frame(width: 56, height: 42).clipped()
                                            .clipShape(RoundedRectangle(cornerRadius: 7))
                                            .opacity(0.92)
                                    }
                                    VStack(spacing: 1) {
                                        Text(mode.name)
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundColor(.white)
                                            .shadow(color: .black.opacity(0.7), radius: 2, x: 0, y: 1)
                                        EngravedLabel(text: "LUT", size: 7.5, color: .white.opacity(0.9), tracking: 2)
                                    }
                                    RoundedRectangle(cornerRadius: 7)
                                        .stroke(selected ? palette.accent : Color.white.opacity(0.16),
                                                lineWidth: selected ? 2 : 1)
                                    if selected {
                                        Circle().fill(palette.accent).frame(width: 7, height: 7)
                                            .offset(x: 20, y: -14)
                                    }
                                }
                                .frame(width: 56, height: 42)
                                Text(mode.lutName)
                                    .font(.system(size: 10, weight: selected ? .bold : .regular))
                                    .foregroundColor(selected ? palette.accent : palette.bodyText.opacity(0.85))
                                    .lineLimit(1)
                            }
                            .frame(width: 60)
                            .offset(y: selected ? -3 : 0)
                        }
                        .buttonStyle(.plain)
                    }
                    Rectangle().fill(palette.hairline).frame(width: 1, height: 44)
                    ForEach(xcamMode.seriesPresets) { p in
                        presetChip(p)
                    }
                    ForEach(customPresets) { p in
                        presetChip(p)
                            .contextMenu {
                                Button(role: .destructive) { deleteCustomPreset(p) } label: {
                                    Label("删除自定义滤镜", systemImage: "trash")
                                }
                            }
                    }
                    Rectangle().fill(palette.hairline).frame(width: 1, height: 44)
                    // 原版 80 条 bin LUT 全库（真实数据内嵌）
                    ForEach(BinLUTs.all) { entry in
                        let selected = !logOn && settings.lutChoice == "bin:\(entry.id)"
                        Button { selectBinLUT(entry) } label: {
                            VStack(spacing: 4) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 7)
                                        .fill(LinearGradient(colors: [Color(hk: 0x4A3B28), Color(hk: 0x171310)],
                                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                                    VStack(spacing: 1) {
                                        EngravedLabel(text: entry.group, size: 8, color: palette.accent, tracking: 1.6)
                                        EngravedLabel(text: "LUT", size: 7, color: .white.opacity(0.75), tracking: 2)
                                    }
                                    if selected, let img = camera.previewImage {
                                        Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                                            .frame(width: 56, height: 42).clipped()
                                            .clipShape(RoundedRectangle(cornerRadius: 7))
                                            .opacity(0.92)
                                    }
                                    RoundedRectangle(cornerRadius: 7)
                                        .stroke(selected ? palette.accent : Color.white.opacity(0.16),
                                                lineWidth: selected ? 2 : 1)
                                }
                                .frame(width: 56, height: 42)
                                Text(entry.name)
                                    .font(.system(size: 10, weight: selected ? .bold : .regular))
                                    .foregroundColor(selected ? palette.accent : palette.bodyText.opacity(0.85))
                                    .lineLimit(1)
                            }
                            .frame(width: 60)
                            .offset(y: selected ? -3 : 0)
                        }
                        .buttonStyle(.plain)
                    }
                    Rectangle().fill(palette.hairline).frame(width: 1, height: 44)
                    ForEach(FilmPreset.all) { p in
                        let selected = !logOn && settings.lutChoice == "none" && settings.presetId == p.id
                        Button { selectPreset(p) } label: {
                            VStack(spacing: 4) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 7).fill(presetGradient(p))
                                    if selected, let img = camera.previewImage {
                                        Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                                            .frame(width: 56, height: 42).clipped()
                                            .clipShape(RoundedRectangle(cornerRadius: 7))
                                            .opacity(0.92)
                                    }
                                    RoundedRectangle(cornerRadius: 7)
                                        .stroke(selected ? palette.accent : Color.white.opacity(0.16),
                                                lineWidth: selected ? 2 : 1)
                                    if selected {
                                        Circle().fill(palette.accent).frame(width: 7, height: 7)
                                            .offset(x: 20, y: -14)
                                    }
                                }
                                .frame(width: 56, height: 42)
                                Text(p.name)
                                    .font(.system(size: 10, weight: selected ? .bold : .regular))
                                    .foregroundColor(selected ? palette.accent : palette.bodyText.opacity(0.85))
                                    .lineLimit(1)
                            }
                            .frame(width: 60)
                            .offset(y: selected ? -3 : 0)
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(luts) { lut in
                        let selected = !logOn && settings.lutChoice == "imported:\(lut.id)"
                        Button { selectLUT(lut) } label: {
                            VStack(spacing: 4) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 7)
                                        .fill(LinearGradient(colors: [Color(hk: 0x3E4A3F), Color(hk: 0x14181A)],
                                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                                    EngravedLabel(text: "LUT", size: 9, color: palette.accent, tracking: 2)
                                    RoundedRectangle(cornerRadius: 7)
                                        .stroke(selected ? palette.accent : Color.white.opacity(0.16),
                                                lineWidth: selected ? 2 : 1)
                                }
                                .frame(width: 56, height: 42)
                                Text(lut.name)
                                    .font(.system(size: 10, weight: selected ? .bold : .regular))
                                    .foregroundColor(selected ? palette.accent : palette.bodyText.opacity(0.85))
                                    .lineLimit(1)
                            }
                            .frame(width: 60)
                            .offset(y: selected ? -3 : 0)
                        }
                        .buttonStyle(.plain)
                    }
                    Button { importingLUT = true } label: {
                        VStack(spacing: 4) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 7).fill(Color.black.opacity(0.4))
                                RoundedRectangle(cornerRadius: 7)
                                    .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                    .foregroundColor(palette.dimText)
                                Image(systemName: "plus")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(palette.bodyText)
                            }
                            .frame(width: 56, height: 42)
                            Text("导入 LUT")
                                .font(.system(size: 10)).foregroundColor(palette.bodyText.opacity(0.85))
                        }
                        .frame(width: 60)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
        }
        .padding(.top, 7)
        .background(palette.deckBG)
        .overlay(alignment: .top) { Rectangle().fill(palette.hairline).frame(height: 1) }
    }

    // MARK: - Bottom deck

    private var bottomDeck: some View {
        VStack(spacing: 8) {
            // lens focal-length engravings
            HStack(spacing: 16) {
                if camera.availableLenses.isEmpty {
                    EngravedLabel(text: camera.lensLabel, size: 12, color: palette.accent, tracking: 1.4)
                } else {
                    ForEach(Array(camera.availableLenses.enumerated()), id: \.offset) { pair in
                        let lens = pair.element
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            camera.switchLens(type: lens.type, label: lens.label)
                        } label: {
                            VStack(spacing: 3) {
                                Text(lens.label)
                                    .font(.system(size: 13, weight: camera.lensLabel == lens.label ? .bold : .regular,
                                                  design: .monospaced))
                                    .foregroundColor(camera.lensLabel == lens.label ? palette.accent : palette.dimText)
                                Circle().fill(camera.lensLabel == lens.label ? palette.accent : Color.clear)
                                    .frame(width: 4, height: 4)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    camera.toggleFrontBack()
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath.camera.fill")
                        .font(.system(size: 15))
                        .foregroundColor(camera.isFront ? palette.accent : palette.dimText)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 9)

            HStack(alignment: .center) {
                HStack(spacing: 14) {
                    // album thumbnail
                    Button { showGallery = true } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.5))
                            if let thumb = camera.lastThumbnail {
                                Image(uiImage: thumb).resizable().aspectRatio(contentMode: .fill)
                                    .frame(width: 50, height: 50).clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            } else {
                                Image(systemName: "photo.on.rectangle")
                                    .font(.system(size: 18)).foregroundColor(palette.dimText)
                            }
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.white.opacity(0.25), lineWidth: 1)
                        }
                        .frame(width: 50, height: 50)
                    }
                    .buttonStyle(.plain)
                    // pro panel toggle
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        showPro.toggle()
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 16))
                                .foregroundColor(showPro ? palette.accent : palette.bodyText)
                            EngravedLabel(text: "PRO", size: 8, color: palette.dimText, tracking: 1.8)
                        }
                        .frame(width: 44, height: 50)
                    }
                    .buttonStyle(.plain)
                }
                .frame(width: 122, alignment: .leading)

                Spacer()
                ShutterButton(palette: palette, isCapturing: camera.isCapturing,
                              onTap: { doCapture() },
                              onBurstStart: {
                                  UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                  ShutterSound.shared.play(mode: xcamMode)
                                  camera.burstStart()
                              },
                              onBurstStop: { camera.burstStop() })
                Spacer()

                HStack(spacing: 14) {
                    // aspect cycle (XPAN body has no second dial)
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        setAspect(aspects[(aspectIndex + 1) % aspects.count])
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: "rectangle.dashed")
                                .font(.system(size: 16)).foregroundColor(palette.bodyText)
                            Text(aspect == .xpan ? "65:24" : aspect.rawValue)
                                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                .foregroundColor(palette.dimText)
                                .lineLimit(1)
                        }
                        .frame(width: 52, height: 50)
                    }
                    .buttonStyle(.plain)
                    Button { showSettings = true } label: {
                        VStack(spacing: 3) {
                            Image(systemName: "gearshape.fill")
                                .font(.system(size: 17)).foregroundColor(palette.bodyText)
                            EngravedLabel(text: "设置", size: 8, color: palette.dimText, tracking: 1.8)
                        }
                        .frame(width: 44, height: 50)
                    }
                    .buttonStyle(.plain)
                }
                .frame(width: 122, alignment: .trailing)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 14)
        }
        .background(palette.deckBG)
        .overlay(alignment: .top) { Rectangle().fill(palette.hairline).frame(height: 1) }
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
                    EngravedSegmented(title: "画幅", items: ["3:2", "4:3", "16:9", "65:24", "1:1"],
                                      selection: Binding(get: { aspectIndex },
                                                         set: { setAspect(aspects[$0]) }),
                                      palette: palette)
                    HStack(spacing: 10) {
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            showSettings = true
                        } label: {
                            Text("更换边框样式")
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
                                       value: Binding(get: { log2(max(Double(camera.iso), 1)) },
                                                      set: { camera.iso = Float(pow(2.0, $0)) }),
                                       range: log2(50)...log2(6400),
                                       valueText: "\(Int(camera.iso))",
                                       palette: palette) { camera.applyExposure() }
                        EngravedSlider(title: "快门",
                                       value: Binding(get: { log2(max(camera.shutterSeconds, 0.0001)) },
                                                      set: { camera.shutterSeconds = pow(2.0, $0) }),
                                       range: -13...1,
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
                        }
                    ), palette: palette)
                    EngravedSlider(title: "对焦距离",
                                   value: Binding(get: { manualFocusValue },
                                                  set: { v in
                                                      manualFocusValue = v
                                                      if manualFocusOn {
                                                          camera.manualFocus = Float(v)
                                                          camera.applyManualFocus()
                                                      }
                                                  }),
                                   range: 0...1,
                                   valueText: manualFocusValue < 0.05 ? "近" : (manualFocusValue > 0.95 ? "∞" : "\(Int(manualFocusValue * 100))%"),
                                   palette: palette)
                        .opacity(manualFocusOn ? 1 : 0.35)
                        .disabled(!manualFocusOn)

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
        .frame(maxHeight: 560)
        .background(
            ZStack {
                LeatherView(palette: palette)
                Color.black.opacity(xcamMode == .afp ? 0.06 : 0.35)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(palette.hairline, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.65), radius: 18, x: 0, y: -6)
        .padding(.horizontal, 8)
        .padding(.bottom, 8)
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
        SettingsSheet(palette: palette, currentFrame: frameStyle, modeName: xcamMode.name,
                      frameStyles: frameStyles, volumeShutter: $volumeShutter, developAnim: $developAnim) { f in
            setFrameStyle(f)
        }
        .presentationDetents([.medium, .large])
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
        luts = files.filter { $0.pathExtension.lowercased() == "cube" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .compactMap { url in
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
            guard let text = try? String(contentsOf: url, encoding: .utf8),
                  CubeLUT.parse(name: url.lastPathComponent, text: text) != nil else { continue }
            let dest = lutDir.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: dest)
            if (try? text.write(to: dest, atomically: true, encoding: .utf8)) != nil {
                imported += 1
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

// MARK: - Settings

struct SettingsSheet: View {
    let palette: HKPalette
    let currentFrame: FrameStyle
    var modeName: String = ""
    let frameStyles: [FrameStyle]
    @Binding var volumeShutter: Bool
    @Binding var developAnim: Bool
    let onSelectFrame: (FrameStyle) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var iconMessage: String? = nil
    @State private var currentIcon: String? = UIApplication.shared.alternateIconName

    private struct IconOption: Identifiable {
        let id: String
        let iconName: String?
        let label: String
        let bg: Color
        let fg: Color
    }
    private var iconOptions: [IconOption] {
        [
            IconOption(id: "default", iconName: nil, label: "四色 X",
                       bg: Color(hk: 0x17181A), fg: Color(hk: 0xF2B705)),
            IconOption(id: "moss", iconName: "AppIcon-Moss", label: "哈苏苔绿",
                       bg: Color(hk: 0x46523F), fg: Color(hk: 0xEFEAD9)),
            IconOption(id: "orange", iconName: "AppIcon-Orange", label: "柯达黄",
                       bg: Color(hk: 0xF2B705), fg: Color(hk: 0x1C1A12)),
            IconOption(id: "noel", iconName: "AppIcon-Noel", label: "法新社蓝",
                       bg: Color(hk: 0x0B2A4A), fg: Color.white),
        ]
    }

    var body: some View {
        ZStack {
            LeatherView(palette: palette).ignoresSafeArea()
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
                    .padding(.top, 20)

                    sectionTitle("相框 FRAME（\(modeName)独立）")
                    ForEach(Array(frameStyles.enumerated()), id: \.offset) { pair in
                        let f = pair.element
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            onSelectFrame(f)
                        } label: {
                            HStack(spacing: 14) {
                                framePreview(f)
                                Text(f.name)
                                    .font(.system(size: 15, weight: currentFrame == f ? .bold : .regular))
                                    .foregroundColor(palette.bodyText)
                                Spacer()
                                if currentFrame == f {
                                    Circle().fill(palette.accent).frame(width: 9, height: 9)
                                }
                            }
                            .padding(.vertical, 7)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Rectangle().fill(palette.hairline).frame(height: 1)
                    }

                    sectionTitle("应用图标 APP ICON")
                    HStack(spacing: 16) {
                        ForEach(iconOptions) { opt in
                            Button { setIcon(opt) } label: {
                                VStack(spacing: 6) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 14).fill(opt.bg)
                                        Text("X").font(.system(size: 30, weight: .bold, design: .serif))
                                            .foregroundColor(opt.fg)
                                        Circle().fill(opt.fg).frame(width: 6, height: 6)
                                            .offset(x: 17, y: -17)
                                    }
                                    .frame(width: 58, height: 58)
                                    .overlay(RoundedRectangle(cornerRadius: 14)
                                        .stroke(currentIcon == opt.iconName ? palette.accent : Color.white.opacity(0.18),
                                                lineWidth: currentIcon == opt.iconName ? 2 : 1))
                                    Text(opt.label).font(.system(size: 11))
                                        .foregroundColor(currentIcon == opt.iconName ? palette.accent : palette.dimText)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 6)
                    if let msg = iconMessage {
                        Text(msg).font(.system(size: 12)).foregroundColor(palette.accent)
                    }

                    sectionTitle("拍摄 CAPTURE")
                    EngravedToggle(title: "音量键快门", isOn: $volumeShutter, palette: palette)
                    EngravedToggle(title: "显影动画", isOn: $developAnim, palette: palette)
                    Text("拍完先出负片，约 3 秒显影成正片；点画面可跳过，不挡快门。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)
                    Text("开启后按任意音量键触发拍摄（系统音量条可能短暂出现）。")
                        .font(.system(size: 11)).foregroundColor(palette.dimText)

                    sectionTitle("老徐实验室 LAB")
                    VStack(alignment: .leading, spacing: 6) {
                        EngravedLabel(text: "D-76 显影流程", size: 11, color: palette.bodyText, tracking: 2)
                        Text("显影 → 停显 → 定影 → 水洗。四套专属算法、材质与滤镜，每模式独立预设；名称与标志仅作主题致敬。")
                            .font(.system(size: 12.5)).foregroundColor(palette.dimText)
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.35)))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.hairline, lineWidth: 1))

                    sectionTitle("关于 ABOUT")
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            EngravedLabel(text: "X CAMERA", size: 12, color: palette.bodyText, tracking: 3)
                            Spacer()
                            Text("1.2.1").font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(palette.accent)
                        }
                        Text("X相机 v1.2.1：柯达 / 徕卡 / 哈苏 / 法新社四机身模式，各自独立预设（内置 LUT、画幅、边框、曝光补偿、颗粒、快门声）。Clean-room 原创实现：界面、机身、边框与图标均为代码自绘，品牌字样仅为文字致敬，不使用商标 logo 图。滤镜与 LUT 在本机处理，照片只存入你的相册。")
                            .font(.system(size: 12.5)).foregroundColor(palette.dimText)
                            .lineSpacing(3)
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.black.opacity(0.35)))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(palette.hairline, lineWidth: 1))
                    Spacer(minLength: 30)
                }
                .padding(.horizontal, 20)
            }
        }
    }

    private func sectionTitle(_ s: String) -> some View {
        HStack(spacing: 10) {
            EngravedLabel(text: s, size: 9, color: palette.accent, tracking: 2.2)
            Rectangle().fill(palette.hairline).frame(height: 1)
        }
        .padding(.top, 18).padding(.bottom, 4)
    }

    private func framePreview(_ f: FrameStyle) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [Color(hk: 0x7A8B99), Color(hk: 0x39434C)],
                                     startPoint: .top, endPoint: .bottom))
            switch f {
            case .kodak:
                VStack(spacing: 0) {
                    ZStack {
                        Rectangle().fill(Color.black).frame(height: 8)
                        HStack(spacing: 4) {
                            ForEach(0..<6, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: 1.5)
                                    .fill(Color(hk: 0xF5EBD2)).frame(width: 5, height: 3.5)
                            }
                        }
                    }
                    Spacer()
                    ZStack {
                        Rectangle().fill(Color.black).frame(height: 11)
                        Text("KODAK").font(.system(size: 6, weight: .heavy))
                            .foregroundColor(Color(hk: 0xFFC72C))
                    }
                }
            case .leica:
                VStack(spacing: 0) {
                    Rectangle().fill(Color.white).frame(height: 5)
                    Spacer()
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.white).frame(height: 11)
                        Circle().fill(Color(hk: 0xE30613)).frame(width: 6, height: 6)
                            .padding(.leading, 4)
                    }
                }
            case .hasselWide:
                VStack(spacing: 0) {
                    Rectangle().fill(Color.white).frame(height: 4)
                    Spacer()
                    ZStack {
                        Rectangle().fill(Color.white).frame(height: 11)
                        Text("XPan 65:24").font(.system(size: 5.5, design: .serif))
                            .foregroundColor(.black)
                    }
                }
            case .afp:
                VStack(spacing: 0) {
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Color.white).frame(height: 11)
                        Text("AFP").font(.system(size: 7, weight: .heavy))
                            .foregroundColor(Color(hk: 0x0057A8))
                            .padding(.leading, 4)
                    }
                    Rectangle().fill(Color(hk: 0x0057A8)).frame(height: 2)
                    Spacer()
                    Rectangle().fill(Color.white).frame(height: 8)
                }
            case .kodakMarkTL, .kodakMarkBL:
                VStack {
                    if f == .kodakMarkTL {
                        HStack {
                            Text("KODAK").font(.system(size: 6, weight: .heavy))
                                .foregroundColor(Color(hk: 0xFFC72C))
                            Spacer()
                        }
                        Spacer()
                    } else {
                        Spacer()
                        HStack {
                            Text("KODAK").font(.system(size: 6, weight: .heavy))
                                .foregroundColor(Color(hk: 0xFFC72C))
                            Spacer()
                        }
                    }
                }
                .padding(4)
            case .none:
                EmptyView()
            case .classic:
                VStack(spacing: 0) {
                    Spacer()
                    Rectangle().fill(Color.white).frame(height: 9)
                }
            case .params:
                VStack(spacing: 0) {
                    Spacer()
                    ZStack {
                        Rectangle().fill(Color.white).frame(height: 11)
                        Text("ISO100 1/125")
                            .font(.system(size: 5.5, design: .monospaced)).foregroundColor(.black)
                    }
                }
            case .luna:
                RoundedRectangle(cornerRadius: 4).stroke(Color(hk: 0xE8E2D2), lineWidth: 3)
            case .noel:
                VStack {
                    HStack {
                        Circle().fill(Color(hk: 0xC8102E)).frame(width: 5, height: 5)
                        Spacer()
                        Circle().fill(Color(hk: 0x2E6B46)).frame(width: 5, height: 5)
                    }
                    Spacer()
                }
                .padding(3)
            }
        }
        .frame(width: 54, height: 40)
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.white.opacity(0.22), lineWidth: 1))
    }

    private func setIcon(_ opt: IconOption) {
        guard UIApplication.shared.supportsAlternateIcons else {
            iconMessage = "此设备不支持切换应用图标。"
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

    private let columns = [GridItem(.flexible(), spacing: 3),
                           GridItem(.flexible(), spacing: 3),
                           GridItem(.flexible(), spacing: 3)]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let asset = selected {
                detailView(asset)
            } else {
                gridView
            }
        }
        .onAppear { loadRecent() }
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
                                ZStack {
                                    Rectangle().fill(Color.white.opacity(0.07))
                                    if let img = thumbs[asset.localIdentifier] {
                                        Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                                    }
                                }
                                .aspectRatio(1, contentMode: .fit)
                                .clipped()
                            }
                            .buttonStyle(.plain)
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
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 23)).foregroundColor(palette.dimText)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 18).padding(.vertical, 14)

            Spacer()
            if let img = largeImage {
                Image(uiImage: img).resizable().aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 10)
            } else {
                ProgressView().tint(palette.accent).scaleEffect(1.4)
            }
            Spacer()

            if !status.isEmpty {
                Text(status).font(.system(size: 12.5)).foregroundColor(palette.accent)
                    .padding(.bottom, 8)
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

// MARK: - 显影动画（负片 → 显影 → 定影 → 正片）

/// 拍完后成片以负片形态出现，显影液自上而下浸润，影像逐渐浮现定影。
/// 四模式色调：柯达暖橙负片 / 徕卡黑白负片 / 哈苏冷青负片 / 法新社电讯蓝负片。
struct DevelopingCard: View {
    let image: UIImage
    let mode: XCamMode
    let progress: Double   // 0...1

    private var tint: Color {
        switch mode {
        case .kodak: return Color(hk: 0xB84A12)
        case .leica: return Color(hk: 0x2B2B2B)
        case .hassel: return Color(hk: 0x1E4A4A)
        case .afp: return Color(hk: 0x123A6B)
        }
    }
    private var title: String {
        switch mode {
        case .kodak: return "D-76 显影"
        case .leica: return "黑白显影"
        case .hassel: return "XPan 显影"
        case .afp: return "电讯显影中"
        }
    }
    private var stage: String {
        switch progress {
        case ..<0.12: return "负片"
        case ..<0.55: return "显影中…"
        case ..<0.88: return "定影…"
        default: return "显影完成"
        }
    }
    /// 显影前沿位置（0 顶 → 1 底），带柔边
    private var front: Double { min(1.15, progress * 1.25) }

    var body: some View {
        VStack(spacing: 0) {
            sprockets
            ZStack {
                // 正片（底层）
                Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
                    .saturation(0.55 + 0.45 * progress)
                    .contrast(0.92 + 0.08 * progress)
                    .blur(radius: (1 - progress) * 2.2)
                // 负片层：反色 + 模式色调，显影前沿扫过处消失
                Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
                    .colorInvert()
                    .saturation(mode == .leica ? 0 : 0.85)
                    .hueRotation(.degrees(mode == .kodak ? -18 : (mode == .afp ? 24 : 8)))
                    .brightness(-0.06)
                    .overlay(tint.opacity(0.34).blendMode(.multiply))
                    .mask(
                        GeometryReader { geo in
                            LinearGradient(
                                stops: [
                                    .init(color: .clear, location: max(0, front - 0.22)),
                                    .init(color: .black, location: min(1, front + 0.05)),
                                ],
                                startPoint: .top, endPoint: .bottom)
                            .frame(width: geo.size.width, height: geo.size.height)
                        }
                    )
                // 显影液光泽带（前沿）
                GeometryReader { geo in
                    LinearGradient(colors: [.clear, Color.white.opacity(0.20), .clear],
                                   startPoint: .top, endPoint: .bottom)
                        .frame(height: 46)
                        .offset(y: geo.size.height * CGFloat(front) - 23)
                        .opacity(progress < 0.92 ? 1 : 0)
                }
                .allowsHitTesting(false)
            }
            .clipped()
            sprockets
            HStack {
                EngravedLabel(text: title, size: 10, color: Color(hk: 0xE8E2D4), tracking: 2.4)
                Spacer()
                Text(stage).font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(Color(hk: 0xE8E2D4))
                Text("\(Int(progress * 100))%")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(paletteAccent)
                    .frame(width: 42, alignment: .trailing)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
        }
        .background(Color(hk: 0x14120E))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.18), lineWidth: 1))
        .shadow(color: .black.opacity(0.65), radius: 22, x: 0, y: 10)
    }

    private var paletteAccent: Color { hkPalette(for: mode).accent }

    private var sprockets: some View {
        HStack(spacing: 7) {
            ForEach(0..<18, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(hk: 0xE8E2D4).opacity(0.85))
                    .frame(width: 9, height: 6)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .clipped()
    }
}
