import SwiftUI
import UIKit
@preconcurrency import Vision
import AVFoundation

struct VINDecodeView: View {
    @Environment(AppModel.self) private var model

    @State private var vin: String = ""
    @State private var errorText: String? = nil
    @State private var isDecoding = false
    @State private var isShowingCamera = false
    @State private var destinationVehicle: VehicleSpec?
    @State private var decoded: VINDecodeResult?

    var body: some View {
        Form {
            Section("VIN") {
                TextField("Enter VIN", text: $vin)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.system(.body, design: .monospaced))

                if let errorText {
                    Text(errorText).foregroundStyle(.red)
                }

                Button {
                    Task { await startScan() }
                } label: {
                    Label("Scan VIN with Camera", systemImage: "camera.viewfinder")
                }

                Button {
                    Task { await decode() }
                } label: {
                    if isDecoding {
                        ProgressView()
                    } else {
                        Label("Decode VIN", systemImage: "barcode.viewfinder")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isDecoding)
            }

            if let decoded {
                Section("Decoded Vehicle") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(decoded.vehicle.displayName)
                            .font(.dyslexic(.headline))
                        Text(decoded.vehicle.detailLine)
                            .font(.dyslexic(.subheadline))
                            .foregroundStyle(.secondary)
                    }
                }

                if !decoded.attributes.isEmpty {
                    Section("Trim & Engine Details") {
                        ForEach(decoded.attributes) { attribute in
                            LabeledContent(attribute.label, value: attribute.value)
                        }
                    }
                }

                Section {
                    Button {
                        model.selectedVehicle = decoded.vehicle
                        destinationVehicle = decoded.vehicle
                    } label: {
                        Label("Use This Vehicle", systemImage: "checkmark.circle.fill")
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            Section("Tip") {
                Text("Use a clear image of the VIN plate near the windshield or door jamb.")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("VIN Decode")
        .sheet(isPresented: $isShowingCamera) {
            VINCameraCaptureView { image in
                guard let image else {
                    errorText = "No photo captured."
                    return
                }
                recognizeVIN(from: image)
            }
        }
        .navigationDestination(item: $destinationVehicle) { vehicle in
            CategoryPickerView(vehicle: vehicle)
        }
    }

    @MainActor
    private func startScan() async {
        errorText = nil

        // Simulator and some environments have no camera. Fall back to photo library.
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            isShowingCamera = true
            return
        }

        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            isShowingCamera = true
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted {
                isShowingCamera = true
            } else {
                errorText = "Camera permission is required to scan VIN. Enable it in Settings."
            }
        case .denied, .restricted:
            errorText = "Camera permission is required to scan VIN. Enable it in Settings."
        @unknown default:
            errorText = "Unable to access camera. Please try again."
        }
    }

    private func decode() async {
        errorText = nil
        let cleaned = vin.uppercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "-", with: "")

        guard cleaned.count >= 11 else {
            errorText = "Enter or scan at least 11 VIN characters."
            return
        }

        isDecoding = true
        defer { isDecoding = false }

        if let result = await model.decodeVINDetailed(cleaned) {
            decoded = result
        } else {
            decoded = nil
            errorText = "Couldn't decode that VIN. Check the characters and try again."
        }
    }

    private func recognizeVIN(from image: UIImage) {
        guard let cgImage = image.cgImage else {
            errorText = "Could not read captured image."
            return
        }

        let request = VNRecognizeTextRequest { request, _ in
            let strings = (request.results as? [VNRecognizedTextObservation])?
                .compactMap { $0.topCandidates(1).first?.string } ?? []
            let allText = strings.joined(separator: " ").uppercased()

            DispatchQueue.main.async {
                if let extracted = extractVIN(from: allText) {
                    vin = extracted
                    errorText = nil
                } else {
                    errorText = "VIN not detected. Try a sharper photo with better lighting."
                }
            }
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try handler.perform([request])
            } catch {
                DispatchQueue.main.async {
                    errorText = "Text recognition failed."
                }
            }
        }
    }

    private func extractVIN(from text: String) -> String? {
        let normalized = text
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: " ", with: "")
        let pattern = #"[A-HJ-NPR-Z0-9]{17}"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let nsText = normalized as NSString
        let fullRange = NSRange(location: 0, length: nsText.length)
        if let match = regex.firstMatch(in: normalized, range: fullRange) {
            return nsText.substring(with: match.range)
        }
        return nil
    }
}

private struct VINCameraCaptureView: UIViewControllerRepresentable {
    let onCapture: (UIImage?) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        // Camera when available, photo library fallback (e.g. simulator)
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        picker.allowsEditing = false
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onCapture: onCapture, dismiss: dismiss)
    }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        private let onCapture: (UIImage?) -> Void
        private let dismiss: DismissAction

        init(onCapture: @escaping (UIImage?) -> Void, dismiss: DismissAction) {
            self.onCapture = onCapture
            self.dismiss = dismiss
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCapture(nil)
            dismiss()
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            let image = info[.originalImage] as? UIImage
            onCapture(image)
            dismiss()
        }
    }
}
