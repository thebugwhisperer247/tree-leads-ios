import SwiftUI
import UIKit

/// Camera capture only. Library picking goes through `PhotosPicker`, which runs
/// out of process, needs no usage string, and — unlike UIImagePickerController's
/// `.photoLibrary` source on current iOS — actually shows the user's photos.
struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage) -> Void
    let onFinish: () -> Void

    static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = .camera
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let parent: CameraPicker

        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onPick(image)
            }
            // Explicit callback rather than @Environment(\.dismiss): inside a
            // nested sheet that environment action tears down the parent sheet
            // as well, dropping the half-filled lead.
            parent.onFinish()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.onFinish()
        }
    }
}
