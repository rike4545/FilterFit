import SwiftUI
import UIKit
import AVFoundation

struct VINDecodeView: View {
    @Environment(AppModel.self) private var model

    @State private var vin: String = ""
    @State private var errorText: String? = nil
    @State private var isDecoding = false
    @State private var isShowingCamera = false
    @State private var destinationVehicle: VehicleSpec?
    @State private var decoded: VINDecodeResult?

    /// The VIN as it is typed, checked before anything is sent to NHTSA.
    private var check: VINCheck { VINChecker.check(vin) }

    var body: some View {
        Form {
            Section("VIN") {
                TextField("Enter VIN", text: $vin)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.partNumber())

                checkRow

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
                .disabled(isDecoding || !check.allowsDecode)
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

                if let warning = decoded.warning, !warning.isEmpty {
                    Section("Check") {
                        Label(
                            String(format: String.localized("vin.decode.warning", defaultValue: "NHTSA flagged this VIN: %@"), warning),
                            systemImage: "exclamationmark.triangle.fill"
                        )
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(.orange)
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
                    errorText = String.localized("vin.error.no_photo", defaultValue: "No photo captured.")
                    return
                }
                recognizeVIN(from: image)
            }
        }
        .navigationDestination(item: $destinationVehicle) { vehicle in
            CategoryPickerView(vehicle: vehicle)
        }
    }

    /// What the checker says about the VIN as typed. Silent until something is typed.
    @ViewBuilder
    private var checkRow: some View {
        Group {
            switch check {
            case .empty, .tooShort:
                Label(
                    String.localized("vin.error.minimum_length", defaultValue: "Enter or scan at least 11 VIN characters."),
                    systemImage: "character.cursor.ibeam"
                )
                .foregroundStyle(.secondary)
            case .invalidCharacters(let letters):
                Label(
                    String(format: String.localized("vin.check.invalid_characters", defaultValue: "Not allowed in a VIN: %@"), letters),
                    systemImage: "xmark.octagon.fill"
                )
                .foregroundStyle(.red)
            case .tooLong(let count):
                Label(
                    String(format: String.localized("vin.check.too_long", defaultValue: "A VIN has 17 characters. This one has %lld."), count),
                    systemImage: "xmark.octagon.fill"
                )
                .foregroundStyle(.red)
            case .shortOfFull(let count):
                Label(
                    String(format: String.localized("vin.check.short_vin", defaultValue: "Only %lld characters. A current VIN has 17, so some details may be missing."), count),
                    systemImage: "info.circle"
                )
                .foregroundStyle(.secondary)
            case .checkDigitMatches:
                Label(
                    String.localized("vin.check.valid", defaultValue: "17 characters. The check digit matches."),
                    systemImage: "checkmark.seal.fill"
                )
                .foregroundStyle(AppColors.resultsGreen)
            case .checkDigitMismatch(let expected, let northAmerican):
                if northAmerican {
                    Label(
                        String(format: String.localized("vin.check.mismatch_north_america", defaultValue: "The check digit doesn't match. Character 9 should be %@. Check the VIN for a typo."), String(expected)),
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(.orange)
                } else {
                    Label(
                        String.localized("vin.check.mismatch_other", defaultValue: "The check digit doesn't match. Many vehicles outside North America don't use one, so this may still be right."),
                        systemImage: "info.circle"
                    )
                    .foregroundStyle(.secondary)
                }
            }
        }
        .font(.dyslexic(.subheadline))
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
                errorText = cameraPermissionMessage
            }
        case .denied, .restricted:
            errorText = cameraPermissionMessage
        @unknown default:
            errorText = String.localized("vin.error.camera_unavailable", defaultValue: "Unable to access camera. Please try again.")
        }
    }

    private var cameraPermissionMessage: String {
        String.localized("vin.error.camera_permission", defaultValue: "Camera permission is required to scan VIN. Enable it in Settings.")
    }

    private func decode() async {
        errorText = nil
        isDecoding = true
        defer { isDecoding = false }

        switch await model.decodeVINOutcome(vin) {
        case .decoded(let result):
            decoded = result
        case .invalidInput:
            decoded = nil
            errorText = String.localized("vin.decode.invalid", defaultValue: "That isn't a valid VIN. Check the characters, then try again.")
        case .notRecognized:
            decoded = nil
            errorText = String.localized("vin.decode.not_recognized", defaultValue: "NHTSA couldn't match this VIN to a vehicle. Check each character, or scan the VIN again.")
        case .offline:
            decoded = nil
            errorText = String.localized("vin.decode.offline", defaultValue: "No internet connection. VIN decoding needs it.")
        case .serviceUnavailable:
            decoded = nil
            errorText = String.localized("vin.decode.service", defaultValue: "The VIN service didn't answer as expected. Try again in a moment.")
        }
    }

    private func recognizeVIN(from image: UIImage) {
        guard let cgImage = image.cgImage else {
            errorText = String.localized("vin.error.read_image", defaultValue: "Could not read captured image.")
            return
        }

        Task {
            guard let allText = await TextRecognition.readAllText(in: cgImage) else {
                errorText = String.localized("vin.error.text_recognition_failed", defaultValue: "Text recognition failed.")
                return
            }
            if let extracted = VINChecker.extractVIN(fromScannedText: allText) {
                vin = extracted
                errorText = nil
            } else {
                errorText = String.localized("vin.error.not_detected", defaultValue: "VIN not detected. Try a sharper photo with better lighting.")
            }
        }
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
