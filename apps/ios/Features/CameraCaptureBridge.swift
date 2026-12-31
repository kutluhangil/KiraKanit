@preconcurrency import AVFoundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Owns the capture session, so the shutter photographs exactly what the framed preview shows.
final class CaptureEngine: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    let session = AVCaptureSession()
    let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)

    private let output = AVCapturePhotoOutput()
    /// Every session change and `pending` are only touched on this queue.
    private let queue = DispatchQueue(label: "dev.kutluhangil.kirakanit.camera")
    private var isConfigured = false
    private var pending: (@Sendable (Data?) -> Void)?

    func start() {
        queue.async { [self] in
            configureIfNeeded()
            if isConfigured, !session.isRunning { session.startRunning() }
        }
    }

    func stop() {
        queue.async { [self] in
            if session.isRunning { session.stopRunning() }
        }
    }

    func capture(rotationAngle: CGFloat) async -> Data? {
        await withCheckedContinuation { continuation in
            queue.async { [self] in
                guard session.isRunning, pending == nil, let connection = output.connection(with: .video) else {
                    continuation.resume(returning: nil)
                    return
                }
                if connection.isVideoRotationAngleSupported(rotationAngle) { connection.videoRotationAngle = rotationAngle }
                pending = { continuation.resume(returning: $0) }
                output.capturePhoto(with: AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg]), delegate: self)
            }
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?) {
        let data = error == nil ? photo.fileDataRepresentation() : nil
        queue.async { [self] in
            pending?(data)
            pending = nil
        }
    }

    private func configureIfNeeded() {
        guard !isConfigured, let device, let input = try? AVCaptureDeviceInput(device: device) else { return }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo
        guard session.canAddInput(input), session.canAddOutput(output) else { return }
        session.addInput(input)
        session.addOutput(output)
        isConfigured = true
    }
}

@MainActor
@Observable
final class CameraController {
    private(set) var authorization = AVCaptureDevice.authorizationStatus(for: .video)
    let engine = CaptureEngine()
    @ObservationIgnored fileprivate var rotation: AVCaptureDevice.RotationCoordinator?

    var hasCamera: Bool { engine.device != nil }
    var isDenied: Bool { authorization == .denied || authorization == .restricted }
    var isReady: Bool { hasCamera && authorization == .authorized }

    func start() async {
        guard hasCamera else { return }
        if authorization == .notDetermined { _ = await AVCaptureDevice.requestAccess(for: .video) }
        authorization = AVCaptureDevice.authorizationStatus(for: .video)
        if authorization == .authorized { engine.start() }
    }

    func stop() { engine.stop() }

    func takePhoto() async -> Data? {
        await engine.capture(rotationAngle: rotation?.videoRotationAngleForHorizonLevelCapture ?? 90)
    }
}

struct CameraPreview: UIViewRepresentable {
    let controller: CameraController

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = controller.engine.session
        view.previewLayer.videoGravity = .resizeAspectFill
        if let device = controller.engine.device {
            let rotation = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: view.previewLayer)
            controller.rotation = rotation
            view.follow(rotation)
        }
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        private var observation: NSKeyValueObservation?
        private var rotation: AVCaptureDevice.RotationCoordinator?

        override static var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

        var previewLayer: AVCaptureVideoPreviewLayer {
            guard let layer = layer as? AVCaptureVideoPreviewLayer else { fatalError("layerClass is a preview layer") }
            return layer
        }

        func follow(_ rotation: AVCaptureDevice.RotationCoordinator) {
            self.rotation = rotation
            observation = rotation.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.initial, .new]) { [weak self] _, _ in
                Task { @MainActor in self?.apply(rotation) }
            }
        }

        private func apply(_ rotation: AVCaptureDevice.RotationCoordinator) {
            let angle = rotation.videoRotationAngleForHorizonLevelPreview
            if let connection = previewLayer.connection, connection.isVideoRotationAngleSupported(angle) {
                connection.videoRotationAngle = angle
            }
        }

        /// The connection appears only after the session is configured, so check again on layout.
        override func layoutSubviews() {
            super.layoutSubviews()
            if let rotation { apply(rotation) }
        }
    }
}

/// The system recorder, used for the short room video (60 seconds at most).
struct VideoRecorder: UIViewControllerRepresentable {
    let onFinish: (URL?) -> Void

    static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.mediaTypes = [UTType.movie.identifier]
        picker.cameraCaptureMode = .video
        picker.videoMaximumDuration = 60
        picker.videoQuality = .typeMedium
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        private let onFinish: (URL?) -> Void

        init(onFinish: @escaping (URL?) -> Void) { self.onFinish = onFinish }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onFinish(nil) }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            onFinish(info[.mediaURL] as? URL)
        }
    }
}
