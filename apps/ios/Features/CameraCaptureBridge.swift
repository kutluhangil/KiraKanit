import SwiftUI
import UIKit
import UniformTypeIdentifiers

public enum CameraCaptureMediaType {
    case photo
    case video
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
