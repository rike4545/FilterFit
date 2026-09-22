import CoreGraphics
import Foundation
import Vision

// MARK: - Text recognition
//
// Both scanners used to build a `VNRecognizeTextRequest`, hand it a completion
// block, dispatch the work to a global queue and hop back to the main queue by
// hand — which is also why they needed `@preconcurrency import Vision`. Vision's
// Swift API does all of that with one `await`, so the callers keep only the part
// that is specific to what they are reading.

enum TextRecognition {

    /// Every line Vision can read in an image, uppercased and joined, or nil if
    /// recognition failed outright.
    ///
    /// Language correction is off on purpose: part numbers and VINs are not
    /// words, and correcting them towards real words is how `PH4967` becomes
    /// something else.
    static func readAllText(in image: CGImage) async -> String? {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false

        do {
            let observations = try await request.perform(on: image)
            let text = observations
                .map(\.transcript)
                .joined(separator: " ")
                .uppercased()
            return text.isEmpty ? nil : text
        } catch {
            return nil
        }
    }
}
