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

/// X相机五机身皮肤：柯达 / 徕卡 / 哈苏 / 法新社 / 富士，各自独立预设（LUT、画幅、边框、EV、颗粒…）。
enum XCamMode: String, CaseIterable, Identifiable {
    case kodak, leica, hassel, afp, fuji
    var id: String { rawValue }

    var name: String {
        switch self {
        case .kodak: return "柯达"
        case .leica: return "徕卡"
        case .hassel: return "哈苏"
        case .afp: return "法新社"
        case .fuji: return "富士"
        }
    }
    var englishName: String {
        switch self {
        case .kodak: return "KODAK"
        case .leica: return "LEICA"
        case .hassel: return "HASSELBLAD"
        case .afp: return "AFP"
        case .fuji: return "FUJIFILM"
        }
    }
    var tagline: String {
        switch self {
        case .kodak: return "Portra 400 · 暖调胶片"
        case .leica: return "M9 · 高对比街头"
        case .hassel: return "XPan Chrome · 65:24 宽幅"
        case .afp: return "强红 · 新闻纪实"
        case .fuji: return "经典负片 · 胶片模拟"
        }
    }
    var desc: String {
        switch self {
        case .kodak: return "Portra 400 LUT + 暖调 + 颗粒，手摇过片快门声"
        case .leica: return "Leica M9 LUT + 高对比，清脆快门声"
        case .hassel: return "XPan Chrome LUT + 65:24 宽幅，反光板快门声"
        case .afp: return "AFP 强红 LUT（红留色、其余压灰）+ 新闻白边"
        case .fuji: return "胶片模拟（经典负片/Velvia/ETERNA 等）+ 红银机身"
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
        case .fuji: return "经典负片"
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
        case .fuji:
            // 富士无内置 .cube（分享文件夹未含富士 cube），以胶片模拟参数链为色彩核心：
            // 经典负片取向——青绿阴影、克制饱和、硬调对比。
            return FilmPreset(id: "xcam_fuji", name: "富士 · 经典负片", saturation: 1.04,
                              contrast: 1.09, brightness: -0.01, temperature: 6300, tint: -7,
                              vibrance: 0.10, fade: 0.02, vignette: 0.14)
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
                FilmPreset(id: "xcam_k_vision50d", name: "Vision3 50D", saturation: 0.98, contrast: 0.96,
                           temperature: 6500, vibrance: 0.08, grain: 0.02, vignette: 0.08),
                FilmPreset(id: "xcam_k_vision250d", name: "Vision3 250D", saturation: 1.02, contrast: 0.98,
                           temperature: 6600, tint: 3, vibrance: 0.10, grain: 0.035, vignette: 0.10),
                FilmPreset(id: "xcam_k_vision500t", name: "Vision3 500T", saturation: 1.00, contrast: 0.95,
                           temperature: 5900, tint: -10, fade: 0.03, grain: 0.06, vignette: 0.18),
                FilmPreset(id: "xcam_k_vision200t", name: "Vision3 200T", saturation: 1.04, contrast: 0.97,
                           temperature: 6000, tint: -6, grain: 0.045, vignette: 0.14),
                FilmPreset(id: "xcam_k_cinestill50d", name: "CineStill 50D", saturation: 1.06, contrast: 0.98,
                           temperature: 6400, tint: 2, fade: 0.02, grain: 0.03, vignette: 0.12),
                FilmPreset(id: "xcam_k_trix400", name: "Tri-X 400", contrast: 1.28, brightness: -0.02,
                           mono: true, grain: 0.09, vignette: 0.30),
                FilmPreset(id: "xcam_k_tmax100", name: "T-Max 100", contrast: 1.10, mono: true,
                           grain: 0.03, vignette: 0.16),
                FilmPreset(id: "xcam_k_ultramax400", name: "UltraMax 400", saturation: 1.20, contrast: 1.06,
                           temperature: 6750, tint: 6, vibrance: 0.24, grain: 0.055, vignette: 0.16),
                FilmPreset(id: "xcam_k_aerochrome", name: "Aerochrome", saturation: 1.45, contrast: 1.12,
                           temperature: 7200, tint: 26, vibrance: 0.35, grain: 0.04, vignette: 0.18),
                FilmPreset(id: "xcam_k_aero_ep", name: "Aero Ep", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_aero_hi", name: "Aero Hi", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_aero_iv", name: "Aero Iv", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_aerocolor", name: "Aerocolor", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_doublex", name: "Doublex", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_ektachrome100", name: "Ektachrome100", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_ektachrome_gx", name: "Ektachrome Gx", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_ektachrome_r3", name: "Ektachrome R3", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_ektachrome_sr", name: "Ektachrome Sr", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_ektar25", name: "Ektar25", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_ektar25_paper", name: "Ektar25 Paper", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_ektar_ep", name: "Ektar Ep", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_elite400", name: "Elite400", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_gold200_v1", name: "Gold200 V1", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_gold_bright", name: "Gold Bright", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_gold_edge", name: "Gold Edge", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kc38", name: "Kc38", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kc39", name: "Kc39", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kc55", name: "Kc55", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kc64_lut", name: "Kc64 Lut", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kc64_new", name: "Kc64 New", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kc64_r3", name: "Kc64 R3", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kodak5213", name: "Kodak5213", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kodak5219g", name: "Kodak5219G", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kodak5219y", name: "Kodak5219Y", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_kodakprint", name: "Kodakprint", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_oji_fairytale", name: "Oji Fairytale", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_oji_light", name: "Oji Light", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_plusx125", name: "Plusx125", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_portra400_k", name: "Portra400 K", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_portra_ep", name: "Portra Ep", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_portra_pe", name: "Portra Pe", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_supra100", name: "Supra100", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_supra100_paper", name: "Supra100 Paper", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_trix_sr", name: "Trix Sr", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_ultramax_paper", name: "Ultramax Paper", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_vision200t_p", name: "Vision200T P", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_vision200t_v1", name: "Vision200T V1", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_k_vision50d_p", name: "Vision50D P", grain: 0.02, vignette: 0.12),
            ]
        case .leica:
            return [
                FilmPreset(id: "xcam_l_classic", name: "徕卡-经典", saturation: 1.06, contrast: 1.12,
                           temperature: 6300, tint: 4, vibrance: 0.12, grain: 0.03, vignette: 0.28),
                FilmPreset(id: "xcam_l_modern", name: "徕卡-现代", saturation: 1.10, contrast: 1.06,
                           temperature: 6450, vibrance: 0.16, grain: 0.015, vignette: 0.14),
                FilmPreset(id: "xcam_l_vivid", name: "徕卡-生动", saturation: 1.34, contrast: 1.12,
                           temperature: 6350, vibrance: 0.38, grain: 0.02, vignette: 0.18),
                FilmPreset(id: "xcam_l_cyan", name: "徕卡-青蓝", saturation: 1.08, contrast: 1.08,
                           temperature: 5850, tint: -14, vibrance: 0.14, grain: 0.025, vignette: 0.22),
                FilmPreset(id: "xcam_l_bwtrue", name: "徕卡-黑白真彩", contrast: 1.22, mono: true,
                           grain: 0.05, vignette: 0.32),
                FilmPreset(id: "xcam_l_m", name: "Leica M", saturation: 1.04, contrast: 1.14,
                           temperature: 6280, tint: 2, grain: 0.035, vignette: 0.30),
                FilmPreset(id: "xcam_l_m10r", name: "Leica M10-R", saturation: 1.12, contrast: 1.10,
                           temperature: 6400, vibrance: 0.20, grain: 0.02, vignette: 0.20),
                FilmPreset(id: "xcam_l_q2", name: "Leica Q2", saturation: 1.14, contrast: 1.08,
                           temperature: 6420, vibrance: 0.24, grain: 0.015, vignette: 0.16),
                FilmPreset(id: "xcam_l_cine", name: "Leica Cine", saturation: 0.96, contrast: 1.04,
                           temperature: 6150, tint: -4, fade: 0.04, grain: 0.04, vignette: 0.24),
                FilmPreset(id: "xcam_l_pure", name: "Leica Pure", saturation: 1.01, contrast: 1.01,
                           temperature: 6520, vibrance: 0.05, vignette: 0.06),
                FilmPreset(id: "xcam_l_mika_flower", name: "徕卡-花", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_l_twosecond_algo", name: "徕卡-二瞬", grain: 0.02, vignette: 0.12),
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
                FilmPreset(id: "xcam_a_orange", name: "法新社-橙红年代", saturation: 1.18, contrast: 1.06,
                           temperature: 6950, tint: 12, fade: 0.05, grain: 0.06, vignette: 0.20),
                FilmPreset(id: "xcam_a_aged", name: "法新社-岁月残卷", saturation: 0.78, contrast: 0.94,
                           brightness: 0.02, temperature: 6850, sepia: 0.28, fade: 0.10,
                           grain: 0.08, vignette: 0.28),
                FilmPreset(id: "xcam_a_blackpurple", name: "法新社-黑紫", saturation: 1.10, contrast: 1.18,
                           brightness: -0.03, temperature: 5750, tint: 22, grain: 0.04, vignette: 0.34),
                FilmPreset(id: "xcam_a_silicon", name: "法新社-硅基幻想", saturation: 1.16, contrast: 1.12,
                           temperature: 5600, tint: -18, vibrance: 0.20, grain: 0.02, vignette: 0.20),
                FilmPreset(id: "xcam_a_redgreen", name: "法新社-强红墨绿", saturation: 1.22, contrast: 1.16,
                           temperature: 6200, tint: -8, vibrance: 0.18, grain: 0.035, vignette: 0.22),
                FilmPreset(id: "xcam_a_gold_skin", name: "法新社-金肤", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_a_red", name: "法新社-强红", grain: 0.02, vignette: 0.12),
                FilmPreset(id: "xcam_a_red_skin", name: "法新社-红肤", grain: 0.02, vignette: 0.12),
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
                FilmPreset(id: "xcam_f_astia", name: "柔和 Astia", saturation: 1.02, contrast: 0.96,
                           brightness: 0.015, temperature: 6550, tint: 2, vibrance: 0.10,
                           grain: 0.03, vignette: 0.10),
                FilmPreset(id: "xcam_f_pronegstd", name: "PRO Neg. Std", saturation: 0.96, contrast: 0.97,
                           brightness: 0.01, temperature: 6500, tint: 1, vibrance: 0.06,
                           grain: 0.035, vignette: 0.08),
                FilmPreset(id: "xcam_f_proneghi", name: "PRO Neg. Hi", saturation: 1.00, contrast: 1.06,
                           temperature: 6420, tint: 0, vibrance: 0.08, grain: 0.035, vignette: 0.12),
                FilmPreset(id: "xcam_f_eterna", name: "ETERNA 电影", saturation: 0.82, contrast: 0.92,
                           brightness: 0.02, temperature: 6350, tint: -5, fade: 0.05,
                           grain: 0.04, vignette: 0.12),
                FilmPreset(id: "xcam_f_bleach", name: "漂白 Bleach", saturation: 0.62, contrast: 1.22,
                           temperature: 6250, tint: -4, grain: 0.05, vignette: 0.22),
                FilmPreset(id: "xcam_f_acros", name: "ACROS 黑白", contrast: 1.18, mono: true,
                           grain: 0.05, vignette: 0.24),
            ]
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
        case .hq: return "多帧降噪"
        case .hqRaw: return "多帧 RAW"
        case .up: return "超高像素"
        case .fast: return "快速"
        case .night: return "夜景长曝"
        case .live: return "动态照片"
        case .doubleExp: return "双曝光"
        case .pano: return "宽幅全景"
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
    case none, kodak, leica, hasselWide, afp, fuji, kodakMarkTL, kodakMarkBL, classic, params, luna, noel
    var id: String { rawValue }
    var name: String {
        switch self {
        case .none: return "无相框"
        case .kodak: return "柯达胶片边"
        case .leica: return "徕卡白框"
        case .hasselWide: return "哈苏宽幅框"
        case .afp: return "法新社新闻边"
        case .fuji: return "富士红银框"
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

    enum CodingKeys: String, CodingKey {
        case fontChoice, brandText, subText, showAspect, showPreset, showFocal
        case showISO, showShutter, showDate, photographerName, copyrightText
        case showPhotographer, showLocation, locationEnabled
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
    /// 按所选字体生成 UIFont（手写用系统 Bradley Hand，缺失回退衬线）
    func uiFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        switch fontChoice {
        case "serif":
            let base = UIFont.systemFont(ofSize: size, weight: weight)
            return UIFont(descriptor: base.fontDescriptor.withDesign(.serif) ?? base.fontDescriptor, size: size)
        case "mono":
            return UIFont.monospacedSystemFont(ofSize: size, weight: weight)
        case "rounded":
            let base = UIFont.systemFont(ofSize: size, weight: weight)
            return UIFont(descriptor: base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor, size: size)
        case "handwriting":
            return UIFont(name: "BradleyHandITCTT-Bold", size: size)
                ?? UIFont(name: "SnellRoundhand-Bold", size: size)
                ?? uiFontSerif(size: size, weight: weight)
        default:
            return UIFont.systemFont(ofSize: size, weight: weight)
        }
    }
    private func uiFontSerif(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        return UIFont(descriptor: base.fontDescriptor.withDesign(.serif) ?? base.fontDescriptor, size: size)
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
        let params = paramParts.joined(separator: "  ")
        let aspectText = text.showAspect ? aspectLabel : ""
        let brandOverride = text.brandText.trimmingCharacters(in: .whitespaces)
        let subOverride = text.subText.trimmingCharacters(in: .whitespaces)
        func brand(_ fallback: String) -> String { brandOverride.isEmpty ? fallback : brandOverride }
        let dateFmt = DateFormatter()
        dateFmt.dateFormat = "yyyy-MM-dd"
        let dateText = text.showDate ? dateFmt.string(from: Date()) : ""

        // border = 左右/顶边宽（afp/kodak 另有顶带），bottom = 底带高
        let border: CGFloat
        let topBand: CGFloat
        var bottom: CGFloat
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
        case .fuji:
            border = w * 0.05; topBand = border; bottom = w * 0.15
            background = UIColor(red: 0.96, green: 0.96, blue: 0.97, alpha: 1)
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
                let titleFont = text.uiFont(size: fontSize * 1.05, weight: .heavy)
                let monoFont = text.uiFont(size: fontSize * 0.88, weight: .medium)
                let y = stripTop + bottom * 0.34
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
                let titleFont = text.uiFont(size: fontSize * 1.08, weight: .semibold)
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
                let titleFont = text.fontChoice == "default"
                    ? FrameTextSettings(fontChoice: "serif").uiFont(size: fontSize * 1.02, weight: .semibold)
                    : text.uiFont(size: fontSize * 1.02, weight: .semibold)
                drawLeft(brand("HASSELBLAD  XPan"), x: border + dotR * 2 + fontSize * 0.4,
                         y: midY - fontSize * 0.60, font: titleFont, color: ink, kern: fontSize * 0.10)
                drawParamsRight(parts: [aspectText] + paramParts, rightEdge: size.width - border,
                                y: midY - fontSize * 0.55, baseSize: fontSize * 0.86,
                                color: UIColor(white: 0.42, alpha: 1),
                                maxWidth: size.width * 0.56)
            case .afp:
                // 新闻白边：顶带蓝字 AFP + 蓝线 + 日期，底带图说式参数
                let blue = UIColor(red: 0.0, green: 0.34, blue: 0.66, alpha: 1)
                let titleFont = text.uiFont(size: fontSize * 1.55, weight: .heavy)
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
                let titleFont = text.uiFont(size: fontSize * 1.12, weight: .heavy)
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
            case .kodakMarkTL, .kodakMarkBL:
                // 无边框，标志直接印于画面内（左上/左下），下方小字参数
                let yellow = UIColor(red: 1.0, green: 0.78, blue: 0.05, alpha: 1)
                let titleFont = text.uiFont(size: fontSize * 1.25, weight: .heavy)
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
                let font = text.uiFont(size: fontSize, weight: .medium)
                let y = stripTop + bottom * 0.30
                drawLeft(brand("X相机") + (aspectText.isEmpty ? "" : " · \(aspectText)"),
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
                let font = text.uiFont(size: fontSize, weight: .medium)
                let y = stripTop + bottom * 0.44
                drawLeft(brand("X相机") + (aspectText.isEmpty ? "" : " · \(aspectText)"),
                         x: border, y: y, font: font, color: red)
                drawParamsRight(parts: paramParts, rightEdge: size.width - border, y: y,
                                baseSize: fontSize, color: ink, maxWidth: size.width * 0.66)
            case .params:
                let font = text.uiFont(size: fontSize * 0.92, weight: .medium)
                let orange = UIColor(red: 1.0, green: 0.55, blue: 0.10, alpha: 1)
                let y = stripTop + bottom * 0.28
                drawLeft(brand("X CAMERA") + (aspectText.isEmpty ? "" : "  \(aspectText)"),
                         x: border, y: y, font: font, color: orange)
                drawParamsRight(parts: paramParts, rightEdge: size.width - border, y: y,
                                baseSize: fontSize * 0.92, color: .white,
                                maxWidth: size.width * 0.64)
            case .luna:
                let titleFont = text.uiFont(size: fontSize * 1.35, weight: .semibold)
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
