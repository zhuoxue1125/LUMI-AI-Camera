import Foundation
import CoreImage
import Vision
import Metal
import UIKit

// MARK: - 画幅 / 机身主题 / 拍摄模式 / 相框

enum AspectMode: String, CaseIterable, Identifiable {
    case portrait34 = "3:4"
    case xpan = "XPAN 65:24"
    case x2d = "4:3"
    case wide = "16:9"
    case film32 = "3:2"
    case square = "1:1"
    var id: String { rawValue }
    var ratio: CGFloat { // width / height
        switch self {
        case .portrait34: return 3.0 / 4.0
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
        case .portrait34: return "portrait34"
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

/// zcam五机身皮肤：柯达 / 徕卡 / 哈苏 / 法新社 / 富士，各自独立预设（LUT、画幅、边框、EV、颗粒…）。
enum XCamMode: String, CaseIterable, Identifiable {
    case kodak, leica, hassel, afp, fuji, ricoh, pana
    var id: String { rawValue }

    var name: String {
        switch self {
        case .kodak: return "柯达"
        case .leica: return "徕卡"
        case .hassel: return "哈苏"
        case .afp: return "法新社"
        case .fuji: return "富士"
        case .ricoh: return "理光"
        case .pana: return "松下"
        }
    }
    var englishName: String {
        switch self {
        case .kodak: return "KODAK"
        case .leica: return "LEICA"
        case .hassel: return "HASSELBLAD"
        case .afp: return "AFP"
        case .fuji: return "FUJIFILM"
        case .ricoh: return "RICOH GR"
        case .pana: return "LUMIX"
        }
    }
    var tagline: String {
        switch self {
        case .kodak: return "Portra 400 · 暖调胶片"
        case .leica: return "M9 · 高对比街头"
        case .hassel: return "XPan Chrome · 65:24 宽幅"
        case .afp: return "强红 · 新闻纪实"
        case .fuji: return "经典负片 · 胶片模拟"
        case .ricoh: return "GR 正片 · 街头快拍"
        case .pana: return "V-Log · 电影色彩"
        }
    }
    var desc: String {
        switch self {
        case .kodak: return "Portra 400 LUT + 暖调 + 颗粒，手摇过片快门声"
        case .leica: return "Leica M9 LUT + 高对比，清脆快门声"
        case .hassel: return "XPan Chrome LUT + 65:24 宽幅，反光板快门声"
        case .afp: return "AFP 强红 LUT（红留色、其余压灰）+ 新闻白边"
        case .fuji: return "胶片模拟（经典负片/Velvia/ETERNA 等）+ 红银机身"
        case .ricoh: return "GR 正片/负片/森山黑白 + 快拍对焦刻度，街头一按即走"
        case .pana: return "V-Log 转 709 / LUMIX 自然 / L.Monochrome，菜单式操控"
        }
    }
    /// 内置 LUT 键（XCamAssets）与显示名
    var lutKey: String { rawValue }
    var lutName: String {
        switch self {
        case .kodak: return "Portra 400"
        case .leica: return "Leica M9"
        case .hassel: return "Chrome"
        case .afp: return "AFP 强红"
        case .fuji: return "经典负片"
        case .ricoh: return "GR 正片"
        case .pana: return "V-Log转709"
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
            return FilmPreset(id: "xcam_hassel", name: "哈苏 · Chrome", saturation: 1.06,
                              contrast: 1.05, temperature: 6320, tint: 1,
                              vibrance: 0.12, vignette: 0.16)
        case .afp:
            return FilmPreset(id: "xcam_afp", name: "法新社 · 强红", saturation: 1.08,
                              contrast: 1.08, temperature: 6450, tint: 0,
                              vibrance: 0.05, vignette: 0.08)
        case .fuji:
            // 富士无内置 .cube（分享文件夹未含富士 cube），以胶片模拟参数链为色彩核心：
            // 经典负片取向——青绿阴影、克制饱和、硬调对比。
            return FilmPreset(id: "xcam_fuji", name: "富士 · 经典负片", saturation: 1.04,
                              contrast: 1.09, brightness: -0.01, temperature: 6300, tint: -7,
                              vibrance: 0.10, fade: 0.02, vignette: 0.14)
        case .ricoh:
            return FilmPreset(id: "xcam_ricoh", name: "理光 · GR正片", saturation: 1.28,
                              contrast: 1.18, brightness: -0.02, temperature: 6150, tint: -6,
                              vibrance: 0.30, vignette: 0.22)
        case .pana:
            return FilmPreset(id: "xcam_pana", name: "松下 · V-Log转709", saturation: 1.06,
                              contrast: 1.08, temperature: 6450, tint: 0,
                              vibrance: 0.10, vignette: 0.06)
        }
    }
    var builtinLUT: CubeLUT? { Self.builtinLUTs[rawValue] }
    /// 内置 LUT 只解码一次（富士无 cube，builtinLUT 为 nil，走胶片模拟参数链）（17 点，预览/成片共用同一份 CIColorCube 数据）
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
    /// 该模式系列滤镜清单（命名对齐原版 assets/kodak_luts 系列；
    /// 除四条内置 cube LUT 外，其余为参数预设近似，非原 .bin LUT 数据）。
    var seriesPresets: [FilmPreset] {
        switch self {
        case .kodak:
            return [
                FilmPreset(id: "xcam_k_gold200", name: "Gold 200", saturation: 1.16, contrast: 1.02,
                           temperature: 6900, tint: 8, vibrance: 0.22, grain: 0.05, vignette: 0.14),
                FilmPreset(id: "xcam_k_ektar100", name: "Ektar 100", saturation: 1.30, contrast: 1.10,
                           temperature: 6350, vibrance: 0.30, grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kodachrome64", name: "Kodachrome 64", saturation: 1.22, contrast: 1.16,
                           temperature: 6250, tint: 4, vibrance: 0.18, grain: 0.03, vignette: 0.20),
                FilmPreset(id: "xcam_k_vision250d", name: "Vision3 250D", saturation: 1.02, contrast: 0.98,
                           temperature: 6600, tint: 3, vibrance: 0.10, grain: 0.035, vignette: 0.10),
                FilmPreset(id: "xcam_k_vision500t", name: "Vision3 500T", saturation: 1.00, contrast: 0.95,
                           temperature: 5900, tint: -10, fade: 0.03, grain: 0.06, vignette: 0.18),
                FilmPreset(id: "xcam_k_cinestill50d", name: "CineStill 50D", saturation: 1.06, contrast: 0.98,
                           temperature: 6400, tint: 2, fade: 0.02, grain: 0.03, vignette: 0.12),
                FilmPreset(id: "xcam_k_trix400", name: "Tri-X 400", contrast: 1.28, brightness: -0.02,
                           mono: true, grain: 0.09, vignette: 0.30),
                FilmPreset(id: "xcam_k_aerochrome", name: "Aerochrome", saturation: 1.45, contrast: 1.12,
                           temperature: 7200, tint: 26, vibrance: 0.35, grain: 0.04, vignette: 0.18),
            ]
        case .leica:
            return [
                FilmPreset(id: "xcam_l_classic", name: "徕卡-经典", saturation: 1.06, contrast: 1.12,
                           temperature: 6300, tint: 4, vibrance: 0.12, grain: 0.03, vignette: 0.28),
                FilmPreset(id: "xcam_l_vivid", name: "徕卡-生动", saturation: 1.34, contrast: 1.12,
                           temperature: 6350, vibrance: 0.38, grain: 0.02, vignette: 0.18),
                FilmPreset(id: "xcam_l_bwtrue", name: "徕卡-黑白真彩", contrast: 1.22, mono: true,
                           grain: 0.05, vignette: 0.32),
                FilmPreset(id: "xcam_l_m10r", name: "Leica M10-R", saturation: 1.12, contrast: 1.10,
                           temperature: 6400, vibrance: 0.20, grain: 0.02, vignette: 0.20),
                FilmPreset(id: "xcam_l_q2", name: "Leica Q2", saturation: 1.14, contrast: 1.08,
                           temperature: 6420, vibrance: 0.24, grain: 0.015, vignette: 0.16),
                FilmPreset(id: "xcam_l_cine", name: "Leica Cine", saturation: 0.96, contrast: 1.04,
                           temperature: 6150, tint: -4, fade: 0.04, grain: 0.04, vignette: 0.24),
            ]
        case .hassel:
            return [
                FilmPreset(id: "xcam_h_classic", name: "哈苏经典", saturation: 1.05, contrast: 1.05,
                           temperature: 6320, vibrance: 0.12, grain: 0.02, vignette: 0.16),
                FilmPreset(id: "xcam_h_vivid", name: "哈苏鲜艳", saturation: 1.26, contrast: 1.10,
                           temperature: 6280, vibrance: 0.32, grain: 0.015, vignette: 0.14),
            ]
        case .afp:
            return [
                FilmPreset(id: "xcam_a_gold", name: "法新社-金色闪光", saturation: 1.24, contrast: 1.10,
                           temperature: 7050, tint: 10, vibrance: 0.28, grain: 0.03, vignette: 0.18),
                FilmPreset(id: "xcam_a_crimson", name: "法新社-绯红残阳", saturation: 1.30, contrast: 1.14,
                           temperature: 7150, tint: 16, vibrance: 0.22, grain: 0.04, vignette: 0.24),
                FilmPreset(id: "xcam_a_blackpurple", name: "法新社-黑紫", saturation: 1.10, contrast: 1.18,
                           brightness: -0.03, temperature: 5750, tint: 22, grain: 0.04, vignette: 0.34),
                FilmPreset(id: "xcam_a_red", name: "法新社-强红", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_a_blue_black", name: "法新社-蓝黑", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_a_gray_black", name: "法新社-灰黑", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_a_red_black", name: "法新社-红黑", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_a_yellow_black", name: "法新社-黄黑", grain: 0.02, vignette: 0.12),
            ]
        case .fuji:
            // 富士胶片模拟（参数链近似，非官方模拟数据）
            return [
                FilmPreset(id: "xcam_f_classicneg", name: "经典负片", saturation: 1.04, contrast: 1.09,
                           brightness: -0.01, temperature: 6300, tint: -7, vibrance: 0.10,
                           fade: 0.02, grain: 0.045, vignette: 0.14),
                FilmPreset(id: "xcam_f_classicchrome", name: "经典正片", saturation: 0.88, contrast: 1.06,
                           temperature: 6400, tint: -3, vibrance: 0.04, fade: 0.03,
                           grain: 0.04, vignette: 0.16),
                FilmPreset(id: "xcam_f_velvia", name: "鲜艳 Velvia", saturation: 1.36, contrast: 1.15,
                           temperature: 6050, tint: -2, vibrance: 0.42, grain: 0.02, vignette: 0.16),
                FilmPreset(id: "xcam_f_provia", name: "标准 Provia", saturation: 1.12, contrast: 1.04,
                           temperature: 6450, tint: -3, vibrance: 0.18, grain: 0.03, vignette: 0.10),
                FilmPreset(id: "xcam_f_eterna", name: "ETERNA 电影", saturation: 0.82, contrast: 0.92,
                           brightness: 0.02, temperature: 6350, tint: -5, fade: 0.05,
                           grain: 0.04, vignette: 0.12),
                FilmPreset(id: "xcam_f_acros", name: "ACROS 黑白", contrast: 1.18, mono: true,
                           grain: 0.05, vignette: 0.24),
                FilmPreset(id: "xcam_f_nostalgic", name: "怀旧负片 Nostalgic Neg", saturation: 1.02, contrast: 1.08,
                           brightness: 0.01, temperature: 6950, tint: 9, vibrance: 0.10, fade: 0.04, grain: 0.04, vignette: 0.14),
                FilmPreset(id: "xcam_f_realaace", name: "REALA ACE", saturation: 1.10, contrast: 1.10,
                           temperature: 6400, tint: 2, vibrance: 0.16, grain: 0.025, vignette: 0.10),
                FilmPreset(id: "xcam_f_astia", name: "ASTIA 柔和", saturation: 1.08, contrast: 0.98,
                           brightness: 0.02, temperature: 6650, tint: 5, vibrance: 0.10, grain: 0.02, vignette: 0.08),
                FilmPreset(id: "xcam_f_pronegstd", name: "PRO Neg.Std 人像", saturation: 0.96, contrast: 1.00,
                           brightness: 0.025, temperature: 6700, tint: 5, vibrance: 0.07, grain: 0.025, vignette: 0.08),
                FilmPreset(id: "xcam_f_proneghi", name: "PRO Neg.Hi", saturation: 1.04, contrast: 1.10,
                           temperature: 6550, tint: 4, vibrance: 0.12, grain: 0.03, vignette: 0.10),
                FilmPreset(id: "xcam_f_bleach", name: "ETERNA 漂白", saturation: 0.58, contrast: 1.16,
                           brightness: 0.01, temperature: 6150, tint: -6, fade: 0.05, grain: 0.05, vignette: 0.18),
            ]
        case .ricoh:
            return FilmPreset.all.filter { $0.id.hasPrefix("ricoh_") }
        case .pana:
            return FilmPreset.all.filter { $0.id.hasPrefix("pana_") }
        }
    }

    /// 出厂默认（首次进入该模式时写入，之后以用户保存为准）
    var defaultSettings: ModeSettings {
        switch self {
        case .kodak:
            return ModeSettings(lutChoice: "builtin:kodak", presetId: "", lutIntensity: 1.0,
                                aspectKey: AspectMode.portrait34.storageKey, frameKey: FrameStyle.kodak.storageKey,
                                frameOn: true, evBias: 0, grainOn: true, grainAmount: 0.05,
                                shootModeKey: "normal")
        case .leica:
            return ModeSettings(lutChoice: "builtin:leica", presetId: "", lutIntensity: 1.0,
                                aspectKey: AspectMode.portrait34.storageKey, frameKey: FrameStyle.leica.storageKey,
                                frameOn: true, evBias: 0, grainOn: true, grainAmount: 0.03,
                                shootModeKey: "normal")
        case .hassel:
            return ModeSettings(lutChoice: "builtin:hassel", presetId: "", lutIntensity: 1.0,
                                aspectKey: AspectMode.xpan.storageKey, frameKey: FrameStyle.hasselWide.storageKey,
                                frameOn: true, evBias: 0, grainOn: false, grainAmount: 0.02,
                                shootModeKey: "normal")
        case .afp:
            return ModeSettings(lutChoice: "builtin:afp", presetId: "", lutIntensity: 1.0,
                                aspectKey: AspectMode.portrait34.storageKey, frameKey: FrameStyle.afp.storageKey,
                                frameOn: true, evBias: 0, grainOn: false, grainAmount: 0.015,
                                shootModeKey: "fast")
        case .fuji:
            return ModeSettings(lutChoice: "none", presetId: "xcam_f_classicneg", lutIntensity: 1.0,
                                aspectKey: AspectMode.portrait34.storageKey, frameKey: FrameStyle.fuji.storageKey,
                                frameOn: true, evBias: 0, grainOn: true, grainAmount: 0.045,
                                shootModeKey: "normal")
        case .ricoh:
            return ModeSettings(lutChoice: "none", presetId: "ricoh_gr_positive", lutIntensity: 1.0,
                                aspectKey: AspectMode.portrait34.storageKey, frameKey: FrameStyle.ricoh.storageKey,
                                frameOn: true, evBias: -0.3, grainOn: true, grainAmount: 0.03,
                                shootModeKey: "fast")
        case .pana:
            return ModeSettings(lutChoice: "none", presetId: "pana_vlog709", lutIntensity: 1.0,
                                aspectKey: AspectMode.portrait34.storageKey, frameKey: FrameStyle.pana.storageKey,
                                frameOn: true, evBias: 0, grainOn: false, grainAmount: 0.01,
                                shootModeKey: "normal")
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
    case normal, hq, hqRaw, up, fast, night, live, doubleExp, pano, halfFrame
    var id: String { rawValue }
    var storageKey: String { rawValue }
    static func fromStorageKey(_ key: String) -> ShootMode? { ShootMode(rawValue: key) }

    var name: String {
        switch self {
        case .normal: return "普通"
        case .hq: return "多帧降噪"
        case .hqRaw: return "多帧 RAW"
        case .up: return "超高像素"
        case .fast: return "快速"
        case .night: return "夜景长曝"
        case .live: return "动态照片"
        case .doubleExp: return "双曝光"
        case .pano: return "宽幅全景"
        case .halfFrame: return "半格组"
        }
    }

    var desc: String {
        switch self {
        case .normal: return "单张高质量拍摄，套用当前滤镜与相框"
        case .hq: return "多帧降噪：连拍 4 张平均合成，暗光更干净"
        case .hqRaw: return "同时保存 Bayer RAW（DNG）与套滤镜 JPEG"
        case .up: return "超高像素：成片放大 2 倍输出，适合裁切放大"
        case .fast: return "速度优先，跳过相框，适合抓拍"
        case .night: return "夜景长曝：3 秒帧合成提亮，拍光轨与暗部细节"
        case .live: return "动态照片：照片 + 3 秒视频，存为 Live Photo"
        case .doubleExp: return "拍两张 50% 混合成一张"
        case .pano: return "宽幅全景：65:24 电影宽幅，单张高像素"
        case .halfFrame: return "半格组：拍两张并排印在同一格胶片上"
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
        case .halfFrame: return "rectangle.split.2x1"
        }
    }
}

enum FrameStyle: String, CaseIterable, Identifiable {
    case none, kodak, leica, hasselWide, afp, fuji, ricoh, pana, kodakMarkTL, kodakMarkBL, classic, params, luna, noel
    var id: String { rawValue }
    var name: String {
        switch self {
        case .none: return "无相框"
        case .kodak: return "柯达胶片边"
        case .leica: return "徕卡白框"
        case .hasselWide: return "哈苏宽幅框"
        case .afp: return "法新社新闻边"
        case .fuji: return "富士红银框"
        case .ricoh: return "理光GR黑框"
        case .pana: return "松下LUMIX框"
        case .kodakMarkTL: return "KODAK标志·左上"
        case .kodakMarkBL: return "KODAK标志·左下"
        case .classic: return "经典白框"
        case .params: return "参数条"
        case .luna: return "标志款"
        case .noel: return "圣诞限定"
        }
    }
    var sceneNote: String {
        switch self {
        case .none: return "纯净成片 · 不加边框"
        case .kodak: return "胶片齿孔 · 底字信息行"
        case .leica: return "白框红点 · 街头人文"
        case .hasselWide: return "宽幅白框 · 风光大片"
        case .afp: return "新闻图说 · 纪实现场"
        case .fuji: return "红银刻字 · 胶片模拟"
        case .ricoh: return "黑框绿标 · 街头快拍"
        case .pana: return "石墨青标 · 电影色彩"
        case .kodakMarkTL: return "画面内标志 · 左上"
        case .kodakMarkBL: return "画面内标志 · 左下"
        case .classic: return "简约白框 · 百搭"
        case .params: return "黑底参数 · 器材感"
        case .luna: return "深色标志款 · 居中排版"
        case .noel: return "红绿圆点 · 节日氛围"
        }
    }
    var storageKey: String { rawValue }
    static func fromStorageKey(_ key: String) -> FrameStyle? {
        allCases.first { $0.storageKey == key }
    }
}

// MARK: - 胶片预设

extension FilmPreset {
    /// 滤镜适合场景小字注释（滤镜选择页每行名称下方显示）
    var sceneNote: String { Self.sceneNote(forName: name, id: id) }
    static func sceneNote(forName name: String, id: String = "") -> String {
        let key = (name + " " + id).lowercased()
        func has(_ words: [String]) -> Bool { words.contains { key.contains($0.lowercased()) } }
        if has(["黑白", "acros", "tri-x", "trix", "t-max", "tmax", "mono", "bw"]) { return "街头纪实 · 建筑线条" }
        if has(["portra", "人像", "astia", "pro neg", "proneg"]) { return "人像 · 柔和肤色" }
        if has(["ektar", "velvia", "鲜艳", "风光", "vivid"]) { return "风光 · 蓝天绿植" }
        if has(["cinestill", "500t", "200t", "800t"]) { return "夜景 · 霓虹灯光" }
        if has(["vision", "eterna", "电影", "cine"]) { return "电影感 · 日常叙事" }
        if has(["gold", "ultramax", "黄金", "金色"]) { return "日常 · 暖阳生活" }
        if has(["kodachrome", "经典正片", "正片", "xpan"]) { return "旅行 · 复古色彩" }
        if has(["经典负片", "classicneg"]) { return "街头 · 日常纪实" }
        if has(["青蓝", "硅基", "cyan"]) { return "冷调 · 城市建筑" }
        if has(["绯红", "残阳", "crimson"]) { return "黄昏 · 逆光氛围" }
        if has(["岁月", "漂白", "bleach", "aged", "胶片", "film"]) { return "复古 · 怀旧静物" }
        if has(["aerochrome"]) { return "红外梦境 · 创意实验" }
        if has(["人像", "portrait"]) { return "人像适用 · 白皙明亮通透（iPhone调校）" }
        if has(["iphone"]) { return "iPhone精选 · Apple Log/直出调校" }
        if has(["理光", "ricoh"]) { return "理光GR风格模拟 · 街头随拍" }
        if has(["松下", "lumix", "v-log"]) { return "松下LUMIX风格模拟 · 视频感" }
        if has(["哈苏", "hassel"]) { return "自然肤色 · 通透日常" }
        if has(["徕卡", "leica"]) { return "街头人文 · 高反差" }
        if has(["法新社", "afp"]) { return "新闻纪实 · 现场感" }
        if has(["富士", "fuji", "provia"]) { return "日常 · 清新通透" }
        if has(["原图", "真实", "自然", "pure", "original", "true"]) { return "还原真实 · 后期空间大" }
        if has(["蔡司", "zeiss"]) { return "通透锐利 · 建筑风光" }
        if has(["强红", "墨绿", "redgreen"]) { return "浓烈色彩 · 街头招牌" }
        if has(["灰黑", "蓝黑", "红黑", "黄黑"]) { return "标志性黑 · 双色海报" }
        if has(["黑紫", "purple"]) { return "暗调氛围 · 夜色人像" }
        if has(["橙红", "orange"]) { return "年代感 · 暖调纪实" }
        return "通用 · 日常随拍"
    }

    /// 系列预设对应的真实 bin LUT（原版 assets/kodak_luts，80 条全内嵌）
    var binLUTId: String? {
        let map: [String: String] = [
            "xcam_k_gold200": "gold200", "xcam_k_ektar100": "ektar100",
            "xcam_k_kodachrome64": "kodachrome64", "xcam_k_vision50d": "vision50d",
            "xcam_k_vision250d": "vision250d", "xcam_k_vision500t": "vision500t",
            "xcam_k_vision200t": "vision200t", "xcam_k_cinestill50d": "cinestill50d",
            "xcam_k_trix400": "trix400", "xcam_k_tmax100": "tmax100",
            "xcam_k_ultramax400": "ultramax400", "xcam_k_aerochrome": "aerochrome",
            "xcam_l_classic": "leica_classic", "xcam_l_modern": "leica_modern",
            "xcam_l_vivid": "leica_vivid", "xcam_l_cyan": "leica_cyan",
            "xcam_l_bwtrue": "leica_bw_true", "xcam_l_m": "leica_m",
            "xcam_l_m10r": "leica_m10r", "xcam_l_q2": "leica_q2",
            "xcam_l_cine": "leica_cine", "xcam_l_pure": "leica_pure",
            "xcam_h_classic": "hasselblad_classic", "xcam_h_vivid": "hasselblad_vivid",
            "xcam_a_gold": "afp_gold", "xcam_a_crimson": "afp_crimson",
            "xcam_a_orange": "afp_orange", "xcam_a_aged": "afp_aged",
            "xcam_a_blackpurple": "afp_blackpurple", "xcam_a_silicon": "afp_silicon",
            "xcam_a_redgreen": "afp_redgreen_skin",
            "portra400": "portra400", "ektar100": "ektar100", "trix400": "trix400",
            "xcam_k_aero_ep": "aero_ep",
            "xcam_k_aero_hi": "aero_hi",
            "xcam_k_aero_iv": "aero_iv",
            "xcam_k_aerocolor": "aerocolor",
            "xcam_a_gold_skin": "afp_gold_skin",
            "xcam_a_red": "afp_red",
            "xcam_a_red_skin": "afp_red_skin",
            "xcam_a_blue_black": "blue_black",
            "xcam_k_doublex": "doublex",
            "xcam_k_ektachrome100": "ektachrome100",
            "xcam_k_ektachrome_gx": "ektachrome_gx",
            "xcam_k_ektachrome_r3": "ektachrome_r3",
            "xcam_k_ektachrome_sr": "ektachrome_sr",
            "xcam_k_ektar25": "ektar25",
            "xcam_k_ektar25_paper": "ektar25_paper",
            "xcam_k_ektar_ep": "ektar_ep",
            "xcam_k_elite400": "elite400",
            "xcam_k_gold200_v1": "gold200_v1",
            "xcam_k_gold_bright": "gold_bright",
            "xcam_k_gold_edge": "gold_edge",
            "xcam_a_gray_black": "gray_black",
            "xcam_k_kc38": "kc38",
            "xcam_k_kc39": "kc39",
            "xcam_k_kc55": "kc55",
            "xcam_k_kc64_lut": "kc64_lut",
            "xcam_k_kc64_new": "kc64_new",
            "xcam_k_kc64_r3": "kc64_r3",
            "xcam_k_kodak5213": "kodak5213",
            "xcam_k_kodak5219g": "kodak5219g",
            "xcam_k_kodak5219y": "kodak5219y",
            "xcam_k_kodakprint": "kodakprint",
            "xcam_l_mika_flower": "leica_mika_flower",
            "xcam_l_twosecond_algo": "leica_twosecond_algo",
            "xcam_k_oji_fairytale": "oji_fairytale",
            "xcam_k_oji_light": "oji_light",
            "xcam_k_plusx125": "plusx125",
            "xcam_k_portra400_k": "portra400_k",
            "xcam_k_portra_ep": "portra_ep",
            "xcam_k_portra_pe": "portra_pe",
            "xcam_a_red_black": "red_black",
            "xcam_k_supra100": "supra100",
            "xcam_k_supra100_paper": "supra100_paper",
            "xcam_k_trix_sr": "trix_sr",
            "xcam_k_ultramax_paper": "ultramax_paper",
            "xcam_k_vision200t_p": "vision200t_p",
            "xcam_k_vision200t_v1": "vision200t_v1",
            "xcam_k_vision50d_p": "vision50d_p",
            "xcam_a_yellow_black": "yellow_black",
        ]
        return map[id]
    }
}

struct FilmPreset: Identifiable, Equatable, Codable {
    var id: String
    var name: String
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
        // 大师人像（亚洲肤色风格模拟，参数自研近似）
        FilmPreset(id: "hamada_air", name: "滨田空气感", saturation: 0.82, contrast: 0.88, brightness: 0.06,
                   temperature: 6900, tint: -6, vibrance: 0.05, fade: 0.10, grain: 0.05, vignette: 0.06),
        FilmPreset(id: "rinko_clear", name: "日系清透", saturation: 0.88, contrast: 0.92, brightness: 0.05,
                   temperature: 7000, tint: -4, vibrance: 0.08, fade: 0.07, grain: 0.03, vignette: 0.05),
        FilmPreset(id: "cool_white", name: "冷白通透", saturation: 0.85, contrast: 0.95, brightness: 0.04,
                   temperature: 7400, tint: 3, vibrance: 0.02, fade: 0.03, grain: 0.015, vignette: 0.06),
        FilmPreset(id: "cream_skin", name: "奶油肌", saturation: 0.90, contrast: 0.90, brightness: 0.05,
                   temperature: 6800, tint: 5, vibrance: 0.06, fade: 0.08, grain: 0.02, vignette: 0.10),
        FilmPreset(id: "astia_soft", name: "柔和人像", saturation: 0.94, contrast: 0.93, brightness: 0.03,
                   temperature: 6700, tint: 2, vibrance: 0.10, fade: 0.04, grain: 0.03, vignette: 0.08),
        FilmPreset(id: "hk_retro", name: "港风复古", saturation: 1.18, contrast: 1.08, brightness: -0.01,
                   temperature: 5900, tint: 10, vibrance: 0.22, fade: 0.05, grain: 0.06, vignette: 0.22),
        FilmPreset(id: "lindbergh_bw", name: "大师黑白", saturation: 1.0, contrast: 0.98, brightness: 0.03,
                   mono: true, fade: 0.09, grain: 0.06, vignette: 0.18),
        FilmPreset(id: "leiter_glass", name: "玻璃柔光", saturation: 0.86, contrast: 0.86, brightness: 0.05,
                   temperature: 6600, tint: 4, vibrance: 0.04, fade: 0.12, grain: 0.04, vignette: 0.14),
        FilmPreset(id: "landscape", name: "风光", saturation: 1.18, contrast: 1.08,
                   temperature: 6200, vibrance: 0.35, vignette: 0.15),
        FilmPreset(id: "xpan_slide", name: "正片", saturation: 1.22, contrast: 1.14,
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
        // 理光 GR 风格模拟（参数链近似，非官方数据）
        FilmPreset(id: "ricoh_gr_positive", name: "理光 GR正片", saturation: 1.28, contrast: 1.18,
                   brightness: -0.02, temperature: 6150, tint: -6, vibrance: 0.30, grain: 0.03, vignette: 0.22),
        FilmPreset(id: "ricoh_gr_negative", name: "理光 GR负片", saturation: 0.94, contrast: 0.98,
                   brightness: 0.02, temperature: 6750, tint: 6, vibrance: 0.08, fade: 0.04, grain: 0.045, vignette: 0.14),
        FilmPreset(id: "ricoh_gr_bw", name: "理光 GR黑白", contrast: 1.26, brightness: -0.02,
                   mono: true, grain: 0.06, vignette: 0.30),
        FilmPreset(id: "ricoh_moriyama", name: "理光 森山黑白", contrast: 1.42, brightness: -0.04,
                   mono: true, grain: 0.11, vignette: 0.38),
        // 松下 LUMIX 风格模拟（参数链近似，非官方 V-Log 转换数据）
        FilmPreset(id: "pana_vlog709", name: "松下 V-Log转709", saturation: 1.06, contrast: 1.08,
                   temperature: 6450, vibrance: 0.10, grain: 0.01, vignette: 0.06),
        FilmPreset(id: "pana_natural", name: "松下 LUMIX自然", saturation: 1.02, contrast: 1.00,
                   temperature: 6500, vibrance: 0.06, grain: 0.01, vignette: 0.05),
        FilmPreset(id: "pana_lmono", name: "松下 L.Monochrome黑白", contrast: 1.20,
                   mono: true, grain: 0.05, vignette: 0.24),
        FilmPreset(id: "pana_cine", name: "松下 LUMIX电影", saturation: 0.92, contrast: 1.02,
                   temperature: 6200, tint: -4, vibrance: 0.06, fade: 0.04, grain: 0.04, vignette: 0.20),
        // iPhone 精选（针对 iPhone 直出/Apple Log 灰片调校：强对比还原+肤色保护，参数链近似）
        FilmPreset(id: "iphone_portra400", name: "★ iPhone·Portra 400", saturation: 1.12, contrast: 1.16,
                   temperature: 6750, tint: 6, vibrance: 0.16, fade: 0.02, grain: 0.035, vignette: 0.12),
        FilmPreset(id: "iphone_gold200", name: "★ iPhone·Gold 200", saturation: 1.24, contrast: 1.14,
                   temperature: 6950, tint: 8, vibrance: 0.26, grain: 0.045, vignette: 0.14),
        FilmPreset(id: "iphone_ektar100", name: "★ iPhone·Ektar 100", saturation: 1.34, contrast: 1.18,
                   temperature: 6300, vibrance: 0.34, grain: 0.02, vignette: 0.10),
        FilmPreset(id: "iphone_vision500t", name: "★ iPhone·Vision3 500T", saturation: 1.10, contrast: 1.20,
                   temperature: 5850, tint: -10, vibrance: 0.14, grain: 0.06, vignette: 0.20),
        FilmPreset(id: "iphone_eterna", name: "★ iPhone·富士 ETERNA", saturation: 0.96, contrast: 1.08,
                   brightness: 0.01, temperature: 6350, tint: -5, fade: 0.03, grain: 0.04, vignette: 0.12),
        FilmPreset(id: "iphone_velvia", name: "★ iPhone·Velvia", saturation: 1.42, contrast: 1.22,
                   temperature: 6050, vibrance: 0.44, grain: 0.02, vignette: 0.14),
        FilmPreset(id: "iphone_gr_positive", name: "★ iPhone·理光GR正片", saturation: 1.34, contrast: 1.26,
                   brightness: -0.02, temperature: 6100, tint: -6, vibrance: 0.32, grain: 0.03, vignette: 0.22),
        FilmPreset(id: "iphone_hassel_hncs", name: "★ iPhone·哈苏HNCS", saturation: 1.14, contrast: 1.12,
                   temperature: 6350, vibrance: 0.16, grain: 0.015, vignette: 0.10),
        // 人像代表作（iPhone 调校：皮肤白皙、明亮通透，参数链近似）
        FilmPreset(id: "iphone_portrait_portra160", name: "★ 人像·Portra 160 白皙", saturation: 1.04, contrast: 1.06,
                   brightness: 0.045, temperature: 6850, tint: 7, vibrance: 0.10, fade: 0.02, grain: 0.025, vignette: 0.08),
        FilmPreset(id: "iphone_portrait_pro400h", name: "★ 人像·富士Pro400H 清透", saturation: 0.98, contrast: 1.02,
                   brightness: 0.055, temperature: 6550, tint: -4, vibrance: 0.08, fade: 0.035, grain: 0.03, vignette: 0.07),
        FilmPreset(id: "iphone_portrait_hassel", name: "★ 人像·哈苏人像", saturation: 1.08, contrast: 1.08,
                   brightness: 0.035, temperature: 6650, tint: 4, vibrance: 0.12, grain: 0.015, vignette: 0.09),
        FilmPreset(id: "iphone_portrait_leica", name: "★ 人像·徕卡人像", saturation: 1.10, contrast: 1.12,
                   brightness: 0.03, temperature: 6600, tint: 5, vibrance: 0.14, grain: 0.02, vignette: 0.14),
        FilmPreset(id: "iphone_portrait_clear", name: "★ 人像·日系通透糖水", saturation: 1.12, contrast: 1.04,
                   brightness: 0.065, temperature: 6250, tint: -7, vibrance: 0.18, fade: 0.025, grain: 0.015, vignette: 0.06),
    ]
}

extension FilmPreset {
    /// 按 id 查预设：五模式系列滤镜 + 通用胶片预设（自定义滤镜由 UI 层先查）。
    static func lookup(id: String) -> FilmPreset? {
        for mode in XCamMode.allCases {
            if let hit = mode.seriesPresets.first(where: { $0.id == id }) { return hit }
        }
        return all.first(where: { $0.id == id })
    }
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

    /// .bin LUT：33 点 uint8 RGB 立方体（与原版 kodak_luts 同格式，107811 字节）
    static func parseBin(name: String, data raw: Data) -> CubeLUT? {
        let size = 33
        guard raw.count == size * size * size * 3 else { return nil }
        var floats = [Float](); floats.reserveCapacity(size * size * size * 4)
        var i = 0
        while i < raw.count {
            floats.append(Float(raw[i]) / 255.0)
            floats.append(Float(raw[i + 1]) / 255.0)
            floats.append(Float(raw[i + 2]) / 255.0)
            floats.append(1.0); i += 3
        }
        let data = floats.withUnsafeBufferPointer { Data(buffer: $0) }
        return CubeLUT(id: name, name: name.replacingOccurrences(of: ".bin", with: ""), size: size, data: data)
    }
}

// MARK: - 图像管线

enum ImagePipeline {
    /// Metal 渲染 + 不缓存中间结果（预览逐帧，避免显存膨胀与卡顿）
    static let context: CIContext = {
        if let device = MTLCreateSystemDefaultDevice() {
            return CIContext(mtlDevice: device, options: [.cacheIntermediates: false])
        }
        return CIContext(options: [.useSoftwareRenderer: false, .cacheIntermediates: false])
    }()

    /// 预览轻量链：只套 LUT/色彩链，跳过颗粒（CIRandomGenerator 逐帧最贵）、
    /// 暗角与强度 dissolve；成片仍走完整 apply。强度 <1 时用色彩参数插值近似。
    static func applyPreview(_ image: CIImage, preset: FilmPreset, lut: CubeLUT?,
                             intensity: Double, postAdjust: Bool = false) -> CIImage {
        let amount = min(max(intensity, 0), 1)
        if amount <= 0 { return image }
        var img = image
        if let lut {
            let f = CIFilter(name: "CIColorCube")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(lut.size, forKey: "inputCubeDimension")
            f.setValue(lut.data, forKey: "inputCubeData")
            img = f.outputImage ?? img
            if postAdjust { img = colorChain(img, preset: preset) }
            if amount < 0.999 {
                img = dissolve(from: image, to: img.cropped(to: image.extent), time: amount)
            }
        } else {
            var p = preset
            if amount < 0.999 {
                p.saturation = 1 + (p.saturation - 1) * amount
                p.contrast = 1 + (p.contrast - 1) * amount
                p.brightness *= amount
                p.vibrance *= amount
                p.sepia *= amount
                p.fade *= amount
                p.temperature = 6500 + (p.temperature - 6500) * amount
                p.tint *= amount
                if amount < 0.5 { p.mono = false }
            }
            img = colorChain(img, preset: p)
        }
        return img.cropped(to: image.extent)
    }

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

    /// UP 超分增强：Lanczos 2× + 反锐化 + 细节对比（原版 ncnn sr 模型无法在
    /// 本构建通道转 CoreML 内嵌，此为系统管线近似，不生成新细节）。
    static func superResolve(_ image: CIImage, scale: CGFloat = 2) -> CIImage {
        var img = upscale(image, scale: scale)
        let sharp = CIFilter(name: "CIUnsharpMask")!
        sharp.setValue(img, forKey: kCIInputImageKey)
        sharp.setValue(2.2, forKey: kCIInputRadiusKey)
        sharp.setValue(0.65, forKey: kCIInputIntensityKey)
        img = (sharp.outputImage ?? img).cropped(to: img.extent)
        let controls = CIFilter(name: "CIColorControls")!
        controls.setValue(img, forKey: kCIInputImageKey)
        controls.setValue(1.04, forKey: kCIInputContrastKey)
        controls.setValue(1.02, forKey: kCIInputSaturationKey)
        return (controls.outputImage ?? img).cropped(to: img.extent)
    }

    /// 人像虚化：Vision 人物分割（替代原版 onnx depth/matte 75MB 模型，
    /// 系统神经引擎推理）+ 背景高斯虚化。无人像时原样返回。
    static func portraitBlur(_ image: CIImage, radius: Double = 14) -> CIImage {
        let request = VNGeneratePersonSegmentationRequest()
        request.qualityLevel = .accurate
        request.outputPixelFormat = kCVPixelFormatType_OneComponent8
        let handler = VNImageRequestHandler(ciImage: image, options: [:])
        guard (try? handler.perform([request])) != nil,
              let maskBuffer = request.results?.first?.pixelBuffer else { return image }
        var mask = CIImage(cvPixelBuffer: maskBuffer)
        // mask 缩放到原图尺寸
        let sx = image.extent.width / mask.extent.width
        let sy = image.extent.height / mask.extent.height
        mask = mask.transformed(by: CGAffineTransform(scaleX: sx, y: sy))
        // 羽化边缘
        let feather = CIFilter(name: "CIGaussianBlur")!
        feather.setValue(mask, forKey: kCIInputImageKey)
        feather.setValue(3.0, forKey: kCIInputRadiusKey)
        mask = (feather.outputImage ?? mask).cropped(to: image.extent)
        // 背景虚化
        let blur = CIFilter(name: "CIGaussianBlur")!
        blur.setValue(image, forKey: kCIInputImageKey)
        blur.setValue(radius, forKey: kCIInputRadiusKey)
        let blurred = (blur.outputImage ?? image).cropped(to: image.extent)
        let blend = CIFilter(name: "CIBlendWithMask")!
        blend.setValue(image, forKey: kCIInputImageKey)
        blend.setValue(blurred, forKey: "inputBackgroundImage")
        blend.setValue(mask, forKey: "inputMaskImage")
        return (blend.outputImage ?? image).cropped(to: image.extent)
    }
}

// MARK: - 边框文字自定义（字体 / 自定义文字 / 信息项开关，持久保存）

struct FrameTextSettings: Codable, Equatable {
    /// default / serif / mono / rounded / handwriting
    var fontChoice: String = "default"
    /// 品牌行自定义（空 = 用各边框默认品牌字）
    var brandText: String = ""
    /// 副行自定义（空 = 默认副行/日期位置不叠加）
    var subText: String = ""
    var showAspect: Bool = true
    var showPreset: Bool = true
    var showFocal: Bool = true
    var showISO: Bool = true
    var showShutter: Bool = true
    var showDate: Bool = true
    /// 拍摄者署名（写入 EXIF Artist，边框可显示）
    var photographerName: String = ""
    /// 版权文字（写入 EXIF Copyright，如 © 2026 Zhao）
    var copyrightText: String = ""
    var showPhotographer: Bool = true
    /// 边框显示地点（反向地理编码地名）
    var showLocation: Bool = true
    /// 获取 GPS 并写入照片 EXIF
    var locationEnabled: Bool = true
    /// 水印 Logo 文字标（空=边框默认品牌字；文字自绘近似，不复制商标图）
    var logoChoice: String = ""
    var logoScale: Double = 1.0
    /// 边距 窄/中/宽
    var marginChoice: String = "中"
    /// 玻璃背景模糊 亮/中/暗
    var glassOn: Bool = false
    var glassTone: String = "中"
    /// 偏好 OFF/参数/经纬度/地址/日期/滤镜
    var prefChoice: String = "OFF"
    var showBrandText: Bool = true

    enum CodingKeys: String, CodingKey {
        case fontChoice, brandText, subText, showAspect, showPreset, showFocal
        case showISO, showShutter, showDate, photographerName, copyrightText
        case showPhotographer, showLocation, locationEnabled
        case logoChoice, logoScale, marginChoice, glassOn, glassTone, prefChoice, showBrandText
    }
    init() {}
    init(fontChoice: String) { self.fontChoice = fontChoice }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        fontChoice = try c.decodeIfPresent(String.self, forKey: .fontChoice) ?? "default"
        brandText = try c.decodeIfPresent(String.self, forKey: .brandText) ?? ""
        subText = try c.decodeIfPresent(String.self, forKey: .subText) ?? ""
        showAspect = try c.decodeIfPresent(Bool.self, forKey: .showAspect) ?? true
        showPreset = try c.decodeIfPresent(Bool.self, forKey: .showPreset) ?? true
        showFocal = try c.decodeIfPresent(Bool.self, forKey: .showFocal) ?? true
        showISO = try c.decodeIfPresent(Bool.self, forKey: .showISO) ?? true
        showShutter = try c.decodeIfPresent(Bool.self, forKey: .showShutter) ?? true
        showDate = try c.decodeIfPresent(Bool.self, forKey: .showDate) ?? true
        photographerName = try c.decodeIfPresent(String.self, forKey: .photographerName) ?? ""
        copyrightText = try c.decodeIfPresent(String.self, forKey: .copyrightText) ?? ""
        showPhotographer = try c.decodeIfPresent(Bool.self, forKey: .showPhotographer) ?? true
        showLocation = try c.decodeIfPresent(Bool.self, forKey: .showLocation) ?? true
        locationEnabled = try c.decodeIfPresent(Bool.self, forKey: .locationEnabled) ?? true
        logoChoice = try c.decodeIfPresent(String.self, forKey: .logoChoice) ?? ""
        logoScale = try c.decodeIfPresent(Double.self, forKey: .logoScale) ?? 1.0
        marginChoice = try c.decodeIfPresent(String.self, forKey: .marginChoice) ?? "中"
        glassOn = try c.decodeIfPresent(Bool.self, forKey: .glassOn) ?? false
        glassTone = try c.decodeIfPresent(String.self, forKey: .glassTone) ?? "中"
        prefChoice = try c.decodeIfPresent(String.self, forKey: .prefChoice) ?? "OFF"
        showBrandText = try c.decodeIfPresent(Bool.self, forKey: .showBrandText) ?? true
    }

    static let storageKey = "xcam.frameText"
    static func load() -> FrameTextSettings {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let v = try? JSONDecoder().decode(FrameTextSettings.self, from: data)
        else { return FrameTextSettings() }
        return v
    }
    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
    /// 字体选项（key, 显示名）：系统自带中文字体全覆盖汉字，
    /// 品牌行/副行/地址/参数全部行统一走 uiFont，不再出现第二行回退默认
    static let fontOptions: [(String, String)] = [
        ("default", "默认"), ("serif", "衬线"), ("songti", "宋体"),
        ("kaiti", "楷体"), ("xingkai", "行楷"), ("hannotate", "手札"),
        ("hanzipen", "翩翩"), ("wawati", "娃娃"), ("lingwai", "凌慧"),
        ("baoli", "报隶"), ("yuanti", "圆体"), ("heiti", "黑体"),
        ("fangsong", "仿宋"), ("mono", "等宽"), ("rounded", "圆角"),
        ("handwriting", "手写"),
    ]
    /// 按所选字体生成 UIFont；候选 PostScript 名逐个试，缺失回退衬线
    func uiFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        func named(_ names: [String]) -> UIFont? {
            for n in names { if let f = UIFont(name: n, size: size) { return f } }
            return nil
        }
        switch fontChoice {
        case "serif":
            let base = UIFont.systemFont(ofSize: size, weight: weight)
            return UIFont(descriptor: base.fontDescriptor.withDesign(.serif) ?? base.fontDescriptor, size: size)
        case "songti": return named(["Songti SC", "STSongti-SC-Regular", "STSong"]) ?? uiFontSerif(size: size, weight: weight)
        case "kaiti": return named(["Kaiti SC", "STKaitiSC-Regular", "STKaiti"]) ?? uiFontSerif(size: size, weight: weight)
        case "xingkai": return named(["Xingkai SC", "STXingkaiSC-Regular"]) ?? named(["Kaiti SC"]) ?? uiFontSerif(size: size, weight: weight)
        case "hannotate": return named(["Hannotate SC", "HannotateSC-W5"]) ?? uiFontSerif(size: size, weight: weight)
        case "hanzipen": return named(["HanziPen SC", "HanziPenSC-W3"]) ?? uiFontSerif(size: size, weight: weight)
        case "wawati": return named(["Wawati SC", "DFWaWaSC-W5"]) ?? uiFontSerif(size: size, weight: weight)
        case "lingwai": return named(["LingWai SC", "DFLingWaiSC-W5"]) ?? uiFontSerif(size: size, weight: weight)
        case "baoli": return named(["Baoli SC", "DFBaoLiSC-W5"]) ?? uiFontSerif(size: size, weight: weight)
        case "yuanti": return named(["Yuanti SC", "STYuanti-SC-Regular"]) ?? uiFontSerif(size: size, weight: weight)
        case "heiti": return named(["Heiti SC", "STHeitiSC-Medium", "PingFangSC-Regular"]) ?? UIFont.systemFont(ofSize: size, weight: weight)
        case "fangsong": return named(["STFangsong", "Fangsong SC"]) ?? uiFontSerif(size: size, weight: weight)
        case "mono":
            return UIFont.monospacedSystemFont(ofSize: size, weight: weight)
        case "rounded":
            let base = UIFont.systemFont(ofSize: size, weight: weight)
            return UIFont(descriptor: base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor, size: size)
        case "handwriting":
            // 中文手写优先（旧 Bradley 无汉字，地址行会回退默认——本次修复根因）
            return named(["Hannotate SC", "HanziPen SC", "Xingkai SC",
                          "BradleyHandITCTT-Bold", "SnellRoundhand-Bold"])
                ?? uiFontSerif(size: size, weight: weight)
        default:
            return UIFont.systemFont(ofSize: size, weight: weight)
        }
    }
    private func uiFontSerif(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        return UIFont(descriptor: base.fontDescriptor.withDesign(.serif) ?? base.fontDescriptor, size: size)
    }

    /// 水印 Logo 品牌字近似字形：设计/字重/斜体/宽窄按品牌特征（系统字体近似，非商标字体）
    static func logoUIFont(_ name: String, size: CGFloat) -> UIFont {
        func make(_ weight: UIFont.Weight, _ design: UIFontDescriptor.SystemDesign = .default,
                  italic: Bool = false, condensed: Bool = false, expanded: Bool = false) -> UIFont {
            var desc = UIFont.systemFont(ofSize: size, weight: weight).fontDescriptor
            if let d = desc.withDesign(design) { desc = d }
            var traits = desc.symbolicTraits
            if italic { traits.insert(.traitItalic) }
            if condensed { traits.insert(.traitCondensed) }
            if expanded { traits.insert(.traitExpanded) }
            if let d = desc.withSymbolicTraits(traits) { desc = d }
            return UIFont(descriptor: desc, size: size)
        }
        switch name.uppercased() {
        case "SONY", "ZEISS", "ARRI", "OLYMPUS": return make(.bold, expanded: true)
        case "SIGMA", "RICOH", "FUJIFILM", "AFP": return make(.heavy)
        case "APPLE": return make(.semibold, .rounded)
        case "KODAK": return make(.heavy, .rounded, italic: true)
        case "PANASONIC", "INSTA360", "GOPRO", "NIKON", "LUMIX": return make(.heavy, italic: true)
        case "DJI": return make(.heavy, italic: true, condensed: true)
        case "LEICA": return make(.semibold, .serif)
        case "CANON": return make(.bold, .serif, italic: true)
        case "POLAROID": return UIFont(name: "SnellRoundhand-Bold", size: size * 1.15) ?? make(.bold, .serif, italic: true)
        case "HASSELBLAD": return make(.medium, expanded: true)
        default: return make(.semibold)
        }
    }
    /// 品牌字距（相对字号）
    static func logoKern(_ name: String, size: CGFloat) -> CGFloat {
        switch name.uppercased() {
        case "LEICA", "HASSELBLAD", "SONY": return size * 0.22
        case "ZEISS", "ARRI", "OLYMPUS", "FUJIFILM": return size * 0.12
        case "RICOH", "SIGMA", "AFP": return size * 0.06
        default: return 0
        }
    }
}

// MARK: - 相框绘制（全部代码自绘，文字致敬，不使用商标 logo 图）

enum FrameRenderer {
    static func render(photo: UIImage, style: FrameStyle, aspectLabel: String,
                       presetName: String, iso: Float, shutter: Double, focal: String,
                       modeName: String = "",
                       locationText: String = "",
                       text: FrameTextSettings = FrameTextSettings.load()) -> UIImage {
        guard style != .none, photo.size.width > 0, photo.size.height > 0 else { return photo }
        let w = photo.size.width
        let shutterText = shutter >= 1 ? String(format: "%.0fs", shutter)
            : (shutter > 0 ? "1/\(Int((1.0 / shutter).rounded()))" : "--")
        var paramParts: [String] = []
        if text.showPreset, !presetName.isEmpty { paramParts.append(presetName) }
        if text.showFocal, !focal.isEmpty { paramParts.append(focal) }
        if text.showISO { paramParts.append("ISO \(Int(iso))") }
        if text.showShutter { paramParts.append(shutterText) }
        // 地点 + 拍摄者署名拼到信息行尾（各边框统一生效）
        if text.showLocation, !locationText.isEmpty { paramParts.append(locationText) }
        let photographer = text.photographerName.trimmingCharacters(in: .whitespaces)
        if text.showPhotographer, !photographer.isEmpty {
            paramParts.append("© \(photographer)")
        }
        switch text.prefChoice {
        case "参数": paramParts = paramParts.filter { $0.contains("ISO") || $0.contains("/") || $0.contains("mm") || $0.contains("×") }
        case "地址", "经纬度": paramParts = paramParts.filter { $0 == locationText }
        case "日期": paramParts = []
        case "滤镜": paramParts = paramParts.filter { $0 == presetName }
        default: break
        }
        let params = paramParts.joined(separator: "  ")
        let aspectText = text.showAspect ? aspectLabel : ""
        let brandOverride = text.brandText.trimmingCharacters(in: .whitespaces)
        let subOverride = text.subText.trimmingCharacters(in: .whitespaces)
        func brand(_ fallback: String) -> String {
            if !text.showBrandText { return "" }
            if !brandOverride.isEmpty { return brandOverride }
            return text.logoChoice.isEmpty ? fallback : text.logoChoice
        }
        let dateFmt = DateFormatter()
        dateFmt.dateFormat = "yyyy-MM-dd"
        let dateText = text.showDate ? dateFmt.string(from: Date()) : ""

        // border = 左右/顶边宽（afp/kodak 另有顶带），bottom = 底带高
        var border: CGFloat
        var topBand: CGFloat
        var bottom: CGFloat
        let background: UIColor
        switch style {
        case .kodak:
            border = w * 0.030; topBand = w * 0.075; bottom = w * 0.185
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
        case .fuji:
            border = w * 0.05; topBand = border; bottom = w * 0.15
            background = UIColor(red: 0.96, green: 0.96, blue: 0.97, alpha: 1)
        case .ricoh:
            border = w * 0.040; topBand = border; bottom = w * 0.14
            background = UIColor(white: 0.06, alpha: 1)
        case .pana:
            border = w * 0.040; topBand = border; bottom = w * 0.14
            background = UIColor(red: 0.07, green: 0.13, blue: 0.15, alpha: 1)
        case .kodakMarkTL, .kodakMarkBL:
            border = 0; topBand = 0; bottom = 0; background = .black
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

        let marginScale: CGFloat = text.marginChoice == "窄" ? 0.65 : text.marginChoice == "宽" ? 1.45 : 1.0
        border *= marginScale; topBand *= marginScale; bottom *= marginScale
        // 智能换行预扩高：信息行估算超过一行时底带自动加高，容纳两行排版不重叠
        if bottom > 0 {
            let approxCharW = max(20, w * 0.028) * 0.58
            let infoW = CGFloat(params.count) * approxCharW
            let availW = max(w * 0.55, w - border * 2)
            let estLines = Int(ceil(infoW / availW))
            if estLines > 1 { bottom += w * 0.028 * 1.45 * CGFloat(min(estLines - 1, 2)) }
        }
        let size = CGSize(width: w + border * 2, height: photo.size.height + topBand + bottom)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            if text.glassOn, let ci = CIImage(image: photo),
               let blur = CIFilter(name: "CIGaussianBlur") {
                blur.setValue(ci, forKey: kCIInputImageKey)
                blur.setValue(max(18, w * 0.045), forKey: kCIInputRadiusKey)
                if let out = blur.outputImage?.cropped(to: ci.extent),
                   let cg = CIContext().createCGImage(out, from: ci.extent) {
                    UIImage(cgImage: cg).draw(in: CGRect(origin: .zero, size: size))
                } else { background.setFill(); ctx.fill(CGRect(origin: .zero, size: size)) }
                let toneAlpha: CGFloat = text.glassTone == "亮" ? 0.45 : text.glassTone == "暗" ? 0.45 : 0.22
                (text.glassTone == "暗" ? UIColor.black : UIColor.white)
                    .withAlphaComponent(toneAlpha).setFill()
                ctx.fill(CGRect(origin: .zero, size: size))
            } else {
                background.setFill()
                ctx.fill(CGRect(origin: .zero, size: size))
            }
            photo.draw(in: CGRect(x: border, y: topBand, width: w, height: photo.size.height))
            let stripTop = topBand + photo.size.height
            let fontSize = max(20, w * 0.028) * CGFloat(min(max(text.logoScale, 0.7), 1.5))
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
            /// 按可用宽度逐级缩字号，保证单行放得下
            func fittedFont(_ text: String, base: UIFont, maxWidth: CGFloat) -> UIFont {
                var font = base
                while font.pointSize > base.pointSize * 0.62,
                      (text as NSString).size(withAttributes: [.font: font]).width > maxWidth {
                    font = textFont(size: font.pointSize * 0.92, weight: .medium)
                }
                return font
            }
            func textFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
                text.uiFont(size: size, weight: weight)
            }
            /// 品牌行字体：选了 Logo 用该品牌近似字形，自定义品牌字用所选边框字体
            func brandFont(_ fallback: String, size: CGFloat) -> UIFont {
                if !brandOverride.isEmpty { return text.uiFont(size: size, weight: .heavy) }
                return FrameTextSettings.logoUIFont(text.logoChoice.isEmpty ? fallback : text.logoChoice, size: size)
            }
            /// 把信息分段按宽度贪心换行（地点等长段单独成行也不溢出）
            func wrapParts(_ parts: [String], font: UIFont, maxWidth: CGFloat) -> [String] {
                var lines: [String] = []
                var cur = ""
                for part in parts where !part.isEmpty {
                    let cand = cur.isEmpty ? part : cur + "  " + part
                    if (cand as NSString).size(withAttributes: [.font: font]).width <= maxWidth || cur.isEmpty {
                        cur = cand
                    } else {
                        lines.append(cur); cur = part
                    }
                }
                if !cur.isEmpty { lines.append(cur) }
                return lines.isEmpty ? [""] : lines
            }
            /// 右对齐多行信息（智能换行+缩字号），返回占用的行数
            @discardableResult
            func drawParamsRight(parts: [String], rightEdge: CGFloat, y: CGFloat,
                                 baseSize: CGFloat, color: UIColor, maxWidth: CGFloat) -> Int {
                var font = textFont(size: baseSize, weight: .medium)
                var lines = wrapParts(parts, font: font, maxWidth: maxWidth)
                while lines.count > 2, font.pointSize > baseSize * 0.66 {
                    font = textFont(size: font.pointSize * 0.9, weight: .medium)
                    lines = wrapParts(parts, font: font, maxWidth: maxWidth)
                }
                for (i, line) in lines.enumerated() {
                    let f = fittedFont(line, base: font, maxWidth: maxWidth)
                    let lw = (line as NSString).size(withAttributes: [.font: f]).width
                    (line as NSString).draw(
                        at: CGPoint(x: rightEdge - lw, y: y + CGFloat(i) * baseSize * 1.42),
                        withAttributes: [.font: f, .foregroundColor: color])
                }
                return lines.count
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
                    for hy in [topBand * 0.30, stripTop + bottom * 0.045] {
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
                let titleFont = brandFont("Kodak", size: fontSize * 1.05)
                let monoFont = text.uiFont(size: fontSize * 0.88, weight: .medium)
                let y = stripTop + bottom * 0.30
                let brandStr = brand("KODAK PORTRA 400")
                drawLeft(brandStr, x: border, y: y, font: titleFont, color: yellow)
                let brandW = (brandStr as NSString).size(withAttributes: [.font: titleFont]).width
                let availRight = size.width - border * 2 - brandW - fontSize * 1.2
                let paramsW = (params as NSString).size(
                    withAttributes: [.font: textFont(size: fontSize * 0.88, weight: .medium)]).width
                var nextY = y + fontSize * 1.45
                if paramsW <= availRight {
                    // 放得下：与品牌同行右对齐
                    drawParamsRight(parts: paramParts, rightEdge: size.width - border, y: y + fontSize * 0.12,
                                    baseSize: fontSize * 0.88, color: cream, maxWidth: availRight)
                } else {
                    // 放不下：信息整行换到下一行右对齐（智能换行，不与品牌字重叠）
                    let used = drawParamsRight(parts: paramParts, rightEdge: size.width - border, y: nextY,
                                               baseSize: fontSize * 0.88, color: cream,
                                               maxWidth: size.width - border * 2)
                    nextY += CGFloat(used) * fontSize * 1.42
                }
                drawSides(left: subOverride.isEmpty ? "▶ 12A   \(aspectText)" : subOverride, right: dateText,
                          y: nextY, font: monoFont,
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
                let titleFont = brandFont("Leica", size: fontSize * 1.08)
                drawLeft(brand("Leica M9"), x: border + dotR * 2 + fontSize * 0.45,
                         y: dotCenterY - fontSize * 0.62, font: titleFont, color: ink, kern: fontSize * 0.04)
                if !subOverride.isEmpty {
                    drawLeft(subOverride, x: border + dotR * 2 + fontSize * 0.45,
                             y: dotCenterY + fontSize * 0.55,
                             font: text.uiFont(size: fontSize * 0.78, weight: .regular),
                             color: UIColor(white: 0.45, alpha: 1))
                }
                drawParamsRight(parts: [aspectText] + paramParts, rightEdge: size.width - border,
                                y: dotCenterY - fontSize * 0.55, baseSize: fontSize * 0.86,
                                color: UIColor(white: 0.42, alpha: 1),
                                maxWidth: size.width * 0.58)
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
                let titleFont = brandFont("HASSELBLAD", size: fontSize * 1.02)
                drawLeft(brand("HASSELBLAD"), x: border + dotR * 2 + fontSize * 0.4,
                         y: midY - fontSize * 0.60, font: titleFont, color: ink, kern: fontSize * 0.10)
                drawParamsRight(parts: [aspectText] + paramParts, rightEdge: size.width - border,
                                y: midY - fontSize * 0.55, baseSize: fontSize * 0.86,
                                color: UIColor(white: 0.42, alpha: 1),
                                maxWidth: size.width * 0.56)
            case .afp:
                // 新闻白边：顶带蓝字 AFP + 蓝线 + 日期，底带图说式参数
                let blue = UIColor(red: 0.0, green: 0.34, blue: 0.66, alpha: 1)
                let titleFont = brandFont("AFP", size: fontSize * 1.55)
                drawLeft(brand("AFP"), x: border, y: topBand * 0.16, font: titleFont, color: blue,
                         kern: fontSize * 0.06)
                let subFont = text.uiFont(size: fontSize * 0.92, weight: .semibold)
                let afpW = (brand("AFP") as NSString).size(withAttributes: [.font: titleFont]).width
                drawLeft(subOverride.isEmpty ? "法新社 · 新闻纪实" : subOverride, x: border + afpW + fontSize * 0.7,
                         y: topBand * 0.16 + fontSize * 0.55, font: subFont, color: ink)
                let monoFont = text.uiFont(size: fontSize * 0.88, weight: .regular)
                let dw = (dateText as NSString).size(withAttributes: [.font: monoFont]).width
                drawLeft(dateText, x: size.width - border - dw,
                         y: topBand * 0.16 + fontSize * 0.55, font: monoFont,
                         color: UIColor(white: 0.42, alpha: 1))
                blue.setFill()
                ctx.fill(CGRect(x: border, y: topBand - max(4, w * 0.007),
                                width: w, height: max(4, w * 0.007)))
                let capFont = text.uiFont(size: fontSize * 0.92, weight: .regular)
                let capLeft = subOverride.isEmpty ? "\(modeName.isEmpty ? "法新社" : modeName)\(aspectText.isEmpty ? "" : " · \(aspectText)")" : subOverride
                drawLeft(capLeft, x: border, y: stripTop + bottom * 0.30, font: capFont, color: ink)
                drawParamsRight(parts: paramParts, rightEdge: size.width - border,
                                y: stripTop + bottom * 0.30, baseSize: fontSize * 0.92,
                                color: UIColor(white: 0.42, alpha: 1),
                                maxWidth: size.width * 0.62)
            case .fuji:
                // 红银框：银白底 + 红色 FUJIFILM 刻字 + 参数条
                let red = UIColor(red: 0.85, green: 0.05, blue: 0.10, alpha: 1)
                let silver = UIColor(white: 0.62, alpha: 1)
                red.setFill()
                ctx.fill(CGRect(x: 0, y: stripTop, width: size.width, height: max(3, w * 0.005)))
                let titleFont = brandFont("FUJIFILM", size: fontSize * 1.12)
                let midY = stripTop + bottom * 0.52
                drawLeft(brand("FUJIFILM"), x: border, y: midY - fontSize * 0.62,
                         font: titleFont, color: red, kern: fontSize * 0.10)
                let subFont = text.uiFont(size: fontSize * 0.78, weight: .medium)
                drawLeft(subOverride.isEmpty ? "FILM SIMULATION" : subOverride, x: border, y: midY + fontSize * 0.55,
                         font: subFont, color: silver, kern: fontSize * 0.14)
                let monoFont = text.uiFont(size: fontSize * 0.86, weight: .regular)
                let usedLines = drawParamsRight(parts: [aspectText] + paramParts,
                                                rightEdge: size.width - border,
                                                y: midY - fontSize * 0.55, baseSize: fontSize * 0.86,
                                                color: UIColor(white: 0.38, alpha: 1),
                                                maxWidth: size.width * 0.60)
                drawLeft(dateText, x: size.width - border - (dateText as NSString).size(withAttributes: [.font: monoFont]).width,
                         y: midY - fontSize * 0.55 + CGFloat(usedLines) * fontSize * 1.42,
                         font: monoFont, color: silver)
            case .ricoh:
                let green = UIColor(red: 0.16, green: 0.62, blue: 0.32, alpha: 1)
                let midY = stripTop + bottom * 0.50
                green.setFill()
                ctx.fill(CGRect(x: border, y: midY - fontSize * 0.52, width: fontSize * 1.7, height: fontSize * 1.04))
                drawLeft("GR", x: border + fontSize * 0.32, y: midY - fontSize * 0.42,
                         font: text.uiFont(size: fontSize * 0.95, weight: .heavy), color: .black)
                drawLeft(brand("RICOH"), x: border + fontSize * 2.15, y: midY - fontSize * 0.55,
                         font: brandFont("RICOH", size: fontSize * 1.05), color: .white, kern: fontSize * 0.08)
                drawParamsRight(parts: [aspectText] + paramParts, rightEdge: size.width - border,
                                y: midY - fontSize * 0.45, baseSize: fontSize * 0.86,
                                color: UIColor(white: 0.78, alpha: 1), maxWidth: size.width * 0.54)
            case .pana:
                let cyan = UIColor(red: 0.16, green: 0.78, blue: 0.82, alpha: 1)
                let midY = stripTop + bottom * 0.50
                drawLeft(brand("LUMIX"), x: border, y: midY - fontSize * 0.62,
                         font: brandFont("LUMIX", size: fontSize * 1.12), color: .white, kern: fontSize * 0.10)
                drawLeft(subOverride.isEmpty ? "V-LOG · CINEMA" : subOverride, x: border, y: midY + fontSize * 0.55,
                         font: text.uiFont(size: fontSize * 0.78, weight: .medium), color: cyan, kern: fontSize * 0.12)
                drawParamsRight(parts: [aspectText] + paramParts, rightEdge: size.width - border,
                                y: midY - fontSize * 0.50, baseSize: fontSize * 0.86,
                                color: UIColor(white: 0.82, alpha: 1), maxWidth: size.width * 0.56)
            case .kodakMarkTL, .kodakMarkBL:
                // 无边框，标志直接印于画面内（左上/左下），下方小字参数
                let yellow = UIColor(red: 1.0, green: 0.78, blue: 0.05, alpha: 1)
                let titleFont = brandFont("Kodak", size: fontSize * 1.25)
                let monoFont = text.uiFont(size: fontSize * 0.82, weight: .medium)
                let inset = w * 0.035
                let titleY = style == .kodakMarkTL ? inset : size.height - inset - fontSize * 2.6
                ctx.cgContext.setShadow(offset: CGSize(width: 0, height: 2), blur: 6,
                                        color: UIColor.black.withAlphaComponent(0.65).cgColor)
                drawLeft(brand("KODAK"), x: inset, y: titleY, font: titleFont, color: yellow,
                         kern: fontSize * 0.08)
                let markLines = wrapParts(paramParts, font: monoFont, maxWidth: size.width - inset * 2)
                for (i, line) in markLines.enumerated() {
                    drawLeft(line, x: inset, y: titleY + fontSize * 1.55 + CGFloat(i) * fontSize * 1.3,
                             font: monoFont, color: UIColor.white.withAlphaComponent(0.92))
                }
                ctx.cgContext.setShadow(offset: .zero, blur: 0, color: nil)
            case .classic:
                let font = brandFont("zcam", size: fontSize)
                let y = stripTop + bottom * 0.30
                drawLeft(brand("zcam") + (aspectText.isEmpty ? "" : " · \(aspectText)"),
                         x: border, y: y, font: font, color: ink)
                drawParamsRight(parts: paramParts, rightEdge: size.width - border, y: y,
                                baseSize: fontSize, color: ink, maxWidth: size.width * 0.66)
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
                let font = brandFont("zcam", size: fontSize)
                let y = stripTop + bottom * 0.44
                drawLeft(brand("zcam") + (aspectText.isEmpty ? "" : " · \(aspectText)"),
                         x: border, y: y, font: font, color: red)
                drawParamsRight(parts: paramParts, rightEdge: size.width - border, y: y,
                                baseSize: fontSize, color: ink, maxWidth: size.width * 0.66)
            case .params:
                let font = brandFont("zcam", size: fontSize * 0.92)
                let orange = UIColor(red: 1.0, green: 0.55, blue: 0.10, alpha: 1)
                let y = stripTop + bottom * 0.28
                drawLeft(brand("X CAMERA") + (aspectText.isEmpty ? "" : "  \(aspectText)"),
                         x: border, y: y, font: font, color: orange)
                drawParamsRight(parts: paramParts, rightEdge: size.width - border, y: y,
                                baseSize: fontSize * 0.92, color: .white,
                                maxWidth: size.width * 0.64)
            case .luna:
                let titleFont = brandFont("zcam", size: fontSize * 1.35)
                drawCentered(brand("X CAMERA"), y: stripTop + bottom * 0.16,
                             font: titleFont, color: .white, kern: fontSize * 0.35)
                let subFont = text.uiFont(size: fontSize * 0.8, weight: .regular)
                let lunaParts = subOverride.isEmpty ? [aspectText] + paramParts : [subOverride]
                let lunaLines = wrapParts(lunaParts, font: subFont, maxWidth: size.width - border * 2)
                for (i, line) in lunaLines.enumerated() {
                    drawCentered(line, y: stripTop + bottom * 0.54 + CGFloat(i) * fontSize * 1.35,
                                 font: fittedFont(line, base: subFont, maxWidth: size.width - border * 2),
                                 color: UIColor(white: 0.7, alpha: 1), kern: fontSize * 0.06)
                }
            case .none:
                break
            }
        }
    }
}

import SwiftUI
import UniformTypeIdentifiers
import CoreImage
import Photos
import PhotosUI

// MARK: - 81 波段光谱胶片冲洗模型（本机离线）
// 380–780nm 每 5nm 共 81 个波长：场景光谱 → 胶片三层染料密度（特性曲线）
// → 透射光谱 → 放大机滤色 → 相纸三层感光 → 相纸染料反射光谱 → sRGB。
// 染料吸收/相纸感光均为高斯曲线近似（非厂商实测数据），逐波长积分生成 33³ LUT。
// 模型思路参考开源项目 spektrafilm（andreavolpato/spektrafilm，GPL-3.0）
// 与 SpektraLens/SpektraLab 的光谱胶片模拟方法；本实现为独立近似重写，
// 未复制其代码与测量数据。胶片/相纸名称仅说明所模拟材料，与厂商无隶属关系。

struct FilmStock: Identifiable {
    let id: String; let name: String; let kind: String
    let gamma: Double; let toe: Double; let shoulder: Double
    let dyePeak: (Double, Double, Double)      // C/M/Y 吸收峰 nm
    let dyeWidth: (Double, Double, Double)
    let grain: Double; let halation: Double; let shadowCast: (Double, Double, Double)
    let mono: Bool; let reversal: Bool
    let defaultPaper: String
}

struct PhotoPaper: Identifiable {
    let id: String; let name: String
    let gamma: Double; let sensPeak: (Double, Double, Double); let dmax: Double
}

enum SpectralDarkroom {
    static let films: [FilmStock] = [
        FilmStock(id: "portra400", name: "Portra 400", kind: "彩色负片", gamma: 0.62, toe: 0.18, shoulder: 0.22,
                  dyePeak: (655, 545, 445), dyeWidth: (62, 48, 40), grain: 0.035, halation: 0.25,
                  shadowCast: (0.010, 0.004, -0.006), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "ektar100", name: "Ektar 100", kind: "彩色负片", gamma: 0.72, toe: 0.12, shoulder: 0.16,
                  dyePeak: (660, 540, 440), dyeWidth: (52, 42, 34), grain: 0.018, halation: 0.18,
                  shadowCast: (-0.004, 0.002, 0.010), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "velvia50", name: "Velvia 50", kind: "反转片", gamma: 1.55, toe: 0.08, shoulder: 0.10,
                  dyePeak: (650, 535, 435), dyeWidth: (48, 40, 32), grain: 0.012, halation: 0.12,
                  shadowCast: (-0.008, 0.0, 0.012), mono: false, reversal: true, defaultPaper: "fuji_paper"),
        FilmStock(id: "vision500t", name: "Vision3 500T", kind: "电影卷", gamma: 0.55, toe: 0.24, shoulder: 0.28,
                  dyePeak: (650, 550, 450), dyeWidth: (66, 52, 44), grain: 0.055, halation: 0.55,
                  shadowCast: (-0.006, 0.002, 0.016), mono: false, reversal: false, defaultPaper: "cine_print"),
        FilmStock(id: "classicneg", name: "Classic Negative", kind: "彩色负片", gamma: 0.66, toe: 0.16, shoulder: 0.20,
                  dyePeak: (645, 540, 450), dyeWidth: (58, 46, 42), grain: 0.045, halation: 0.22,
                  shadowCast: (-0.010, 0.006, 0.004), mono: false, reversal: false, defaultPaper: "fuji_paper"),
        FilmStock(id: "trix400", name: "Tri-X 400", kind: "黑白卷", gamma: 0.85, toe: 0.14, shoulder: 0.18,
                  dyePeak: (560, 560, 560), dyeWidth: (150, 150, 150), grain: 0.075, halation: 0.30,
                  shadowCast: (0, 0, 0), mono: true, reversal: false, defaultPaper: "bw_paper"),
        FilmStock(id: "portra160", name: "Portra 160", kind: "彩色负片", gamma: 0.58, toe: 0.20, shoulder: 0.24,
                  dyePeak: (652, 546, 446), dyeWidth: (64, 50, 42), grain: 0.022, halation: 0.20,
                  shadowCast: (0.008, 0.004, -0.004), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "gold200", name: "Gold 200", kind: "彩色负片", gamma: 0.68, toe: 0.15, shoulder: 0.18,
                  dyePeak: (658, 542, 442), dyeWidth: (56, 44, 36), grain: 0.045, halation: 0.28,
                  shadowCast: (0.012, 0.006, -0.010), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "ultramax400", name: "UltraMax 400", kind: "彩色负片", gamma: 0.70, toe: 0.14, shoulder: 0.17,
                  dyePeak: (656, 543, 443), dyeWidth: (54, 43, 35), grain: 0.05, halation: 0.30,
                  shadowCast: (0.006, 0.002, -0.006), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "cinestill800t", name: "CineStill 800T", kind: "电影卷", gamma: 0.57, toe: 0.22, shoulder: 0.26,
                  dyePeak: (650, 550, 450), dyeWidth: (68, 54, 46), grain: 0.065, halation: 0.85,
                  shadowCast: (-0.008, 0.0, 0.020), mono: false, reversal: false, defaultPaper: "cine_print"),
        FilmStock(id: "vision250d", name: "Vision3 250D", kind: "电影卷", gamma: 0.56, toe: 0.23, shoulder: 0.27,
                  dyePeak: (652, 548, 448), dyeWidth: (64, 50, 42), grain: 0.04, halation: 0.40,
                  shadowCast: (-0.004, 0.002, 0.008), mono: false, reversal: false, defaultPaper: "cine_print"),
        FilmStock(id: "kodachrome64", name: "Kodachrome 64", kind: "反转片", gamma: 1.45, toe: 0.09, shoulder: 0.11,
                  dyePeak: (648, 538, 438), dyeWidth: (50, 42, 34), grain: 0.016, halation: 0.10,
                  shadowCast: (0.006, 0.0, -0.006), mono: false, reversal: true, defaultPaper: "fuji_paper"),
        FilmStock(id: "ektachrome100", name: "Ektachrome 100", kind: "反转片", gamma: 1.38, toe: 0.10, shoulder: 0.12,
                  dyePeak: (652, 542, 442), dyeWidth: (52, 44, 36), grain: 0.014, halation: 0.12,
                  shadowCast: (-0.006, 0.0, 0.008), mono: false, reversal: true, defaultPaper: "fuji_paper"),
        FilmStock(id: "provia100f", name: "Provia 100F", kind: "反转片", gamma: 1.32, toe: 0.10, shoulder: 0.13,
                  dyePeak: (646, 540, 446), dyeWidth: (54, 45, 38), grain: 0.015, halation: 0.12,
                  shadowCast: (-0.004, 0.002, 0.006), mono: false, reversal: true, defaultPaper: "fuji_paper"),
        FilmStock(id: "pro400h", name: "Pro 400H", kind: "彩色负片", gamma: 0.56, toe: 0.22, shoulder: 0.26,
                  dyePeak: (644, 542, 452), dyeWidth: (60, 48, 44), grain: 0.03, halation: 0.22,
                  shadowCast: (-0.006, 0.004, 0.002), mono: false, reversal: false, defaultPaper: "fuji_paper"),
        FilmStock(id: "hp5", name: "HP5 Plus 400", kind: "黑白卷", gamma: 0.78, toe: 0.16, shoulder: 0.20,
                  dyePeak: (560, 560, 560), dyeWidth: (150, 150, 150), grain: 0.06, halation: 0.24,
                  shadowCast: (0, 0, 0), mono: true, reversal: false, defaultPaper: "bw_paper"),
        FilmStock(id: "acros100", name: "ACROS 100 II", kind: "黑白卷", gamma: 0.82, toe: 0.12, shoulder: 0.16,
                  dyePeak: (560, 560, 560), dyeWidth: (150, 150, 150), grain: 0.025, halation: 0.16,
                  shadowCast: (0, 0, 0), mono: true, reversal: false, defaultPaper: "bw_paper"),
        FilmStock(id: "delta3200", name: "Delta 3200", kind: "黑白卷", gamma: 0.72, toe: 0.18, shoulder: 0.22,
                  dyePeak: (560, 560, 560), dyeWidth: (150, 150, 150), grain: 0.11, halation: 0.38,
                  shadowCast: (0, 0, 0), mono: true, reversal: false, defaultPaper: "bw_paper"),
        FilmStock(id: "portra800", name: "Portra 800", kind: "彩色负片", gamma: 0.6, toe: 0.2, shoulder: 0.25,
                  dyePeak: (653, 547, 447), dyeWidth: (63, 49, 41), grain: 0.055, halation: 0.24,
                  shadowCast: (0.008, 0.003, -0.005), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "ektar25", name: "Ektar 25", kind: "彩色负片", gamma: 0.74, toe: 0.11, shoulder: 0.15,
                  dyePeak: (661, 539, 439), dyeWidth: (50, 41, 33), grain: 0.012, halation: 0.15,
                  shadowCast: (-0.003, 0.002, 0.009), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "colorplus200", name: "ColorPlus 200", kind: "彩色负片", gamma: 0.69, toe: 0.16, shoulder: 0.19,
                  dyePeak: (657, 543, 443), dyeWidth: (55, 44, 36), grain: 0.05, halation: 0.3,
                  shadowCast: (0.014, 0.007, -0.012), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "proimage100", name: "Pro Image 100", kind: "彩色负片", gamma: 0.64, toe: 0.17, shoulder: 0.2,
                  dyePeak: (654, 544, 444), dyeWidth: (57, 46, 38), grain: 0.032, halation: 0.21,
                  shadowCast: (0.005, 0.003, -0.003), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "superia400", name: "Superia X-TRA 400", kind: "彩色负片", gamma: 0.67, toe: 0.15, shoulder: 0.18,
                  dyePeak: (643, 541, 449), dyeWidth: (56, 45, 40), grain: 0.048, halation: 0.26,
                  shadowCast: (-0.008, 0.008, -0.002), mono: false, reversal: false, defaultPaper: "fuji_paper"),
        FilmStock(id: "c200", name: "Fujicolor C200", kind: "彩色负片", gamma: 0.65, toe: 0.17, shoulder: 0.2,
                  dyePeak: (644, 542, 448), dyeWidth: (58, 46, 41), grain: 0.04, halation: 0.24,
                  shadowCast: (-0.006, 0.007, 0.0), mono: false, reversal: false, defaultPaper: "fuji_paper"),
        FilmStock(id: "industrial100", name: "Industrial 100", kind: "彩色负片", gamma: 0.63, toe: 0.18, shoulder: 0.21,
                  dyePeak: (645, 543, 449), dyeWidth: (59, 47, 42), grain: 0.03, halation: 0.2,
                  shadowCast: (-0.005, 0.006, 0.001), mono: false, reversal: false, defaultPaper: "fuji_paper"),
        FilmStock(id: "velvia100", name: "Velvia 100", kind: "反转片", gamma: 1.5, toe: 0.08, shoulder: 0.11,
                  dyePeak: (649, 536, 436), dyeWidth: (49, 41, 33), grain: 0.014, halation: 0.13,
                  shadowCast: (-0.006, 0.0, 0.01), mono: false, reversal: true, defaultPaper: "fuji_paper"),
        FilmStock(id: "astia100f", name: "Astia 100F", kind: "反转片", gamma: 1.25, toe: 0.11, shoulder: 0.14,
                  dyePeak: (647, 541, 445), dyeWidth: (55, 46, 39), grain: 0.016, halation: 0.12,
                  shadowCast: (-0.002, 0.003, 0.004), mono: false, reversal: true, defaultPaper: "fuji_paper"),
        FilmStock(id: "sensia100", name: "Sensia 100", kind: "反转片", gamma: 1.3, toe: 0.1, shoulder: 0.13,
                  dyePeak: (646, 540, 446), dyeWidth: (54, 45, 38), grain: 0.02, halation: 0.14,
                  shadowCast: (-0.003, 0.002, 0.006), mono: false, reversal: true, defaultPaper: "fuji_paper"),
        FilmStock(id: "kodachrome25", name: "Kodachrome 25", kind: "反转片", gamma: 1.48, toe: 0.09, shoulder: 0.11,
                  dyePeak: (648, 537, 437), dyeWidth: (49, 41, 33), grain: 0.011, halation: 0.09,
                  shadowCast: (0.007, 0.0, -0.007), mono: false, reversal: true, defaultPaper: "fuji_paper"),
        FilmStock(id: "elitechrome", name: "Elite Chrome 100", kind: "反转片", gamma: 1.35, toe: 0.1, shoulder: 0.12,
                  dyePeak: (651, 541, 441), dyeWidth: (53, 44, 37), grain: 0.018, halation: 0.13,
                  shadowCast: (-0.004, 0.001, 0.007), mono: false, reversal: true, defaultPaper: "fuji_paper"),
        FilmStock(id: "vision50d", name: "Vision3 50D", kind: "电影卷", gamma: 0.54, toe: 0.24, shoulder: 0.28,
                  dyePeak: (652, 549, 449), dyeWidth: (65, 51, 43), grain: 0.026, halation: 0.34,
                  shadowCast: (-0.003, 0.002, 0.006), mono: false, reversal: false, defaultPaper: "cine_print"),
        FilmStock(id: "vision200t", name: "Vision3 200T", kind: "电影卷", gamma: 0.55, toe: 0.23, shoulder: 0.27,
                  dyePeak: (650, 550, 450), dyeWidth: (66, 52, 44), grain: 0.042, halation: 0.48,
                  shadowCast: (-0.005, 0.002, 0.014), mono: false, reversal: false, defaultPaper: "cine_print"),
        FilmStock(id: "eterna500t", name: "Eterna 500T", kind: "电影卷", gamma: 0.53, toe: 0.25, shoulder: 0.29,
                  dyePeak: (646, 548, 452), dyeWidth: (64, 51, 45), grain: 0.058, halation: 0.42,
                  shadowCast: (-0.007, 0.004, 0.012), mono: false, reversal: false, defaultPaper: "cine_print"),
        FilmStock(id: "doublex", name: "Double-X 5222", kind: "黑白卷", gamma: 0.8, toe: 0.15, shoulder: 0.19,
                  dyePeak: (560, 560, 560), dyeWidth: (150, 150, 150), grain: 0.065, halation: 0.28,
                  shadowCast: (0, 0, 0), mono: true, reversal: false, defaultPaper: "bw_paper"),
        FilmStock(id: "tmax100", name: "T-Max 100", kind: "黑白卷", gamma: 0.84, toe: 0.12, shoulder: 0.16,
                  dyePeak: (560, 560, 560), dyeWidth: (150, 150, 150), grain: 0.02, halation: 0.15,
                  shadowCast: (0, 0, 0), mono: true, reversal: false, defaultPaper: "bw_paper"),
        FilmStock(id: "tmax400", name: "T-Max 400", kind: "黑白卷", gamma: 0.82, toe: 0.13, shoulder: 0.17,
                  dyePeak: (560, 560, 560), dyeWidth: (150, 150, 150), grain: 0.04, halation: 0.2,
                  shadowCast: (0, 0, 0), mono: true, reversal: false, defaultPaper: "bw_paper"),
        FilmStock(id: "fp4", name: "FP4 Plus 125", kind: "黑白卷", gamma: 0.8, toe: 0.14, shoulder: 0.18,
                  dyePeak: (560, 560, 560), dyeWidth: (150, 150, 150), grain: 0.03, halation: 0.18,
                  shadowCast: (0, 0, 0), mono: true, reversal: false, defaultPaper: "bw_paper"),
        FilmStock(id: "brand_leica", name: "徕卡德味", kind: "品牌风格", gamma: 0.78, toe: 0.10, shoulder: 0.14,
                  dyePeak: (652, 540, 442), dyeWidth: (54, 44, 36), grain: 0.028, halation: 0.16,
                  shadowCast: (-0.006, 0.0, 0.010), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "brand_hassel", name: "哈苏 HNCS", kind: "品牌风格", gamma: 0.60, toe: 0.19, shoulder: 0.24,
                  dyePeak: (650, 545, 448), dyeWidth: (60, 48, 42), grain: 0.012, halation: 0.10,
                  shadowCast: (0.0, 0.002, 0.004), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "brand_fuji_cn", name: "富士经典负片", kind: "品牌风格", gamma: 0.68, toe: 0.15, shoulder: 0.18,
                  dyePeak: (643, 538, 450), dyeWidth: (57, 46, 42), grain: 0.04, halation: 0.20,
                  shadowCast: (-0.010, 0.008, 0.002), mono: false, reversal: false, defaultPaper: "fuji_paper"),
        FilmStock(id: "brand_ricoh_gr", name: "理光 GR 正片", kind: "品牌风格", gamma: 0.80, toe: 0.09, shoulder: 0.13,
                  dyePeak: (654, 542, 440), dyeWidth: (52, 42, 34), grain: 0.035, halation: 0.14,
                  shadowCast: (-0.008, 0.002, 0.012), mono: false, reversal: false, defaultPaper: "fuji_paper"),
        FilmStock(id: "brand_pana", name: "松下 LUMIX 自然", kind: "品牌风格", gamma: 0.62, toe: 0.17, shoulder: 0.22,
                  dyePeak: (648, 544, 446), dyeWidth: (59, 47, 40), grain: 0.015, halation: 0.12,
                  shadowCast: (0.0, 0.004, 0.006), mono: false, reversal: false, defaultPaper: "kodak_paper"),
        FilmStock(id: "brand_afp", name: "法新社新闻红", kind: "品牌风格", gamma: 0.84, toe: 0.08, shoulder: 0.12,
                  dyePeak: (660, 536, 438), dyeWidth: (50, 40, 32), grain: 0.045, halation: 0.22,
                  shadowCast: (0.008, -0.002, -0.004), mono: false, reversal: false, defaultPaper: "kodak_paper"),
    ]
    static let papers: [PhotoPaper] = [
        PhotoPaper(id: "kodak_paper", name: "柯达相纸", gamma: 1.85, sensPeak: (650, 545, 450), dmax: 2.25),
        PhotoPaper(id: "fuji_paper", name: "富士相纸", gamma: 1.95, sensPeak: (645, 540, 445), dmax: 2.35),
        PhotoPaper(id: "cine_print", name: "电影印片", gamma: 1.65, sensPeak: (655, 550, 455), dmax: 2.55),
        PhotoPaper(id: "bw_paper", name: "黑白相纸", gamma: 1.75, sensPeak: (560, 560, 560), dmax: 2.10),
        PhotoPaper(id: "pearl_paper", name: "珍珠面相纸", gamma: 1.80, sensPeak: (648, 543, 448), dmax: 2.18),
        PhotoPaper(id: "matte_paper", name: "哑光美术纸", gamma: 1.55, sensPeak: (646, 544, 450), dmax: 1.95),
        PhotoPaper(id: "glossy_paper", name: "高光相纸", gamma: 2.05, sensPeak: (649, 544, 449), dmax: 2.45),
        PhotoPaper(id: "baryta_paper", name: "钡基纸", gamma: 1.90, sensPeak: (558, 558, 558), dmax: 2.30),
        PhotoPaper(id: "cotton_paper", name: "棉浆艺术纸", gamma: 1.45, sensPeak: (647, 545, 451), dmax: 1.85),
    ]

    private static func gauss(_ x: Double, _ mu: Double, _ sigma: Double) -> Double {
        let d = (x - mu) / sigma; return exp(-0.5 * d * d)
    }
    private static func sigmoid(_ x: Double) -> Double { 1 / (1 + exp(-x)) }
    /// 胶片特性曲线：log 曝光 → 染料密度。负片密度随曝光上升（趾/肩由
    /// sigmoid 两端自然形成）；反转片相反。旧版曲线密度几乎不随曝光变化，
    /// 成品黑位抬到 0.29、白位压到 0.53，整体灰蒙蒙——v1.4.6 重写。
    private static func filmDensity(logE: Double, film: FilmStock) -> Double {
        if film.reversal {
            return 0.05 + 2.0 * (1 - sigmoid((logE + 0.80) * (2.2 + film.gamma)))
        }
        let slope = 0.85 + film.gamma * 0.75
        return 0.12 + 1.85 * sigmoid((logE + 0.62 + film.toe * 0.4) * slope)
    }
    /// 相纸特性曲线：放大机曝光 → 相纸密度（陡峭段压实黑位）。
    private static func paperDensity(logE: Double, paper: PhotoPaper, contrast: Double) -> Double {
        paper.dmax * sigmoid((logE + 0.55) * (1.6 + paper.gamma * contrast))
    }

    /// 生成 33³ LUT（CIColorCube 数据）。滤色 c/m/y: -50…50，曝光 EV，反差 0.7…1.4
    static func makeLUT(film: FilmStock, paper: PhotoPaper,
                        cyan: Double, magenta: Double, yellow: Double,
                        exposure: Double, contrast: Double) -> Data {
        let size = 33
        // 81 波长预计算：光源(D65 近似)、染料吸收、相纸感光、RGB 基
        var wl: [Double] = []; for i in 0..<81 { wl.append(380 + Double(i) * 5) }
        let illum = wl.map { 0.55 + 0.65 * gauss($0, 560, 190) }
        let dyeAbs: [[Double]] = [film.dyePeak.0, film.dyePeak.1, film.dyePeak.2].enumerated().map { idx, peak in
            let w = [film.dyeWidth.0, film.dyeWidth.1, film.dyeWidth.2][idx]
            return wl.map { gauss($0, peak, w) + 0.18 * gauss($0, peak - 90, w * 0.8) }
        }
        let paperSens: [[Double]] = [paper.sensPeak.0, paper.sensPeak.1, paper.sensPeak.2].map { peak in
            wl.map { gauss($0, peak, 46) }
        }
        // 场景 RGB 基光谱（R/G/B 通道反射）
        let basis: [[Double]] = [(620.0, 58.0), (535.0, 46.0), (455.0, 40.0)].map { mu, sg in
            wl.map { gauss($0, mu, sg) }
        }
        let filterGain = [pow(10, -cyan / 60), pow(10, -magenta / 60), pow(10, -yellow / 60)] // C/M/Y 滤色片吸收 R/G/B
        // 单点光谱计算：场景 RGB → 胶片密度 → 逐波长透射 → 相纸反射（sRGB 编码）
        func spectralPoint(_ rgb: [Double]) -> [Double] {
            let lin = rgb.map { pow($0, 2.2) }
            var density = [0.0, 0.0, 0.0]
            for layer in 0..<3 {
                density[layer] = filmDensity(logE: log10(max(lin[layer], 1e-5)), film: film)
            }
            if film.mono { let m = density.reduce(0, +) / 3; density = [m, m, m] }
            var paperE = [0.0, 0.0, 0.0]; var norm = [0.0, 0.0, 0.0]
            for i in 0..<81 {
                var absorb = 0.0
                for layer in 0..<3 { absorb += density[layer] * dyeAbs[layer][i] }
                let trans = pow(10, -absorb)
                let fAbs = filterGain[0] * basis[0][i] + filterGain[1] * basis[1][i] + filterGain[2] * basis[2][i]
                let fTrans = min(1.6, max(0.15, fAbs / max(0.001, basis[0][i] + basis[1][i] + basis[2][i])))
                let light = illum[i] * trans * fTrans * pow(2, exposure)
                for layer in 0..<3 {
                    paperE[layer] += light * paperSens[layer][i]
                    norm[layer] += illum[i] * paperSens[layer][i]
                }
            }
            var out = [0.0, 0.0, 0.0]
            for layer in 0..<3 {
                let e = max(paperE[layer] / max(norm[layer], 1e-6), 1e-5)
                if film.reversal {
                    // 反转片直印：透射光谱本身即影像
                    out[layer] = min(1.0, e * 1.15)
                } else {
                    let d = paperDensity(logE: log10(e), paper: paper, contrast: contrast)
                    out[layer] = pow(10, -d)
                }
            }
            if film.mono { let m = out.reduce(0, +) / 3; out = [m, m, m] }
            let shadowW = pow(1 - min(1, (out[0] + out[1] + out[2]) / 3), 2)
            out[0] += film.shadowCast.0 * shadowW
            out[1] += film.shadowCast.1 * shadowW
            out[2] += film.shadowCast.2 * shadowW
            return out.map { min(1, max(0, pow(max($0, 0), 1 / 2.2))) }
        }
        // 黑/白角点校准：半归一化拉开动态范围（黑位压实、白位提亮），
        // 白平衡按白角点通道比校正，避免中间调偏绿。
        let blackPt = spectralPoint([0, 0, 0])
        let whitePt = spectralPoint([1, 1, 1])
        let whiteAvg = whitePt.reduce(0, +) / 3
        var floats = [Float](); floats.reserveCapacity(size * size * size * 4)
        for bi in 0..<size { for gi in 0..<size { for ri in 0..<size {
            let rgb = [Double(ri), Double(gi), Double(bi)].map { $0 / Double(size - 1) }
            let raw = spectralPoint(rgb)
            var out = [0.0, 0.0, 0.0]
            for layer in 0..<3 {
                let denom = (whitePt[layer] - blackPt[layer]) == 0 ? 1 : (whitePt[layer] - blackPt[layer])
                var t = min(1, max(0, (raw[layer] - blackPt[layer]) / denom))
                t = t * t * (3 - 2 * t) * 0.35 + t * 0.65   // 温和 S 曲线
                var v = raw[layer] * 0.35 + (0.015 + 0.97 * t) * 0.65
                if whitePt[layer] > 0.01 {
                    v *= pow(whiteAvg / whitePt[layer], 0.7)
                }
                out[layer] = v
            }
            let mean = out.reduce(0, +) / 3
            for layer in 0..<3 {
                out[layer] = min(1, max(0, mean + (out[layer] - mean) * 1.06))
            }
            if film.mono { let m = out.reduce(0, +) / 3; out = [m, m, m] }
            for c in out { floats.append(Float(c)) }
            floats.append(1)
        } } }
        return floats.withUnsafeBufferPointer { Data(buffer: $0) }
    }

    private static var cache: [String: Data] = [:]
    static func lutData(film: FilmStock, paper: PhotoPaper, cyan: Double, magenta: Double,
                        yellow: Double, exposure: Double, contrast: Double) -> Data {
        let key = "\(film.id)|\(paper.id)|\(Int(cyan))|\(Int(magenta))|\(Int(yellow))|\(Int(exposure * 10))|\(Int(contrast * 20))"
        if let d = cache[key] { return d }
        let d = makeLUT(film: film, paper: paper, cyan: cyan, magenta: magenta,
                        yellow: yellow, exposure: exposure, contrast: contrast)
        if cache.count > 8 { cache.removeAll() }
        cache[key] = d
        return d
    }

    /// 冲洗一张图：光谱 LUT + 光晕 + 颗粒
    static func develop(_ image: UIImage, film: FilmStock, paper: PhotoPaper,
                        cyan: Double, magenta: Double, yellow: Double,
                        exposure: Double, contrast: Double) -> UIImage? {
        guard let cg = image.cgImage else { return nil }
        var ci = CIImage(cgImage: cg)
        let lut = lutData(film: film, paper: paper, cyan: cyan, magenta: magenta,
                          yellow: yellow, exposure: exposure, contrast: contrast)
        if let f = CIFilter(name: "CIColorCube") {
            f.setValue(33, forKey: "inputCubeDimension")
            f.setValue(lut, forKey: "inputCubeData")
            f.setValue(ci, forKey: kCIInputImageKey)
            if let o = f.outputImage { ci = o }
        }
        // 光晕：高光暖色辉光
        if film.halation > 0.01,
           let bloom = CIFilter(name: "CIBloom") {
            bloom.setValue(ci, forKey: kCIInputImageKey)
            bloom.setValue(14, forKey: "inputRadius")
            bloom.setValue(film.halation * 0.55, forKey: "inputIntensity")
            if let o = bloom.outputImage { ci = o.cropped(to: ci.extent) }
        }
        let ctx = CIContext()
        guard let outCG = ctx.createCGImage(ci, from: ci.extent) else { return nil }
        var result = UIImage(cgImage: outCG)
        if film.grain > 0.005 { result = addGrain(result, amount: film.grain) ?? result }
        return result
    }

    static func addGrain(_ image: UIImage, amount: Double) -> UIImage? {
        let size = image.size
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        return UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
            image.draw(in: CGRect(origin: .zero, size: size))
            let cg = ctx.cgContext
            let step: CGFloat = max(2, size.width / 900)
            var seed: UInt64 = 88172645463325252
            func rnd() -> Double { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
                return Double(seed % 10000) / 10000 }
            var y: CGFloat = 0
            while y < size.height {
                var x: CGFloat = 0
                while x < size.width {
                    let v = rnd()
                    if v > 0.55 {
                        let a = CGFloat((v - 0.55) * amount * 1.6)
                        cg.setFillColor(UIColor(white: rnd() > 0.5 ? 1 : 0, alpha: a).cgColor)
                        cg.fill(CGRect(x: x, y: y, width: step, height: step))
                    }
                    x += step
                }
                y += step
            }
        }
    }

    /// 片边：135/半格/120/Super8/70mm（齿孔+边码+帧号）
    static func addFilmEdge(_ image: UIImage, format: String, label: String) -> UIImage {
        if format == "无" { return image }
        let w = image.size.width
        let edgeH: CGFloat = format == "120" ? w * 0.045 : w * 0.085
        // 底边加高一截文字带：齿孔行与文字行上下分开，绝不重叠
        let textBand: CGFloat = format == "120" ? edgeH * 0.9 : edgeH * 0.85
        let size = CGSize(width: w, height: image.size.height + edgeH * 2 + textBand)
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        return UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
            let cg = ctx.cgContext
            cg.setFillColor(UIColor(red: 0.05, green: 0.045, blue: 0.04, alpha: 1).cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            image.draw(in: CGRect(x: 0, y: edgeH, width: w, height: image.size.height))
            if format != "120" {
                cg.setFillColor(UIColor(white: 0.92, alpha: 1).cgColor)
                let holeW = w * 0.022, holeH = edgeH * 0.52
                let gap = format == "Super8" ? w * 0.055 : w * 0.045
                var x = gap * 0.4
                while x < w - holeW {
                    for yy in [edgeH * 0.24, edgeH + image.size.height + edgeH * 0.24] {
                        let r = CGRect(x: x, y: yy, width: holeW, height: holeH)
                        cg.addPath(UIBezierPath(roundedRect: r, cornerRadius: holeW * 0.28).cgPath)
                        cg.fillPath()
                    }
                    x += gap
                }
            }
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: edgeH * 0.34, weight: .semibold),
                .foregroundColor: UIColor(red: 0.95, green: 0.62, blue: 0.18, alpha: 0.95)]
            let text = "\(label)  \(format)  ▸ 1A   2   2A   3   3A   4   4A"
            (text as NSString).draw(at: CGPoint(x: w * 0.06, y: size.height - textBand * 0.82), withAttributes: attrs)
        }
    }

    /// 半格合成：两张并排印同一格 + 片边
    static func halfFrameComposite(_ a: UIImage, _ b: UIImage, label: String) -> UIImage {
        let h = max(a.size.height, b.size.height)
        func scaled(_ im: UIImage) -> UIImage {
            let s = h / im.size.height
            let sz = CGSize(width: im.size.width * s, height: h)
            let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
            return UIGraphicsImageRenderer(size: sz, format: fmt).image { _ in
                im.draw(in: CGRect(origin: .zero, size: sz)) }
        }
        let ia = scaled(a), ib = scaled(b)
        let gap = h * 0.012
        let size = CGSize(width: ia.size.width + ib.size.width + gap, height: h)
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        let joined = UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
            ctx.cgContext.setFillColor(UIColor.black.cgColor)
            ctx.cgContext.fill(CGRect(origin: .zero, size: size))
            ia.draw(at: .zero)
            ib.draw(at: CGPoint(x: ia.size.width + gap, y: 0))
        }
        return addFilmEdge(joined, format: "半格", label: label)
    }
}

// MARK: - 暗房界面（红灯暗房 UI / 显影动画 / 观片台）

struct DarkroomView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var pickerItem: PhotosPickerItem? = nil
    @State private var source: UIImage? = nil
    @State private var secondSource: UIImage? = nil
    @State private var pickerSecond = false
    @State private var filmId = "portra400"
    @State private var paperId = "kodak_paper"
    @State private var edgeFormat = "135"
    @State private var preview: UIImage? = nil
    @State private var status = "把底片放进药水盘，开始冲洗"
    @State private var lightTable: [UIImage] = []
    @State private var lightTableFiles: [URL] = []
    @State private var isSaving = false
    @State private var renderGeneration = UUID()
    @State private var tableBrightness: Double = 1.0
    @State private var tableRotation = 0.0
    @State private var showTable = false
    @State private var shareItem: UIImage? = nil
    /// 显影动画进度 0…1（影像在药水中渐显）
    @State private var developProgress = 1.0
    @State private var developing = false
    @State private var safelightPulse = false
    @State private var washPulse = false
    @State private var showImportMenu = false
    @State private var showPhotoPicker = false
    @State private var showCameraPicker = false
    @State private var showFileImporter = false
    @State private var washRipple = false

    private var film: FilmStock { SpectralDarkroom.films.first { $0.id == filmId } ?? SpectralDarkroom.films[0] }
    private var paper: PhotoPaper { SpectralDarkroom.papers.first { $0.id == paperId } ?? SpectralDarkroom.papers[0] }

    // 暗房配色：近黑底、红灯、药水琥珀、相纸白
    private let ink = Color(red: 0.035, green: 0.028, blue: 0.030)
    private let safelight = Color(red: 0.85, green: 0.16, blue: 0.10)
    private let amber = Color(red: 0.96, green: 0.62, blue: 0.18)
    private let paperWhite = Color(red: 0.96, green: 0.93, blue: 0.86)
    private let dimText = Color(red: 0.62, green: 0.56, blue: 0.52)

    var body: some View {
        ZStack {
            ink.ignoresSafeArea()
            // 红灯氛围：顶部红光晕 + 呼吸微光
            RadialGradient(colors: [safelight.opacity(safelightPulse ? 0.34 : 0.24), .clear],
                           center: .top, startRadius: 10, endRadius: 520)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true), value: safelightPulse)
            VStack(spacing: 0) {
                header
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        trayView
                        actionRow
                        edgePanel
                        filmShelf
                        paperShelf
                        lightTableEntry
                        Text("81 波长（380–780nm）染料吸收 × 相纸感光逐波长积分 · 本机离线 · 原图不动另存成片。模型思路参考开源 spektrafilm（GPL-3.0）独立重写，非厂商实测光谱；RAW/ProRAW 走系统解码后冲洗。")
                            .font(.system(size: 10.5)).foregroundColor(dimText.opacity(0.8))
                            .lineSpacing(3)
                    }
                    .padding(.horizontal, 18).padding(.bottom, 28)
                }
            }
        }
        .overlay {
            if showImportMenu {
                ZStack {
                    Color.black.opacity(0.55).ignoresSafeArea()
                        .onTapGesture { showImportMenu = false }
                    VStack(spacing: 0) {
                        Text("导入底片").font(.system(size: 14, weight: .bold, design: .serif))
                            .foregroundColor(paperWhite).padding(.vertical, 13)
                        importOption("拍照", "camera.fill") { showImportMenu = false; showCameraPicker = true }
                        importOption("从相册导入", "photo.on.rectangle") { showImportMenu = false; showPhotoPicker = true }
                        importOption("从文件导入", "folder.fill") { showImportMenu = false; showFileImporter = true }
                        Button { showImportMenu = false } label: {
                            Text("取消").font(.system(size: 13.5)).foregroundColor(dimText)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(width: 268)
                    .background(RoundedRectangle(cornerRadius: 18)
                        .fill(Color(red: 0.09, green: 0.07, blue: 0.07)))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(amber.opacity(0.35), lineWidth: 1))
                    .shadow(color: .black.opacity(0.6), radius: 24, y: 10)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: showImportMenu)
        .onAppear {
            safelightPulse = true
            loadLightTable()
        }
        .onChange(of: pickerItem) { item in load(item, second: false) }
        .photosPicker(isPresented: $pickerSecond, selection: $pickerItem, matching: .images)
        .photosPicker(isPresented: $showPhotoPicker, selection: $pickerItem, matching: .images)
        .sheet(isPresented: $showCameraPicker) {
            DarkroomCameraPicker { im in
                if let im { source = im; render() }
            }
            .ignoresSafeArea()
        }
        .fileImporter(isPresented: $showFileImporter,
                      allowedContentTypes: [.image, .rawImage],
                      allowsMultipleSelection: false) { result in
            if case .success(let urls) = result, let url = urls.first {
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url), let im = UIImage(data: data) {
                    source = im; render()
                } else { status = "文件读不出来，换一张试试" }
            }
        }

        .sheet(isPresented: $showTable) { lightTableView }
    }

    private func importOption(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 15)).foregroundColor(amber)
                    .frame(width: 24)
                Text(title).font(.system(size: 14.5, weight: .semibold)).foregroundColor(paperWhite)
                Spacer()
            }
            .padding(.horizontal, 18).padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .top) { Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.7) }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle().fill(safelight.opacity(0.18)).frame(width: 40, height: 40)
                Circle().fill(safelight).frame(width: 13, height: 13)
                    .shadow(color: safelight, radius: 9)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text("胶片冲洗暗房")
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundColor(paperWhite)
                Text("DARKROOM · 81-BAND SPECTRAL")
                    .font(.system(size: 8.5, weight: .semibold)).tracking(2.6)
                    .foregroundColor(amber.opacity(0.85))
            }
            Spacer()
            Button { dismiss() } label: {
                Text("完成").font(.system(size: 13, weight: .semibold))
                    .foregroundColor(paperWhite)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(Capsule().fill(Color.white.opacity(0.10)))
                    .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 10)
    }

    /// 药水盘：相纸浸在显影液里，影像渐显
    private var trayView: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(LinearGradient(colors: [Color(red: 0.10, green: 0.07, blue: 0.06),
                                                  Color(red: 0.05, green: 0.035, blue: 0.035)],
                                         startPoint: .top, endPoint: .bottom))
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
                // 药水液面反光
                LinearGradient(colors: [amber.opacity(0.10), .clear],
                               startPoint: .top, endPoint: .center)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                if let preview {
                    Image(uiImage: preview).resizable().scaledToFit()
                        .padding(14)
                        .opacity(0.12 + 0.88 * developProgress)
                        .saturation(developProgress)
                        .contrast(0.55 + 0.45 * developProgress)
                        .brightness(-0.18 * (1 - developProgress))
                        .shadow(color: .black.opacity(0.6), radius: 12, y: 6)
                    if developing || washRipple {
                        // 药水波纹：一圈圈扩散的琥珀涟漪
                        ForEach(0..<3, id: \.self) { i in
                            Circle()
                                .stroke(amber.opacity(washRipple ? 0.0 : 0.45), lineWidth: 1.6)
                                .frame(width: 90 + CGFloat(i) * 70, height: 90 + CGFloat(i) * 70)
                                .scaleEffect(washRipple ? 1.9 : 0.55)
                                .animation(.easeOut(duration: 1.5).delay(Double(i) * 0.28),
                                           value: washRipple)
                        }
                        .allowsHitTesting(false)
                    }
                    if developing {
                        VStack {
                            Spacer()
                            HStack(spacing: 7) {
                                ForEach(0..<5, id: \.self) { i in
                                    Circle()
                                        .fill(amber.opacity(developProgress * 5 > Double(i) ? 0.95 : 0.25))
                                        .frame(width: 6, height: 6)
                                }
                                Text("显影中…")
                                    .font(.system(size: 11, weight: .semibold)).tracking(2)
                                    .foregroundColor(amber)
                            }
                            .padding(.bottom, 12)
                        }
                    }
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "film.stack")
                            .font(.system(size: 34, weight: .light))
                            .foregroundColor(amber.opacity(0.75))
                        Text("药水盘已备好")
                            .font(.system(size: 15, weight: .semibold, design: .serif))
                            .foregroundColor(paperWhite.opacity(0.9))
                        Text("点药水盘导入一张照片，看它在红灯下慢慢显影")
                            .font(.system(size: 11.5)).foregroundColor(dimText)
                    }
                    .frame(height: 230)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 18))
            .onTapGesture { showImportMenu = true }
            HStack(spacing: 8) {
                Circle().fill(developing ? amber : safelight).frame(width: 7, height: 7)
                    .shadow(color: developing ? amber : safelight, radius: 5)
                Text(status).font(.system(size: 12)).foregroundColor(dimText)
                Spacer()
                Text("\(film.name) × \(paper.name)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(amber.opacity(0.9))
            }
        }
    }

    private var actionRow: some View {
        HStack(spacing: 10) {
            Button { showImportMenu = true } label: {
                HStack(spacing: 7) {
                    Image(systemName: "photo.on.rectangle.angled")
                    Text(source == nil ? "导入底片" : "换一张")
                }
                .font(.system(size: 13.5, weight: .bold))
                .foregroundColor(.black.opacity(0.88))
                .frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 13)
                    .fill(LinearGradient(colors: [amber, Color(red: 0.92, green: 0.48, blue: 0.12)],
                                         startPoint: .top, endPoint: .bottom)))
            }
            .buttonStyle(.plain)
            if edgeFormat == "半格" {
                Button { pickerSecond = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "rectangle.split.2x1")
                        Text(secondSource == nil ? "第二张" : "换第二张")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(paperWhite)
                    .padding(.horizontal, 14).padding(.vertical, 13)
                    .background(RoundedRectangle(cornerRadius: 13).fill(Color.white.opacity(0.08)))
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.white.opacity(0.16), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            Button {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) {
                    washPulse.toggle()
                }
                // 冲洗特效：药水波纹扩散 + 影像重新显影渐显，再保存
                washRipple = false
                developing = true
                developProgress = 0.15
                guard edgeFormat != "半格" || secondSource != nil else {
                    developing = false
                    status = "半格模式需要先导入第二张照片"
                    return
                }
                guard !isSaving else { return }
                status = "药水晃动，正在保存…"
                DispatchQueue.main.async { washRipple = true }
                withAnimation(.easeOut(duration: 1.5)) { developProgress = 1 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.55) {
                    developing = false
                    washRipple = false
                    save()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "square.and.arrow.down")
                    Text((developing || isSaving) ? "保存中…" : "保存")
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(preview == nil ? dimText : paperWhite)
                .padding(.horizontal, 14).padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 13)
                    .fill(preview == nil ? Color.white.opacity(0.05) : safelight.opacity(0.85)))
                .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.white.opacity(0.16), lineWidth: 1))
                .scaleEffect(washPulse ? 1.06 : 1.0)
            }
            .buttonStyle(.plain)
            .disabled(preview == nil || developing || isSaving || (edgeFormat == "半格" && secondSource == nil))
        }
    }

    private func sectionHead(_ title: String, _ en: String) -> some View {
        HStack(spacing: 10) {
            Text(title).font(.system(size: 14, weight: .bold, design: .serif))
                .foregroundColor(paperWhite)
            Text(en).font(.system(size: 8, weight: .semibold)).tracking(2.2)
                .foregroundColor(amber.opacity(0.8))
            Rectangle().fill(Color.white.opacity(0.10)).frame(height: 1)
        }
    }

    private func filmSuitability(_ f: FilmStock) -> String {
        switch f.id {
        case "portra400", "portra160": return "适合人像 · 肤色柔和"
        case "ektar100": return "适合风光 · 色彩浓郁"
        case "gold200", "ultramax400": return "适合日常 · 暖调生活"
        case "velvia50": return "适合风光 · 高饱和"
        case "kodachrome64", "ektachrome100", "provia100f": return "适合旅行 · 通透锐利"
        case "vision500t", "cinestill800t": return "适合夜景 · 灯光光晕"
        case "vision250d": return "适合白天电影感"
        case "classicneg", "brand_fuji_cn": return "适合街头 · 青绿暗部"
        case "trix400", "hp5": return "适合纪实黑白 · 粗颗粒"
        case "brand_leica": return "适合街头 · 高反差德味"
        case "brand_hassel": return "适合人像风光 · 自然色"
        case "brand_ricoh_gr": return "适合街拍 · 硬朗直出"
        case "brand_pana": return "适合视频截图 · 自然"
        case "brand_afp": return "适合新闻现场 · 强红"
        default:
            if f.mono { return "适合黑白 · 光影线条" }
            if f.reversal { return "适合风光 · 通透" }
            if f.kind == "电影卷" { return "适合电影感场景" }
            return "适合日常记录"
        }
    }

    /// 胶片架：按类分组的胶卷盒
    private var filmShelf: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHead("胶片", "FILM STOCK")
            ForEach(["品牌风格", "彩色负片", "反转片", "电影卷", "黑白卷"], id: \.self) { kind in
                let films = SpectralDarkroom.films.filter { $0.kind == kind }
                if !films.isEmpty {
                    Text(kind).font(.system(size: 10.5, weight: .semibold)).tracking(1.5)
                        .foregroundColor(dimText)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 9) {
                            ForEach(films) { f in
                                filmBox(f)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
    }

    private func filmBox(_ f: FilmStock) -> some View {
        let selected = filmId == f.id
        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            filmId = f.id; paperId = f.defaultPaper; render()
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Image(systemName: f.mono ? "circle.lefthalf.filled" : "film")
                        .font(.system(size: 11))
                    Text(f.kind).font(.system(size: 9, weight: .semibold)).tracking(1)
                }
                .foregroundColor(selected ? .black.opacity(0.65) : amber.opacity(0.9))
                Text(f.name)
                    .font(.system(size: 13, weight: .bold, design: .serif))
                    .foregroundColor(selected ? .black.opacity(0.9) : paperWhite)
                    .lineLimit(1)
                Text(filmSuitability(f))
                    .font(.system(size: 9.5))
                    .foregroundColor(selected ? .black.opacity(0.62) : dimText)
                    .lineLimit(1)
                // 齿孔饰纹
                HStack(spacing: 3) {
                    ForEach(0..<7, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(selected ? Color.black.opacity(0.35) : Color.white.opacity(0.28))
                            .frame(width: 7, height: 5)
                    }
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .frame(width: 148, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(selected
                      ? LinearGradient(colors: [amber, Color(red: 0.93, green: 0.52, blue: 0.14)],
                                       startPoint: .top, endPoint: .bottom)
                      : LinearGradient(colors: [Color.white.opacity(0.09), Color.white.opacity(0.04)],
                                       startPoint: .top, endPoint: .bottom)))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(selected ? amber : Color.white.opacity(0.14), lineWidth: 1))
            .shadow(color: selected ? amber.opacity(0.35) : .clear, radius: 8, y: 3)
        }
        .buttonStyle(.plain)
    }

    private var paperShelf: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHead("相纸", "PAPER · 配套自动选中")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SpectralDarkroom.papers) { p in
                        let selected = paperId == p.id
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            paperId = p.id; render()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "doc.richtext").font(.system(size: 11))
                                Text(p.name).font(.system(size: 12.5, weight: selected ? .bold : .regular))
                                if film.defaultPaper == p.id {
                                    Text("配套").font(.system(size: 9, weight: .bold))
                                        .padding(.horizontal, 5).padding(.vertical, 2)
                                        .background(Capsule().fill(selected ? Color.black.opacity(0.25) : safelight.opacity(0.8)))
                                        .foregroundColor(selected ? .black.opacity(0.8) : .white)
                                }
                            }
                            .foregroundColor(selected ? .black.opacity(0.9) : paperWhite.opacity(0.9))
                            .padding(.horizontal, 13).padding(.vertical, 9)
                            .background(Capsule().fill(selected ? paperWhite : Color.white.opacity(0.07)))
                            .overlay(Capsule().stroke(selected ? paperWhite : Color.white.opacity(0.16), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var edgePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHead("边框", "FILM EDGE · 可换可关")
            // 品牌招牌边框（与拍摄边框同一套渲染）
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(["哈苏白边", "徕卡白框", "柯达胶卷", "富士红银", "理光GR", "松下", "法新社"], id: \.self) { name in
                        let selected = edgeFormat == name
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            edgeFormat = name; render()
                        } label: {
                            Text(name).font(.system(size: 12, weight: selected ? .bold : .regular))
                                .foregroundColor(selected ? .black.opacity(0.9) : paperWhite.opacity(0.88))
                                .padding(.horizontal, 13).padding(.vertical, 9).frame(minHeight: 44).contentShape(Rectangle())
                                .background(RoundedRectangle(cornerRadius: 9)
                                    .fill(selected ? amber : Color.white.opacity(0.06)))
                                .overlay(RoundedRectangle(cornerRadius: 9)
                                    .stroke(selected ? amber : Color.white.opacity(0.14), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
            HStack(spacing: 8) {
                ForEach(["无", "135", "半格", "120", "Super8", "70mm"], id: \.self) { fmt in
                    let selected = edgeFormat == fmt
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        edgeFormat = fmt; render()
                    } label: {
                        Text(fmt).font(.system(size: 12, weight: selected ? .bold : .regular,
                                               design: .monospaced))
                            .foregroundColor(selected ? .black.opacity(0.9) : paperWhite.opacity(0.88))
                            .frame(maxWidth: .infinity, minHeight: 44).padding(.vertical, 9).contentShape(Rectangle())
                            .background(RoundedRectangle(cornerRadius: 9)
                                .fill(selected ? amber : Color.white.opacity(0.06)))
                            .overlay(RoundedRectangle(cornerRadius: 9)
                                .stroke(selected ? amber : Color.white.opacity(0.14), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var lightTableEntry: some View {
        Button { showTable = true } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(LinearGradient(colors: [Color(red: 0.98, green: 0.95, blue: 0.88),
                                                      Color(red: 0.88, green: 0.84, blue: 0.74)],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 46, height: 34)
                    Image(systemName: "rectangle.grid.3x2.fill")
                        .font(.system(size: 15)).foregroundColor(.black.opacity(0.55))
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("观片台").font(.system(size: 14.5, weight: .bold, design: .serif))
                        .foregroundColor(paperWhite)
                    Text(lightTable.isEmpty ? "冲洗保存的成片铺在这里挑片" : "\(lightTable.count) 张成片 · 可旋转 / 删除 / 整台分享")
                        .font(.system(size: 11)).foregroundColor(dimText)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold))
                    .foregroundColor(dimText)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.045)))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.10), lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 观片台（灯箱 UI + 删除）

    private var lightTableView: some View {
        ZStack {
            ink.ignoresSafeArea()
            RadialGradient(colors: [Color(red: 0.98, green: 0.94, blue: 0.84).opacity(0.16), .clear],
                           center: .center, startRadius: 20, endRadius: 560)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Image(systemName: "light.max").foregroundColor(amber)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("观片台").font(.system(size: 19, weight: .bold, design: .serif))
                            .foregroundColor(paperWhite)
                        Text("LIGHT TABLE · \(lightTable.count) 张")
                            .font(.system(size: 8.5, weight: .semibold)).tracking(2.4)
                            .foregroundColor(amber.opacity(0.85))
                    }
                    Spacer()
                    Button { showTable = false } label: {
                        Text("完成").font(.system(size: 13, weight: .semibold))
                            .foregroundColor(paperWhite)
                            .padding(.horizontal, 16).padding(.vertical, 8)
                            .background(Capsule().fill(Color.white.opacity(0.10)))
                            .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 12)

                if lightTable.isEmpty {
                    Spacer()
                    VStack(spacing: 10) {
                        Image(systemName: "photo.stack")
                            .font(.system(size: 36, weight: .light))
                            .foregroundColor(amber.opacity(0.7))
                        Text("灯箱还空着").font(.system(size: 15, weight: .semibold, design: .serif))
                            .foregroundColor(paperWhite.opacity(0.9))
                        Text("先冲洗保存几张，再回来挑片")
                            .font(.system(size: 11.5)).foregroundColor(dimText)
                    }
                    Spacer()
                } else {
                    // 灯箱面
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                                            GridItem(.flexible(), spacing: 12)], spacing: 14) {
                            ForEach(Array(lightTable.enumerated()), id: \.offset) { idx, im in
                                ZStack(alignment: .topTrailing) {
                                    Image(uiImage: im).resizable().scaledToFit()
                                        .background(Color.black)
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                        .overlay(RoundedRectangle(cornerRadius: 4)
                                            .stroke(Color.white.opacity(0.35), lineWidth: 0.8))
                                        .shadow(color: .black.opacity(0.55), radius: 7, y: 4)
                                        .rotationEffect(.degrees(tableRotation + Double((idx % 3) - 1) * 0.8))
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.25)) {
                                            removeFromLightTable(at: idx)
                                        }
                                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 10, weight: .heavy))
                                            .foregroundColor(.white)
                                            .frame(width: 24, height: 24)
                                            .background(Circle().fill(safelight.opacity(0.92)))
                                            .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 0.8))
                                            .shadow(color: .black.opacity(0.5), radius: 4, y: 2)
                                    }
                                    .buttonStyle(.plain)
                                    .offset(x: 7, y: -7)
                                }
                                .contextMenu {
                                    Button(role: .destructive) {
                                        removeFromLightTable(at: idx)
                                    } label: { Label("从观片台删除", systemImage: "trash") }
                                }
                            }
                        }
                        .padding(18)
                    }
                    .background(RoundedRectangle(cornerRadius: 18)
                        .fill(LinearGradient(colors: [Color(red: 0.97, green: 0.94, blue: 0.87),
                                                      Color(red: 0.86, green: 0.82, blue: 0.72)],
                                             startPoint: .top, endPoint: .bottom)))
                    .padding(.horizontal, 14)

                    HStack(spacing: 12) {
                        Text("整台旋转").font(.system(size: 12, weight: .semibold))
                            .foregroundColor(paperWhite.opacity(0.9))
                        Slider(value: $tableRotation, in: -8...8).tint(amber)
                        Button { shareItem = renderTable() } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "square.and.arrow.up")
                                Text("分享整台")
                            }
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundColor(.black.opacity(0.88))
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(Capsule().fill(amber))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 18).padding(.vertical, 14)
                }
            }
        }
        .sheet(item: Binding(get: { shareItem.map { ShareBox(image: $0) } },
                             set: { shareItem = $0?.image })) { box in
            ActivityView(items: [box.image])
        }
    }

    private func renderTable() -> UIImage? {
        guard !lightTable.isEmpty else { return nil }
        let cols = 3, cellW: CGFloat = 600
        let rows = (lightTable.count + cols - 1) / cols
        let cellH = cellW * 0.75
        let size = CGSize(width: cellW * CGFloat(cols), height: cellH * CGFloat(rows))
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        return UIGraphicsImageRenderer(size: size, format: fmt).image { ctx in
            ctx.cgContext.setFillColor(UIColor(red: 0.96, green: 0.93, blue: 0.86, alpha: 1).cgColor)
            ctx.cgContext.fill(CGRect(origin: .zero, size: size))
            for (i, im) in lightTable.enumerated() {
                let x = CGFloat(i % cols) * cellW, y = CGFloat(i / cols) * cellH
                ctx.cgContext.saveGState()
                ctx.cgContext.translateBy(x: x + cellW / 2, y: y + cellH / 2)
                ctx.cgContext.rotate(by: CGFloat(tableRotation * .pi / 180))
                im.draw(in: CGRect(x: -cellW * 0.46, y: -cellH * 0.46, width: cellW * 0.92, height: cellH * 0.92))
                ctx.cgContext.restoreGState()
            }
        }
    }

    private func load(_ item: PhotosPickerItem?, second: Bool) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let im = UIImage(data: data) {
                await MainActor.run {
                    if pickerSecond || second { secondSource = im; pickerSecond = false }
                    else { source = im }
                    render()
                }
            }
        }
    }

    private func render() {
        guard let source else { return }
        if edgeFormat == "半格" && secondSource == nil {
            preview = nil
            developing = false
            status = "半格模式：请导入第二张照片后再预览"
            return
        }
        let generation = UUID()
        renderGeneration = generation
        developing = true
        developProgress = 0
        status = "影像在药水中显影…"
        let f = film, p = paper
        let edge = edgeFormat, second = secondSource
        DispatchQueue.global(qos: .userInitiated).async {
            // 预览使用较小尺寸，避免频繁切换时占满内存。
            let small = downscale(source, maxSide: 1400)
            var out = SpectralDarkroom.develop(small, film: f, paper: p,
                                               cyan: 0, magenta: 0, yellow: 0,
                                               exposure: 0, contrast: 1.0)
            if edge == "半格", let current = out, let second {
                let secondOut = SpectralDarkroom.develop(downscale(second, maxSide: 1400), film: f, paper: p,
                                                         cyan: 0, magenta: 0, yellow: 0,
                                                         exposure: 0, contrast: 1.0) ?? second
                out = SpectralDarkroom.halfFrameComposite(current, secondOut, label: f.name.uppercased())
            } else if let current = out {
                let brandStyle: FrameStyle? = switch edge {
                case "哈苏白边": .hasselWide
                case "徕卡白框": .leica
                case "柯达胶卷": .kodak
                case "富士红银": .fuji
                case "理光GR": .ricoh
                case "松下": .pana
                case "法新社": .afp
                default: nil
                }
                if let brandStyle {
                    out = FrameRenderer.render(photo: current, style: brandStyle,
                                               aspectLabel: "", presetName: f.name,
                                               iso: 400, shutter: 1.0 / 125, focal: "")
                } else {
                    out = SpectralDarkroom.addFilmEdge(current, format: edge, label: f.name.uppercased())
                }
            }
            DispatchQueue.main.async {
                // 丢弃旧任务结果，防止快速切换胶片时旧预览覆盖新预览。
                guard renderGeneration == generation else { return }
                preview = out
                if out == nil {
                    developing = false
                    developProgress = 1
                    status = "冲洗失败，换一张试试"
                } else {
                    withAnimation(.easeOut(duration: 1.6)) { developProgress = 1 }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.65) {
                        guard renderGeneration == generation else { return }
                        developing = false
                        status = "冲洗完成 · 预览已更新"
                    }
                }
            }
        }
    }

    private func downscale(_ im: UIImage, maxSide: CGFloat) -> UIImage {
        let s = maxSide / max(im.size.width, im.size.height)
        if s >= 1 { return im }
        let sz = CGSize(width: im.size.width * s, height: im.size.height * s)
        let fmt = UIGraphicsImageRendererFormat(); fmt.scale = 1
        return UIGraphicsImageRenderer(size: sz, format: fmt).image { _ in
            im.draw(in: CGRect(origin: .zero, size: sz)) }
    }

    private func save() {
        guard let source, !isSaving else { return }
        guard edgeFormat != "半格" || secondSource != nil else {
            status = "半格模式需要先导入第二张照片"
            return
        }
        isSaving = true
        status = "正在以原图分辨率冲洗并保存…"
        let f = film, p = paper, edge = edgeFormat, second = secondSource
        DispatchQueue.global(qos: .userInitiated).async {
            // 最终成片直接从原始尺寸重新计算，不使用 1400px 预览图。
            var out = SpectralDarkroom.develop(source, film: f, paper: p,
                                               cyan: 0, magenta: 0, yellow: 0,
                                               exposure: 0, contrast: 1.0)
            if edge == "半格", let current = out, let second {
                let secondOut = SpectralDarkroom.develop(second, film: f, paper: p,
                                                         cyan: 0, magenta: 0, yellow: 0,
                                                         exposure: 0, contrast: 1.0) ?? second
                out = SpectralDarkroom.halfFrameComposite(current, secondOut, label: f.name.uppercased())
            } else if let current = out {
                let brandStyle: FrameStyle? = switch edge {
                case "哈苏白边": .hasselWide
                case "徕卡白框": .leica
                case "柯达胶卷": .kodak
                case "富士红银": .fuji
                case "理光GR": .ricoh
                case "松下": .pana
                case "法新社": .afp
                default: nil
                }
                if let brandStyle {
                    out = FrameRenderer.render(photo: current, style: brandStyle,
                                               aspectLabel: "", presetName: f.name,
                                               iso: 400, shutter: 1.0 / 125, focal: "")
                } else {
                    out = SpectralDarkroom.addFilmEdge(current, format: edge, label: f.name.uppercased())
                }
            }
            guard let finalImage = out else {
                DispatchQueue.main.async { isSaving = false; status = "冲洗失败，无法保存" }
                return
            }
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { st in
                guard st == .authorized || st == .limited else {
                    DispatchQueue.main.async { isSaving = false; status = "无相册保存权限" }
                    return
                }
                PHPhotoLibrary.shared().performChanges {
                    PHAssetChangeRequest.creationRequestForAsset(from: finalImage)
                } completionHandler: { ok, _ in
                    DispatchQueue.main.async {
                        isSaving = false
                        status = ok ? "原图分辨率成片已保存，原底片未修改" : "保存失败"
                        if ok {
                            preview = finalImage
                            appendToLightTable(finalImage)
                        }
                    }
                }
            }
        }
    }

    // 观片台以独立 JPEG 文件持久化，避免把大图塞进 UserDefaults。
    private var lightTableDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent("ZCamLightTable", isDirectory: true)
    }

    private func loadLightTable() {
        do {
            try FileManager.default.createDirectory(at: lightTableDirectory, withIntermediateDirectories: true)
            let urls = try FileManager.default.contentsOfDirectory(at: lightTableDirectory,
                                                                    includingPropertiesForKeys: nil)
                .filter { $0.pathExtension.lowercased() == "jpg" }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            let loaded = urls.compactMap { url -> (URL, UIImage)? in
                guard let image = UIImage(contentsOfFile: url.path) else { return nil }
                return (url, image)
            }
            lightTableFiles = loaded.map(\.0)
            lightTable = loaded.map(\.1)
        } catch {
            status = "观片台记录读取失败"
        }
    }

    private func appendToLightTable(_ image: UIImage) {
        do {
            try FileManager.default.createDirectory(at: lightTableDirectory, withIntermediateDirectories: true)
            let url = lightTableDirectory.appendingPathComponent("\(Date().timeIntervalSince1970)-\(UUID().uuidString).jpg")
            guard let data = image.jpegData(compressionQuality: 0.94) else { return }
            try data.write(to: url, options: .atomic)
            lightTable.append(image)
            lightTableFiles.append(url)
        } catch {
            status = "成片已保存，但观片台记录失败"
        }
    }

    private func removeFromLightTable(at index: Int) {
        guard lightTable.indices.contains(index) else { return }
        lightTable.remove(at: index)
        if lightTableFiles.indices.contains(index) {
            let url = lightTableFiles.remove(at: index)
            try? FileManager.default.removeItem(at: url)
        }
    }

}

private struct DarkroomCameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage?) -> Void
    @Environment(\.dismiss) private var dismiss
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: DarkroomCameraPicker
        init(_ parent: DarkroomCameraPicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            parent.onPick(info[.originalImage] as? UIImage)
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.onPick(nil)
            parent.dismiss()
        }
    }
}

private struct ShareBox: Identifiable { let id = UUID(); let image: UIImage }
private struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// zcam v1.4.5 build retrigger

// zcam v1.4.5 retrigger2

// zcam v1.4.5 retrigger3

// zcam v1.4.5 retrigger4 2026-12-21

// zcam v1.4.5 retrigger5
