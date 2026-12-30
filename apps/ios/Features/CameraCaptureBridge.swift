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
    public init() {}

    public static var isLiveCameraSupported: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil
        #endif
    }

    public func makeUIView(context: Context) -> CameraPreviewContainerView {
        let view = CameraPreviewContainerView()
        view.startSessionIfAuthorized()
        return view
    }

    public func updateUIView(_ uiView: CameraPreviewContainerView, context: Context) {}

    public static func dismantleUIView(_ uiView: CameraPreviewContainerView, coordinator: ()) {
        uiView.stopSession()
    }
}

public final class CameraPreviewContainerView: UIView {
    private let session = AVCaptureSession()
    private let previewLayer = AVCaptureVideoPreviewLayer()
    private var configured = false

    override public init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 0.04, green: 0.07, blue: 0.11, alpha: 1)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.session = session
        layer.addSublayer(previewLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override public func layoutSubviews() {
        super.layoutSubviews()
        previewLayer.frame = bounds
    }

    public func startSessionIfAuthorized() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .authorized {
            configureAndStart()
        } else if status == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                if granted {
                    Task { @MainActor in
                        self?.configureAndStart()
                    }
                }
            }
        }
    }

    private func configureAndStart() {
        guard !configured else {
            if !session.isRunning {
                let s = session
                DispatchQueue.global(qos: .userInitiated).async { s.startRunning() }
            }
            return
        }
        configured = true
        let s = session
        DispatchQueue.global(qos: .userInitiated).async {
            s.beginConfiguration()
            s.sessionPreset = .photo
            if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
               let input = try? AVCaptureDeviceInput(device: device),
               s.canAddInput(input) {
                s.addInput(input)
            }
            s.commitConfiguration()
            s.startRunning()
        }
    }

    public func stopSession() {
        let s = session
        DispatchQueue.global(qos: .userInitiated).async {
            if s.isRunning { s.stopRunning() }
        }
    }
}

public struct CameraPickerView: UIViewControllerRepresentable {
    public let mediaType: CameraCaptureMediaType
    public let onCaptured: (Data, String) -> Void
    public let onCancel: () -> Void

    public init(
        mediaType: CameraCaptureMediaType,
        onCaptured: @escaping (Data, String) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.mediaType = mediaType
        self.onCaptured = onCaptured
        self.onCancel = onCancel
    }

    public static var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(onCaptured: onCaptured, onCancel: onCancel)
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
        let onCaptured: (Data, String) -> Void
        let onCancel: () -> Void

        init(onCaptured: @escaping (Data, String) -> Void, onCancel: @escaping () -> Void) {
            self.onCaptured = onCaptured
            self.onCancel = onCancel
        }

        public func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCancel()
        }

        public func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let videoURL = info[.mediaURL] as? URL, let data = try? Data(contentsOf: videoURL) {
                onCaptured(data, "video")
                return
            }
            if let image = info[.originalImage] as? UIImage,
               let jpeg = image.jpegData(compressionQuality: 0.92) {
                onCaptured(jpeg, "photo")
                return
            }
            onCancel()
        }
    }
}
