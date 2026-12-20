import AVFoundation
import CoreImage
import Photos
import UIKit

@MainActor
final class CameraManager: NSObject, ObservableObject {
    @Published var previewImage: UIImage?
    @Published var authorized = false
    @Published var statusText = ""
    @Published var lastSaved = false
    @Published var iso: Float = 100
    @Published var shutterSeconds: Double = 1.0 / 125
    @Published var evBias: Float = 0
    @Published var manualExposure = false
    @Published var lensLabel = "1×"
    @Published var availableLenses: [(label: String, type: AVCaptureDevice.DeviceType)] = []

    var preset: FilmPreset = FilmPreset.all[0]
    var lut: CubeLUT?
    var aspect: AspectMode = .xpan
    var useFrame = true

    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "camera.session")
    private let videoQueue = DispatchQueue(label: "camera.video")
    private let photoOutput = AVCapturePhotoOutput()
    private var device: AVCaptureDevice?
    private var currentType: AVCaptureDevice.DeviceType = .builtInWideAngleCamera
    nonisolated(unsafe) private var lastFrameTime: CFTimeInterval = 0
    private var captureDelegate: PhotoDelegate?

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            authorized = true
            configure()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    self?.authorized = granted
                    if granted { self?.configure() } else { self?.statusText = "未获得相机权限" }
                }
            }
        default:
            statusText = "相机权限被拒绝，请在系统设置中开启"
        }
    }

    private func discoverLenses() {
        let types: [(String, AVCaptureDevice.DeviceType)] = [
            ("0.5×", .builtInUltraWideCamera),
            ("1×", .builtInWideAngleCamera),
            ("长焦", .builtInTelephotoCamera),
        ]
        availableLenses = types.filter {
            AVCaptureDevice.default($0.1, for: .video, position: .back) != nil
        }.map { (label: $0.0, type: $0.1) }
    }

    private func configure() {
        discoverLenses()
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo
            self.attachDevice(type: self.currentType)
            if self.session.canAddOutput(self.photoOutput) {
                self.session.addOutput(self.photoOutput)
                self.photoOutput.maxPhotoQualityPrioritization = .quality
            }
            let videoOutput = AVCaptureVideoDataOutput()
            videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            videoOutput.alwaysDiscardsLateVideoFrames = true
            videoOutput.setSampleBufferDelegate(self, queue: self.videoQueue)
            if self.session.canAddOutput(videoOutput) { self.session.addOutput(videoOutput) }
            if let conn = videoOutput.connection(with: .video) {
                if #available(iOS 17.0, *) { conn.videoRotationAngle = 90 }
                else { conn.videoOrientation = .portrait }
            }
            self.session.commitConfiguration()
            self.session.startRunning()
        }
    }

    private func attachDevice(type: AVCaptureDevice.DeviceType) {
        guard let dev = AVCaptureDevice.default(type, for: .video, position: .back)
                ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: dev) else { return }
        for old in session.inputs { session.removeInput(old) }
        if session.canAddInput(input) { session.addInput(input) }
        device = dev
        currentType = dev.deviceType
    }

    func switchLens(type: AVCaptureDevice.DeviceType, label: String) {
        lensLabel = label
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.attachDevice(type: type)
            self.session.commitConfiguration()
        }
    }

    func focus(at normalized: CGPoint) {
        guard let dev = device else { return }
        sessionQueue.async {
            do {
                try dev.lockForConfiguration()
                // Portrait: device point is (y, 1-x) in sensor landscape coords (approx).
                let p = CGPoint(x: normalized.y, y: 1 - normalized.x)
                if dev.isFocusPointOfInterestSupported {
                    dev.focusPointOfInterest = p
                    dev.focusMode = .autoFocus
                }
                if dev.isExposurePointOfInterestSupported {
                    dev.exposurePointOfInterest = p
                    if !self.manualExposure { dev.exposureMode = .autoExpose }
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
                    let clampedISO = min(max(isoV, dev.activeFormat.minISO), dev.activeFormat.maxISO)
                    let minDur = dev.activeFormat.minExposureDuration
                    let maxDur = dev.activeFormat.maxExposureDuration
                    var dur = CMTime(seconds: shutter, preferredTimescale: 1_000_000)
                    if CMTimeCompare(dur, minDur) < 0 { dur = minDur }
                    if CMTimeCompare(dur, maxDur) > 0 { dur = maxDur }
                    dev.setExposureModeCustom(duration: dur, iso: clampedISO, completionHandler: nil)
                } else {
                    dev.exposureMode = .continuousAutoExposure
                    let bias = min(max(ev, dev.minExposureTargetBias), dev.maxExposureTargetBias)
                    dev.setExposureTargetBias(bias, completionHandler: nil)
                }
                dev.unlockForConfiguration()
            } catch {}
        }
    }

    func capture() {
        let settings = AVCapturePhotoSettings()
        settings.photoQualityPrioritization = .quality
        let delegate = PhotoDelegate { [weak self] data, metadata in
            Task { @MainActor in self?.processAndSave(data: data, metadata: metadata) }
        }
        captureDelegate = delegate
        photoOutput.capturePhoto(with: settings, delegate: delegate)
    }

    private func processAndSave(data: Data?, metadata: [String: Any]) {
        guard let data, let ci = CIImage(data: data) else {
            statusText = "拍摄失败"
            return
        }
        let preset = preset, lut = lut, aspect = aspect, useFrame = useFrame
        let isoV = iso, shutter = shutterSeconds
        DispatchQueue.global(qos: .userInitiated).async { [self] in
            var img = ImagePipeline.apply(ci, preset: preset, lut: lut)
            img = ImagePipeline.crop(img, ratio: aspect.ratio)
            guard let cg = ImagePipeline.context.createCGImage(img, from: img.extent) else { return }
            var ui = UIImage(cgImage: cg)
            if useFrame {
                ui = FrameRenderer.render(photo: ui, aspectLabel: aspect.rawValue,
                                          presetName: lut?.name ?? preset.name,
                                          iso: isoV, shutter: shutter)
            }
            guard let jpeg = ui.jpegData(compressionQuality: 0.95) else { return }
            let finalData = Self.embedEXIF(jpeg: jpeg, sourceMetadata: metadata) ?? jpeg
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                guard status == .authorized || status == .limited else {
                    Task { @MainActor in self.statusText = "未获得相册权限" }
                    return
                }
                PHPhotoLibrary.shared().performChanges {
                    let req = PHAssetCreationRequest.forAsset()
                    req.addResource(with: .photo, data: finalData, options: nil)
                } completionHandler: { ok, _ in
                    Task { @MainActor in
                        self.lastSaved = ok
                        self.statusText = ok ? "已保存到相册" : "保存失败"
                    }
                }
            }
        }
    }

    private static func embedEXIF(jpeg: Data, sourceMetadata: [String: Any]) -> Data? {
        guard let src = CGImageSourceCreateWithData(jpeg as CFData, nil),
              let type = CGImageSourceGetType(src) else { return nil }
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out, type, 1, nil) else { return nil }
        var props = (CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [String: Any]) ?? [:]
        if let exif = sourceMetadata[kCGImagePropertyExifDictionary as String] {
            props[kCGImagePropertyExifDictionary as String] = exif
        }
        if let tiff = sourceMetadata[kCGImagePropertyTIFFDictionary as String] {
            props[kCGImagePropertyTIFFDictionary as String] = tiff
        }
        CGImageDestinationAddImageFromSource(dest, src, 0, props as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return out as Data
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(_ output: AVCaptureOutput,
                                   didOutput sampleBuffer: CMSampleBuffer,
                                   from connection: AVCaptureConnection) {
        let now = CACurrentMediaTime()
        guard now - lastFrameTime > 1.0 / 24.0 else { return }
        lastFrameTime = now
        guard let pb = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        Task { @MainActor [weak self] in
            guard let self else { return }
            var img = CIImage(cvPixelBuffer: pb)
            img = ImagePipeline.crop(img, ratio: self.aspect.ratio)
            img = ImagePipeline.apply(img, preset: self.preset, lut: self.lut)
            if let cg = ImagePipeline.context.createCGImage(img, from: img.extent) {
                self.previewImage = UIImage(cgImage: cg)
            }
        }
    }
}

private final class PhotoDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    let completion: (Data?, [String: Any]) -> Void
    init(completion: @escaping (Data?, [String: Any]) -> Void) { self.completion = completion }
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        completion(photo.fileDataRepresentation(), photo.metadata)
    }
}

enum FrameRenderer {
    static func render(photo: UIImage, aspectLabel: String, presetName: String,
                       iso: Float, shutter: Double) -> UIImage {
        let w = photo.size.width
        let border = w * 0.045
        let bottom = w * 0.13
        let size = CGSize(width: w + border * 2, height: photo.size.height + border + bottom)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            photo.draw(at: CGPoint(x: border, y: border))
            let shutterText = shutter >= 1 ? String(format: "%.0fs", shutter)
                : "1/\(Int((1.0 / shutter).rounded()))"
            let left = "HassleKam · \(aspectLabel)"
            let right = "\(presetName)  ISO \(Int(iso))  \(shutterText)"
            let fontSize = max(22, w * 0.028)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: fontSize, weight: .medium),
                .foregroundColor: UIColor(white: 0.15, alpha: 1),
            ]
            let y = border + photo.size.height + (bottom - fontSize) / 2.2
            (left as NSString).draw(at: CGPoint(x: border, y: y), withAttributes: attrs)
            let rw = (right as NSString).size(withAttributes: attrs).width
            (right as NSString).draw(at: CGPoint(x: size.width - border - rw, y: y), withAttributes: attrs)
        }
    }
}
