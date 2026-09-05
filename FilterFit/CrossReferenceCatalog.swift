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
                CrossRefPart(brand: "K&N", partNumber: "HP-1003"),
                CrossRefPart(brand: "STP", partNumber: "S7317"),
                CrossRefPart(brand: "STP Extended Life", partNumber: "S7317XL"),
                CrossRefPart(brand: "WIX XP", partNumber: "51348XP"),
                CrossRefPart(brand: "NAPA Gold", partNumber: "1348"),
                CrossRefPart(brand: "NAPA Platinum", partNumber: "41348")
            ]
        ),
        PartCrossReference(
            application: "Toyota / Lexus 3.5L V6 cartridge (Camry, Highlander, RX, etc.)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Toyota)", partNumber: "04152-YZZA1"),
                CrossRefPart(brand: "FRAM", partNumber: "CH10358"),
                CrossRefPart(brand: "WIX", partNumber: "57047"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1C-251A"),
                CrossRefPart(brand: "Purolator", partNumber: "PL25608"),
                CrossRefPart(brand: "WIX XP", partNumber: "57047XP"),
                CrossRefPart(brand: "NAPA Gold", partNumber: "7047"),
                CrossRefPart(brand: "NAPA Platinum", partNumber: "47047")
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
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-110A"),
                CrossRefPart(brand: "STP", partNumber: "S7317"),
                CrossRefPart(brand: "Premium Guard", partNumber: "PG4612"),
                CrossRefPart(brand: "ECOGARD", partNumber: "X4612"),
                CrossRefPart(brand: "WIX XP", partNumber: "51365XP"),
                CrossRefPart(brand: "NAPA Gold", partNumber: "1365"),
                CrossRefPart(brand: "NAPA Platinum", partNumber: "41365")
            ]
        ),
        PartCrossReference(
            application: "Ford EcoBoost / 5.0L Coyote (F-150, Mustang, Explorer, Edge)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Motorcraft)", partNumber: "FL-500S"),
                CrossRefPart(brand: "FRAM", partNumber: "XG10575"),
                CrossRefPart(brand: "WIX", partNumber: "51372"),
                CrossRefPart(brand: "Purolator", partNumber: "PL14610"),
                CrossRefPart(brand: "STP", partNumber: "S10575"),
                CrossRefPart(brand: "STP Extended Life", partNumber: "S10575XL"),
                CrossRefPart(brand: "Premium Guard", partNumber: "PG2500"),
                CrossRefPart(brand: "Premium Guard Extended", partNumber: "PG2500EX"),
                CrossRefPart(brand: "ECOGARD", partNumber: "X2500"),
                CrossRefPart(brand: "WIX XP", partNumber: "51372XP"),
                CrossRefPart(brand: "NAPA Gold", partNumber: "1372"),
                CrossRefPart(brand: "NAPA Platinum", partNumber: "41372")
            ]
        ),
        PartCrossReference(
            application: "Honda Civic / CR-V cabin air (2016+ platform)",
            category: .cabinAirFilter,
            parts: [
                CrossRefPart(brand: "OEM (Honda)", partNumber: "80292-TBA-A11"),
                CrossRefPart(brand: "FRAM", partNumber: "CF11966"),
                CrossRefPart(brand: "WIX", partNumber: "24513")
            ]
        ),
        PartCrossReference(
            application: "Toyota Camry / RAV4 cabin air (2018+ platform)",
            category: .cabinAirFilter,
            parts: [
                CrossRefPart(brand: "OEM (Toyota)", partNumber: "87139-06030"),
                CrossRefPart(brand: "FRAM", partNumber: "CF10134"),
                CrossRefPart(brand: "WIX", partNumber: "24484")
            ]
        ),
        PartCrossReference(
            application: "Toyota Camry 2.5L engine air (2018+ A25A)",
            category: .engineAirFilter,
            parts: [
                CrossRefPart(brand: "OEM (Toyota)", partNumber: "17801-0H080"),
                CrossRefPart(brand: "FRAM", partNumber: "CA12051"),
                CrossRefPart(brand: "WIX", partNumber: "49137")
            ]
        )
    ]
}
