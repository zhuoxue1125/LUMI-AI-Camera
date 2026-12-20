import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @StateObject private var camera = CameraManager()
    @State private var aspect: AspectMode = .xpan
    @State private var theme: BodyTheme = .black
    @State private var preset: FilmPreset = FilmPreset.all[0]
    @State private var luts: [CubeLUT] = []
    @State private var selectedLUT: CubeLUT?
    @State private var useFrame = true
    @State private var showPro = false
    @State private var importingLUT = false
    @State private var focusPoint: CGPoint?

    private var bodyColor: Color {
        theme == .black ? Color(white: 0.07) : Color(red: 0.23, green: 0.28, blue: 0.22)
    }
    private var accent: Color { Color(red: 0.82, green: 0.70, blue: 0.47) }

    var body: some View {
        ZStack {
            bodyColor.ignoresSafeArea()
            VStack(spacing: 10) {
                topBar
                viewfinder
                lensRow
                filterStrip
                if showPro { proPanel }
                shutterRow
                if !camera.statusText.isEmpty {
                    Text(camera.statusText).font(.footnote).foregroundColor(.white.opacity(0.75))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
        .onAppear {
            loadStoredLUTs()
            syncCamera()
            camera.start()
        }
        .fileImporter(isPresented: $importingLUT,
                      allowedContentTypes: [UTType(filenameExtension: "cube") ?? .data, .data],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { importLUTs(urls) }
        }
    }

    private func syncCamera() {
        camera.preset = preset
        camera.lut = selectedLUT
        camera.aspect = aspect
        camera.useFrame = useFrame
    }

    private var topBar: some View {
        HStack {
            Text("HassleKam").font(.headline).foregroundColor(.white)
            Spacer()
            ForEach(AspectMode.allCases) { mode in
                Button(mode.rawValue) {
                    aspect = mode; syncCamera()
                }
                .font(.caption.bold())
                .padding(.horizontal, 8).padding(.vertical, 5)
                .background(aspect == mode ? accent : Color.white.opacity(0.12))
                .foregroundColor(aspect == mode ? .black : .white)
                .cornerRadius(6)
            }
            Button(theme == .black ? "苔绿" : "极简黑") {
                theme = theme == .black ? .moss : .black
            }
            .font(.caption).foregroundColor(accent)
        }
    }

    private var viewfinder: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = min(geo.size.height, w / aspect.ratio)
            ZStack {
                Color.black
                if let img = camera.previewImage {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(width: w, height: h).clipped()
                } else {
                    Text(camera.authorized ? "取景启动中…" : "等待相机权限")
                        .foregroundColor(.white.opacity(0.6))
                }
                if let p = focusPoint {
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(accent, lineWidth: 1.5)
                        .frame(width: 64, height: 64)
                        .position(x: p.x * w, y: p.y * h)
                }
            }
            .frame(width: w, height: h)
            .cornerRadius(10)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.18)))
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onEnded { v in
                let nx = min(max(v.location.x / w, 0), 1)
                let ny = min(max(v.location.y / h, 0), 1)
                focusPoint = CGPoint(x: nx, y: ny)
                camera.focus(at: CGPoint(x: nx, y: ny))
            })
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .frame(maxHeight: .infinity)
    }

    private var lensRow: some View {
        HStack(spacing: 10) {
            ForEach(Array(camera.availableLenses.enumerated()), id: \.offset) { _, lens in
                Button(lens.label) { camera.switchLens(type: lens.type, label: lens.label) }
                    .font(.caption.bold())
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(camera.lensLabel == lens.label ? accent : Color.white.opacity(0.12))
                    .foregroundColor(camera.lensLabel == lens.label ? .black : .white)
                    .cornerRadius(12)
            }
            Spacer()
            Toggle("相框", isOn: $useFrame)
                .labelsHidden()
                .onChange(of: useFrame) { _ in syncCamera() }
            Text("相框").font(.caption).foregroundColor(.white.opacity(0.8))
            Button(showPro ? "收起专业" : "专业") { showPro.toggle() }
                .font(.caption).foregroundColor(accent)
        }
    }

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FilmPreset.all) { p in
                    Button(p.name) {
                        preset = p; selectedLUT = nil; syncCamera()
                    }
                    .font(.caption)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(selectedLUT == nil && preset.id == p.id ? accent : Color.white.opacity(0.12))
                    .foregroundColor(selectedLUT == nil && preset.id == p.id ? .black : .white)
                    .cornerRadius(14)
                }
                ForEach(luts) { lut in
                    Button("LUT·\(lut.name)") {
                        selectedLUT = lut; syncCamera()
                    }
                    .font(.caption)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(selectedLUT?.id == lut.id ? accent : Color.white.opacity(0.12))
                    .foregroundColor(selectedLUT?.id == lut.id ? .black : .white)
                    .cornerRadius(14)
                }
                Button("＋导入.cube") { importingLUT = true }
                    .font(.caption).foregroundColor(accent)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(accent.opacity(0.6)))
            }
        }
    }

    private var proPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("手动曝光").font(.caption).foregroundColor(.white)
                Toggle("", isOn: $camera.manualExposure).labelsHidden()
                    .onChange(of: camera.manualExposure) { _ in camera.applyExposure() }
                Spacer()
                Text("EV \(String(format: "%+.1f", camera.evBias))")
                    .font(.caption).foregroundColor(.white.opacity(0.8))
            }
            if camera.manualExposure {
                HStack {
                    Text("ISO \(Int(camera.iso))").font(.caption).foregroundColor(.white).frame(width: 70, alignment: .leading)
                    Slider(value: $camera.iso, in: 25...3200, step: 25) { _ in camera.applyExposure() }
                }
                HStack {
                    Text(shutterLabel).font(.caption).foregroundColor(.white).frame(width: 70, alignment: .leading)
                    Slider(value: shutterIndexBinding, in: 0...Double(shutterStops.count - 1), step: 1) { _ in
                        camera.applyExposure()
                    }
                }
            } else {
                HStack {
                    Text("曝光补偿").font(.caption).foregroundColor(.white).frame(width: 70, alignment: .leading)
                    Slider(value: $camera.evBias, in: -2...2, step: 0.1) { _ in camera.applyExposure() }
                }
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.07))
        .cornerRadius(10)
    }

    private let shutterStops: [Double] = [2, 1, 1.0/2, 1.0/4, 1.0/8, 1.0/15, 1.0/30, 1.0/60,
                                          1.0/125, 1.0/250, 1.0/500, 1.0/1000, 1.0/2000, 1.0/4000]
    private var shutterLabel: String {
        let s = camera.shutterSeconds
        return s >= 1 ? "\(Int(s))s" : "1/\(Int((1.0 / s).rounded()))"
    }
    private var shutterIndexBinding: Binding<Double> {
        Binding(
            get: {
                let idx = shutterStops.enumerated().min {
                    abs(log($0.element / camera.shutterSeconds)) < abs(log($1.element / camera.shutterSeconds))
                }?.offset ?? 8
                return Double(idx)
            },
            set: { camera.shutterSeconds = shutterStops[min(max(Int($0), 0), shutterStops.count - 1)] }
        )
    }

    private var shutterRow: some View {
        HStack {
            Text(selectedLUT.map { "LUT \($0.name)" } ?? preset.name)
                .font(.caption).foregroundColor(.white.opacity(0.7))
                .frame(width: 110, alignment: .leading)
            Spacer()
            Button {
                camera.capture()
            } label: {
                ZStack {
                    Circle().stroke(Color.white, lineWidth: 3).frame(width: 72, height: 72)
                    Circle().fill(accent).frame(width: 58, height: 58)
                }
            }
            Spacer()
            Text(aspect.rawValue)
                .font(.caption).foregroundColor(.white.opacity(0.7))
                .frame(width: 110, alignment: .trailing)
        }
    }

    // MARK: LUT storage
    private var lutDir: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("LUTs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func loadStoredLUTs() {
        let files = (try? FileManager.default.contentsOfDirectory(at: lutDir, includingPropertiesForKeys: nil)) ?? []
        luts = files.filter { $0.pathExtension.lowercased() == "cube" }.compactMap { url in
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
            return CubeLUT.parse(name: url.lastPathComponent, text: text)
        }
    }

    private func importLUTs(_ urls: [URL]) {
        for url in urls {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            guard let text = try? String(contentsOf: url, encoding: .utf8),
                  CubeLUT.parse(name: url.lastPathComponent, text: text) != nil else { continue }
            let dest = lutDir.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: dest)
            try? text.write(to: dest, atomically: true, encoding: .utf8)
        }
        loadStoredLUTs()
        camera.statusText = "LUT 已导入 \(luts.count) 个"
    }
}
