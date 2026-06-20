import SwiftUI
import UIKit
@preconcurrency import Vision

struct PartScannerView: View {
    @Environment(AppModel.self) private var model
    @State private var recognizedPart = ""
    @State private var isShowingPicker = false
    @State private var errorText: String?

    var body: some View {
        Form {
            Section("Part Number") {
                TextField("Part number", text: $recognizedPart)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.system(.body, design: .monospaced))

                Button {
                    isShowingPicker = true
                } label: {
                    Label("Scan Package Photo", systemImage: "barcode.viewfinder")
                }

                if let errorText {
                    Text(errorText)
                        .foregroundStyle(.red)
                }
            }

            Section("Use") {
                Text("Scan a shelf tag, box label, or receipt, then compare the detected number with your saved parts or retailer fitment page.")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Part Scanner")
        .sheet(isPresented: $isShowingPicker) {
            ImageCaptureView { image in
                guard let image else {
                    errorText = "No image selected."
                    return
                }
                recognizePart(from: image)
            }
        }
    }

    private func recognizePart(from image: UIImage) {
        guard let cgImage = image.cgImage else {
            errorText = "Could not read image."
            return
        }

        let request = VNRecognizeTextRequest { request, _ in
            let strings = (request.results as? [VNRecognizedTextObservation])?
                .compactMap { $0.topCandidates(1).first?.string } ?? []
            let allText = strings.joined(separator: " ").uppercased()
            DispatchQueue.main.async {
                if let part = model.extractPartNumber(from: allText) {
                    recognizedPart = part
                    errorText = nil
                } else {
                    errorText = "No part number found. Try a sharper package photo."
                }
            }
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false

        DispatchQueue.global(qos: .userInitiated).async {
            try? VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
        }
    }
}

private struct ImageCaptureView: UIViewControllerRepresentable {
    let onCapture: (UIImage?) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onCapture: onCapture, dismiss: dismiss)
    }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let onCapture: (UIImage?) -> Void
        let dismiss: DismissAction

        init(onCapture: @escaping (UIImage?) -> Void, dismiss: DismissAction) {
            self.onCapture = onCapture
            self.dismiss = dismiss
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCapture(nil)
            dismiss()
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onCapture(info[.originalImage] as? UIImage)
            dismiss()
        }
    }
}

#Preview {
    NavigationStack {
        PartScannerView()
            .environment(AppModel())
    }
}
