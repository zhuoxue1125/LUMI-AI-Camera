import AVFoundation
import CoreLocation
import Combine
import CoreImage
import ImageIO
import Photos
import UIKit

/// 预览配置快照（文件级类型，避免 @MainActor 嵌套类型隔离问题）
struct HKPreviewConfig {
    var preset: FilmPreset = FilmPreset.all[0]
    var lut: CubeLUT?
    var intensity: Double = 1
    var postAdjust = false
    var ratio: CGFloat = 65.0 / 24.0
    var peaking = false
    var zebra = false
    var isFront = false
    var isPortrait = true
    /// 与 capture connection 同源的顺时针旋转角；自绘预览在 CI 中应用。
    var rotationAngle: CGFloat = 90
    var lowPower = false
}

/// 预览帧独立发布：30fps 帧只通知取景小视图，
/// 不再让整个拍摄页（6600 行视图树）每帧重绘——取景卡顿主因。
@MainActor
final class PreviewFrameStore: ObservableObject {
    @Published var image: UIImage?
}

@MainActor
final class CameraManager: NSObject, ObservableObject {
    // MARK: Published 状态（UI 绑定）
    let previewStore = PreviewFrameStore()
    /// 最近一帧（普通属性，供拍照就绪判断/缩略图/边框预览读取，不触发 UI 刷新）
    var previewImage: UIImage?
    @Published var authorized = false
    @Published var permissionDenied = false
    @Published var statusText = "" {
        didSet {
            // 提示数秒后自动消失（进度类文案靠持续更新刷新计时）
            statusClearTask?.cancel()
            guard !statusText.isEmpty else { return }
            let shown = statusText
            statusClearTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 2_800_000_000)
                guard !Task.isCancelled, let self, self.statusText == shown else { return }
                self.statusText = ""
            }
        }
    }
    private var statusClearTask: Task<Void, Never>?
    @Published var iso: Float = 100
    @Published var shutterSeconds: Double = 1.0 / 125
    @Published var evBias: Float = 0
    @Published var manualExposure = false
    @Published var lensLabel = "1×"
    @Published var availableLenses: [(label: String, type: AVCaptureDevice.DeviceType)] = []
    @Published var isFront = false
    @Published var torchOn = false
    @Published var flashOn = false
    @Published var histogram: [Float] = Array(repeating: 0, count: 64)
    @Published var isCapturing = false
    @Published var countdown = 0
    @Published var doubleExpStage = 0
    @Published var halfFrameStage = 0
    @Published var lastThumbnail: UIImage?
    /// 显影动画用成片图 + 触发计数（保存成功后递增）
    @Published var developImage: UIImage?
    @Published var developToken = 0
    @Published var supportsProRAW = false
    @Published var intervalRemaining = 0
    /// 对焦距离估算文本（由 lensPosition 近似换算，仅供参数条显示）
    @Published var focusDistanceText = "--m"
    @Published var zoomFactor: CGFloat = 1

    // MARK: UI 写入的拍摄参数
    var preset: FilmPreset = FilmPreset.all[0] { didSet { syncPreviewConfig() } }
    var lut: CubeLUT? { didSet { syncPreviewConfig() } }
    var lutIntensity: Double = 1 { didSet { syncPreviewConfig() } }
    /// 模式颗粒量（nil = 用预设自带；0 = 关），由当前机身模式独立设置写入
    var grainAmount: Double?
    /// 内置模式 LUT 时在 LUT 后叠模式微调（暖调/对比）
    var postAdjustLUT = false { didSet { syncPreviewConfig() } }
    /// 当前机身模式名（边框文字用）
    var modeName = ""
    var aspect: AspectMode = .xpan { didSet { syncPreviewConfig() } }
    var frameStyle: FrameStyle = .classic
    var livePhotoEnabled = false   // Live 图开关：普通/快速拍摄时静态图+3秒视频配对存相册
    var mode: ShootMode = .normal
    var showPeaking = false { didSet { syncPreviewConfig() } }
    var showZebra = false { didSet { syncPreviewConfig() } }
    var useProRAW = false
    /// 拍照提示音开关（关 = 系统快门声抑制 + 不播自有 wav，wav 由 UI 层同开关控制）
    var shutterSoundOn = true
    var useHEIF = false
    var jpegQuality: Double = 0.95
    var manualFocus: Float? // nil = 自动对焦
    /// 人像虚化（Vision 人物分割，成片时应用）
    var portraitBlur = false
    /// 边框文字自定义（字体/文字/信息项开关）
    var frameText: FrameTextSettings = FrameTextSettings.load() {
        didSet { updateLocationTracking() }
    }
    /// 设置「关闭地理位置」总开关（开 = 不定位、不写 GPS EXIF、边框不显示地点）
    var locationOff: Bool { UserDefaults.standard.bool(forKey: "xcam.locationOff") }
    /// 设置「保存原图」：成片之外同时存一张未加滤镜/边框的原图
    var saveOriginal: Bool { UserDefaults.standard.bool(forKey: "xcam.saveOriginal") }
    var effectiveLocationEnabled: Bool { !locationOff && frameText.locationEnabled }
    // 地理位置：GPS 写 EXIF + 反向地理编码地名供边框显示
    private let locationManager = CLLocationManager()
    private(set) var lastLocation: CLLocation? = nil
    private(set) var placeName: String = ""
    private var lastGeocodeAt: Date = .distantPast
    private var locationDelegate: LocationDelegate? = nil

    func updateLocationTracking() {
        if locationDelegate == nil {
            let d = LocationDelegate { [weak self] loc in self?.handleLocation(loc) }
            locationDelegate = d
            locationManager.delegate = d
            locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
            locationManager.distanceFilter = 50
        }
        if effectiveLocationEnabled {
            locationManager.requestWhenInUseAuthorization()
            locationManager.startMonitoringSignificantLocationChanges()
        } else {
            locationManager.stopMonitoringSignificantLocationChanges()
        }
    }
    private func handleLocation(_ loc: CLLocation) {
        lastLocation = loc
        guard Date().timeIntervalSince(lastGeocodeAt) > 60 else { return }
        lastGeocodeAt = Date()
        CLGeocoder().reverseGeocodeLocation(loc) { [weak self] placemarks, _ in
            guard let pm = placemarks?.first else { return }
            let parts = [pm.locality, pm.subLocality, pm.name]
                .compactMap { $0 }.filter { !$0.isEmpty }
            var seen = Set<String>()
            let uniq = parts.filter { seen.insert($0).inserted }
            DispatchQueue.main.async { self?.placeName = uniq.joined(separator: " · ") }
        }
    }
    var locationTextForFrame: String {
        if locationOff { return "" }
        if !placeName.isEmpty { return placeName }
        if let loc = lastLocation {
            return String(format: "%.4f, %.4f", loc.coordinate.latitude, loc.coordinate.longitude)
        }
        return ""
    }
    /// 当前设备方向（横屏取景：连接旋转角/画幅/对焦坐标随之切换）
    private(set) var deviceOrientation: UIDeviceOrientation = .portrait
    var isLandscape: Bool { deviceOrientation.isLandscape }
    /// 有效画幅比：横屏时竖幅（3:4）自动转横幅（4:3），其余不变
    var effectiveRatio: CGFloat {
        let r = aspect.ratio
        return (isLandscape && r < 1) ? 1 / r : r
    }
    func ratio(for aspect: AspectMode) -> CGFloat {
        let r = aspect.ratio
        return (isLandscape && r < 1) ? 1 / r : r
    }

    /// 后台/锁屏停 session 省电，回前台恢复
    func suspendSession() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
        locationManager.stopMonitoringSignificantLocationChanges()
    }
    func resumeSession() {
        updateLocationTracking()
        if !configured { start(); return }
        sessionQueue.async { [weak self] in
            guard let self, self.configured, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    // MARK: 内部
    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "camera.session")
    private let videoQueue = DispatchQueue(label: "camera.video")
    private let photoOutput = AVCapturePhotoOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let videoOutput = AVCaptureVideoDataOutput()
    nonisolated(unsafe) private var device: AVCaptureDevice?
    /// Apple 官方旋转协调器（iOS 17+）：按重力给出地平线水平角，
    /// 预览/成片连接角以它为准，不再手写方向映射猜符号。
    /// 本 App 预览是 videoOutput 帧自绘（无 previewLayer），故传 nil，
    /// 用 videoRotationAngleForHorizonLevelCapture 管全部输出连接。
    private var rotationCoordinator: AnyObject?
    private var rotationObservation: NSKeyValueObservation?
    private var coordinatorCaptureAngle: CGFloat?
    /// 自动横屏关闭时锁定竖屏角（躺床上不跟随）
    nonisolated(unsafe) private var rotationLocked = false
    nonisolated func rotationLockedSnapshot() -> Bool { rotationLocked }
    func setRotationLocked(_ locked: Bool) {
        rotationLocked = locked
        // 锁定开关同时影响 CI 预览帧与 AVCaptureConnection，必须立即更新同一快照。
        syncPreviewConfig()
        let pos = position
        sessionQueue.async { [weak self] in self?.applyConnectionSettings(position: pos) }
    }
    /// 换镜头设备时重建协调器（官方要求：一协调器绑一设备）
    private func rebuildRotationCoordinator(for dev: AVCaptureDevice) {
        guard #available(iOS 17.0, *) else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.device === dev else { return }
            self.rotationObservation?.invalidate()
            let coordinator = AVCaptureDevice.RotationCoordinator(device: dev, previewLayer: nil)
            self.rotationCoordinator = coordinator
            // 先读当前值再观察（官方要点：KVO 只报后续变化）
            self.coordinatorCaptureAngle = coordinator.videoRotationAngleForHorizonLevelCapture
            self.syncPreviewConfig()
            let pos = self.position
            self.sessionQueue.async { [weak self] in self?.applyConnectionSettings(position: pos) }
            self.rotationObservation = coordinator.observe(
                \.videoRotationAngleForHorizonLevelCapture, options: .new
            ) { [weak self, weak coordinator] _, change in
                guard let angle = change.newValue else { return }
                DispatchQueue.main.async { [weak self, weak coordinator] in
                    guard let self, self.rotationCoordinator === coordinator else { return }
                    self.coordinatorCaptureAngle = angle
                    // 预览 CI 与照片/视频 connection 使用同一旋转角，避免前后摄各自猜方向。
                    self.syncPreviewConfig()
                    let pos = self.position
                    self.sessionQueue.async { [weak self] in
                        self?.applyConnectionSettings(position: pos)
                    }
                }
            }
        }
    }
    private var currentType: AVCaptureDevice.DeviceType = .builtInWideAngleCamera
    private var position: AVCaptureDevice.Position = .back
    private var configured = false
    /// 虚拟多摄设备（三摄/双广/双摄）：后摄全部焦段共用一个 input，
    /// 切焦段只改 videoZoomFactor 不重配 session（治切换卡顿），且系统按
    /// 变焦/光线/对焦距离自动选 constituent 镜头——3×/5× 近距离自动切主摄
    /// 对焦（物理长焦 minimumFocusDistance 大，单独用近处根本对不上，
    /// 这正是原相机 3×/5× 能对焦近处、本 App 此前不能的原因）。
    private var virtualBack: AVCaptureDevice?
    /// 虚拟设备中 1×（主摄）对应的 videoZoomFactor（switchOver 首值，通常 2）
    private var virtualWideZoom: CGFloat = 1
    private var lastDisplayFocal: CGFloat = 1
    private var lastBackLabel = "1×"
    /// input 缓存：前/后 input 对象复用，避免每次切换新建 AVCaptureDeviceInput
    private var inputCache: [String: AVCaptureDeviceInput] = [:]

    private var activeDelegates: [PhotoDelegate] = []
    private var movieDelegate: MovieDelegate?
    private var busyCount = 0
    private var countdownTimer: Timer?
    private var burstTimer: Timer?
    private var intervalTimer: Timer?
    private var doubleExpFirst: CIImage?
    private var halfFrameFirst: UIImage?
    nonisolated(unsafe) private var lastHistogramTime: CFTimeInterval = 0

    // Live Art 待配对状态
    private var liveAssetID: String?
    private var livePhotoData: Data?
    private var livePhotoMetadata: [String: Any] = [:]
    private var liveMovieURL: URL?
    private var liveMovieFailed = false
    private var livePhotoFinished = false

    // 预览配置快照（主线程写、videoQueue 读，锁保护；预览处理全程不在主线程）
    nonisolated(unsafe) private var previewConfig = HKPreviewConfig()
    nonisolated private let previewConfigLock = NSLock()
    func syncPreviewConfig() {
        let cfg = HKPreviewConfig(preset: preset, lut: lut, intensity: lutIntensity,
                                postAdjust: postAdjustLUT, ratio: effectiveRatio,
                                peaking: showPeaking, zebra: showZebra, isFront: isFront,
                                isPortrait: !deviceOrientation.isLandscape,
                                rotationAngle: rotationLocked ? 90
                                    : (coordinatorCaptureAngle ?? connectionRotationAngle),
                                lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled
                                    || ProcessInfo.processInfo.thermalState == .serious
                                    || ProcessInfo.processInfo.thermalState == .critical)
        previewConfigLock.lock(); previewConfig = cfg; previewConfigLock.unlock()
    }
    nonisolated func currentPreviewConfig() -> HKPreviewConfig {
        previewConfigLock.lock(); defer { previewConfigLock.unlock() }
        return previewConfig
    }

    // 预览节流 + Night ART 累积（videoQueue 访问）
    nonisolated(unsafe) private var lastFrameTime: CFTimeInterval = 0
    nonisolated(unsafe) private var previewInFlight = false
    nonisolated(unsafe) private var nightActive = false
    nonisolated(unsafe) private var nightImage: CIImage?
    nonisolated(unsafe) private var nightStart: CFTimeInterval = 0
    nonisolated(unsafe) private var nightAspectRatio: CGFloat = 65.0 / 24.0
    nonisolated(unsafe) private var lastNightProgress: Int = -1
    nonisolated(unsafe) private let nightLock = NSLock()

    // MARK: - 启动 / 配置

    private var observersRegistered = false
    private func registerObservers() {
        guard !observersRegistered else { return }
        observersRegistered = true
        let nc = NotificationCenter.default
        nc.addObserver(forName: AVCaptureSession.wasInterruptedNotification,
                       object: session, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.statusText = "相机被中断（来电/其他应用占用），恢复后自动继续" }
        }
        nc.addObserver(forName: AVCaptureSession.interruptionEndedNotification,
                       object: session, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.statusText = "相机已恢复"
                self?.resumeSession()
            }
        }
        nc.addObserver(forName: AVCaptureSession.runtimeErrorNotification,
                       object: session, queue: .main) { [weak self] note in
            let err = (note.userInfo?[AVCaptureSessionErrorKey] as? AVError)?.localizedDescription ?? ""
            Task { @MainActor in
                self?.statusText = "相机出错，正在恢复 \(err)"
                self?.sessionQueue.async { [weak self] in
                    guard let self, self.configured, !self.session.isRunning else { return }
                    self.session.startRunning()
                }
            }
        }
        nc.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification,
                       object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.syncPreviewConfig() }
        }
        nc.addObserver(forName: .NSProcessInfoPowerStateDidChange,
                       object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.syncPreviewConfig() }
        }
    }
    func start() {
        registerObservers()
        updateLocationTracking()
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            authorized = true
            permissionDenied = false
            configure()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    self?.authorized = granted
                    if granted { self?.configure() } else { self?.statusText = "未获得相机权限" }
                }
            }
        default:
            permissionDenied = true
            statusText = "相机权限被拒绝，请在系统设置中开启"
        }
    }

    private func discoverVirtualBack() {
        for type in [AVCaptureDevice.DeviceType.builtInTripleCamera,
                     .builtInDualWideCamera, .builtInDualCamera] {
            if let dev = AVCaptureDevice.default(type, for: .video, position: .back) {
                virtualBack = dev
                // constituent 顺序与 switchOver 对应：含超广时首个 switchOver
                // 即切到主摄的倍率 = 显示 1×；无超广（双摄）主摄即 1.0
                let hasUltra = dev.constituentDevices.contains { $0.deviceType == .builtInUltraWideCamera }
                if hasUltra, let first = dev.virtualDeviceSwitchOverVideoZoomFactors.first {
                    virtualWideZoom = CGFloat(truncating: first)
                } else {
                    virtualWideZoom = 1
                }
                return
            }
        }
        virtualBack = nil
        virtualWideZoom = 1
    }

    private func discoverLenses() {
        let types: [(String, AVCaptureDevice.DeviceType)] = [
            ("0.5×", .builtInUltraWideCamera),
            ("1×", .builtInWideAngleCamera),
            ("3×", .builtInTelephotoCamera),
        ]
        availableLenses = types.filter {
            AVCaptureDevice.default($0.1, for: .video, position: .back) != nil
        }.map { (label: $0.0, type: $0.1) }
    }

    private func configure() {
        if configured {
            sessionQueue.async { [weak self] in
                guard let self, !self.session.isRunning else { return }
                self.session.startRunning()
            }
            return
        }
        configured = true
        discoverVirtualBack()
        discoverLenses()
        let type = currentType
        let pos = position
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo
            self.attachDevice(type: type, position: pos)
            if pos == .back { self.applyDisplayZoom(1) }
            if self.session.canAddOutput(self.photoOutput) {
                self.session.addOutput(self.photoOutput)
                self.photoOutput.maxPhotoQualityPrioritization = .quality
                self.photoOutput.isHighResolutionCaptureEnabled = true
            }
            self.videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
            self.videoOutput.alwaysDiscardsLateVideoFrames = true
            self.videoOutput.setSampleBufferDelegate(self, queue: self.videoQueue)
            if self.session.canAddOutput(self.videoOutput) { self.session.addOutput(self.videoOutput) }
            if self.session.canAddOutput(self.movieOutput) { self.session.addOutput(self.movieOutput) }
            // Live 图声音：已授权麦克风时加音频 input（未授权不弹框，
            // 拍 Live 时再请求，见 ensureAudioInput）
            if AVCaptureDevice.authorizationStatus(for: .audio) == .authorized {
                self.addAudioInputIfNeeded()
            }
            self.session.commitConfiguration()
            self.applyConnectionSettings(position: pos)
            self.session.startRunning()
            let proRAW = self.photoOutput.isAppleProRAWSupported
            Task { @MainActor in self.supportsProRAW = proRAW }
        }
    }

    /// 在 sessionQueue 上调用；须处于 begin/commitConfiguration 之间（configure 首次除外亦可）。
    private func attachDevice(type: AVCaptureDevice.DeviceType, position pos: AVCaptureDevice.Position) {
        // 后摄优先虚拟多摄设备（焦段靠变焦实现，不再逐镜头换 input）
        let dev = (pos == .back ? virtualBack : nil)
            ?? AVCaptureDevice.default(type, for: .video, position: pos)
            ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: pos)
        guard let dev else { return }
        if device === dev, session.inputs.contains(where: { ($0 as? AVCaptureDeviceInput)?.device === dev }) {
            return // 已是该设备：零重配
        }
        let key = dev.uniqueID
        let input: AVCaptureDeviceInput
        if let cached = inputCache[key] {
            input = cached
        } else if let made = try? AVCaptureDeviceInput(device: dev) {
            input = made
            inputCache[key] = made
        } else { return }
        for old in session.inputs where (old as? AVCaptureDeviceInput)?.device.hasMediaType(.video) == true {
            session.removeInput(old)
        }
        if session.canAddInput(input) { session.addInput(input) }
        device = dev
        // 切镜头先作废旧协调器与旧角：否则切前摄瞬间 applyConnectionSettings
        // 拿后摄的角（90°）套前摄，画面歪/倒，直到异步重建才纠正；
        // 旧协调器 KVO 也可能在新角之后迟到覆盖。清掉后先走方向映射兜底。
        rotationObservation?.invalidate()
        rotationObservation = nil
        rotationCoordinator = nil
        coordinatorCaptureAngle = nil
        rebuildRotationCoordinator(for: dev)
        if pos == .back { currentType = dev.deviceType }
    }

    /// sessionQueue 调用；已有音频 input 时不重复加
    private func addAudioInputIfNeeded() {
        let hasAudio = session.inputs.contains {
            ($0 as? AVCaptureDeviceInput)?.device.hasMediaType(.audio) == true
        }
        guard !hasAudio,
              let mic = AVCaptureDevice.default(for: .audio),
              let input = try? AVCaptureDeviceInput(device: mic),
              session.canAddInput(input) else { return }
        session.addInput(input)
    }
    /// 显示倍率 → 当前设备 videoZoomFactor 并立即生效（sessionQueue 调用，
    /// 须在 input 已挂载后；lock 失败静默）。虚拟设备：display × 主摄 switchOver。
    private func applyDisplayZoom(_ display: CGFloat) {
        guard let dev = device else { return }
        let target: CGFloat
        if dev === virtualBack {
            target = display * virtualWideZoom
        } else {
            target = display
        }
        do {
            try dev.lockForConfiguration()
            let cap = min(dev.maxAvailableVideoZoomFactor, 25 * virtualWideZoom)
            dev.videoZoomFactor = min(max(target, 1), cap)
            dev.unlockForConfiguration()
        } catch {}
    }

    /// 设备方向 → 连接旋转角（传感器原生横屏：landscapeLeft=0）
    private var connectionRotationAngle: CGFloat {
        switch deviceOrientation {
        case .landscapeLeft: return 0
        case .landscapeRight: return 180
        case .portraitUpsideDown: return 270
        default: return 90
        }
    }
    /// 横屏手持时调用：预览/成片方向、画幅、对焦坐标一起切换
    func setDeviceOrientation(_ orientation: UIDeviceOrientation) {
        guard orientation.isPortrait || orientation.isLandscape,
              orientation != deviceOrientation else { return }
        deviceOrientation = orientation
        syncPreviewConfig()
        let pos = position
        sessionQueue.async { [weak self] in
            self?.applyConnectionSettings(position: pos)
        }
    }

    private func applyConnectionSettings(position pos: AVCaptureDevice.Position) {
        // 连接角：iOS 17+ 用 RotationCoordinator 的地平线水平角（官方推荐，
        // 前/后摄传感器方向差异由系统算，不再手写镜像角）；锁定竖屏时
        // 用竖屏角 90（前后同角）；iOS 16 回退方向映射表（portrait90/
        // landscapeLeft0/landscapeRight180/upsideDown270，前后同角）。
        // 连接角语义是「目标朝向」不是传感器原始旋转：90°=竖屏，
        // 前后摄同角（旧 videoOrientation 的 .portrait 亦前后同值）。
        // 此前锁定竖屏时前摄写死 270°，关自动横屏后前摄画面倒置；
        // 开自动横屏走协调器角所以正常。兜底映射同样前后同角。
        // 预览（videoOutput）与成片分开定角：
        // - 预览角由 deviceOrientation 映射，与控件翻转同一事件同步；
        //   此前预览也等协调器 KVO，与控件的加速度计判定差约 10°/数百毫秒，
        //   旋转时取景先转控件后转。videoOutput 改角要物理旋转像素并
        //   重配管线（官方文档），同值赋值也可能触发，故只在真变化时写。
        // - 成片（photo/movie）用协调器地平线角，只写 EXIF/轨道矩阵，
        //   不旋像素，便宜且与官方 AVCam 一致。
        // v1.5.3 旋转重做（官方清单）：videoOutput 连接角恒 0（传感器原生
        // 横向帧），不在连接上旋像素——前置 data output 实测无视 90°、
        // 改角还触发管线重构闪烁。预览帧在 CI 管线按方向+前后摄旋转
        // （见 captureOutput），与控件同一方向事件、同一帧生效。
        // 成片（photo/movie）用协调器地平线角，只写 EXIF/轨道矩阵。
        let previewAngle: CGFloat = 0
        let captureAngle: CGFloat = rotationLocked ? 90
            : (coordinatorCaptureAngle ?? connectionRotationAngle)
        for output in [videoOutput, movieOutput, photoOutput] as [AVCaptureOutput] {
            guard let conn = output.connection(with: .video) else { continue }
            let angle = output === videoOutput ? previewAngle : captureAngle
            if #available(iOS 17.0, *) {
                if conn.isVideoRotationAngleSupported(angle),
                   conn.videoRotationAngle != angle {
                    conn.videoRotationAngle = angle
                }
            } else if conn.isVideoOrientationSupported {
                let target: AVCaptureVideoOrientation
                switch angle {
                case 0: target = .landscapeRight
                case 180: target = .landscapeLeft
                case 270: target = .portraitUpsideDown
                default: target = .portrait
                }
                if conn.videoOrientation != target { conn.videoOrientation = target }
            }
            if conn.isVideoMirroringSupported {
                if conn.automaticallyAdjustsVideoMirroring {
                    conn.automaticallyAdjustsVideoMirroring = false
                }
                // 自绘预览在 CI 完成旋转后再按屏幕坐标水平镜像；
                // 若先在传感器坐标镜像，横屏旋转 90° 后会变成上下翻转。
                // 照片/Live 视频保持不镜像，与系统相机一致。
                let mirror = false
                if conn.isVideoMirrored != mirror {
                    conn.isVideoMirrored = mirror
                }
            }
        }
    }

    /// 批量重配 input：begin/commit 内一次完成挂载+变焦，连接设置与
    /// 对焦复位在同一 sessionQueue 块内紧随，避免多次配置变更的卡顿。
    private func reconfigureInput(type: AVCaptureDevice.DeviceType,
                                  position pos: AVCaptureDevice.Position,
                                  displayZoom: CGFloat? = nil) {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.attachDevice(type: type, position: pos)
            if let displayZoom { self.applyDisplayZoom(displayZoom) }
            self.session.commitConfiguration()
            self.applyConnectionSettings(position: pos)
            self.resetFocusExposure()
            let proRAW = self.photoOutput.isAppleProRAWSupported
            Task { @MainActor in self.supportsProRAW = proRAW }
        }
    }

    /// 焦段切换（0.5×/1×/3×/5×/25× 显示倍率）：虚拟多摄在位时只改
    /// videoZoomFactor，零 session 重配（治切换卡顿）；在前摄或物理镜头
    /// 回退时才重配 input，变焦在同一配置块内完成，不再延时补变焦。
    func setFocal(display: CGFloat, label: String) {
        position = .back
        isFront = false
        lensLabel = label
        lastDisplayFocal = display
        lastBackLabel = label
        zoomFactor = display
        torchOn = false
        syncPreviewConfig()
        if virtualBack != nil {
            sessionQueue.async { [weak self] in
                guard let self else { return }
                if self.device === self.virtualBack {
                    self.applyDisplayZoom(display)
                } else {
                    self.session.beginConfiguration()
                    self.attachDevice(type: .builtInWideAngleCamera, position: .back)
                    self.applyDisplayZoom(display)
                    self.session.commitConfiguration()
                    self.applyConnectionSettings(position: .back)
                    self.resetFocusExposure()
                }
            }
        } else {
            // 无虚拟设备回退：物理镜头 + 数字变焦（旧映射）
            let type: AVCaptureDevice.DeviceType
            let zoom: CGFloat
            switch display {
            case ..<0.75: type = .builtInUltraWideCamera; zoom = 1
            case ..<2: type = .builtInWideAngleCamera; zoom = 1
            case ..<4: type = .builtInTelephotoCamera; zoom = 1
            case ..<10: type = .builtInTelephotoCamera; zoom = 1.9
            default: type = .builtInTelephotoCamera; zoom = 8.3
            }
            if availableLenses.contains(where: { $0.type == type }) {
                reconfigureInput(type: type, position: .back, displayZoom: zoom)
            } else {
                reconfigureInput(type: .builtInWideAngleCamera, position: .back,
                                 displayZoom: display)
            }
        }
    }

    func switchLens(type: AVCaptureDevice.DeviceType, label: String) {
        // 兼容旧调用：按标签倍率走 setFocal
        let display = CGFloat(Double(label.replacingOccurrences(of: "×", with: "")) ?? 1)
        setFocal(display: display, label: label)
    }

    func toggleFrontBack() {
        isFront.toggle()
        position = isFront ? .front : .back
        torchOn = false
        if isFront { flashOn = false }
        syncPreviewConfig()
        if isFront {
            lensLabel = "前置"
            reconfigureInput(type: .builtInWideAngleCamera, position: .front)
        } else {
            lensLabel = lastBackLabel
            reconfigureInput(type: .builtInWideAngleCamera, position: .back,
                             displayZoom: lastDisplayFocal)
        }
    }

    // MARK: - 对焦 / 曝光 / 灯

    /// 切镜头后复位连续对焦/测光（长焦切换后点按对焦失效的修复之一：
    /// 旧设备残留的 autoFocus 锁定状态不再带到新镜头）
    private func resetFocusExposure() {
        guard let dev = device else { return }
        do {
            try dev.lockForConfiguration()
            // 关 subject area monitoring：开启时场景变化会把对焦点重置回
            // 中心，长焦上表现为点按对焦「没反应」；点按后保持用户对焦点。
            dev.isSubjectAreaChangeMonitoringEnabled = false
            dev.autoFocusRangeRestriction = .none
            if dev.isSmoothAutoFocusSupported {
                dev.isSmoothAutoFocusEnabled = true
            }
            if dev.isFocusPointOfInterestSupported {
                dev.focusPointOfInterest = CGPoint(x: 0.5, y: 0.5)
            }
            if dev.isFocusModeSupported(.continuousAutoFocus) {
                dev.focusMode = .continuousAutoFocus
            }
            if dev.isExposurePointOfInterestSupported {
                dev.exposurePointOfInterest = CGPoint(x: 0.5, y: 0.5)
            }
            if dev.isExposureModeSupported(.continuousAutoExposure) {
                dev.exposureMode = .continuousAutoExposure
            }
            // 预览帧率封顶 30fps（降处理负载，照片不受影响）
            let minDur = CMTime(value: 1, timescale: 30)
            let formatMinDur = dev.activeFormat.videoSupportedFrameRateRanges
                .map(\.minFrameDuration)
                .min { CMTimeCompare($0, $1) < 0 }
            if let formatMinDur, CMTimeCompare(formatMinDur, minDur) <= 0 {
                dev.activeVideoMinFrameDuration = minDur
            }
            dev.unlockForConfiguration()
        } catch {}
    }

    func focus(at normalized: CGPoint) {
        manualFocus = nil
        let manual = manualExposure
        let orientation = deviceOrientation
        let front = isFront
        let cropRatio = effectiveRatio
        // 预览是居中裁切后的画面：点按坐标先反映射回完整传感器坐标，
        // 宽画幅（XPAN）下否则对焦点系统性错位。传感器全幅竖 3:4/横 4:3。
        let fullRatio: CGFloat = orientation.isLandscape ? 4.0 / 3.0 : 3.0 / 4.0
        var mapped = normalized
        if cropRatio < fullRatio {
            let wf = cropRatio / fullRatio
            mapped.x = 0.5 + (normalized.x - 0.5) * wf
        } else if cropRatio > fullRatio {
            let hf = fullRatio / cropRatio
            mapped.y = 0.5 + (normalized.y - 0.5) * hf
        }
        let normalized = mapped
        // 在 sessionQueue 内取当前 device，避免切镜头瞬间拿到旧镜头
        sessionQueue.async { [weak self] in
            guard let self, let dev = self.device else { return }
            // 预览坐标 → 传感器坐标（按当前方向映射；前摄预览镜像先翻 x）
            let n = front ? CGPoint(x: 1 - normalized.x, y: normalized.y) : normalized
            let p: CGPoint
            switch orientation {
            case .landscapeLeft: p = n
            case .landscapeRight: p = CGPoint(x: 1 - n.x, y: 1 - n.y)
            case .portraitUpsideDown: p = CGPoint(x: 1 - n.y, y: n.x)
            default: p = CGPoint(x: n.y, y: 1 - n.x)
            }
            do {
                try dev.lockForConfiguration()
                // 可靠点按对焦：关 subject area monitoring（防对焦点被
                // 场景变化重置）、范围限制 .none（防长焦被限远距），
                // 设点 + 持续连续对焦——此前同 lock 内 continuous→设点→
                // autoFocus 三连被系统合并忽略，且单次对焦锁定后近处
                // 变化不再重对焦。虚拟多摄上系统按距离自动切 constituent
                // 镜头，3×/5× 近距离切主摄对焦（同原相机）。
                dev.isSubjectAreaChangeMonitoringEnabled = false
                dev.autoFocusRangeRestriction = .none
                if dev.isFocusPointOfInterestSupported {
                    dev.focusPointOfInterest = p
                    if dev.isFocusModeSupported(.continuousAutoFocus) {
                        dev.focusMode = .continuousAutoFocus
                    }
                }
                if dev.isExposurePointOfInterestSupported {
                    dev.exposurePointOfInterest = p
                    if !manual, dev.isExposureModeSupported(.continuousAutoExposure) {
                        dev.exposureMode = .continuousAutoExposure
                    }
                }
                dev.unlockForConfiguration()
            } catch {}
        }
    }

    func applyManualFocus() {
        guard let dev = device else { return }
        let value = manualFocus
        sessionQueue.async {
            do {
                try dev.lockForConfiguration()
                if let value {
                    if dev.isFocusModeSupported(.locked) {
                        dev.setFocusModeLocked(lensPosition: min(max(value, 0), 1), completionHandler: nil)
                    }
                } else if dev.isFocusModeSupported(.continuousAutoFocus) {
                    dev.focusMode = .continuousAutoFocus
                }
                dev.unlockForConfiguration()
            } catch {}
        }
    }

    func applyExposure() {
        guard let dev = device else { return }
        let manual = manualExposure, isoV = iso, shutter = shutterSeconds, ev = evBias
        sessionQueue.async {
            do {
                try dev.lockForConfiguration()
                if manual {
                    // 防闪退：custom 不支持/参数非有限/越界时 setExposureModeCustom
                    // 会抛 NSException 直接崩。逐项防御，不合格退回自动曝光。
                    guard dev.isExposureModeSupported(.custom),
                          isoV.isFinite, shutter.isFinite, shutter > 0 else {
                        if dev.isExposureModeSupported(.continuousAutoExposure) {
                            dev.exposureMode = .continuousAutoExposure
                        }
                        dev.unlockForConfiguration()
                        return
                    }
                    let fmt = dev.activeFormat
                    let clampedISO = min(max(isoV, fmt.minISO), fmt.maxISO)
                    var dur = CMTime(seconds: min(max(shutter, 1.0 / 8000), 1.0),
                                     preferredTimescale: 1_000_000)
                    if CMTimeCompare(dur, fmt.minExposureDuration) < 0 { dur = fmt.minExposureDuration }
                    if CMTimeCompare(dur, fmt.maxExposureDuration) > 0 { dur = fmt.maxExposureDuration }
                    // 曝光时长不得超过当前帧时长上限，否则同样抛异常
                    let maxFrame = dev.activeVideoMaxFrameDuration
                    if maxFrame.isValid, maxFrame.seconds > 0,
                       CMTimeCompare(dur, maxFrame) > 0 { dur = maxFrame }
                    guard dur.isValid, dur.seconds > 0, clampedISO.isFinite else {
                        dev.unlockForConfiguration()
                        return
                    }
                    dev.setExposureModeCustom(duration: dur, iso: clampedISO, completionHandler: nil)
                } else {
                    if dev.isExposureModeSupported(.continuousAutoExposure) {
                        dev.exposureMode = .continuousAutoExposure
                    }
                    let bias = min(max(ev, dev.minExposureTargetBias), dev.maxExposureTargetBias)
                    dev.setExposureTargetBias(bias, completionHandler: nil)
                }
                dev.unlockForConfiguration()
            } catch {}
        }
    }

    func toggleTorch() {
        guard let dev = device, dev.hasTorch, dev.isTorchAvailable else {
            statusText = "当前镜头不支持手电筒"
            return
        }
        torchOn.toggle()
        let on = torchOn
        sessionQueue.async {
            do {
                try dev.lockForConfiguration()
                dev.torchMode = on ? .on : .off
                dev.unlockForConfiguration()
            } catch {}
        }
    }

    func toggleFlash() {
        if !flashOn, device?.hasFlash != true {
            statusText = "当前镜头不支持闪光灯"
            flashOn = false
            return
        }
        flashOn.toggle()
    }

    /// 显示倍率变焦（捏合等调用）：虚拟设备按主摄 switchOver 换算。
    func setZoom(_ factor: CGFloat) { setZoomContinuous(display: factor) }

    /// 双指捏合连续变焦：0.5×–25× 显示倍率，同步焦段标签与边框信息。
    func setZoomContinuous(display: CGFloat) {
        let clamped = min(max(display, 0.5), 25)
        zoomFactor = clamped
        let label = clamped < 1 ? String(format: "%.1f×", Double(clamped))
            : (abs(clamped - clamped.rounded()) < 0.05
               ? String(format: "%.0f×", Double(clamped.rounded()))
               : String(format: "%.1f×", Double(clamped)))
        lensLabel = isFront ? "前置" : label
        if !isFront {
            lastDisplayFocal = clamped
            lastBackLabel = label
        }
        sessionQueue.async { [weak self] in
            self?.applyDisplayZoom(clamped)
        }
    }

    // MARK: - 忙碌状态

    private var busyGeneration = 0
    private func beginBusy() {
        busyCount += 1
        busyGeneration += 1
        let gen = busyGeneration
        refreshCapturing()
        // 超时兜底：delegate 永不回调时释放 busy，不再永久卡「处理中」
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in
            guard let self, self.busyGeneration == gen, self.busyCount > 0 else { return }
            self.busyCount = 0
            self.refreshCapturing()
            self.statusText = "拍摄超时，已恢复"
        }
    }

    private func endBusy() {
        busyCount = max(0, busyCount - 1)
        refreshCapturing()
    }

    private func refreshCapturing() {
        isCapturing = busyCount > 0 || burstTimer != nil || intervalTimer != nil || countdownTimer != nil
    }

    // MARK: - 拍摄入口

    func capture(timerSeconds: Int = 0) {
        guard authorized else { statusText = "相机未就绪"; return }
        guard session.isRunning else {
            statusText = "相机未运行，正在恢复…"
            resumeSession()
            return
        }
        guard countdownTimer == nil else { return }
        if timerSeconds > 0 {
            countdown = timerSeconds
            statusText = "\(timerSeconds) 秒后拍摄"
            countdownTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.countdownTick() }
            }
            refreshCapturing()
            return
        }
        performCapture()
    }

    private func countdownTick() {
        countdown -= 1
        if countdown <= 0 {
            countdown = 0
            countdownTimer?.invalidate()
            countdownTimer = nil
            refreshCapturing()
            performCapture()
        } else {
            statusText = "\(countdown) 秒后拍摄"
        }
    }

    private func performCapture() {
        // 多步模式不允许与上一张重叠；普通/快速可并发（连拍走单张通道）
        if busyCount > 0, mode != .normal, mode != .fast {
            statusText = "正在处理上一张…"
            return
        }
        // 开关以持久化值为准：设置页/顶部面板任一处关闭都立即生效
        livePhotoEnabled = UserDefaults.standard.bool(forKey: "xcam.livePhoto")
        if livePhotoEnabled, mode == .normal || mode == .fast || mode == .live {
            captureLive()
            return
        }
        switch mode {
        case .normal:
            captureSingle(quality: .quality, applyFrame: true, aspectOverride: nil,
                          upscaleFactor: nil, allowProRAW: true, message: "已保存到相册")
        case .fast:
            captureSingle(quality: .speed, applyFrame: false, aspectOverride: nil,
                          upscaleFactor: nil, allowProRAW: false, message: "已保存到相册")
        case .pano:
            captureSingle(quality: .quality, applyFrame: true, aspectOverride: .xpan,
                          upscaleFactor: nil, allowProRAW: true, message: "全景已保存")
        case .up:
            captureSingle(quality: .quality, applyFrame: true, aspectOverride: nil,
                          upscaleFactor: 2, allowProRAW: false, message: "UP 超高像素已保存")
        case .hq:
            captureHQ()
        case .hqRaw:
            captureHQRaw()
        case .night:
            captureNight()
        case .live:
            // Live 已关闭却仍停在 Live 模式：按普通拍照，不再出实况
            captureSingle(quality: .quality, applyFrame: true, aspectOverride: nil,
                          upscaleFactor: nil, allowProRAW: true, message: "已保存到相册")
        case .doubleExp:
            captureDoubleExp()
        case .halfFrame:
            captureHalfFrame()
        }
    }

    // MARK: 连拍 / 间隔

    func burstStart() {
        guard authorized, burstTimer == nil else { return }
        statusText = "连拍中…"
        burstShot()
        burstTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.burstShot() }
        }
        refreshCapturing()
    }

    func burstStop() {
        guard burstTimer != nil else { return }
        burstTimer?.invalidate()
        burstTimer = nil
        refreshCapturing()
        statusText = "连拍结束"
    }

    private func burstShot() {
        captureSingle(quality: .speed, applyFrame: true, aspectOverride: nil,
                      upscaleFactor: nil, allowProRAW: false, message: "连拍已保存")
    }

    func intervalStart(count: Int, seconds: Int) {
        guard authorized, intervalTimer == nil, count > 0, seconds > 0 else { return }
        intervalRemaining = count
        statusText = "间隔拍摄开始，共 \(count) 张"
        intervalTick()
        guard intervalRemaining > 0 else { return }
        intervalTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(seconds), repeats: true) { [weak self] _ in
            Task { @MainActor in self?.intervalTick() }
        }
        refreshCapturing()
    }

    func intervalStop() {
        guard intervalTimer != nil || intervalRemaining > 0 else { return }
        intervalTimer?.invalidate()
        intervalTimer = nil
        intervalRemaining = 0
        refreshCapturing()
        statusText = "间隔拍摄已停止"
    }

    private func intervalTick() {
        guard intervalRemaining > 0 else {
            intervalTimer?.invalidate()
            intervalTimer = nil
            refreshCapturing()
            return
        }
        intervalRemaining -= 1
        performCapture()
        if intervalRemaining == 0 {
            intervalTimer?.invalidate()
            intervalTimer = nil
            refreshCapturing()
            statusText = "间隔拍摄完成"
        } else {
            statusText = "间隔拍摄中，剩余 \(intervalRemaining) 张"
        }
    }

    // MARK: - 底层单张拍摄

    private enum RawMode { case none, proRAW, bayerPlusJPEG }

    struct PhotoResult {
        var processedData: Data?
        var rawData: Data?
        var metadata: [String: Any] = [:]
        var error: String?
    }

    private func capturePhotoData(quality: AVCapturePhotoOutput.QualityPrioritization,
                                  rawMode: RawMode,
                                  highResolution: Bool,
                                  completion: @escaping @MainActor (PhotoResult) -> Void) {
        let settings: AVCapturePhotoSettings
        switch rawMode {
        case .bayerPlusJPEG:
            guard let rawType = photoOutput.availableRawPhotoPixelFormatTypes.first(where: {
                AVCapturePhotoOutput.isBayerRAWPixelFormat($0)
            }) else {
                completion(PhotoResult(error: "设备不支持 Bayer RAW"))
                return
            }
            settings = AVCapturePhotoSettings(rawPixelFormatType: rawType,
                                              processedFormat: [AVVideoCodecKey: AVVideoCodecType.jpeg])
        case .proRAW, .none:
            settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
            if photoOutput.isAppleProRAWSupported {
                photoOutput.isAppleProRAWEnabled = (rawMode == .proRAW)
            }
        }
        settings.photoQualityPrioritization = quality
        // 无条件抑制系统快门声：选品牌快门声时只响 App 声音、关闭时全静音，
        // 避免 App 声与系统自带拍照音同时响（系统不支持抑制时无法消除叠加）
        if #available(iOS 18.0, *), photoOutput.isShutterSoundSuppressionSupported {
            settings.isShutterSoundSuppressionEnabled = true
        }
        settings.isHighResolutionPhotoEnabled = highResolution && rawMode == .none
        if flashOn, device?.hasFlash == true {
            settings.flashMode = .on
        } else {
            settings.flashMode = .off
        }
        var delegateRef: PhotoDelegate?
        let delegate = PhotoDelegate { [weak self] result in
            Task { @MainActor in
                guard let self else { return }
                self.activeDelegates.removeAll { $0 === delegateRef }
                completion(result)
            }
        }
        delegateRef = delegate
        activeDelegates.append(delegate)
        photoOutput.capturePhoto(with: settings, delegate: delegate)
    }

    private func ciImage(from data: Data) -> CIImage? {
        // 前摄成片方向由 photoOutput 连接角（镜像-90°）决定，此处不叠加旋转
        CIImage(data: data, options: [.applyOrientationProperty: true])
    }

    // MARK: 单张（普通 / 快速 / 全景 / UP / 连拍）

    private func captureSingle(quality: AVCapturePhotoOutput.QualityPrioritization,
                               applyFrame: Bool,
                               aspectOverride: AspectMode?,
                               upscaleFactor: CGFloat?,
                               allowProRAW: Bool,
                               message: String) {
        beginBusy()
        let rawMode: RawMode = (allowProRAW && useProRAW && supportsProRAW) ? .proRAW : .none
        capturePhotoData(quality: quality, rawMode: rawMode, highResolution: quality == .quality) { [weak self] result in
            guard let self else { return }
            if rawMode == .proRAW, let raw = result.rawData, result.processedData == nil {
                // 纯 ProRAW DNG：不套滤镜直接存
                self.saveAssets([[ (.photo, raw) ]], thumbnail: self.thumbnail(fromRawData: raw),
                                message: "ProRAW DNG 已保存（原始数据，未套滤镜）") { [weak self] in
                    self?.endBusy()
                }
                return
            }
            guard let data = result.processedData, let ci = self.ciImage(from: data) else {
                self.statusText = result.error.map { "拍摄失败：\($0)" } ?? "拍摄失败"
                self.endBusy()
                return
            }
            self.processAndSave(ci: ci, metadata: result.metadata, applyFrame: applyFrame,
                                aspectOverride: aspectOverride, upscaleFactor: upscaleFactor,
                                alreadyProcessed: false, extraRawData: result.rawData,
                                message: result.rawData != nil ? "ProRAW DNG + JPEG 已保存" : message) { [weak self] in
                self?.endBusy()
            }
        }
    }

    // MARK: HQ 多帧

    private func captureHQ() {
        beginBusy()
        statusText = "HQ 多帧拍摄中 0/4"
        var frames: [CIImage] = []
        var metadata: [String: Any] = [:]
        func next() {
            if frames.count >= 4 {
                finish()
                return
            }
            capturePhotoData(quality: .quality, rawMode: .none, highResolution: true) { [weak self] result in
                guard let self else { return }
                if let data = result.processedData, let ci = self.ciImage(from: data) {
                    frames.append(ci)
                    metadata = result.metadata
                    self.statusText = "HQ 多帧拍摄中 \(frames.count)/4"
                    next()
                } else if frames.isEmpty {
                    self.statusText = result.error.map { "HQ 拍摄失败：\($0)" } ?? "HQ 拍摄失败"
                    self.endBusy()
                } else {
                    finish() // 用已拍到的帧合成
                }
            }
        }
        func finish() {
            guard let merged = ImagePipeline.average(frames) else {
                statusText = "HQ 合成失败"
                endBusy()
                return
            }
            let note = frames.count < 4 ? "HQ 多帧（\(frames.count) 张）已保存" : "HQ 多帧已保存"
            processAndSave(ci: merged, metadata: metadata, applyFrame: true, aspectOverride: nil,
                           upscaleFactor: nil, alreadyProcessed: false, extraRawData: nil,
                           message: note) { [weak self] in self?.endBusy() }
        }
        next()
    }

    // MARK: HQ RAW

    private func captureHQRaw() {
        beginBusy()
        let hasBayer = photoOutput.availableRawPhotoPixelFormatTypes.contains {
            AVCapturePhotoOutput.isBayerRAWPixelFormat($0)
        }
        if !hasBayer {
            statusText = "设备不支持 Bayer RAW，仅保存 JPEG"
        }
        capturePhotoData(quality: .quality, rawMode: hasBayer ? .bayerPlusJPEG : .none,
                         highResolution: false) { [weak self] result in
            guard let self else { return }
            guard let data = result.processedData, let ci = self.ciImage(from: data) else {
                self.statusText = result.error.map { "HQ RAW 拍摄失败：\($0)" } ?? "HQ RAW 拍摄失败"
                self.endBusy()
                return
            }
            let message = result.rawData != nil ? "HQ RAW：DNG + JPEG 已保存"
                : "设备不支持 Bayer RAW，仅保存 JPEG"
            self.processAndSave(ci: ci, metadata: result.metadata, applyFrame: true, aspectOverride: nil,
                                upscaleFactor: nil, alreadyProcessed: false,
                                extraRawData: result.rawData, message: message) { [weak self] in
                self?.endBusy()
            }
        }
    }

    // MARK: 双曝光

    private func captureDoubleExp() {
        beginBusy()
        capturePhotoData(quality: .quality, rawMode: .none, highResolution: true) { [weak self] result in
            guard let self else { return }
            guard let data = result.processedData, let ci = self.ciImage(from: data) else {
                self.statusText = result.error.map { "双曝光拍摄失败：\($0)" } ?? "双曝光拍摄失败"
                self.endBusy()
                return
            }
            let processed = ImagePipeline.apply(
                ImagePipeline.crop(ci, ratio: self.effectiveRatio),
                preset: self.preset, lut: self.lut, intensity: self.lutIntensity,
                grain: self.grainAmount, postAdjust: self.postAdjustLUT)
            if let first = self.doubleExpFirst {
                self.doubleExpFirst = nil
                self.doubleExpStage = 0
                let blended = ImagePipeline.average([first, processed]) ?? processed
                self.processAndSave(ci: blended, metadata: result.metadata, applyFrame: true,
                                    aspectOverride: nil, upscaleFactor: nil, alreadyProcessed: true,
                                    extraRawData: nil, message: "双曝光已保存") { [weak self] in
                    self?.endBusy()
                }
            } else {
                self.doubleExpFirst = processed
                self.doubleExpStage = 1
                self.statusText = "双曝光第一张已暂存，再拍一张完成混合"
                self.endBusy()
            }
        }
    }

    // MARK: 半格组（两张并排印同一格）
    private func captureHalfFrame() {
        beginBusy()
        capturePhotoData(quality: .quality, rawMode: .none, highResolution: true) { [weak self] result in
            guard let self else { return }
            guard let data = result.processedData, let ci = self.ciImage(from: data) else {
                self.statusText = "半格拍摄失败"
                self.endBusy()
                return
            }
            let processed = ImagePipeline.apply(
                ImagePipeline.crop(ci, ratio: self.effectiveRatio),
                preset: self.preset, lut: self.lut, intensity: self.lutIntensity,
                grain: self.grainAmount, postAdjust: self.postAdjustLUT)
            let ctx = CIContext()
            guard let cg = ctx.createCGImage(processed, from: processed.extent) else {
                self.statusText = "半格处理失败"; self.endBusy(); return
            }
            let image = UIImage(cgImage: cg)
            if let first = self.halfFrameFirst {
                self.halfFrameFirst = nil
                self.halfFrameStage = 0
                let composite = SpectralDarkroom.halfFrameComposite(first, image, label: "HALF FRAME")
                if let compCI = CIImage(image: composite) {
                    self.processAndSave(ci: compCI, metadata: result.metadata, applyFrame: false,
                                        aspectOverride: nil, upscaleFactor: nil, alreadyProcessed: true,
                                        extraRawData: nil, message: "半格组已合成保存") { [weak self] in
                        self?.endBusy()
                    }
                } else { self.endBusy() }
            } else {
                self.halfFrameFirst = image
                self.halfFrameStage = 1
                self.statusText = "半格第一张已暂存，再拍第二张合成"
                self.endBusy()
            }
        }
    }

    // MARK: Night ART（视频帧 3 秒取亮累积，累积在 videoQueue 的 delegate 里）

    private func captureNight() {
        guard previewImage != nil else { statusText = "相机未就绪"; return }
        beginBusy()
        nightLock.lock()
        nightActive = true
        nightImage = nil
        nightStart = CACurrentMediaTime()
        nightAspectRatio = effectiveRatio
        lastNightProgress = -1
        nightLock.unlock()
        statusText = "Night ART 累积中 0%"
    }

    private func finishNight(image: CIImage?) {
        guard let image else {
            statusText = "Night ART 失败：未采集到帧"
            endBusy()
            return
        }
        processAndSave(ci: image, metadata: [:], applyFrame: true, aspectOverride: nil,
                       upscaleFactor: nil, alreadyProcessed: false, extraRawData: nil,
                       message: "Night ART 已保存") { [weak self] in self?.endBusy() }
    }

    // MARK: Live Art（照片 + 3 秒视频，content identifier 配对）

    private func captureLive() {
        guard !movieOutput.isRecording else { statusText = "Live 图录制中…"; return }
        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] _ in
                Task { @MainActor in self?.captureLive() }
            }
            return
        }
        if AVCaptureDevice.authorizationStatus(for: .audio) == .authorized {
            sessionQueue.async { [weak self] in
                guard let self else { return }
                self.session.beginConfiguration()
                self.addAudioInputIfNeeded()
                self.session.commitConfiguration()
            }
        }
        beginBusy()
        let assetID = UUID().uuidString
        liveAssetID = assetID
        livePhotoData = nil
        livePhotoMetadata = [:]
        liveMovieURL = nil
        liveMovieFailed = false
        livePhotoFinished = false
        statusText = "Live 图录制中…"

        // 视频侧 content identifier 元数据（与照片 MakerApple 17 配对）
        let idItem = AVMutableMetadataItem()
        idItem.keySpace = .quickTimeMetadata
        idItem.key = AVMetadataKey.quickTimeMetadataKeyContentIdentifier.rawValue as NSString
        idItem.value = assetID as NSString
        idItem.dataType = kCMMetadataBaseDataType_UTF8 as String
        let stillItem = AVMutableMetadataItem()
        stillItem.keySpace = .quickTimeMetadata
        stillItem.key = "com.apple.quicktime.still-image-time" as NSString
        stillItem.value = NSNumber(value: 0)
        stillItem.dataType = kCMMetadataBaseDataType_SInt8 as String
        movieOutput.metadata = [idItem, stillItem]

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("hasslekam-live-\(assetID).mov")
        try? FileManager.default.removeItem(at: url)
        let delegate = MovieDelegate { [weak self] fileURL, error in
            Task { @MainActor in self?.liveMovieFinished(url: fileURL, error: error) }
        }
        movieDelegate = delegate
        movieOutput.startRecording(to: url, recordingDelegate: delegate)

        capturePhotoData(quality: .quality, rawMode: .none, highResolution: false) { [weak self] result in
            guard let self, self.liveAssetID == assetID else { return }
            self.livePhotoData = result.processedData
            self.livePhotoMetadata = result.metadata
            self.livePhotoFinished = true
            self.tryFinishLive()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            Task { @MainActor in
                guard let self, self.liveAssetID == assetID, self.movieOutput.isRecording else { return }
                self.movieOutput.stopRecording()
            }
        }
    }

    private func liveMovieFinished(url: URL, error: Error?) {
        movieDelegate = nil
        if error != nil || !FileManager.default.fileExists(atPath: url.path) {
            liveMovieFailed = true
            liveMovieURL = nil
        } else {
            liveMovieURL = url
        }
        tryFinishLive()
    }

    private func tryFinishLive() {
        guard let assetID = liveAssetID, livePhotoFinished,
              liveMovieURL != nil || liveMovieFailed else { return }
        let photoData = livePhotoData
        let metadata = livePhotoMetadata
        let movieURL = liveMovieURL
        liveAssetID = nil
        livePhotoData = nil
        liveMovieURL = nil
        livePhotoFinished = false
        liveMovieFailed = false

        guard let photoData, let ci = ciImage(from: photoData) else {
            if let movieURL {
                saveVideoFile(movieURL, message: "Live 图照片失败，仅保存视频") { [weak self] in
                    try? FileManager.default.removeItem(at: movieURL)
                    self?.endBusy()
                }
            } else {
                statusText = "Live 图拍摄失败"
                endBusy()
            }
            return
        }
        // 照片套滤镜裁切 + 模式边框（实况照片相框），嵌入配对标识后与视频存为 Live Photo
        let preset = preset, lut = lut, intensity = lutIntensity, ratio = effectiveRatio
        let grain = grainAmount, postAdjust = postAdjustLUT
        let frameStyle = frameStyle, modeName = modeName, frameText = frameText
        let gpsLocation = effectiveLocationEnabled ? lastLocation : nil
        let artistName = frameText.photographerName, copyrightText = frameText.copyrightText
        let locationText = locationTextForFrame
        let aspectLabel = aspect.rawValue, isoV = iso, shutter = shutterSeconds, focal = lensLabel
        let quality = jpegQuality
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var img = ImagePipeline.crop(ci, ratio: ratio)
            img = ImagePipeline.apply(img, preset: preset, lut: lut, intensity: intensity,
                                      grain: grain, postAdjust: postAdjust)
            guard let cg = ImagePipeline.context.createCGImage(img, from: img.extent) else {
                Task { @MainActor in
                    self?.statusText = "Live 图处理失败"
                    if let movieURL { try? FileManager.default.removeItem(at: movieURL) }
                    self?.endBusy()
                }
                return
            }
            var ui = UIImage(cgImage: cg)
            if frameStyle != .none {
                ui = FrameRenderer.render(photo: ui, style: frameStyle, aspectLabel: aspectLabel,
                                          presetName: lut?.name ?? preset.name,
                                          iso: isoV, shutter: shutter, focal: focal,
                                          modeName: modeName, locationText: locationText, text: frameText)
            }
            let jpeg = ui.jpegData(compressionQuality: quality) ?? Data()
            let final = Self.embedMetadata(data: jpeg, sourceMetadata: metadata,
                                           makerAppleID: assetID,
                                           pixelSize: CGSize(width: ui.size.width * ui.scale, height: ui.size.height * ui.scale),
                                           location: gpsLocation, artist: artistName,
                                           copyright: copyrightText) ?? jpeg
            let thumb = Self.makeThumbnail(ui)
            Task { @MainActor in
                guard let self else { return }
                self.lastThumbnail = thumb
                self.developImage = thumb
                self.developToken += 1
                if let movieURL {
                    // Live 视频同步套当前滤镜（与静态图一致）
                    self.filterLiveMovie(url: movieURL, assetID: assetID,
                                         preset: preset, lut: lut, intensity: intensity,
                                         postAdjust: postAdjust, ratio: ratio) { [weak self] filteredURL in
                        guard let self else { return }
                        let useURL = filteredURL ?? movieURL
                        self.saveLivePhoto(photoData: final, movieURL: useURL) { [weak self] in
                            try? FileManager.default.removeItem(at: movieURL)
                            if let filteredURL { try? FileManager.default.removeItem(at: filteredURL) }
                            self?.endBusy()
                        }
                    }
                } else {
                    self.saveAssets([[ (.photo, final) ]], thumbnail: thumb,
                                    message: "Live 图视频失败，仅保存照片") { [weak self] in
                        self?.endBusy()
                    }
                }
            }
        }
    }

    // MARK: - 处理与保存

    private func processAndSave(ci: CIImage, metadata: [String: Any], applyFrame: Bool,
                                aspectOverride: AspectMode?, upscaleFactor: CGFloat?,
                                alreadyProcessed: Bool, extraRawData: Data?,
                                message: String,
                                completion: @escaping @MainActor () -> Void) {
        let preset = preset, lut = lut, intensity = lutIntensity
        let grain = grainAmount, postAdjust = postAdjustLUT, modeName = modeName
        let aspect = aspectOverride ?? aspect
        let frameStyle = frameStyle
        let frameText = frameText
        let gpsLocation = effectiveLocationEnabled ? lastLocation : nil
        let artistName = frameText.photographerName, copyrightText = frameText.copyrightText
        let locationText = locationTextForFrame
        let isoV = iso, shutter = shutterSeconds, focal = lensLabel
        let useHEIF = useHEIF, quality = jpegQuality
        let portraitBlur = portraitBlur
        let saveOriginal = saveOriginal
        let cropRatio = ratio(for: aspect)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            var img = ci
            if !alreadyProcessed {
                img = ImagePipeline.crop(img, ratio: cropRatio)
                img = ImagePipeline.apply(img, preset: preset, lut: lut, intensity: intensity,
                                          grain: grain, postAdjust: postAdjust)
            }
            if portraitBlur {
                img = ImagePipeline.portraitBlur(img)
            }
            if let upscaleFactor {
                img = ImagePipeline.superResolve(img, scale: upscaleFactor)
            }
            guard let cg = ImagePipeline.context.createCGImage(img, from: img.extent) else {
                Task { @MainActor in
                    self?.statusText = "图像处理失败"
                    completion()
                }
                return
            }
            var ui = UIImage(cgImage: cg)
            if applyFrame, frameStyle != .none {
                ui = FrameRenderer.render(photo: ui, style: frameStyle, aspectLabel: aspect.rawValue,
                                          presetName: lut?.name ?? preset.name,
                                          iso: isoV, shutter: shutter, focal: focal,
                                          modeName: modeName, locationText: locationText, text: frameText)
            }
            var finalMessage = message
            var encoded: Data?
            if useHEIF {
                encoded = Self.heifData(from: ui, quality: quality)
                if encoded == nil {
                    finalMessage += "（HEIF 编码失败，已存 JPEG）"
                }
            }
            if encoded == nil {
                encoded = ui.jpegData(compressionQuality: quality)
            }
            guard let data = encoded else {
                Task { @MainActor in
                    self?.statusText = "图像编码失败"
                    completion()
                }
                return
            }
            let pixelSize = CGSize(width: ui.size.width * ui.scale, height: ui.size.height * ui.scale)
            let finalData = Self.embedMetadata(data: data, sourceMetadata: metadata,
                                               makerAppleID: nil, pixelSize: pixelSize,
                                               location: gpsLocation, artist: artistName,
                                               copyright: copyrightText) ?? data
            // 保存原图：未裁切/未滤镜/无边框的原始画面另存一张（同 EXIF 口径）
            var originalData: Data? = nil
            if saveOriginal, let ocg = ImagePipeline.context.createCGImage(ci, from: ci.extent) {
                let oui = UIImage(cgImage: ocg)
                if let ojpeg = oui.jpegData(compressionQuality: quality) {
                    originalData = Self.embedMetadata(
                        data: ojpeg, sourceMetadata: metadata, makerAppleID: nil,
                        pixelSize: CGSize(width: oui.size.width * oui.scale,
                                          height: oui.size.height * oui.scale),
                        location: gpsLocation, artist: artistName,
                        copyright: copyrightText) ?? ojpeg
                }
            }
            let thumb = Self.makeThumbnail(ui)
            Task { @MainActor in
                guard let self else { completion(); return }
                var assets: [[(PHAssetResourceType, Data)]] = [[(.photo, finalData)]]
                if let originalData {
                    assets.append([(.photo, originalData)])
                }
                if let extraRawData {
                    assets.append([(.photo, extraRawData)])
                }
                self.saveAssets(assets, thumbnail: thumb, message: finalMessage, completion: completion)
            }
        }
    }

    private static func heifData(from image: UIImage, quality: Double) -> Data? {
        guard let ci = CIImage(image: image),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let key = CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String)
        return ImagePipeline.context.heifRepresentation(
            of: ci, format: .RGBA8, colorSpace: colorSpace,
            options: [key: NSNumber(value: quality)])
    }

    private static func makeThumbnail(_ image: UIImage) -> UIImage {
        let targetWidth: CGFloat = 720
        guard image.size.width > targetWidth else { return image }
        let scale = targetWidth / image.size.width
        let size = CGSize(width: targetWidth, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    private func thumbnail(fromRawData data: Data) -> UIImage? {
        if let previewImage { return Self.makeThumbnail(previewImage) }
        guard let ci = CIImage(data: data), ci.extent.width > 0 else { return nil }
        let scale = 400 / ci.extent.width
        let scaled = ci.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cg = ImagePipeline.context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg)
    }

    /// 每个内层数组 = 一个相册资产（可含多个 resource）。
    private func saveAssets(_ assets: [[(PHAssetResourceType, Data)]],
                            thumbnail: UIImage?, message: String,
                            completion: @escaping @MainActor () -> Void) {
        if let cap = try? URL(fileURLWithPath: NSHomeDirectory())
            .resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
            .volumeAvailableCapacityForImportantUsage, cap < 20_000_000 {
            statusText = "存储空间不足（剩余不足 20MB），照片未保存"
            completion()
            return
        }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in
                    self?.statusText = "未获得相册权限"
                    completion()
                }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                for resources in assets {
                    let req = PHAssetCreationRequest.forAsset()
                    for (type, data) in resources {
                        req.addResource(with: type, data: data, options: nil)
                    }
                }
            } completionHandler: { ok, error in
                Task { @MainActor in
                    if ok, let thumbnail {
                        self?.lastThumbnail = thumbnail
                        self?.developImage = thumbnail
                        self?.developToken += 1
                    }
                    self?.statusText = ok ? message : "保存失败：\(error?.localizedDescription ?? "未知原因")"
                    completion()
                }
            }
        }
    }

    /// 给 Live 图的 3 秒视频套与静态图相同的滤镜，保留配对元数据；失败返回 nil 用原视频
    private func filterLiveMovie(url: URL, assetID: String, preset: FilmPreset,
                                 lut: CubeLUT?, intensity: Double, postAdjust: Bool,
                                 ratio: CGFloat = 0,
                                 completion: @escaping @MainActor (URL?) -> Void) {
        let asset = AVURLAsset(url: url)
        guard let export = AVAssetExportSession(asset: asset,
                                                presetName: AVAssetExportPresetHighestQuality) else {
            Task { @MainActor in completion(nil) }; return
        }
        let out = FileManager.default.temporaryDirectory
            .appendingPathComponent("hasslekam-live-filtered-\(assetID).mov")
        try? FileManager.default.removeItem(at: out)
        export.outputURL = out
        export.outputFileType = .mov
        export.shouldOptimizeForNetworkUse = false
        let idItem = AVMutableMetadataItem()
        idItem.keySpace = .quickTimeMetadata
        idItem.key = AVMetadataKey.quickTimeMetadataKeyContentIdentifier.rawValue as NSString
        idItem.value = assetID as NSString
        idItem.dataType = kCMMetadataBaseDataType_UTF8 as String
        let stillItem = AVMutableMetadataItem()
        stillItem.keySpace = .quickTimeMetadata
        stillItem.key = "com.apple.quicktime.still-image-time" as NSString
        stillItem.value = NSNumber(value: 0)
        stillItem.dataType = kCMMetadataBaseDataType_SInt8 as String
        export.metadata = [idItem, stillItem]
        let composition = AVMutableVideoComposition(asset: asset) { request in
            let src = request.sourceImage.clampedToExtent()
            let filtered = ImagePipeline.applyPreview(src, preset: preset, lut: lut,
                                                      intensity: intensity, postAdjust: postAdjust)
            // 与静态图同一画幅居中裁切，长按播放不再跳全画幅
            let out = ratio > 0 ? ImagePipeline.crop(filtered, ratio: ratio)
                                : filtered.cropped(to: request.sourceImage.extent)
            request.finish(with: out, context: nil)
        }
        if ratio > 0, let track = asset.tracks(withMediaType: .video).first {
            let nat = track.naturalSize.applying(track.preferredTransform)
            let w = abs(nat.width), h = abs(nat.height)
            if w > 0, h > 0 {
                composition.renderSize = w / h > ratio
                    ? CGSize(width: (h * ratio / 2).rounded() * 2, height: h)
                    : CGSize(width: w, height: (w / ratio / 2).rounded() * 2)
            }
        }
        export.videoComposition = composition
        export.exportAsynchronously {
            let ok = export.status == .completed
                && FileManager.default.fileExists(atPath: out.path)
            Task { @MainActor in completion(ok ? out : nil) }
        }
    }

    private func saveLivePhoto(photoData: Data, movieURL: URL,
                               completion: @escaping @MainActor () -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in
                    self?.statusText = "未获得相册权限"
                    completion()
                }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                let req = PHAssetCreationRequest.forAsset()
                req.addResource(with: .photo, data: photoData, options: nil)
                req.addResource(with: .pairedVideo, fileURL: movieURL, options: nil)
            } completionHandler: { ok, error in
                if ok {
                    Task { @MainActor in
                        self?.statusText = "Live Photo 已保存"
                        completion()
                    }
                } else {
                    // 配对失败：照片与视频分别保存
                    PHPhotoLibrary.shared().performChanges {
                        let photoReq = PHAssetCreationRequest.forAsset()
                        photoReq.addResource(with: .photo, data: photoData, options: nil)
                        let videoReq = PHAssetCreationRequest.forAsset()
                        videoReq.addResource(with: .video, fileURL: movieURL, options: nil)
                    } completionHandler: { ok2, _ in
                        Task { @MainActor in
                            self?.statusText = ok2 ? "Live Photo 配对失败，已分别保存照片和视频" : "保存失败：\(error?.localizedDescription ?? "未知原因")"
                            completion()
                        }
                    }
                }
            }
        }
    }

    private func saveVideoFile(_ url: URL, message: String,
                               completion: @escaping @MainActor () -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { [weak self] status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in
                    self?.statusText = "未获得相册权限"
                    completion()
                }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                let req = PHAssetCreationRequest.forAsset()
                req.addResource(with: .video, fileURL: url, options: nil)
            } completionHandler: { ok, error in
                Task { @MainActor in
                    self?.statusText = ok ? message : "保存失败：\(error?.localizedDescription ?? "未知原因")"
                    completion()
                }
            }
        }
    }

    /// 把源照片的 EXIF/TIFF 嵌入成片；方向已烘焙进像素，统一写 1；尺寸按成片修正。
    private static func embedMetadata(data: Data, sourceMetadata: [String: Any],
                                      makerAppleID: String?, pixelSize: CGSize,
                                      location: CLLocation? = nil,
                                      artist: String = "", copyright: String = "") -> Data? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let type = CGImageSourceGetType(src) else { return nil }
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, type, 1, nil) else { return nil }
        var props = (CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any]) ?? [:]
        if var exif = sourceMetadata[kCGImagePropertyExifDictionary as String] as? [String: Any] {
            exif[kCGImagePropertyExifPixelXDimension as String] = Int(pixelSize.width)
            exif[kCGImagePropertyExifPixelYDimension as String] = Int(pixelSize.height)
            props[kCGImagePropertyExifDictionary as String] = exif
        }
        if var tiff = sourceMetadata[kCGImagePropertyTIFFDictionary as String] as? [String: Any] {
            tiff[kCGImagePropertyTIFFOrientation as String] = 1
            props[kCGImagePropertyTIFFDictionary as String] = tiff
        }
        // 拍摄者 / 版权写入 TIFF Artist / Copyright
        if !artist.isEmpty || !copyright.isEmpty {
            var tiff = (props[kCGImagePropertyTIFFDictionary as String] as? [String: Any]) ?? [:]
            if !artist.isEmpty { tiff[kCGImagePropertyTIFFArtist as String] = artist }
            if !copyright.isEmpty { tiff[kCGImagePropertyTIFFCopyright as String] = copyright }
            props[kCGImagePropertyTIFFDictionary as String] = tiff
        }
        // GPS 写入 EXIF GPS 字典（经纬度/海拔/时间）
        if let loc = location {
            let lat = loc.coordinate.latitude, lon = loc.coordinate.longitude
            let fmt = DateFormatter()
            fmt.dateFormat = "yyyy:MM:dd"
            fmt.timeZone = TimeZone(secondsFromGMT: 0)
            let tfmt = DateFormatter()
            tfmt.dateFormat = "HH:mm:ss"
            tfmt.timeZone = TimeZone(secondsFromGMT: 0)
            props[kCGImagePropertyGPSDictionary as String] = [
                kCGImagePropertyGPSLatitude as String: abs(lat),
                kCGImagePropertyGPSLatitudeRef as String: lat >= 0 ? "N" : "S",
                kCGImagePropertyGPSLongitude as String: abs(lon),
                kCGImagePropertyGPSLongitudeRef as String: lon >= 0 ? "E" : "W",
                kCGImagePropertyGPSAltitude as String: abs(loc.altitude),
                kCGImagePropertyGPSAltitudeRef as String: loc.altitude >= 0 ? 0 : 1,
                kCGImagePropertyGPSDateStamp as String: fmt.string(from: loc.timestamp),
                kCGImagePropertyGPSTimeStamp as String: tfmt.string(from: loc.timestamp),
            ] as [String: Any]
        }
        props[kCGImagePropertyOrientation as String] = 1
        if let makerAppleID {
            props[kCGImagePropertyMakerAppleDictionary as String] = ["17": makerAppleID]
        }
        CGImageDestinationAddImageFromSource(dest, src, 0, props as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return out as Data
    }

    // MARK: - 预览辅助（斑马纹 / 峰值对焦 / 直方图）

    nonisolated private func colorizedMask(_ mask: CIImage, red: Double, green: Double, blue: Double,
                               alpha: Double) -> CIImage {
        let matrix = CIFilter(name: "CIColorMatrix")!
        matrix.setValue(mask, forKey: kCIInputImageKey)
        matrix.setValue(CIVector(x: red, y: 0, z: 0, w: 0), forKey: "inputRVector")
        matrix.setValue(CIVector(x: green, y: 0, z: 0, w: 0), forKey: "inputGVector")
        matrix.setValue(CIVector(x: blue, y: 0, z: 0, w: 0), forKey: "inputBVector")
        matrix.setValue(CIVector(x: alpha, y: 0, z: 0, w: 0), forKey: "inputAVector")
        return matrix.outputImage ?? mask
    }

    nonisolated private func compositeOver(_ overlay: CIImage, base: CIImage) -> CIImage {
        let over = CIFilter(name: "CISourceOverCompositing")!
        over.setValue(overlay.cropped(to: base.extent), forKey: kCIInputImageKey)
        over.setValue(base, forKey: "inputBackgroundImage")
        return (over.outputImage ?? base).cropped(to: base.extent)
    }

    nonisolated private func applyZebra(to image: CIImage) -> CIImage {
        let threshold = CIFilter(name: "CIColorThreshold")!
        threshold.setValue(image, forKey: kCIInputImageKey)
        threshold.setValue(0.95, forKey: "inputThreshold")
        guard let mask = threshold.outputImage else { return image }
        return compositeOver(colorizedMask(mask, red: 1, green: 0.1, blue: 0.1, alpha: 0.55), base: image)
    }

    nonisolated private func applyPeaking(to image: CIImage) -> CIImage {
        let edges = CIFilter(name: "CIEdges")!
        edges.setValue(image, forKey: kCIInputImageKey)
        edges.setValue(2.0, forKey: kCIInputIntensityKey)
        guard let edgeImage = edges.outputImage else { return image }
        let threshold = CIFilter(name: "CIColorThreshold")!
        threshold.setValue(edgeImage, forKey: kCIInputImageKey)
        threshold.setValue(0.12, forKey: "inputThreshold")
        guard let mask = threshold.outputImage else { return image }
        return compositeOver(colorizedMask(mask, red: 0.2, green: 1, blue: 0.2, alpha: 0.9), base: image)
    }

    nonisolated private func computeHistogram(_ image: CIImage) -> [Float] {
        let width = 96, height = 64
        guard image.extent.width > 0 else { return Array(repeating: 0, count: 64) }
        let scale = CGFloat(width) / image.extent.width
        let scaled = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        guard let cg = ImagePipeline.context.createCGImage(scaled, from: scaled.extent),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else {
            return Array(repeating: 0, count: 64)
        }
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        guard let ctx = CGContext(data: &pixels, width: width, height: height,
                                  bitsPerComponent: 8, bytesPerRow: width * 4,
                                  space: colorSpace,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            return Array(repeating: 0, count: 64)
        }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
        var bins = [Float](repeating: 0, count: 64)
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let lum = 0.2126 * Float(pixels[i]) + 0.7152 * Float(pixels[i + 1]) + 0.0722 * Float(pixels[i + 2])
            bins[min(63, Int(lum) * 64 / 256)] += 1
        }
        let peak = bins.max() ?? 1
        guard peak > 0 else { return bins }
        return bins.map { $0 / peak }
    }
}

// MARK: - 预览帧 / Night ART 累积

extension CameraManager {
    /// 自绘预览使用 RotationCoordinator 的 capture 角，和照片/视频输出共用
    /// 同一套设备坐标校准。先旋转到屏幕正向，再对前摄做屏幕坐标水平镜像；
    /// 这样横屏时不会把“左右镜像”旋成“上下翻转”。
    nonisolated static func orientPreviewFrame(_ img: CIImage, rotationAngle: CGFloat,
                                                isFront: Bool) -> CIImage {
        let normalizedAngle = ((rotationAngle.truncatingRemainder(dividingBy: 360)) + 360)
            .truncatingRemainder(dividingBy: 360)
        var output = img
        if normalizedAngle > 0.5 && abs(normalizedAngle - 360) > 0.5 {
            output = output.transformed(by: CGAffineTransform(
                rotationAngle: -normalizedAngle * .pi / 180))
            output = output.transformed(by: CGAffineTransform(
                translationX: -output.extent.origin.x, y: -output.extent.origin.y))
        }
        if isFront {
            let extent = output.extent
            output = output.transformed(by: CGAffineTransform(scaleX: -1, y: 1))
            output = output.transformed(by: CGAffineTransform(
                translationX: extent.minX + extent.maxX, y: 0))
        }
        return output
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(_ output: AVCaptureOutput,
                                   didOutput sampleBuffer: CMSampleBuffer,
                                   from connection: AVCaptureConnection) {
        let now = CACurrentMediaTime()
        guard now - lastFrameTime > (currentPreviewConfig().lowPower ? 1.0 / 15.0 : 1.0 / 30.0) else { return }
        lastFrameTime = now
        guard let pb = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        // Night ART：3 秒内逐帧取亮累积（每帧压平，避免滤镜链无限变长）
        nightLock.lock()
        let accumulating = nightActive
        let start = nightStart
        let ratio = nightAspectRatio
        nightLock.unlock()
        if accumulating {
            var rawFrame = CIImage(cvPixelBuffer: pb)
            let ncfg = currentPreviewConfig()
            rawFrame = Self.orientPreviewFrame(rawFrame, rotationAngle: ncfg.rotationAngle,
                                               isFront: ncfg.isFront)
            var frame = ImagePipeline.crop(rawFrame, ratio: ratio)
            if frame.extent.width > 1280 {
                let s = 1280 / frame.extent.width
                frame = frame.transformed(by: CGAffineTransform(scaleX: s, y: s))
            }
            nightLock.lock()
            let merged = nightImage.map { ImagePipeline.lighten($0, frame) } ?? frame
            nightLock.unlock()
            var flattened: CIImage?
            if let cg = ImagePipeline.context.createCGImage(merged, from: merged.extent) {
                flattened = CIImage(cgImage: cg)
            }
            let elapsed = now - start
            nightLock.lock()
            if nightActive {
                if let flattened { nightImage = flattened }
                if elapsed >= 3.0 {
                    nightActive = false
                    let final = nightImage
                    nightImage = nil
                    nightLock.unlock()
                    Task { @MainActor [weak self] in self?.finishNight(image: final) }
                } else {
                    let percent = Int(elapsed / 3.0 * 100)
                    let showProgress = percent / 10 != lastNightProgress
                    if showProgress { lastNightProgress = percent / 10 }
                    nightLock.unlock()
                    if showProgress {
                        Task { @MainActor [weak self] in
                            self?.statusText = "Night ART 累积中 \(percent)%"
                        }
                    }
                }
            } else {
                nightLock.unlock()
            }
        }

        // 预览处理全程在 videoQueue（此前在主线程逐帧渲染，23 镜头取景卡顿延迟）：
        // 长边压到 960 + 轻量色彩链（无颗粒/暗角），只把成品图发回主线程。
        let cfg = currentPreviewConfig()
        var raw = CIImage(cvPixelBuffer: pb)
        // 先降采样再旋转/裁切/滤镜：前摄 .photo 帧可达 12MP，
        // 全尺寸进滤镜链是卡顿主因；预览长边 720 足够取景
        let rawLong = max(raw.extent.width, raw.extent.height)
        let previewCap: CGFloat = cfg.lowPower ? 720 : 1080
        if rawLong > previewCap {
            // Lanczos 降采样比仿射缩放清晰（取景糊/条纹感来源之一）
            raw = ImagePipeline.upscale(raw, scale: previewCap / rawLong)
        }
        raw = Self.orientPreviewFrame(raw, rotationAngle: cfg.rotationAngle,
                                      isFront: cfg.isFront)
        var img = ImagePipeline.crop(raw, ratio: cfg.ratio)
        img = ImagePipeline.applyPreview(img, preset: cfg.preset, lut: cfg.lut,
                                         intensity: cfg.intensity, postAdjust: cfg.postAdjust)
        if cfg.zebra { img = applyZebra(to: img) }
        if cfg.peaking { img = applyPeaking(to: img) }
        guard let cg = ImagePipeline.context.createCGImage(img, from: img.extent) else { return }
        let preview = UIImage(cgImage: cg)
        // 直方图 + 自动曝光读数每 0.5 秒刷新（同样不在主线程算）
        var hist: [Float]?
        var isoReading: Float?
        var shutterReading: Double?
        var focusText: String?
        if now - lastHistogramTime > 1.0 {
            lastHistogramTime = now
            hist = computeHistogram(img)
            if let dev = device {
                isoReading = dev.iso
                shutterReading = CMTimeGetSeconds(dev.exposureDuration)
                let pos = Double(dev.lensPosition)
                let meters = pos > 0.97 ? 13.05 : min(13.05, 0.14 / max(0.02, 1.0 - pos))
                focusText = String(format: "%.2fm", meters)
            }
        }
        // 主线程未消费上一帧就丢弃本帧，不积压旧帧（延迟追赶）
        guard !previewInFlight else { return }
        previewInFlight = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.previewInFlight = false
            // 方向/前后摄切换期间，丢弃按旧坐标系完成的最后一帧，
            // 避免旧方向画面在新 UI 已旋转后短暂闪回。
            let latest = self.currentPreviewConfig()
            guard abs(latest.rotationAngle - cfg.rotationAngle) < 0.5,
                  latest.isFront == cfg.isFront else { return }
            self.previewImage = preview
            self.previewStore.image = preview
            if let hist { self.histogram = hist }
            if !self.manualExposure {
                if let isoReading { self.iso = isoReading }
                if let shutterReading { self.shutterSeconds = shutterReading }
            }
            if let focusText { self.focusDistanceText = focusText }
        }
    }
}

// MARK: - 拍摄 / 录制 delegate（结果在 didFinishCaptureFor 统一交付）

private final class PhotoDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private var processedData: Data?
    private var rawData: Data?
    private var metadata: [String: Any] = [:]
    private var errorText: String?
    private let completion: (CameraManager.PhotoResult) -> Void

    init(completion: @escaping (CameraManager.PhotoResult) -> Void) {
        self.completion = completion
    }

    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        if let error {
            errorText = error.localizedDescription
            return
        }
        guard let data = photo.fileDataRepresentation() else { return }
        if photo.isRawPhoto {
            rawData = data
        } else {
            processedData = data
            metadata = photo.metadata
        }
        if metadata.isEmpty { metadata = photo.metadata }
    }

    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings,
                     error: Error?) {
        if let error, processedData == nil, rawData == nil {
            errorText = error.localizedDescription
        }
        completion(CameraManager.PhotoResult(processedData: processedData, rawData: rawData,
                                             metadata: metadata, error: errorText))
    }
}

private final class MovieDelegate: NSObject, AVCaptureFileOutputRecordingDelegate {
    private let completion: (URL, Error?) -> Void
    init(completion: @escaping (URL, Error?) -> Void) { self.completion = completion }

    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        completion(outputFileURL, error)
    }
}

/// CLLocationManager 代理转发（CameraManager 非 NSObject 子类时的桥接）。
final class LocationDelegate: NSObject, CLLocationManagerDelegate {
    private let onLocation: (CLLocation) -> Void
    init(onLocation: @escaping (CLLocation) -> Void) { self.onLocation = onLocation }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let loc = locations.last { onLocation(loc) }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
