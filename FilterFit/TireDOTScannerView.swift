import AVFoundation
import SwiftUI
import UIKit
import VisionKit

// MARK: - Tire DOT code reader
//
// Point the camera at the sidewall and the code is picked up on its own: the
// live scanner reads every line of text in view, and as soon as the same DOT
// code is read on two consecutive passes it stops, buzzes and shows the
// tire's age. Requiring two matching passes is what keeps a single misread
// frame — common on black-on-black moulded rubber — from being reported.
//
// Pre-2000 (three-digit) readings are never auto-accepted from the live feed,
// because a modern four-digit code with one digit missed looks exactly like
// one. They are still accepted from a photo or typed entry, with a prompt to
// rescan.
//
// Devices without live text scanning (older hardware, the simulator) get the
// photo path, which runs the same parser over Vision's text recognition.

struct TireDOTScannerView: View {
    @Environment(\.openURL) private var openURL

    @State private var isLiveScanning = false
    @State private var isShowingPhotoPicker = false
    @State private var isReadingPhoto = false
    @State private var isTorchOn = false
    @State private var manualEntry = ""
    @State private var result: TireDOTCode?
    @State private var errorText: String?
    @State private var didCopy = false
    @State private var scanSuccessCount = 0

    private var isLiveScanSupported: Bool {
        DataScannerViewController.isSupported
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                scannerCard

                if let result {
                    resultCard(result)
                }

                if let errorText {
                    errorCard(errorText)
                }

                manualCard
                tipsCard
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 28)
            .filterFitReadableWidth(760)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Tire DOT Reader")
        .navigationBarTitleDisplayMode(.large)
        .sensoryFeedback(.success, trigger: scanSuccessCount)
        .sheet(isPresented: $isShowingPhotoPicker) {
            TirePhotoCaptureView { image in
                guard let image else { return }
                readPhoto(image)
            }
            .ignoresSafeArea()
        }
        .onDisappear {
            stopLiveScan()
        }
    }

    // MARK: Scanner

    private var scannerCard: some View {
        VStack(spacing: 14) {
            if isLiveScanning {
                ZStack(alignment: .bottom) {
                    LiveDOTScanner { transcript in
                        handleLiveTranscript(transcript)
                    }
                    .frame(height: 260)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    HStack {
                        Text("Aim at the code after “DOT”")
                            .font(.dyslexic(.footnote).weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(.black.opacity(0.55), in: Capsule())

                        Spacer()

                        Button {
                            toggleTorch()
                        } label: {
                            Image(systemName: isTorchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                                .font(.dyslexic(.title3))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(.black.opacity(0.55), in: Circle())
                        }
                        .accessibilityLabel(isTorchOn ? "Turn flashlight off" : "Turn flashlight on")
                    }
                    .padding(12)
                }
            } else {
                VStack(spacing: 10) {
                    Image(systemName: FilterCategory.tireSymbolName)
                        .font(.system(size: 42, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(AppColors.mainBlue)
                        .frame(width: 76, height: 76)
                        .background(AppColors.mainBlue.opacity(0.12), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .accessibilityHidden(true)

                    Text("How old are your tires?")
                        .font(.dyslexic(.title2).weight(.bold))

                    Text("Point the camera at the DOT code on the sidewall. FilterFit reads it automatically and tells you when the tire was made.")
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            if isLiveScanSupported {
                Button {
                    if isLiveScanning {
                        stopLiveScan()
                    } else {
                        Task { await startLiveScan() }
                    }
                } label: {
                    Label(isLiveScanning ? LocalizedStringKey("Stop Scanning") : LocalizedStringKey("Start Scanning"),
                          systemImage: isLiveScanning ? "stop.circle" : "camera.viewfinder")
                        .font(.dyslexic(.headline))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                        .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue))
                }
                .buttonStyle(.borderedProminent)
                .tint(AppColors.mainBlue)
            }

            Button {
                stopLiveScan()
                isShowingPhotoPicker = true
            } label: {
                if isReadingPhoto {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else {
                    Label(isLiveScanSupported ? LocalizedStringKey("Use a Photo Instead") : LocalizedStringKey("Take a Photo"),
                          systemImage: "photo.on.rectangle")
                        .font(.dyslexic(.headline))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
            }
            .buttonStyle(.bordered)
            .disabled(isReadingPhoto)
        }
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // MARK: Result

    private func resultCard(_ code: TireDOTCode) -> some View {
        let assessment = TireAgeAssessment(code: code)
        let tint = color(for: assessment.status)

        return VStack(alignment: .leading, spacing: 16) {
            // 1. The verdict, in one glance.
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: symbol(for: assessment.status))
                    .font(.dyslexic(.title2))
                    .foregroundStyle(tint)
                    .frame(width: 44, height: 44)
                    .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(assessment.title)
                        .font(.dyslexic(.headline))
                        .foregroundStyle(tint)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(madeSummary(code))
                        .font(.dyslexic(.title3).weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(assessment.ageDescription)
                        .font(.dyslexic(.subheadline))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            // 2. Where that age sits against the guidance.
            TireAgeBar(ageInMonths: assessment.ageInMonths)

            // 3. What it means and what to do.
            explanationRow(title: "What this means", text: assessment.meaning, systemImage: "info.circle")
            explanationRow(title: "What to do", text: assessment.action, systemImage: "hand.point.right")

            // 4. The code itself, decoded in everyday terms.
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 10) {
                    Text(code.displayString)
                        .font(.partNumber(.title3, weight: .semibold))
                        .textSelection(.enabled)
                        .padding(.top, 6)

                    codePart(code.plantCode, meaning: "Factory that made the tire")
                    if !code.manufacturerCode.isEmpty {
                        codePart(code.manufacturerCode, meaning: "Tire size and maker's own code")
                    }
                    codePart(code.dateCode, meaning: dateMeaning(code))
                }
            } label: {
                Text("What the code means")
                    .font(.dyslexic(.subheadline).weight(.semibold))
            }
            .tint(.primary)

            Divider()

            // 5. Recalls.
            Button {
                UIPasteboard.general.string = code.compactTIN
                didCopy = true
                openURL(ExternalLinks.ustmaTireRecallLookup)
            } label: {
                Label("Check for Recalls", systemImage: "exclamationmark.shield")
                    .font(.dyslexic(.headline))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                    .foregroundStyle(AppColors.foreground(on: AppColors.mainBlue))
            }
            .buttonStyle(.borderedProminent)
            .tint(AppColors.mainBlue)

            Text(didCopy
                 ? LocalizedStringKey("Code copied. Paste it into the search box on the recall page.")
                 : LocalizedStringKey("Copies your tire's code so you can paste it into the recall search."))
                .font(.dyslexic(.caption))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                openURL(ExternalLinks.nhtsaRecalls)
            } label: {
                Label("NHTSA Recall Search", systemImage: "arrow.up.right.square")
                    .font(.dyslexic(.subheadline))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Text("Age is only one part of tire safety. There is no federal age limit — follow your vehicle and tire makers' advice, and check tread and pressure too.")
                .font(.dyslexic(.caption2))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func explanationRow(title: LocalizedStringKey, text: String, systemImage: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: systemImage)
                .font(.dyslexic(.body))
                .foregroundStyle(.secondary)
                .frame(width: 22)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.dyslexic(.subheadline).weight(.semibold))
                Text(text)
                    .font(.dyslexic(.subheadline))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func codePart(_ symbols: String, meaning: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(symbols)
                .font(.partNumber(.subheadline, weight: .semibold))
                .frame(minWidth: 72, alignment: .leading)
            Text(meaning)
                .font(.dyslexic(.subheadline))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var utcDateStyle: Date.FormatStyle {
        var style = Date.FormatStyle(date: .abbreviated, time: .omitted)
        style.timeZone = TimeZone(identifier: "UTC")!
        return style
    }

    /// "Made in June 2019" — the month that holds most of the production week.
    private func madeSummary(_ code: TireDOTCode) -> String {
        guard let start = code.productionWeekStart else { return "Made before 2000" }
        var style = Date.FormatStyle().month(.wide).year()
        style.timeZone = TimeZone(identifier: "UTC")!
        return "Made in \(start.addingTimeInterval(3 * 86_400).formatted(style))"
    }

    private func dateMeaning(_ code: TireDOTCode) -> String {
        guard let year = code.year, let start = code.productionWeekStart, let end = code.productionWeekEnd else {
            return "Week \(code.week) of a year before 2000"
        }
        return "Week \(code.week) of \(year) (\(start.formatted(utcDateStyle)) – \(end.formatted(utcDateStyle)))"
    }

    private func color(for status: TireAgeAssessment.Status) -> Color {
        switch status {
        case .good: return AppColors.resultsGreen
        case .inspectAnnually: return AppColors.mainBlue
        case .pastSixYears: return .orange
        case .replace: return .red
        }
    }

    private func symbol(for status: TireAgeAssessment.Status) -> String {
        switch status {
        case .good: return "checkmark.seal.fill"
        case .inspectAnnually: return "magnifyingglass.circle.fill"
        case .pastSixYears: return "exclamationmark.triangle.fill"
        case .replace: return "xmark.octagon.fill"
        }
    }

    // MARK: Manual entry

    private var manualCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Type It In")
                .font(.dyslexic(.headline))

            TextField("e.g. DOT XB9 R4M2LL 2419", text: $manualEntry)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .font(.partNumber())
                .textFieldStyle(.roundedBorder)
                .submitLabel(.done)
                .onSubmit(checkManualEntry)

            Button("Check Tire Age", action: checkManualEntry)
                .font(.dyslexic(.headline))
                .buttonStyle(.bordered)
                .disabled(manualEntry.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Finding the code", systemImage: "lightbulb")
                .font(.dyslexic(.headline))

            tip("The full code is often on only one side. If you see “DOT” without four digits at the end, check the other sidewall.")
            tip("The last four digits are the week and year: 2419 means week 24 of 2019.")
            tip("Raised black lettering is hard to read. Turn on the flashlight and hold it at a low angle.")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func tip(_ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "circle.fill")
                .font(.system(size: 5))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(text)
                .font(.dyslexic(.subheadline))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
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

    // MARK: Actions

    /// The previous live reading, so a code is accepted only once two passes
    /// agree.
    @State private var pendingTIN: String?

    private func handleLiveTranscript(_ transcript: String) {
        guard isLiveScanning,
              let code = TireDOTParser.parse(transcript, requiresDOTPrefix: true),
              !code.isPre2000 else { return }

        if pendingTIN == code.compactTIN {
            accept(code)
            stopLiveScan()
        } else {
            pendingTIN = code.compactTIN
        }
    }

    private func accept(_ code: TireDOTCode) {
        result = code
        errorText = nil
        didCopy = false
        manualEntry = code.displayString
        scanSuccessCount += 1
    }

    @MainActor
    private func startLiveScan() async {
        errorText = nil
        pendingTIN = nil

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .video) else {
                errorText = "Camera access is needed to scan tires. You can turn it on in Settings."
                return
            }
        default:
            errorText = "Camera access is needed to scan tires. You can turn it on in Settings."
            return
        }

        guard DataScannerViewController.isAvailable else {
            errorText = "Live scanning isn't available right now. Use a photo instead."
            return
        }
        result = nil
        isLiveScanning = true
    }

    private func stopLiveScan() {
        if isTorchOn { setTorch(false) }
        isLiveScanning = false
        pendingTIN = nil
    }

    private func toggleTorch() {
        setTorch(!isTorchOn)
    }

    private func setTorch(_ on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
            isTorchOn = on
        } catch {
            isTorchOn = false
        }
    }

    private func readPhoto(_ image: UIImage) {
        guard let cgImage = image.cgImage else {
            errorText = "Couldn't read that photo."
            return
        }
        isReadingPhoto = true
        errorText = nil

        Task {
            let text = await TextRecognition.readAllText(in: cgImage)
            isReadingPhoto = false
            if let text, let code = TireDOTParser.parse(text, requiresDOTPrefix: true) {
                accept(code)
            } else {
                errorText = "No DOT code found. Fill the frame with the code, use the flashlight at an angle, or type it in below."
            }
        }
    }

    private func checkManualEntry() {
        if let code = TireDOTParser.parse(manualEntry, requiresDOTPrefix: false) {
            accept(code)
        } else {
            result = nil
            errorText = "That doesn't look like a complete DOT code. It should end with four digits for the week and year, like 2419."
        }
    }
}

// MARK: - Age bar

/// A simple 0–12 year scale showing where the tire sits against the 5-, 6-
/// and 10-year guidance marks.
private struct TireAgeBar: View {
    let ageInMonths: Int?

    private let maxMonths = 144.0
    private let segments: [(upTo: Double, color: Color)] = [
        (60, AppColors.resultsGreen),
        (72, AppColors.mainBlue),
        (120, .orange),
        (144, .red),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack(alignment: .leading) {
                    HStack(spacing: 2) {
                        ForEach(Array(segments.enumerated()), id: \.offset) { index, segment in
                            let from = index == 0 ? 0 : segments[index - 1].upTo
                            segment.color.opacity(0.85)
                                .frame(width: max(0, (segment.upTo - from) / maxMonths * width - 2))
                        }
                    }
                    .frame(height: 10)
                    .clipShape(Capsule())

                    Circle()
                        .fill(Color(.systemBackground))
                        .overlay(Circle().stroke(Color.primary, lineWidth: 3))
                        .frame(width: 20, height: 20)
                        .offset(x: markerFraction * width - 10)
                }
                .frame(height: 20)
            }
            .frame(height: 20)

            GeometryReader { proxy in
                let width = proxy.size.width
                ZStack(alignment: .leading) {
                    Text("New").offset(x: 0)
                    Text("5 yr").offset(x: 60 / maxMonths * width - 12)
                    Text("10 yr").offset(x: 120 / maxMonths * width - 16)
                }
                .font(.dyslexic(.caption2))
                .foregroundStyle(.secondary)
            }
            .frame(height: 16)
        }
        .accessibilityHidden(true)
    }

    private var markerFraction: Double {
        guard let ageInMonths else { return 1 }
        return min(1, max(0, Double(ageInMonths) / maxMonths))
    }
}

// MARK: - Live scanner

/// VisionKit's live text scanner, reporting everything it can read in view as
/// one transcript each time the recognised text changes.
private struct LiveDOTScanner: UIViewControllerRepresentable {
    let onTranscript: @MainActor (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.text()],
            qualityLevel: .accurate,
            recognizesMultipleItems: true,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: false,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        context.coordinator.onTranscript = onTranscript
        if !scanner.isScanning {
            try? scanner.startScanning()
        }
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onTranscript: onTranscript)
    }

    @MainActor
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onTranscript: @MainActor (String) -> Void

        init(onTranscript: @escaping @MainActor (String) -> Void) {
            self.onTranscript = onTranscript
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            report(allItems)
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            report(allItems)
        }

        /// Lines are joined top-to-bottom, left-to-right, so a code that wraps
        /// onto a second line ("DOT XB9 R4M2LL" / "2419") still parses.
        private func report(_ items: [RecognizedItem]) {
            // Rows are bucketed by height so lines at nearly the same height
            // sort left-to-right instead of by a pixel of jitter.
            let lines: [(row: Int, x: CGFloat, text: String)] = items.compactMap { item in
                guard case .text(let text) = item else { return nil }
                return (Int(text.bounds.topLeft.y / 16), text.bounds.topLeft.x, text.transcript)
            }
            let transcript = lines
                .sorted { $0.row != $1.row ? $0.row < $1.row : $0.x < $1.x }
                .map(\.text)
                .joined(separator: " ")
            guard !transcript.isEmpty else { return }
            onTranscript(transcript)
        }
    }
}

// MARK: - Photo capture

private struct TirePhotoCaptureView: UIViewControllerRepresentable {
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
        TireDOTScannerView()
    }
}
