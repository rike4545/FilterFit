import CoreGraphics
import Foundation
import FoundationModels
import Vision

// MARK: - Reading a part number off a box
//
// The Vision-only path reads every string on the package and picks the first
// token that looks like a part number. On a real filter box that competes with
// lot codes, "MADE IN USA", thread sizes and UPC fragments, and it has no way to
// tell which brand it is looking at.
//
// The Foundation Models path hands the photo to the on-device model with the
// Vision OCR and barcode tools attached, so the model can read the text *and*
// decode the UPC, then decide which token is the part number. A barcode is an
// exact identifier where OCR is a guess, which is the main reason to prefer it.
//
// PRECISION RULE — the same one the rest of the app follows, and the reason the
// STP number derivation was removed: the model may only report what it can read
// on the package. It must never produce a part number that is not visibly
// printed there, and whatever it returns is checked against the app's own
// catalog before it is presented as known-good. A model that invents a
// plausible number is a worse failure than one that reads nothing.
//
// Availability: the framework itself is iOS 26, but image attachments and the
// Vision tools are iOS 27, and the app deploys to 26 — hence the 27 gate on the
// model path rather than on the whole file.

/// What a scan produced, and how much the app trusts it.
struct ScannedPartResult: Hashable {
    let partNumber: String
    let brand: String?
    /// True when the number matched a group in `CrossReferenceCatalog`, meaning
    /// the app recognises it rather than merely having read it.
    let isRecognized: Bool
    let source: Source

    enum Source: String {
        case barcode        // decoded from a UPC/EAN — exact
        case modelReading   // read off the package by the on-device model
        case textHeuristic  // Vision OCR plus the regex fallback
    }

    var confidenceNote: String {
        switch (source, isRecognized) {
        case (.barcode, true):
            return "Decoded from the barcode and matched in the cross-reference catalog."
        case (.barcode, false):
            return "Decoded from the barcode. Not in the app's catalog — verify on the brand's finder."
        case (.modelReading, true):
            return "Read from the package and matched in the cross-reference catalog."
        case (.modelReading, false):
            return "Read from the package. Not in the app's catalog — verify before buying."
        case (.textHeuristic, true):
            return "Matched in the cross-reference catalog."
        case (.textHeuristic, false):
            return "Best guess from the package text. Confirm the number before buying."
        }
    }
}

/// The structured answer the model is constrained to return. Guided generation
/// keeps it from narrating, and the empty-string cases let it decline rather
/// than fill a gap with something invented.
@Generable
struct PackageReading {
    @Guide(description: "The filter part number exactly as printed on the package, or empty if none is legible.")
    var partNumber: String

    @Guide(description: "The brand printed on the package, such as FRAM, WIX, STP, Purolator or Premium Guard. Empty if not legible.")
    var brand: String

    @Guide(description: "True only when the number was decoded from a barcode rather than read as text.")
    var fromBarcode: Bool
}

// MARK: - Scanner

enum PartScanIntelligence {

    /// Whether the on-device reading path can run right now. Both halves matter:
    /// the image and tool APIs need iOS 27, and model availability varies with
    /// device, region and user settings even when the OS is new enough.
    @MainActor
    static var isModelAvailable: Bool {
        guard #available(iOS 27.0, *) else { return false }
        return SystemLanguageModel.default.isAvailable
    }

    /// Reads a part number from a package photo, preferring the on-device model
    /// and falling back to the existing Vision-plus-regex path.
    ///
    /// `heuristicFallback` is injected so the caller keeps owning the Vision
    /// request it already has, and so this stays testable without a camera.
    ///
    /// Main-actor isolated on purpose: it keeps `CGImage` from crossing an
    /// isolation boundary under Swift 6 strict concurrency. Nothing here blocks
    /// — the model call and the Vision request both suspend.
    @MainActor
    static func read(
        image: CGImage,
        heuristicFallback: () async -> String?
    ) async -> ScannedPartResult? {
        if #available(iOS 27.0, *), SystemLanguageModel.default.isAvailable {
            if let reading = await modelReading(image: image) {
                return reading
            }
        }

        guard let raw = await heuristicFallback() else { return nil }
        return finalize(partNumber: raw, brand: nil, source: .textHeuristic)
    }

    @available(iOS 27.0, *)
    @MainActor
    private static func modelReading(image: CGImage) async -> ScannedPartResult? {
        do {
            // `instructions:` is an @InstructionsBuilder closure, not a value.
            let session = LanguageModelSession(tools: [OCRTool(), BarcodeReaderTool()]) {
                """
                You identify automotive filter part numbers from photographs of \
                product packaging, shelf tags and receipts.

                Read the package using the OCR and barcode tools. Report only what \
                is printed on it. If no part number is legible, return an empty \
                part number — never guess, complete, or correct a number you \
                cannot read, and never substitute a number you know for a similar \
                product.

                Part numbers look like FRAM PH4967, WIX 51394, STP S4967, \
                Purolator L14476 or Premium Guard PG2500. Ignore lot codes, thread \
                sizes, dates, quantities and country-of-origin text.
                """
            }

            let response = try await session.respond(
                generating: PackageReading.self,
                options: GenerationOptions(samplingMode: .greedy)
            ) {
                """
                Identify the filter part number and brand on this package. \
                Prefer a number decoded from a barcode over one read as text.
                """

                Attachment(image).label("package-photo")
            }

            let reading = response.content
            let number = reading.partNumber.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !number.isEmpty else { return nil }

            let brand = reading.brand.trimmingCharacters(in: .whitespacesAndNewlines)
            return finalize(
                partNumber: number,
                brand: brand.isEmpty ? nil : brand,
                source: reading.fromBarcode ? .barcode : .modelReading
            )
        } catch {
            // Model unavailable, guardrailed, or over its context window — the
            // caller falls through to the Vision path.
            return nil
        }
    }

    /// Normalises the number and checks it against the app's own catalog. This
    /// is the gate that keeps an unrecognised reading from being presented with
    /// the same authority as a catalogued one.
    static func finalize(partNumber: String, brand: String?, source: ScannedPartResult.Source) -> ScannedPartResult {
        let normalized = partNumber
            .uppercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let isRecognized = !CrossReferenceCatalog.lookup(normalized).isEmpty
        return ScannedPartResult(
            partNumber: normalized,
            brand: brand,
            isRecognized: isRecognized,
            source: source
        )
    }
}
