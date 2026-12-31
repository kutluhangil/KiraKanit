@preconcurrency import AVFoundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

public enum CameraCaptureMediaType {
    case photo
    case video
}

/// Live AVCaptureSession viewfinder so guided framing silhouettes and 30% ghost overlays sit directly over the real camera feed.
public struct LiveCameraPreviewView: UIViewRepresentable {
    public var isPaused: Bool
    public var onPermissionChanged: ((AVAuthorizationStatus) -> Void)?

    public init(isPaused: Bool = false, onPermissionChanged: ((AVAuthorizationStatus) -> Void)? = nil) {
        self.isPaused = isPaused
        self.onPermissionChanged = onPermissionChanged
    }

    public static var isLiveCameraSupported: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
        #endif
    }

    public func makeUIView(context: Context) -> CameraPreviewContainerView {
        let view = CameraPreviewContainerView()
        view.onPermissionChanged = onPermissionChanged
        if !isPaused {
            view.startSessionIfAuthorized()
        }
        return view
    }

    public func updateUIView(_ uiView: CameraPreviewContainerView, context: Context) {
        uiView.onPermissionChanged = onPermissionChanged
        if isPaused {
            uiView.stopSession()
        } else {
            uiView.startSessionIfAuthorized()
        }
    }

    public static func dismantleUIView(_ uiView: CameraPreviewContainerView, coordinator: ()) {
        uiView.teardown()
    }
}

public final class CameraPreviewContainerView: UIView {
    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "dev.kutluhangil.kirakanit.camera.session")
    private let previewLayer = AVCaptureVideoPreviewLayer()
    private var configured = false
    private var observers: [NSObjectProtocol] = []
    public var onPermissionChanged: ((AVAuthorizationStatus) -> Void)?

    override public init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.04, green: 0.07, blue: 0.11, alpha: 1)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.session = session
        layer.addSublayer(previewLayer)

        let nc = NotificationCenter.default
        let interrupted = nc.addObserver(
            forName: AVCaptureSession.wasInterruptedNotification,
            object: session,
            queue: .main
        ) { _ in
            // System handles suspension cleanly; UI stays responsive.
        }
        let ended = nc.addObserver(
            forName: AVCaptureSession.interruptionEndedNotification,
            object: session,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.startSessionIfAuthorized()
            }
        }
        observers = [interrupted, ended]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override public func layoutSubviews() {
        super.layoutSubviews()
        previewLayer.frame = bounds
    }

    public func startSessionIfAuthorized() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        onPermissionChanged?(status)
        if status == .authorized {
            configureAndStart()
        } else if status == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    self.onPermissionChanged?(granted ? .authorized : .denied)
                    if granted {
                        self.configureAndStart()
                    }
                }
            }
        }
    }

    private func configureAndStart() {
        let s = session
        let alreadyConfigured = configured
        configured = true
        sessionQueue.async {
            if !alreadyConfigured {
                s.beginConfiguration()
                s.sessionPreset = .photo
                if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                   let input = try? AVCaptureDeviceInput(device: device),
                   s.canAddInput(input) {
                    s.addInput(input)
                }
                s.commitConfiguration()
            }
            if !s.isRunning {
                s.startRunning()
            }
        }
    }

    public func stopSession() {
        let s = session
        sessionQueue.async {
            if s.isRunning { s.stopRunning() }
        }
    }

    public func teardown() {
        for obs in observers {
            NotificationCenter.default.removeObserver(obs)
        }
        observers = []
        stopSession()
    }
}

public struct CameraPickerView: UIViewControllerRepresentable {
    public let mediaType: CameraCaptureMediaType
    public let onCapturedPhoto: (Data) -> Void
    public let onCapturedVideoURL: (URL) -> Void
    public let onCancel: () -> Void

    public init(
        mediaType: CameraCaptureMediaType,
        onCapturedPhoto: @escaping (Data) -> Void,
        onCapturedVideoURL: @escaping (URL) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.mediaType = mediaType
        self.onCapturedPhoto = onCapturedPhoto
        self.onCapturedVideoURL = onCapturedVideoURL
        self.onCancel = onCancel
    }

    public static var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(onCapturedPhoto: onCapturedPhoto, onCapturedVideoURL: onCapturedVideoURL, onCancel: onCancel)
    }

    public func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        switch mediaType {
        case .photo:
            picker.mediaTypes = [UTType.image.identifier]
            picker.cameraCaptureMode = .photo
        case .video:
            picker.mediaTypes = [UTType.movie.identifier]
            picker.cameraCaptureMode = .video
            picker.videoMaximumDuration = 60 // A4: video <= 60 sn
            picker.videoQuality = .typeMedium
        }
        return picker
    }

    public func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    public final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let onCapturedPhoto: (Data) -> Void
        let onCapturedVideoURL: (URL) -> Void
        let onCancel: () -> Void

        init(
            onCapturedPhoto: @escaping (Data) -> Void,
            onCapturedVideoURL: @escaping (URL) -> Void,
            onCancel: @escaping () -> Void
        ) {
            self.onCapturedPhoto = onCapturedPhoto
            self.onCapturedVideoURL = onCapturedVideoURL
            self.onCancel = onCancel
        }

        public func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCancel()
        }

        public func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let videoURL = info[.mediaURL] as? URL {
                onCapturedVideoURL(videoURL)
                return
            }
            if let image = info[.originalImage] as? UIImage,
               let jpeg = image.jpegData(compressionQuality: 0.90) {
                onCapturedPhoto(jpeg)
                return
            }
            onCancel()
        }
    }
}
