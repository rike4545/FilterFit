import SwiftUI
import UIKit
@preconcurrency import Vision

struct PartScannerView: View {
    @Environment(AppModel.self) private var model
    @State private var recognizedPart = ""
    @State private var isShowingPicker = false
    @State private var errorText: String?
    @State private var isScanning = false
    @State private var scanResult: ScannedPartResult?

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

                if isScanning {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Reading package…")
                            .foregroundStyle(.secondary)
                    }
                }

                if let errorText {
                    Text(errorText)
                        .foregroundStyle(.red)
                }
            }

            if let scanResult {
                Section("Reading") {
                    if let brand = scanResult.brand {
                        LabeledContent("Brand", value: brand)
                    }
                    Label(
                        scanResult.confidenceNote,
                        systemImage: scanResult.isRecognized ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(scanResult.isRecognized ? .green : .orange)
                    .font(.footnote)
                }
            }

            Section("Use") {
                Text("Scan a shelf tag, box label, or receipt, then compare the detected number with your saved parts or retailer fitment page.")
                    .foregroundStyle(.secondary)
                // Describe whichever path this device actually has, rather than
                // advertising the better one only when it happens to be present.
                Text(PartScanIntelligence.capability.explanation)
                    .font(.footnote)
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

        isScanning = true
        // The view and `read` are both main-actor isolated, so this stays on the
        // main actor throughout — no hop needed to touch the state below.
        Task {
            let result = await PartScanIntelligence.read(image: cgImage) {
                await visionPartNumber(from: cgImage)
            }

            isScanning = false
            guard let result else {
                scanResult = nil
                errorText = "No part number found. Try a sharper package photo."
                return
            }
            recognizedPart = result.partNumber
            scanResult = result
            errorText = nil
        }
    }

    /// The original Vision path, kept as the fallback for devices where the
    /// on-device model is unavailable.
    private func visionPartNumber(from cgImage: CGImage) async -> String? {
        await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let strings = (request.results as? [VNRecognizedTextObservation])?
                    .compactMap { $0.topCandidates(1).first?.string } ?? []
                let allText = strings.joined(separator: " ").uppercased()
                continuation.resume(returning: model.extractPartNumber(from: allText))
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false

            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
                } catch {
                    continuation.resume(returning: nil)
                }
            }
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
