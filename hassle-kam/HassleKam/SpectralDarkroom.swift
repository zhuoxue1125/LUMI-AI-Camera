import SwiftUI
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
    ]
    static let papers: [PhotoPaper] = [
        PhotoPaper(id: "kodak_paper", name: "柯达相纸", gamma: 1.85, sensPeak: (650, 545, 450), dmax: 2.25),
        PhotoPaper(id: "fuji_paper", name: "富士相纸", gamma: 1.95, sensPeak: (645, 540, 445), dmax: 2.35),
        PhotoPaper(id: "cine_print", name: "电影印片", gamma: 1.65, sensPeak: (655, 550, 455), dmax: 2.55),
        PhotoPaper(id: "bw_paper", name: "黑白相纸", gamma: 1.75, sensPeak: (560, 560, 560), dmax: 2.10),
    ]

    private static func gauss(_ x: Double, _ mu: Double, _ sigma: Double) -> Double {
        let d = (x - mu) / sigma; return exp(-0.5 * d * d)
    }
    /// 特性曲线：log 曝光 → 密度（趾部/肩部软压缩）
    private static func characteristic(logE: Double, gamma: Double, toe: Double, shoulder: Double) -> Double {
        let x = logE
        let soft = log(1 + exp((x + toe) * 6)) / 6 - log(1 + exp(toe * 6)) / 6
        let y = gamma * soft
        return y / (1 + exp(-(y - shoulder * 4))) * (1 + exp(-shoulder * 4)) * 0.5 + y * 0.5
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
        var floats = [Float](); floats.reserveCapacity(size * size * size * 4)
        for bi in 0..<size { for gi in 0..<size { for ri in 0..<size {
            let rgb = [Double(ri), Double(gi), Double(bi)].map { $0 / Double(size - 1) }
            let lin = rgb.map { pow($0, 2.2) }
            // 胶片三层曝光（B/G/R 感光层 ≈ 输入 B/G/R）
            var density = [0.0, 0.0, 0.0] // C/M/Y
            let layerE = [lin[0], lin[1], lin[2]]
            for layer in 0..<3 {
                let e = max(layerE[layer], 1e-5)
                var d = characteristic(logE: log10(e) + 0.55, gamma: film.gamma,
                                       toe: film.toe, shoulder: film.shoulder)
                if film.reversal { d = max(0, 1.9 - d * 1.6) }
                density[layer] = d
            }
            if film.mono { let m = density.reduce(0, +) / 3; density = [m, m, m] }
            // 逐波长：透射 → 放大机滤色 → 相纸曝光积分
            var paperE = [0.0, 0.0, 0.0]; var norm = [0.0, 0.0, 0.0]
            for i in 0..<81 {
                var absorb = 0.0
                for layer in 0..<3 { absorb += density[layer] * dyeAbs[layer][i] }
                let trans = pow(10, -absorb)
                // 滤色片对该波长的吸收（C 吸红区、M 吸绿区、Y 吸蓝区）
                let fAbs = filterGain[0] * basis[0][i] + filterGain[1] * basis[1][i] + filterGain[2] * basis[2][i]
                let fTrans = min(1.6, max(0.15, fAbs / max(0.001, basis[0][i] + basis[1][i] + basis[2][i])))
                let light = illum[i] * trans * fTrans * pow(2, exposure)
                for layer in 0..<3 {
                    paperE[layer] += light * paperSens[layer][i]
                    norm[layer] += illum[i] * paperSens[layer][i]
                }
            }
            // 相纸密度 → 反射率 → 输出（负片印相纸为正像；反转片直印近似）
            var out = [0.0, 0.0, 0.0]
            for layer in 0..<3 {
                let e = max(paperE[layer] / max(norm[layer], 1e-6), 1e-5)
                var d = characteristic(logE: log10(e) + 0.9, gamma: paper.gamma * contrast,
                                       toe: 0.10, shoulder: 0.14)
                d = min(paper.dmax, max(0, d))
                out[layer] = pow(10, -d * 0.62)
            }
            if film.mono { let m = out.reduce(0, +) / 3; out = [m, m, m] }
            // 暗部色偏
            let shadowW = pow(1 - min(1, (out[0] + out[1] + out[2]) / 3), 2)
            out[0] += film.shadowCast.0 * shadowW
            out[1] += film.shadowCast.1 * shadowW
            out[2] += film.shadowCast.2 * shadowW
            for c in out { floats.append(Float(min(1, max(0, pow(c, 1 / 2.2))))) }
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
        let size = CGSize(width: w, height: image.size.height + edgeH * 2)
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
                    for yy in [edgeH * 0.24, size.height - edgeH * 0.76] {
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
            (text as NSString).draw(at: CGPoint(x: w * 0.06, y: size.height - edgeH * 0.62), withAttributes: attrs)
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

// MARK: - 暗房界面（导入冲洗 / 放大机 / 片边 / 观片台基础版）

struct DarkroomView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var pickerItem: PhotosPickerItem? = nil
    @State private var source: UIImage? = nil
    @State private var secondSource: UIImage? = nil
    @State private var pickerSecond = false
    @State private var filmId = "portra400"
    @State private var paperId = "kodak_paper"
    @State private var cyan = 0.0, magenta = 0.0, yellow = 0.0
    @State private var exposure = 0.0, contrast = 1.0
    @State private var edgeFormat = "135"
    @State private var preview: UIImage? = nil
    @State private var status = "导入一张照片开始冲洗（原图不动，另存成片）"
    @State private var lightTable: [UIImage] = []
    @State private var tableRotation = 0.0
    @State private var showTable = false
    @State private var shareItem: UIImage? = nil

    private var film: FilmStock { SpectralDarkroom.films.first { $0.id == filmId } ?? SpectralDarkroom.films[0] }
    private var paper: PhotoPaper { SpectralDarkroom.papers.first { $0.id == paperId } ?? SpectralDarkroom.papers[0] }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(status).font(.system(size: 12.5)).foregroundColor(.secondary)
                    if let preview {
                        Image(uiImage: preview).resizable().scaledToFit()
                            .cornerRadius(10)
                    } else {
                        RoundedRectangle(cornerRadius: 10).fill(Color.gray.opacity(0.15))
                            .frame(height: 240)
                            .overlay(Text("81 波段光谱冲洗 · 本机离线").foregroundColor(.secondary))
                    }
                    HStack(spacing: 10) {
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label(source == nil ? "导入照片" : "换一张", systemImage: "photo.on.rectangle")
                        }.buttonStyle(.borderedProminent)
                        if edgeFormat == "半格" {
                            Button { pickerSecond = true } label: {
                                Label(secondSource == nil ? "半格第二张" : "换第二张", systemImage: "rectangle.split.2x1")
                            }.buttonStyle(.bordered)
                        }
                        Button { save() } label: { Label("冲洗另存", systemImage: "square.and.arrow.down") }
                            .buttonStyle(.bordered).disabled(preview == nil)
                    }
                    group("胶片") {
                        chipRow(SpectralDarkroom.films.map { ($0.id, "\($0.name)·\($0.kind)") }, selected: filmId) {
                            filmId = $0; paperId = film.defaultPaper; render()
                        }
                    }
                    group("相纸（配套）") {
                        chipRow(SpectralDarkroom.papers.map { ($0.id, $0.name) }, selected: paperId) {
                            paperId = $0; render()
                        }
                    }
                    group("放大机") {
                        slider("青 C", $cyan, -50...50)
                        slider("品红 M", $magenta, -50...50)
                        slider("黄 Y", $yellow, -50...50)
                        slider("曝光 EV", $exposure, -2...2)
                        slider("反差", $contrast, 0.7...1.4)
                    }
                    group("片边画幅") {
                        chipRow(["无", "135", "半格", "120", "Super8", "70mm"].map { ($0, $0) },
                                selected: edgeFormat) { edgeFormat = $0; render() }
                    }
                    Button { showTable = true } label: {
                        Label("观片台（\(lightTable.count) 张）", systemImage: "rectangle.grid.3x2")
                    }.buttonStyle(.bordered)
                    Text("说明：81 波长（380–780nm）染料吸收×相纸感光逐波长积分近似模型，思路参考开源 spektrafilm（GPL-3.0），独立重写、非厂商实测光谱；RAW/ProRAW 导入走系统解码后冲洗。")
                        .font(.system(size: 11)).foregroundColor(.secondary)
                }.padding(16)
            }
            .navigationTitle("胶片冲洗暗房")
            .toolbar { Button("完成") { dismiss() } }
            .onChange(of: pickerItem) { item in load(item, second: false) }
            .photosPicker(isPresented: $pickerSecond, selection: $pickerItem, matching: .images)
            .sheet(isPresented: $showTable) { lightTableView }
        }
    }

    private var lightTableView: some View {
        NavigationStack {
            VStack {
                if lightTable.isEmpty {
                    Text("观片台还是空的，先冲洗保存几张").foregroundColor(.secondary).padding()
                } else {
                    ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                            ForEach(Array(lightTable.enumerated()), id: \.offset) { _, im in
                                Image(uiImage: im).resizable().scaledToFit()
                                    .rotationEffect(.degrees(tableRotation))
                                    .shadow(radius: 4)
                            }
                        }.padding()
                    }
                    HStack {
                        Text("整台旋转").font(.system(size: 12))
                        Slider(value: $tableRotation, in: -8...8)
                        Button("分享整台") { shareItem = renderTable() }
                    }.padding(.horizontal)
                }
            }
            .navigationTitle("观片台")
            .sheet(item: Binding(get: { shareItem.map { ShareBox(image: $0) } },
                                 set: { shareItem = $0?.image })) { box in
                ActivityView(items: [box.image])
            }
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
            ctx.cgContext.setFillColor(UIColor(white: 0.96, alpha: 1).cgColor)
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

    private func group(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 13, weight: .bold))
            content()
        }
    }
    private func chipRow(_ items: [(String, String)], selected: String,
                         onTap: @escaping (String) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(items, id: \.0) { id, label in
                    Button(label) { onTap(id) }
                        .font(.system(size: 12.5, weight: selected == id ? .bold : .regular))
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Capsule().fill(selected == id ? Color.accentColor.opacity(0.85) : Color.gray.opacity(0.18)))
                        .foregroundColor(selected == id ? .white : .primary)
                }
            }
        }
    }
    private func slider(_ label: String, _ value: Binding<Double>, _ range: ClosedRange<Double>) -> some View {
        HStack {
            Text(label).font(.system(size: 12)).frame(width: 64, alignment: .leading)
            Slider(value: value, in: range) { editing in if !editing { render() } }
            Text(String(format: "%.1f", value.wrappedValue)).font(.system(size: 11).monospacedDigit())
                .frame(width: 38)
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
        status = "81 波段光谱计算中…"
        let f = film, p = paper, c = cyan, m = magenta, y = yellow
        let e = exposure, ct = contrast, edge = edgeFormat, second = secondSource
        DispatchQueue.global(qos: .userInitiated).async {
            let small = downscale(source, maxSide: 1400)
            var out = SpectralDarkroom.develop(small, film: f, paper: p, cyan: c, magenta: m,
                                               yellow: y, exposure: e, contrast: ct)
            if edge == "半格", let out, let second {
                let secondOut = SpectralDarkroom.develop(downscale(second, maxSide: 1400), film: f, paper: p,
                                                         cyan: c, magenta: m, yellow: y,
                                                         exposure: e, contrast: ct) ?? second
                out = SpectralDarkroom.halfFrameComposite(out, secondOut, label: f.name.uppercased())
            } else if let out {
                out = SpectralDarkroom.addFilmEdge(out, format: edge, label: f.name.uppercased())
            }
            DispatchQueue.main.async {
                preview = out
                status = out == nil ? "冲洗失败" : "\(f.name) × \(p.name) · 每次从底片重新计算"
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
        guard let preview else { return }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { st in
            guard st == .authorized || st == .limited else {
                DispatchQueue.main.async { status = "无相册保存权限" }; return
            }
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: preview)
            } completionHandler: { ok, _ in
                DispatchQueue.main.async {
                    status = ok ? "已冲洗另存到相册（原图未动）" : "保存失败"
                    if ok { lightTable.append(preview) }
                }
            }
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
