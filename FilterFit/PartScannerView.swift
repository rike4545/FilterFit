import SwiftUI
import UIKit

struct PartScannerView: View {
    @Environment(AppModel.self) private var model
    @State private var recognizedPart = ""
    @State private var isShowingPicker = false
    @State private var errorText: String?
    @State private var isScanning = false
    @State private var scanResult: ScannedPartResult?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                scannerHero
                inputCard

                if isScanning {
                    scanningCard
                }

                if let scanResult {
                    readingCard(scanResult)
                }

                if let errorText {
                    errorCard(errorText)
                }

                capabilityCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Part Scanner")
        .navigationBarTitleDisplayMode(.large)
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

    private var scannerHero: some View {
        VStack(spacing: 12) {
            Image(systemName: "barcode.viewfinder")
                .font(.system(size: 42, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(AppColors.mainBlue)
                .frame(width: 76, height: 76)
                .background(AppColors.mainBlue.opacity(0.12), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

            Text("Point. Scan. Verify.")
                .font(.dyslexic(.title2).weight(.bold))

            Text("Capture a filter box, shelf tag, or receipt. FilterFit reads the visible part number and checks it against the app’s catalog.")
                .font(.dyslexic(.subheadline))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(22)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Part Number")
                .font(.dyslexic(.headline))

            TextField("Enter or scan a part number", text: $recognizedPart)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .font(.system(.body, design: .monospaced))
                .textFieldStyle(.roundedBorder)

            Button {
                isShowingPicker = true
            } label: {
                Label("Scan Package Photo", systemImage: "camera.viewfinder")
                    .font(.dyslexic(.headline))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                    .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue))
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.mainBlue)
            .disabled(isScanning)
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var scanningCard: some View {
        HStack(spacing: 12) {
            ProgressView()
                .controlSize(.regular)

            VStack(alignment: .leading, spacing: 2) {
                Text("Reading package…")
                    .font(.dyslexic(.subheadline).weight(.semibold))
                Text("Looking for a visible brand and part number.")
                    .font(.dyslexic(.caption))
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func readingCard(_ result: ScannedPartResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(
                    result.isRecognized ? "Catalog Match" : "Needs Verification",
                    systemImage: result.isRecognized ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
                )
                .font(.dyslexic(.headline))
                .foregroundStyle(result.isRecognized ? AppColors.resultsGreen : .orange)

                Spacer()
            }

            if let brand = result.brand {
                LabeledContent("Brand", value: brand)
            }

            LabeledContent("Part Number") {
                Text(result.partNumber)
                    .font(.body.monospaced().weight(.semibold))
                    .textSelection(.enabled)
            }

            Text(result.confidenceNote)
                .font(.dyslexic(.footnote))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func errorCard(_ message: String) -> some View {
        Label {
            Text(message)
                .font(.dyslexic(.subheadline))
        } icon: {
            Image(systemName: "exclamationmark.circle.fill")
        }
        .foregroundStyle(.red)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var capabilityCard: some View {
        let capability = PartScanIntelligence.capability
        let accent = capability == .modelReading ? AppColors.mainBlue : Color.gray

        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: capability == .modelReading ? "apple.intelligence" : "text.viewfinder")
                .font(.dyslexic(.title3))
                .foregroundStyle(accent)
                .frame(width: 42, height: 42)
                .background(
                    accent.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(capability == .modelReading ? "Apple Intelligence Ready" : "Vision Recognition")
                    .font(.dyslexic(.subheadline).weight(.semibold))

                Text(capability.explanation)
                    .font(.dyslexic(.caption))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Recognition is performed on device when supported.")
                    .font(.dyslexic(.caption2))
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func recognizePart(from image: UIImage) {
        guard let cgImage = image.cgImage else {
            errorText = "Could not read image."
            return
        }

        isScanning = true
        scanResult = nil
        errorText = nil

        Task {
            let result = await PartScanIntelligence.read(image: cgImage) {
                await visionPartNumber(from: cgImage)
            }

            isScanning = false
            guard let result else {
                errorText = "No part number found. Try a sharper photo with the label filling more of the frame."
                return
            }

            recognizedPart = result.partNumber
            scanResult = result
        }
    }

    private func visionPartNumber(from cgImage: CGImage) async -> String? {
        guard let text = await TextRecognition.readAllText(in: cgImage) else { return nil }
        return model.extractPartNumber(from: text)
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

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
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
