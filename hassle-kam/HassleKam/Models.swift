import Foundation
import CoreImage
import UIKit

// MARK: - 画幅 / 机身主题 / 拍摄模式 / 相框

enum AspectMode: String, CaseIterable, Identifiable {
    case xpan = "XPAN 65:24"
    case x2d = "4:3"
    case wide = "16:9"
    case film32 = "3:2"
    case square = "1:1"
    var id: String { rawValue }
    var ratio: CGFloat { // width / height
        switch self {
        case .xpan: return 65.0 / 24.0
        case .x2d: return 4.0 / 3.0
        case .wide: return 16.0 / 9.0
        case .film32: return 3.0 / 2.0
        case .square: return 1.0
        }
    }
    /// 持久化键（与 rawValue 解耦，改显示名不丢设置）
    var storageKey: String {
        switch self {
        case .xpan: return "xpan"
        case .x2d: return "x2d"
        case .wide: return "wide"
        case .film32: return "film32"
        case .square: return "square"
        }
    }
    static func fromStorageKey(_ key: String) -> AspectMode? {
        allCases.first { $0.storageKey == key }
    }
}

/// X相机四机身模式：柯达 / 徕卡 / 哈苏 / 法新社，各自独立预设（LUT、画幅、边框、EV、颗粒…）。
enum XCamMode: String, CaseIterable, Identifiable {
    case kodak, leica, hassel, afp
    var id: String { rawValue }

    var name: String {
        switch self {
        case .kodak: return "柯达"
        case .leica: return "徕卡"
        case .hassel: return "哈苏"
        case .afp: return "法新社"
        }
    }
    var englishName: String {
        switch self {
        case .kodak: return "KODAK"
        case .leica: return "LEICA"
        case .hassel: return "HASSELBLAD"
        case .afp: return "AFP"
        }
    }
    var tagline: String {
        switch self {
        case .kodak: return "Portra 400 · 暖调胶片"
        case .leica: return "M9 · 高对比街头"
        case .hassel: return "XPan Chrome · 65:24 宽幅"
        case .afp: return "强红 · 新闻纪实"
        }
    }
    var desc: String {
        switch self {
        case .kodak: return "Portra 400 LUT + 暖调 + 颗粒，手摇过片快门声"
        case .leica: return "Leica M9 LUT + 高对比，清脆快门声"
        case .hassel: return "XPan Chrome LUT + 65:24 宽幅，反光板快门声"
        case .afp: return "AFP 强红 LUT（红留色、其余压灰）+ 新闻白边"
        }
    }
    /// 内置 LUT 键（XCamAssets）与显示名
    var lutKey: String { rawValue }
    var lutName: String {
        switch self {
        case .kodak: return "Portra 400"
        case .leica: return "Leica M9"
        case .hassel: return "XPan Chrome"
        case .afp: return "AFP 强红"
        }
    }
    /// LUT 之后的模式色彩微调 + 暗角（颗粒由独立开关/强度控制，见 ModeSettings）
    var companionPreset: FilmPreset {
        switch self {
        case .kodak:
            return FilmPreset(id: "xcam_kodak", name: "柯达 · Portra 400", saturation: 1.03,
                              contrast: 0.98, brightness: 0.01, temperature: 6900, tint: 5,
                              vibrance: 0.06, vignette: 0.12)
        case .leica:
            return FilmPreset(id: "xcam_leica", name: "徕卡 · M9", saturation: 1.05,
                              contrast: 1.10, temperature: 6350, tint: 3,
                              vibrance: 0.10, vignette: 0.26)
        case .hassel:
            return FilmPreset(id: "xcam_hassel", name: "哈苏 · XPan Chrome", saturation: 1.06,
                              contrast: 1.05, temperature: 6320, tint: 1,
                              vibrance: 0.12, vignette: 0.16)
        case .afp:
            return FilmPreset(id: "xcam_afp", name: "法新社 · 强红", saturation: 1.08,
                              contrast: 1.08, temperature: 6450, tint: 0,
                              vibrance: 0.05, vignette: 0.08)
        }
    }
    var builtinLUT: CubeLUT? { Self.builtinLUTs[rawValue] }
    /// 四条内置 LUT 只解码一次（17 点，预览/成片共用同一份 CIColorCube 数据）
    static let builtinLUTs: [String: CubeLUT] = {
        var dict: [String: CubeLUT] = [:]
        for mode in XCamMode.allCases {
            if let cube = XCamAssets.lutCubeData(key: mode.lutKey) {
                dict[mode.rawValue] = CubeLUT(id: "builtin:\(mode.rawValue)", name: mode.lutName,
                                              size: cube.size, data: cube.data)
            }
        }
        return dict
    }()
    /// 出厂默认（首次进入该模式时写入，之后以用户保存为准）
    var defaultSettings: ModeSettings {
        switch self {
        case .kodak:
            return ModeSettings(lutChoice: "builtin:kodak", presetId: "", lutIntensity: 1.0,
                                aspectKey: AspectMode.film32.storageKey, frameKey: FrameStyle.kodak.storageKey,
                                frameOn: true, evBias: 0, grainOn: true, grainAmount: 0.05,
                                shootModeKey: "normal")
        case .leica:
            return ModeSettings(lutChoice: "builtin:leica", presetId: "", lutIntensity: 1.0,
                                aspectKey: AspectMode.film32.storageKey, frameKey: FrameStyle.leica.storageKey,
                                frameOn: true, evBias: 0, grainOn: true, grainAmount: 0.03,
                                shootModeKey: "normal")
        case .hassel:
            return ModeSettings(lutChoice: "builtin:hassel", presetId: "", lutIntensity: 1.0,
                                aspectKey: AspectMode.xpan.storageKey, frameKey: FrameStyle.hasselWide.storageKey,
                                frameOn: true, evBias: 0, grainOn: false, grainAmount: 0.02,
                                shootModeKey: "normal")
        case .afp:
            return ModeSettings(lutChoice: "builtin:afp", presetId: "", lutIntensity: 1.0,
                                aspectKey: AspectMode.film32.storageKey, frameKey: FrameStyle.afp.storageKey,
                                frameOn: true, evBias: 0, grainOn: false, grainAmount: 0.015,
                                shootModeKey: "fast")
        }
    }
}

/// 每模式独立保存的全部预设（UserDefaults 按模式存 JSON，切模式互不干扰）。
struct ModeSettings: Codable, Equatable {
    /// "builtin:<mode>" / "imported:<file>" / "none"（用胶片预设）
    var lutChoice: String
    var presetId: String
    var lutIntensity: Double
    var aspectKey: String
    var frameKey: String
    var frameOn: Bool
    var evBias: Double
    var grainOn: Bool
    var grainAmount: Double
    var shootModeKey: String

    static func load(for mode: XCamMode) -> ModeSettings {
        let key = "xcam.mode.\(mode.rawValue).settings"
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode(ModeSettings.self, from: data) {
            return decoded
        }
        return mode.defaultSettings
    }
    func save(for mode: XCamMode) {
        let key = "xcam.mode.\(mode.rawValue).settings"
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

enum ShootMode: String, CaseIterable, Identifiable {
    case normal, hq, hqRaw, up, fast, night, live, doubleExp, pano
    var id: String { rawValue }
    var storageKey: String { rawValue }
    static func fromStorageKey(_ key: String) -> ShootMode? { ShootMode(rawValue: key) }

    var name: String {
        switch self {
        case .normal: return "普通"
        case .hq: return "HQ 多帧"
        case .hqRaw: return "HQ RAW"
        case .up: return "UP 超高像素"
        case .fast: return "快速"
        case .night: return "Night ART"
        case .live: return "Live Art"
        case .doubleExp: return "双曝光"
        case .pano: return "XPAN 全景"
        }
    }

    var desc: String {
        switch self {
        case .normal: return "单张高质量拍摄，套用当前滤镜与相框"
        case .hq: return "连拍 4 张平均合成，降低噪点、提升细节"
        case .hqRaw: return "同时保存 Bayer RAW（DNG）与套滤镜 JPEG"
        case .up: return "成片 Lanczos 放大 2 倍输出"
        case .fast: return "速度优先，跳过相框，适合抓拍"
        case .night: return "3 秒视频帧取亮合成，夜景光轨与提亮"
        case .live: return "照片 + 3 秒视频，存为 Live Photo"
        case .doubleExp: return "拍两张 50% 混合成一张"
        case .pano: return "65:24 XPAN 画幅单张高像素"
        }
    }

    var symbol: String {
        switch self {
        case .normal: return "camera"
        case .hq: return "square.stack.3d.up"
        case .hqRaw: return "doc.badge.plus"
        case .up: return "arrow.up.left.and.arrow.down.right"
        case .fast: return "bolt.fill"
        case .night: return "moon.stars.fill"
        case .live: return "livephoto"
        case .doubleExp: return "square.on.square"
        case .pano: return "pano.fill"
        }
    }
}

enum FrameStyle: String, CaseIterable, Identifiable {
    case none, kodak, leica, hasselWide, afp, classic, params, luna, noel
    var id: String { rawValue }
    var name: String {
        switch self {
        case .none: return "无相框"
        case .kodak: return "柯达胶片边"
        case .leica: return "徕卡白框"
        case .hasselWide: return "哈苏宽幅框"
        case .afp: return "法新社新闻边"
        case .classic: return "经典白框"
        case .params: return "参数条"
        case .luna: return "标志款"
        case .noel: return "圣诞限定"
        }
    }
    var storageKey: String { rawValue }
    static func fromStorageKey(_ key: String) -> FrameStyle? {
        allCases.first { $0.storageKey == key }
    }
}

// MARK: - 胶片预设

struct FilmPreset: Identifiable, Equatable {
    let id: String
    let name: String
    var saturation: Double = 1.0
    var contrast: Double = 1.0
    var brightness: Double = 0.0
    var temperature: Double = 6500
    var tint: Double = 0
    var vibrance: Double = 0
    var mono: Bool = false
    var sepia: Double = 0
    var fade: Double = 0
    var grain: Double = 0
    var vignette: Double = 0

    static let all: [FilmPreset] = [
        FilmPreset(id: "hassle_cinema", name: "哈苏电影", saturation: 1.08, contrast: 1.06,
                   temperature: 6300, tint: 2, vibrance: 0.18, fade: 0.02, grain: 0.03, vignette: 0.18),
        FilmPreset(id: "vivid", name: "鲜艳", saturation: 1.32, contrast: 1.10,
                   temperature: 6400, vibrance: 0.40, grain: 0.01, vignette: 0.10),
        FilmPreset(id: "true_color", name: "真实色彩", saturation: 1.02, contrast: 1.0,
                   temperature: 6600, tint: 2, vibrance: 0.08, vignette: 0.05),
        FilmPreset(id: "original", name: "原图"),
        FilmPreset(id: "natural", name: "自然", saturation: 1.03, contrast: 1.02,
                   vibrance: 0.10, vignette: 0.06),
        FilmPreset(id: "portrait", name: "人像", saturation: 0.92, contrast: 0.96, brightness: 0.02,
                   temperature: 6800, vibrance: 0.10, grain: 0.02, vignette: 0.12),
        FilmPreset(id: "landscape", name: "风光", saturation: 1.18, contrast: 1.08,
                   temperature: 6200, vibrance: 0.35, vignette: 0.15),
        FilmPreset(id: "xpan_slide", name: "XPAN 正片", saturation: 1.22, contrast: 1.14,
                   temperature: 6100, vibrance: 0.30, grain: 0.04, vignette: 0.25),
        FilmPreset(id: "golden", name: "黄金时刻", saturation: 1.12, contrast: 1.04,
                   temperature: 5200, tint: 8, vibrance: 0.25, grain: 0.03, vignette: 0.20),
        FilmPreset(id: "bw", name: "黑白", contrast: 1.12, mono: true, grain: 0.05, vignette: 0.25),
        FilmPreset(id: "fuji_film", name: "富士胶片", saturation: 1.10, contrast: 1.02,
                   temperature: 6400, tint: -4, vibrance: 0.20, fade: 0.03, grain: 0.04, vignette: 0.12),
        FilmPreset(id: "leica_m9", name: "徕卡 M9", saturation: 1.06, contrast: 1.12,
                   temperature: 6300, tint: 4, vibrance: 0.12, grain: 0.03, vignette: 0.28),
        FilmPreset(id: "zeiss", name: "蔡司", saturation: 1.08, contrast: 1.08,
                   vibrance: 0.15, grain: 0.01, vignette: 0.08),
        FilmPreset(id: "portra400", name: "Portra 400", saturation: 0.88, contrast: 0.92, brightness: 0.03,
                   temperature: 7000, tint: 6, fade: 0.06, grain: 0.05, vignette: 0.10),
        FilmPreset(id: "ektar100", name: "Ektar 100", saturation: 1.28, contrast: 1.10,
                   temperature: 6300, vibrance: 0.30, grain: 0.02, vignette: 0.12),
        FilmPreset(id: "velvia50", name: "Velvia 50", saturation: 1.38, contrast: 1.16,
                   temperature: 6000, vibrance: 0.45, grain: 0.02, vignette: 0.18),
        FilmPreset(id: "trix400", name: "Tri-X 400", contrast: 1.28, brightness: -0.02,
                   mono: true, grain: 0.09, vignette: 0.30),
        FilmPreset(id: "cinestill800t", name: "CineStill 800T", saturation: 1.05, contrast: 0.98,
                   temperature: 5900, tint: -12, fade: 0.04, grain: 0.06, vignette: 0.20),
        FilmPreset(id: "film", name: "胶片", saturation: 0.92, contrast: 0.95, brightness: 0.01,
                   temperature: 6700, sepia: 0.12, fade: 0.08, grain: 0.07, vignette: 0.22),
    ]
}

// MARK: - .cube LUT

struct CubeLUT: Identifiable, Equatable {
    let id: String // file name
    let name: String
    let size: Int
    let data: Data // Float RGBA for CIColorCube

    static func parse(name: String, text: String) -> CubeLUT? {
        var size = 0
        var values: [Float] = []
        values.reserveCapacity(33 * 33 * 33 * 4)
        for line in text.split(separator: "\n") {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.isEmpty || t.hasPrefix("#") || t.hasPrefix("TITLE") || t.hasPrefix("DOMAIN") { continue }
            if t.hasPrefix("LUT_3D_SIZE") {
                size = Int(t.split(separator: " ").last ?? "") ?? 0
                continue
            }
            if t.hasPrefix("LUT_1D") { continue }
            let parts = t.split(separator: " ").compactMap { Float($0) }
            if parts.count >= 3 {
                values.append(contentsOf: [parts[0], parts[1], parts[2], 1.0])
            }
        }
        guard size > 1, values.count == size * size * size * 4 else { return nil }
        let data = values.withUnsafeBufferPointer { Data(buffer: $0) }
        return CubeLUT(id: name, name: name.replacingOccurrences(of: ".cube", with: ""), size: size, data: data)
    }
}

// MARK: - 图像管线

enum ImagePipeline {
    static let context = CIContext(options: [.useSoftwareRenderer: false])

    /// 套预设（或 LUT）+ 颗粒 + 暗角，再按 intensity（0...1）与原图混合。
    /// 有 LUT 时默认 LUT 替代预设色彩链；postAdjust=true（内置模式 LUT）时在 LUT 后
    /// 再叠模式微调（暖调/对比等）。grain 非 nil 时覆盖预设颗粒量（0 = 关）。
    static func apply(_ image: CIImage, preset: FilmPreset, lut: CubeLUT?, intensity: Double,
                      grain: Double? = nil, postAdjust: Bool = false) -> CIImage {
        let amount = min(max(intensity, 0), 1)
        if amount <= 0 { return image }
        var img = image
        if let lut {
            let f = CIFilter(name: "CIColorCube")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(lut.size, forKey: "inputCubeDimension")
            f.setValue(lut.data, forKey: "inputCubeData")
            img = f.outputImage ?? img
            if postAdjust {
                img = colorChain(img, preset: preset)
            }
        } else {
            img = colorChain(img, preset: preset)
        }
        if preset.vignette > 0 {
            let e = img.extent
            let f = CIFilter(name: "CIVignetteEffect")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(CIVector(x: e.midX, y: e.midY), forKey: "inputCenter")
            f.setValue(max(e.width, e.height) * 0.75, forKey: kCIInputRadiusKey)
            f.setValue(preset.vignette, forKey: kCIInputIntensityKey)
            f.setValue(0.5, forKey: "inputFalloff")
            img = (f.outputImage ?? img).cropped(to: e)
        }
        let grainAmount = grain ?? preset.grain
        if grainAmount > 0 {
            img = addGrain(to: img, amount: grainAmount)
        }
        if amount < 1 {
            img = dissolve(from: image, to: img.cropped(to: image.extent), time: amount)
        }
        return img
    }

    /// 预设色彩链：黑白/色温/饱和对比/鲜艳/棕褐（不含暗角与颗粒）。
    private static func colorChain(_ image: CIImage, preset: FilmPreset) -> CIImage {
        var img = image
            if preset.mono {
                let f = CIFilter(name: "CIPhotoEffectMono")!
                f.setValue(img, forKey: kCIInputImageKey)
                img = f.outputImage ?? img
            }
            if preset.temperature != 6500 || preset.tint != 0 {
                let f = CIFilter(name: "CITemperatureAndTint")!
                f.setValue(img, forKey: kCIInputImageKey)
                f.setValue(CIVector(x: 6500, y: 0), forKey: "inputNeutral")
                f.setValue(CIVector(x: preset.temperature, y: preset.tint), forKey: "inputTargetNeutral")
                img = f.outputImage ?? img
            }
            let controls = CIFilter(name: "CIColorControls")!
            controls.setValue(img, forKey: kCIInputImageKey)
            controls.setValue(preset.saturation, forKey: kCIInputSaturationKey)
            controls.setValue(preset.contrast - preset.fade, forKey: kCIInputContrastKey)
            controls.setValue(preset.brightness + preset.fade * 0.6, forKey: kCIInputBrightnessKey)
            img = controls.outputImage ?? img
            if preset.vibrance != 0 {
                let f = CIFilter(name: "CIVibrance")!
                f.setValue(img, forKey: kCIInputImageKey)
                f.setValue(preset.vibrance, forKey: "inputAmount")
                img = f.outputImage ?? img
            }
            if preset.sepia > 0 {
                let f = CIFilter(name: "CISepiaTone")!
                f.setValue(img, forKey: kCIInputImageKey)
                f.setValue(preset.sepia, forKey: kCIInputIntensityKey)
                img = f.outputImage ?? img
            }
        return img
    }

    private static func addGrain(to image: CIImage, amount: Double) -> CIImage {
        guard let random = CIFilter(name: "CIRandomGenerator")?.outputImage else { return image }
        var noise = random.cropped(to: image.extent)
        let mono = CIFilter(name: "CIColorControls")!
        mono.setValue(noise, forKey: kCIInputImageKey)
        mono.setValue(0.0, forKey: kCIInputSaturationKey)
        noise = mono.outputImage ?? noise
        // alpha = grain * 1，其余通道直通
        let matrix = CIFilter(name: "CIColorMatrix")!
        matrix.setValue(noise, forKey: kCIInputImageKey)
        matrix.setValue(CIVector(x: 1, y: 0, z: 0, w: 0), forKey: "inputRVector")
        matrix.setValue(CIVector(x: 0, y: 1, z: 0, w: 0), forKey: "inputGVector")
        matrix.setValue(CIVector(x: 0, y: 0, z: 1, w: 0), forKey: "inputBVector")
        matrix.setValue(CIVector(x: 0, y: 0, z: 0, w: amount), forKey: "inputAVector")
        noise = matrix.outputImage ?? noise
        let over = CIFilter(name: "CISourceOverCompositing")!
        over.setValue(noise, forKey: kCIInputImageKey)
        over.setValue(image, forKey: "inputBackgroundImage")
        return (over.outputImage ?? image).cropped(to: image.extent)
    }

    /// CIDissolveTransition：time=0 全 from，time=1 全 to。
    private static func dissolve(from: CIImage, to: CIImage, time: Double) -> CIImage {
        let f = CIFilter(name: "CIDissolveTransition")!
        f.setValue(from, forKey: kCIInputImageKey)
        f.setValue(to, forKey: "inputTargetImage")
        f.setValue(time, forKey: "inputTime")
        return (f.outputImage ?? to).cropped(to: from.extent)
    }

    /// 把 image 平移到与 reference 相同原点并裁到 reference 范围。
    private static func aligned(_ image: CIImage, to reference: CIImage) -> CIImage {
        let dx = reference.extent.minX - image.extent.minX
        let dy = reference.extent.minY - image.extent.minY
        let moved = (dx == 0 && dy == 0) ? image
            : image.transformed(by: CGAffineTransform(translationX: dx, y: dy))
        return moved.cropped(to: reference.extent)
    }

    /// 居中裁切到 width/height 比例，结果原点归零。
    static func crop(_ image: CIImage, ratio: CGFloat) -> CIImage {
        let e = image.extent
        guard e.width > 0, e.height > 0, ratio > 0 else { return image }
        var w = e.width, h = e.height
        if w / h > ratio { w = h * ratio } else { h = w / ratio }
        let rect = CGRect(x: e.midX - w / 2, y: e.midY - h / 2, width: w, height: h)
        return image.cropped(to: rect)
            .transformed(by: CGAffineTransform(translationX: -rect.minX, y: -rect.minY))
    }

    /// 多帧平均（渐进 dissolve，避免加法合成钳位）。
    static func average(_ images: [CIImage]) -> CIImage? {
        guard let first = images.first else { return nil }
        var result = first
        for (index, next) in images.dropFirst().enumerated() {
            let alignedNext = aligned(next, to: first)
            result = dissolve(from: result, to: alignedNext, time: 1.0 / Double(index + 2))
        }
        return result
    }

    /// 取亮合成（Night ART 光轨累积）。
    static func lighten(_ base: CIImage, _ overlay: CIImage) -> CIImage {
        let f = CIFilter(name: "CILightenBlendMode")!
        f.setValue(aligned(overlay, to: base), forKey: kCIInputImageKey)
        f.setValue(base, forKey: "inputBackgroundImage")
        return (f.outputImage ?? base).cropped(to: base.extent)
    }

    /// Lanczos 缩放（scale > 1 放大，< 1 缩小）。
    static func upscale(_ image: CIImage, scale: CGFloat) -> CIImage {
        guard scale > 0, scale != 1 else { return image }
        let f = CIFilter(name: "CILanczosScaleTransform")!
        f.setValue(image, forKey: kCIInputImageKey)
        f.setValue(scale, forKey: "inputScale")
        f.setValue(1.0, forKey: "inputAspectRatio")
        return f.outputImage ?? image
    }
}

// MARK: - 相框绘制（全部代码自绘，文字致敬，不使用商标 logo 图）

enum FrameRenderer {
    static func render(photo: UIImage, style: FrameStyle, aspectLabel: String,
                       presetName: String, iso: Float, shutter: Double, focal: String,
                       modeName: String = "") -> UIImage {
        guard style != .none, photo.size.width > 0, photo.size.height > 0 else { return photo }
        let w = photo.size.width
        let shutterText = shutter >= 1 ? String(format: "%.0fs", shutter)
            : (shutter > 0 ? "1/\(Int((1.0 / shutter).rounded()))" : "--")
        let params = "\(presetName)  \(focal)  ISO \(Int(iso))  \(shutterText)"
        let dateFmt = DateFormatter()
        dateFmt.dateFormat = "yyyy-MM-dd"
        let dateText = dateFmt.string(from: Date())

        // border = 左右/顶边宽（afp/kodak 另有顶带），bottom = 底带高
        let border: CGFloat
        let topBand: CGFloat
        let bottom: CGFloat
        let background: UIColor
        switch style {
        case .kodak:
            border = w * 0.030; topBand = w * 0.075; bottom = w * 0.145
            background = UIColor(red: 0.05, green: 0.045, blue: 0.04, alpha: 1)
        case .leica:
            border = w * 0.055; topBand = border; bottom = w * 0.16
            background = .white
        case .hasselWide:
            border = w * 0.035; topBand = border; bottom = w * 0.13
            background = .white
        case .afp:
            border = w * 0.045; topBand = w * 0.115; bottom = w * 0.12
            background = .white
        case .classic, .noel:
            border = w * 0.045; topBand = border; bottom = w * 0.14; background = .white
        case .params:
            border = w * 0.018; topBand = border; bottom = w * 0.11
            background = UIColor(white: 0.05, alpha: 1)
        case .luna:
            border = w * 0.05; topBand = border; bottom = w * 0.17
            background = UIColor(red: 0.07, green: 0.09, blue: 0.08, alpha: 1)
        case .none:
            return photo
        }

        let size = CGSize(width: w + border * 2, height: photo.size.height + topBand + bottom)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            background.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            photo.draw(in: CGRect(x: border, y: topBand, width: w, height: photo.size.height))
            let stripTop = topBand + photo.size.height
            let fontSize = max(20, w * 0.028)
            let ink = UIColor(white: 0.15, alpha: 1)

            func drawCentered(_ text: String, y: CGFloat, font: UIFont, color: UIColor, kern: CGFloat = 0) {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font, .foregroundColor: color, .kern: kern,
                ]
                let textSize = (text as NSString).size(withAttributes: attrs)
                (text as NSString).draw(at: CGPoint(x: (size.width - textSize.width) / 2, y: y),
                                        withAttributes: attrs)
            }
            func drawSides(left: String, right: String, y: CGFloat, font: UIFont,
                           leftColor: UIColor, rightColor: UIColor, inset: CGFloat? = nil) {
                let x0 = inset ?? border
                let leftAttrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: leftColor]
                let rightAttrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: rightColor]
                (left as NSString).draw(at: CGPoint(x: x0, y: y), withAttributes: leftAttrs)
                let rw = (right as NSString).size(withAttributes: rightAttrs).width
                (right as NSString).draw(at: CGPoint(x: size.width - x0 - rw, y: y),
                                         withAttributes: rightAttrs)
            }
            func drawLeft(_ text: String, x: CGFloat, y: CGFloat, font: UIFont, color: UIColor, kern: CGFloat = 0) {
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font, .foregroundColor: color, .kern: kern,
                ]
                (text as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: attrs)
            }

            switch style {
            case .kodak:
                // 胶片齿孔：顶/底黑带各一排奶油色圆角孔
                let holeW = w * 0.032, holeH = w * 0.020, holeGap = w * 0.052
                let cream = UIColor(red: 0.96, green: 0.92, blue: 0.82, alpha: 1)
                cream.setFill()
                var hx = border + holeGap * 0.4
                while hx + holeW <= size.width - border {
                    for hy in [topBand * 0.30, stripTop + bottom * 0.10] {
                        let rect = CGRect(x: hx, y: hy, width: holeW, height: holeH)
                        UIBezierPath(roundedRect: rect, cornerRadius: holeH * 0.32).fill()
                    }
                    hx += holeW + holeGap
                }
                // 黄边线（照片上下各一条柯达黄）
                let yellow = UIColor(red: 1.0, green: 0.78, blue: 0.05, alpha: 1)
                yellow.setFill()
                ctx.fill(CGRect(x: 0, y: topBand - max(3, w * 0.006), width: size.width, height: max(3, w * 0.006)))
                ctx.fill(CGRect(x: 0, y: stripTop, width: size.width, height: max(3, w * 0.006)))
                let titleFont = UIFont.systemFont(ofSize: fontSize * 1.05, weight: .heavy)
                let monoFont = UIFont.monospacedSystemFont(ofSize: fontSize * 0.88, weight: .medium)
                let y = stripTop + bottom * 0.42
                drawSides(left: "KODAK PORTRA 400", right: params, y: y,
                          font: titleFont, leftColor: yellow, rightColor: cream)
                drawSides(left: "▶ 12A   \(aspectLabel)", right: dateText,
                          y: y + fontSize * 1.35, font: monoFont,
                          leftColor: yellow.withAlphaComponent(0.85),
                          rightColor: cream.withAlphaComponent(0.75))
            case .leica:
                // 白框 + 左下红点 + 黑字
                let red = UIColor(red: 0.89, green: 0.02, blue: 0.07, alpha: 1)
                let dotR = fontSize * 0.52
                let dotCenterY = stripTop + bottom * 0.52
                red.setFill()
                ctx.cgContext.fillEllipse(in: CGRect(x: border, y: dotCenterY - dotR,
                                                     width: dotR * 2, height: dotR * 2))
                let titleFont = UIFont.systemFont(ofSize: fontSize * 1.08, weight: .semibold)
                drawLeft("Leica M9", x: border + dotR * 2 + fontSize * 0.45,
                         y: dotCenterY - fontSize * 0.62, font: titleFont, color: ink, kern: fontSize * 0.04)
                let monoFont = UIFont.monospacedSystemFont(ofSize: fontSize * 0.86, weight: .regular)
                let right = "\(aspectLabel)  \(params)"
                let rw = (right as NSString).size(withAttributes: [.font: monoFont]).width
                drawLeft(right, x: size.width - border - rw, y: dotCenterY - fontSize * 0.55,
                         font: monoFont, color: UIColor(white: 0.42, alpha: 1))
            case .hasselWide:
                // 宽幅白框：细黑内线 + 衬线标题 + 参数条
                UIColor(white: 0.12, alpha: 1).setStroke()
                let inner = CGRect(x: border - w * 0.008, y: topBand - w * 0.008,
                                   width: w + w * 0.016, height: photo.size.height + w * 0.016)
                let path = UIBezierPath(rect: inner)
                path.lineWidth = max(1.5, w * 0.0016)
                path.stroke()
                let orange = UIColor(red: 1.0, green: 0.42, blue: 0.0, alpha: 1)
                let dotR = fontSize * 0.30
                let midY = stripTop + bottom * 0.50
                orange.setFill()
                ctx.cgContext.fillEllipse(in: CGRect(x: border, y: midY - dotR,
                                                     width: dotR * 2, height: dotR * 2))
                let serifBase = UIFont.systemFont(ofSize: fontSize * 1.02, weight: .semibold)
                let titleFont = UIFont(descriptor: serifBase.fontDescriptor.withDesign(.serif) ?? serifBase.fontDescriptor,
                                       size: fontSize * 1.02)
                drawLeft("HASSELBLAD  XPan", x: border + dotR * 2 + fontSize * 0.4,
                         y: midY - fontSize * 0.60, font: titleFont, color: ink, kern: fontSize * 0.10)
                let monoFont = UIFont.monospacedSystemFont(ofSize: fontSize * 0.86, weight: .regular)
                let right = "\(aspectLabel)  \(params)"
                let rw = (right as NSString).size(withAttributes: [.font: monoFont]).width
                drawLeft(right, x: size.width - border - rw, y: midY - fontSize * 0.55,
                         font: monoFont, color: UIColor(white: 0.42, alpha: 1))
            case .afp:
                // 新闻白边：顶带蓝字 AFP + 蓝线 + 日期，底带图说式参数
                let blue = UIColor(red: 0.0, green: 0.34, blue: 0.66, alpha: 1)
                let titleFont = UIFont.systemFont(ofSize: fontSize * 1.55, weight: .heavy)
                drawLeft("AFP", x: border, y: topBand * 0.16, font: titleFont, color: blue,
                         kern: fontSize * 0.06)
                let subFont = UIFont.systemFont(ofSize: fontSize * 0.92, weight: .semibold)
                let afpW = ("AFP" as NSString).size(withAttributes: [.font: titleFont]).width
                drawLeft("法新社 · 新闻纪实", x: border + afpW + fontSize * 0.7,
                         y: topBand * 0.16 + fontSize * 0.55, font: subFont, color: ink)
                let monoFont = UIFont.monospacedSystemFont(ofSize: fontSize * 0.88, weight: .regular)
                let dw = (dateText as NSString).size(withAttributes: [.font: monoFont]).width
                drawLeft(dateText, x: size.width - border - dw,
                         y: topBand * 0.16 + fontSize * 0.55, font: monoFont,
                         color: UIColor(white: 0.42, alpha: 1))
                blue.setFill()
                ctx.fill(CGRect(x: border, y: topBand - max(4, w * 0.007),
                                width: w, height: max(4, w * 0.007)))
                let capFont = UIFont.systemFont(ofSize: fontSize * 0.92, weight: .regular)
                drawSides(left: "\(modeName.isEmpty ? "法新社" : modeName) · \(aspectLabel)",
                          right: params, y: stripTop + bottom * 0.34,
                          font: capFont, leftColor: ink,
                          rightColor: UIColor(white: 0.42, alpha: 1))
            case .classic:
                let font = UIFont.systemFont(ofSize: fontSize, weight: .medium)
                let y = stripTop + (bottom - fontSize) / 2.2
                drawSides(left: "X相机 · \(aspectLabel)", right: params, y: y,
                          font: font, leftColor: ink, rightColor: ink)
            case .noel:
                let radius = max(4, w * 0.008)
                let spacing = max(24, w * 0.038)
                let dotY = stripTop + bottom * 0.22
                let red = UIColor(red: 0.78, green: 0.12, blue: 0.14, alpha: 1)
                let green = UIColor(red: 0.10, green: 0.45, blue: 0.22, alpha: 1)
                var x = border + radius
                var index = 0
                while x + radius <= size.width - border {
                    (index % 2 == 0 ? red : green).setFill()
                    ctx.cgContext.fillEllipse(in: CGRect(x: x - radius, y: dotY - radius,
                                                         width: radius * 2, height: radius * 2))
                    x += spacing
                    index += 1
                }
                let font = UIFont.systemFont(ofSize: fontSize, weight: .medium)
                let y = stripTop + bottom * 0.48
                drawSides(left: "X相机 · \(aspectLabel)", right: params, y: y,
                          font: font, leftColor: red, rightColor: ink)
            case .params:
                let font = UIFont.monospacedSystemFont(ofSize: fontSize * 0.92, weight: .medium)
                let orange = UIColor(red: 1.0, green: 0.55, blue: 0.10, alpha: 1)
                let y = stripTop + (bottom - fontSize) / 2.2
                drawSides(left: "X CAMERA", right: params, y: y,
                          font: font, leftColor: orange, rightColor: .white)
                drawCentered(aspectLabel, y: y, font: font, color: UIColor(white: 0.65, alpha: 1))
            case .luna:
                let titleFont = UIFont.systemFont(ofSize: fontSize * 1.35, weight: .semibold)
                drawCentered("X CAMERA", y: stripTop + bottom * 0.16,
                             font: titleFont, color: .white, kern: fontSize * 0.35)
                let subFont = UIFont.systemFont(ofSize: fontSize * 0.8, weight: .regular)
                drawCentered("\(aspectLabel)  ·  \(params)", y: stripTop + bottom * 0.58,
                             font: subFont, color: UIColor(white: 0.7, alpha: 1), kern: fontSize * 0.06)
            case .none:
                break
            }
        }
    }
}
