import Foundation

/// FRAM CORE oil filter substitution chart, sourced from a Walmart in-store
/// notice (2026) listing FRAM CORE filters that were out of stock and their
/// suggested Purolator ServiceTech / Service Champ (Walmart house brand)
/// equivalents. This is a brand-to-brand substitution table only — it is not
/// yet linked to specific vehicles/engines.
struct FramCoreEquivalent: Identifiable {
    let framCore: String
    let purolatorServiceTech: String
    let serviceChamp: String
    let note: String?

    var id: String { framCore }
}

enum FramCoreCrossReference {
    static let equivalents: [FramCoreEquivalent] = [
        .init(framCore: "COR6607ACC",  purolatorServiceTech: "TL14612", serviceChamp: "OF4622",  note: nil),
        .init(framCore: "COR12060ACC", purolatorServiceTech: "TL11403", serviceChamp: "OF2500",  note: "or Service Champ OF1403"),
        .init(framCore: "COR3614ACC",  purolatorServiceTech: "TL10241", serviceChamp: "OF241BP", note: nil),
        .init(framCore: "COR10060ACC", purolatorServiceTech: "TL12222", serviceChamp: "OF2222",  note: nil),
        .init(framCore: "COR9688ACC",  purolatorServiceTech: "TL14459", serviceChamp: "OF4459",  note: nil),
        .init(framCore: "COR4967ACC",  purolatorServiceTech: "TL14476", serviceChamp: "OF4477",  note: nil),
        .init(framCore: "COR11665ACC", purolatorServiceTech: "TL36296", serviceChamp: "CF6296",  note: nil),
        .init(framCore: "COR9018ACC",  purolatorServiceTech: "TL15436", serviceChamp: "CF5436",  note: nil),
        .init(framCore: "COR3506ACC",  purolatorServiceTech: "TL14006", serviceChamp: "OF4006BP", note: nil),
        .init(framCore: "COR10358ACC", purolatorServiceTech: "TL16311", serviceChamp: "CF6311",  note: nil),
        .init(framCore: "COR10246ACC", purolatorServiceTech: "TL15839", serviceChamp: "CF5839",  note: nil),
        .init(framCore: "COR12447ACC", purolatorServiceTech: "TL11424", serviceChamp: "OF1424",  note: nil),
        .init(framCore: "COR12811ACC", purolatorServiceTech: "TL11752", serviceChamp: "CF1752",  note: nil),
        .init(framCore: "COR10955ACC", purolatorServiceTech: "TL36135", serviceChamp: "CF6135",  note: nil),
        .init(framCore: "COR10158ACC", purolatorServiceTech: "TL25609", serviceChamp: "CF5609",  note: nil),
        .init(framCore: "COR12782ACC", purolatorServiceTech: "TL11520", serviceChamp: "CF1520",  note: nil),
        .init(framCore: "COR10855ACC", purolatorServiceTech: "TL26127", serviceChamp: "CF6127",  note: nil),
        .init(framCore: "COR11784ACC", purolatorServiceTech: "TL21478", serviceChamp: "CF1478",  note: nil),
        .init(framCore: "COR11934ACC", purolatorServiceTech: "L18179",  serviceChamp: "CF8179",  note: "Purolator Red (not ServiceTech) for this one"),
        .init(framCore: "COR8765ACC",  purolatorServiceTech: "TL25274", serviceChamp: "CF5274",  note: nil),
        .init(framCore: "COR10295ACC", purolatorServiceTech: "TL25702", serviceChamp: "CF5702",  note: nil),
        .init(framCore: "COR11955ACC", purolatorServiceTech: "TL38154", serviceChamp: "CF8154",  note: nil),
        .init(framCore: "COR9911ACC",  purolatorServiceTech: "TL35581", serviceChamp: "CF5234",  note: nil),
        .init(framCore: "COR10600ACC", purolatorServiceTech: "TL35895", serviceChamp: "OF5895",  note: nil),
        .init(framCore: "COR9972ACC",  purolatorServiceTech: "TL25608", serviceChamp: "CF5608",  note: "chart also lists \"#9972\" next to this Service Champ number"),
        .init(framCore: "COR10890ACC", purolatorServiceTech: "TL46128", serviceChamp: "OF6128",  note: nil),
        .init(framCore: "COR12750ACC", purolatorServiceTech: "TL21495", serviceChamp: "OF1495",  note: nil),
        .init(framCore: "COR9100ACC",  purolatorServiceTech: "TL35399", serviceChamp: "OF5399",  note: nil),
        .init(framCore: "COR9641ACC",  purolatorServiceTech: "TL15505", serviceChamp: "CF5505",  note: nil),
        .init(framCore: "COR8481ACC",  purolatorServiceTech: "TL25276", serviceChamp: "CF5277",  note: nil),
        .init(framCore: "COR10075ACC", purolatorServiceTech: "TL15607", serviceChamp: "CF5607",  note: nil),
        .init(framCore: "COR11473ACC", purolatorServiceTech: "TL18182", serviceChamp: "CF8182",  note: nil),
        .init(framCore: "COR12246ACC", purolatorServiceTech: "TL29177", serviceChamp: "CF9177",  note: "photo shows a stray \"246\" after TL29177 — unclear if part of the number"),
        .init(framCore: "COR11060ACC", purolatorServiceTech: "TL38165", serviceChamp: "CF8165",  note: nil),
        .init(framCore: "COR9549ACC",  purolatorServiceTech: "TL45526", serviceChamp: "CF5515",  note: nil)
    ]

    /// Finds substitution rows by any of the three part numbers, so the lookup
    /// works whether the user is holding the FRAM CORE box or one of the
    /// suggested replacements. Matching mirrors `CrossReferenceCatalog.lookup`
    /// so that a partial entry like "9972" still finds COR9972ACC.
    static func matches(_ query: String) -> [FramCoreEquivalent] {
        let q = CrossReferenceCatalog.normalize(query)
        guard q.count >= 3 else { return [] }
        return equivalents.filter { row in
            [row.framCore, row.purolatorServiceTech, row.serviceChamp].contains { number in
                let p = CrossReferenceCatalog.normalize(number)
                return p == q || p.contains(q) || q.contains(p)
            }
        }
    }

    static func equivalent(forFramCore framCore: String) -> FramCoreEquivalent? {
        let key = framCore.trimmingCharacters(in: .whitespacesAndNewlines)
        return equivalents.first { $0.framCore.caseInsensitiveCompare(key) == .orderedSame }
    }
}
