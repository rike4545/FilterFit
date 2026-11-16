import Foundation

/// Cleans VIN text before it becomes part of a request URL.
enum VINInput {
    /// Uppercases the input and keeps only ASCII letters and digits. Spaces and
    /// hyphens are dropped, and so is anything that could change the request
    /// path or query, such as slashes, question marks, hashes or percent signs.
    static func normalize(_ raw: String) -> String {
        raw.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
    }
}
