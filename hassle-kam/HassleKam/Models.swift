import Foundation
import CoreImage

enum AspectMode: String, CaseIterable, Identifiable {
    case xpan = "XPAN 65:24"
    case x2d = "X2D 4:3"
    case wide = "16:9"
    var id: String { rawValue }
    var ratio: CGFloat { // width / height
        switch self {
        case .xpan: return 65.0 / 24.0
        case .x2d: return 4.0 / 3.0
        case .wide: return 16.0 / 9.0
        }
    }
}

enum BodyTheme: String, CaseIterable, Identifiable {
    case black = "极简黑"
    case moss = "苔绿机身"
    var id: String { rawValue }
}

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
    var fade: Double = 0 // lift blacks via color matrix-ish (approx with brightness+contrast)

    static let all: [FilmPreset] = [
        FilmPreset(id: "natural", name: "自然"),
        FilmPreset(id: "portrait", name: "人像", saturation: 0.92, contrast: 0.96, brightness: 0.02, temperature: 6800, vibrance: 0.1),
        FilmPreset(id: "landscape", name: "风光", saturation: 1.18, contrast: 1.08, temperature: 6200, vibrance: 0.35),
        FilmPreset(id: "bw", name: "黑白", contrast: 1.12, mono: true),
        FilmPreset(id: "golden", name: "黄金时刻", saturation: 1.12, contrast: 1.04, temperature: 5200, tint: 8, vibrance: 0.25),
        FilmPreset(id: "portra", name: "Portra", saturation: 0.88, contrast: 0.92, brightness: 0.03, temperature: 7000, tint: 6, fade: 0.06),
        FilmPreset(id: "ektar", name: "Ektar", saturation: 1.28, contrast: 1.1, temperature: 6300, vibrance: 0.3),
        FilmPreset(id: "velvia", name: "Velvia", saturation: 1.38, contrast: 1.16, temperature: 6000, vibrance: 0.45),
        FilmPreset(id: "trix", name: "Tri-X", contrast: 1.28, brightness: -0.02, mono: true),
        FilmPreset(id: "cinestill", name: "CineStill", saturation: 1.05, contrast: 0.98, temperature: 5900, tint: -12, fade: 0.04),
        FilmPreset(id: "hncs", name: "自然色彩", saturation: 1.02, contrast: 1.0, temperature: 6600, tint: 2, vibrance: 0.08),
        FilmPreset(id: "faded", name: "褪色胶片", saturation: 0.78, contrast: 0.88, brightness: 0.04, temperature: 6900, sepia: 0.18, fade: 0.1),
    ]
}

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

enum ImagePipeline {
    static let context = CIContext(options: [.useSoftwareRenderer: false])

    static func apply(_ image: CIImage, preset: FilmPreset, lut: CubeLUT?) -> CIImage {
        var img = image
        if let lut {
            let f = CIFilter(name: "CIColorCube")!
            f.setValue(img, forKey: kCIInputImageKey)
            f.setValue(lut.size, forKey: "inputCubeDimension")
            f.setValue(lut.data, forKey: "inputCubeData")
            img = f.outputImage ?? img
            return img
        }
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

    /// Center-crop a CIImage (extent origin may be non-zero) to width/height ratio.
    static func crop(_ image: CIImage, ratio: CGFloat) -> CIImage {
        let e = image.extent
        guard e.width > 0, e.height > 0 else { return image }
        var w = e.width, h = e.height
        if w / h > ratio { w = h * ratio } else { h = w / ratio }
        let rect = CGRect(x: e.midX - w / 2, y: e.midY - h / 2, width: w, height: h)
        return image.cropped(to: rect)
    }
}
