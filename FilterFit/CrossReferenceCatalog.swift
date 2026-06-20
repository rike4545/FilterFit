import Foundation

/// One brand's part number within an interchange group.
struct CrossRefPart: Identifiable, Hashable {
    var id: String { brand + "|" + partNumber }
    let brand: String
    let partNumber: String
}

/// A group of interchangeable filter part numbers for one application.
struct PartCrossReference: Identifiable, Hashable {
    let id = UUID()
    let application: String
    let category: FilterCategory
    let parts: [CrossRefPart]
}

/// Curated, widely-documented filter interchanges. These are reference
/// cross-references only — the UI always points users to each brand's official
/// finder to confirm fitment before purchase (the app never asserts an
/// unverified exact part number as authoritative).
enum CrossReferenceCatalog {
    /// Normalizes a part number for comparison: uppercase, alphanumerics only.
    static func normalize(_ raw: String) -> String {
        raw.uppercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }.map(String.init).joined()
    }

    /// Returns interchange groups containing the queried part number.
    static func lookup(_ query: String) -> [PartCrossReference] {
        let q = normalize(query)
        guard q.count >= 3 else { return [] }
        return groups.filter { group in
            group.parts.contains { part in
                let p = normalize(part.partNumber)
                return p == q || p.contains(q) || q.contains(p)
            }
        }
    }

    static let groups: [PartCrossReference] = [
        PartCrossReference(
            application: "Toyota / Lexus 1.8–2.5L spin-on (Camry, Corolla, RAV4, ES, etc.)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Toyota)", partNumber: "90915-YZZF2"),
                CrossRefPart(brand: "FRAM", partNumber: "PH7317"),
                CrossRefPart(brand: "WIX", partNumber: "51348"),
                CrossRefPart(brand: "Purolator", partNumber: "L14459"),
                CrossRefPart(brand: "Bosch", partNumber: "3300"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-110A"),
                CrossRefPart(brand: "K&N", partNumber: "HP-1003")
            ]
        ),
        PartCrossReference(
            application: "Toyota / Lexus 3.5L V6 cartridge (Camry, Highlander, RX, etc.)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Toyota)", partNumber: "04152-YZZA1"),
                CrossRefPart(brand: "FRAM", partNumber: "CH10358"),
                CrossRefPart(brand: "WIX", partNumber: "57047"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1C-251A")
            ]
        ),
        PartCrossReference(
            application: "Honda 1.5L / 1.5T / 2.0L (Civic, Accord, CR-V, HR-V)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Honda)", partNumber: "15400-PLM-A02"),
                CrossRefPart(brand: "FRAM", partNumber: "PH7317"),
                CrossRefPart(brand: "WIX", partNumber: "51365"),
                CrossRefPart(brand: "Purolator", partNumber: "L14610"),
                CrossRefPart(brand: "Bosch", partNumber: "3330"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-110A")
            ]
        ),
        PartCrossReference(
            application: "Ford EcoBoost / 5.0L Coyote (F-150, Mustang, Explorer, Edge)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Motorcraft)", partNumber: "FL-500S"),
                CrossRefPart(brand: "FRAM", partNumber: "XG10575"),
                CrossRefPart(brand: "WIX", partNumber: "51372"),
                CrossRefPart(brand: "Purolator", partNumber: "PL14610")
            ]
        )
    ]
}
