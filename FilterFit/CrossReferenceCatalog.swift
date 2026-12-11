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

    // Engine-aware matching metadata (empty = manual-lookup only, not auto-matched
    // to a vehicle). A group matches a vehicle when its make is listed, no
    // `engineExcludes` substring appears in the engine, and either `engineIncludes`
    // is empty or one of its substrings appears in the engine.
    var makes: [String] = []          // lowercased
    var engineIncludes: [String] = [] // lowercased substrings; any match qualifies
    var engineExcludes: [String] = [] // lowercased substrings; any match disqualifies
    var years: ClosedRange<Int>? = nil // production era; nil = any year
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
            application: "Toyota / Lexus 1.8–2.5L spin-on (Corolla 1.8L, older Camry/RAV4 2AR)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Toyota)", partNumber: "90915-YZZF2"),
                CrossRefPart(brand: "FRAM", partNumber: "PH4967"),
                CrossRefPart(brand: "WIX", partNumber: "51394"),
                CrossRefPart(brand: "Purolator", partNumber: "L14476"),
                CrossRefPart(brand: "Bosch", partNumber: "72167"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-103"),
                CrossRefPart(brand: "K&N", partNumber: "HP-1003"),
                CrossRefPart(brand: "STP", partNumber: "S4967"),
                CrossRefPart(brand: "STP Extended Life", partNumber: "S4967XL"),
                CrossRefPart(brand: "WIX XP", partNumber: "51394XP"),
                CrossRefPart(brand: "NAPA Gold", partNumber: "1394"),
                CrossRefPart(brand: "NAPA Platinum", partNumber: "41394")
            ],
            makes: ["toyota", "lexus"],
            engineIncludes: ["2ar", "2az", "2zr", "1zz", "1.8l"],
            engineExcludes: ["a25a", "m20a", "2gr-fks", "2gr-fse"],
            years: 1998...2019
        ),
        PartCrossReference(
            application: "Toyota / Lexus Dynamic Force & V6 cartridge (A25A 2.5L, M20A 2.0L, 2GR-FKS 3.5L)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Toyota)", partNumber: "04152-YZZA1"),
                CrossRefPart(brand: "FRAM", partNumber: "CH9972"),
                CrossRefPart(brand: "WIX", partNumber: "57047"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1C-251A"),
                CrossRefPart(brand: "Purolator", partNumber: "PL25608"),
                CrossRefPart(brand: "WIX XP", partNumber: "57047XP"),
                CrossRefPart(brand: "NAPA Gold", partNumber: "7047"),
                CrossRefPart(brand: "NAPA Platinum", partNumber: "47047")
            ],
            makes: ["toyota", "lexus"],
            engineIncludes: ["a25a", "m20a", "2gr-fks", "2gr-fse"],
            years: 2015...2031
        ),
        PartCrossReference(
            // WIX's own catalog lists 57047 for the 2GR-FE in the Camry XV40
            // (2006–2011) and XV50 (2011–2017), Avalon, Highlander and Lexus
            // ES/RX — the same cartridge the later 2GR-FKS takes. Kept apart
            // from the group above so its years don't stretch back over the
            // 2GR-FSE, which that catalog doesn't confirm.
            application: "Toyota / Lexus 3.5L V6 2GR-FE cartridge (Camry, Avalon, Highlander, Sienna, RAV4, ES 350, RX 350)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Toyota)", partNumber: "04152-YZZA1"),
                CrossRefPart(brand: "FRAM", partNumber: "CH9972"),
                CrossRefPart(brand: "WIX", partNumber: "57047"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1C-251A"),
                CrossRefPart(brand: "Purolator", partNumber: "PL25608"),
                CrossRefPart(brand: "WIX XP", partNumber: "57047XP"),
                CrossRefPart(brand: "NAPA Gold", partNumber: "7047"),
                CrossRefPart(brand: "NAPA Platinum", partNumber: "47047")
            ],
            makes: ["toyota", "lexus"],
            engineIncludes: ["2gr-fe"],
            engineExcludes: ["hybrid"],
            years: 2005...2018
        ),
        PartCrossReference(
            application: "Honda / Acura gas spin-on (Civic, Accord, CR-V, Pilot, TLX, etc.)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Honda)", partNumber: "15400-PLM-A02"),
                CrossRefPart(brand: "FRAM", partNumber: "PH7317"),
                CrossRefPart(brand: "WIX", partNumber: "51356"),
                CrossRefPart(brand: "Purolator", partNumber: "L14610"),
                CrossRefPart(brand: "Bosch", partNumber: "3330"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-110A"),
                CrossRefPart(brand: "STP", partNumber: "S7317"),
                CrossRefPart(brand: "Premium Guard", partNumber: "PG4612"),
                CrossRefPart(brand: "ECOGARD", partNumber: "X4612"),
                CrossRefPart(brand: "WIX XP", partNumber: "57356XP"),
                CrossRefPart(brand: "NAPA Gold", partNumber: "1356"),
                CrossRefPart(brand: "NAPA Platinum", partNumber: "41356")
            ],
            makes: ["honda", "acura"],
            engineExcludes: ["hybrid", "electric"],
            years: 2001...2031
        ),
        PartCrossReference(
            // WIX 57502 (57502XP synthetic tier) is confirmed for FL-500S — dedicated
            // f150ecoboost.net/BobIsTheOilGuy comparison threads name it specifically
            // for the EcoBoost application. The previous "51372" here was wrong: that
            // number crosses to FL-820-S (the older Triton/Ti-VCT filter below), per
            // matching finditparts and engineoiljournal.com Motorcraft cross-ref charts.
            application: "Ford / Lincoln 2.7L–3.5L EcoBoost & 5.0L Coyote (F-150, Mustang GT, Expedition, Navigator)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Motorcraft)", partNumber: "FL-500S"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-212A"),
                CrossRefPart(brand: "FRAM", partNumber: "PH10575"),
                CrossRefPart(brand: "WIX", partNumber: "57502"),
                CrossRefPart(brand: "Purolator", partNumber: "L22500"),
                CrossRefPart(brand: "STP", partNumber: "S10590"),
                CrossRefPart(brand: "STP Extended Life", partNumber: "S10590XL"),
                CrossRefPart(brand: "Premium Guard", partNumber: "PG2500"),
                CrossRefPart(brand: "Premium Guard Extended", partNumber: "PG2500EX"),
                CrossRefPart(brand: "ECOGARD", partNumber: "X2500"),
                CrossRefPart(brand: "WIX XP", partNumber: "57502XP"),
                CrossRefPart(brand: "NAPA Gold", partNumber: "7502"),
                CrossRefPart(brand: "NAPA Platinum", partNumber: "47502")
            ],
            makes: ["ford", "lincoln"],
            engineIncludes: ["2.7l", "3.5l", "5.0l", "coyote", "powerboost"],
            engineExcludes: ["1.0l", "1.5l", "2.0l", "2.3l", "3.0l"],
            years: 2011...2031
        ),
        PartCrossReference(
            // Naturally-aspirated Ford V6/V8s that predate or sit alongside EcoBoost:
            // 3.3L Ti-VCT (2018+ base F-150), 3.7L Cyclone (2011-2014 F-150/Mustang),
            // the long-running 4.6L/5.4L Triton modular V8s, and the older (pre-2010)
            // "3.0L V6 (Duratec)" base engine on the 2001-2012 Escape. All share the
            // FL-820-S filter — confirmed via finditparts.com and engineoiljournal.com
            // Motorcraft cross-ref charts, plus matching Ford-Trucks/Ranger-Forums/
            // BobIsTheOilGuy threads on the Mobil 1 equivalent; the Escape 3.0L is
            // confirmed separately via Mobil's own fitment tool (2005 Escape 3.0L V6
            // -> M1-210A, distinct from the newer 2010+ Fusion 3.0L V6, which uses
            // the FL-500S group instead — same displacement, different-generation
            // engine/filter, so matched here only via the exact "(Duratec)"-suffixed
            // engine string to avoid conflating the two). Supercharged/DOHC
            // performance variants (Cobra, GT500, Voodoo) are excluded — not
            // confirmed to share this filter.
            application: "Ford / Lincoln 3.3L Ti-VCT & 3.7L Cyclone V6, 4.6L/5.4L Triton V8, 3.0L Duratec V6 (F-150, Mustang, Expedition, Explorer, Escape — non-turbo)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Motorcraft)", partNumber: "FL-820-S"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-210A"),
                CrossRefPart(brand: "FRAM", partNumber: "PH2"),
                CrossRefPart(brand: "WIX", partNumber: "51372")
                // Purolator omitted: engineoiljournal.com lists L10241 but it wasn't
                // cross-checked against a second source. Defer to the Purolator finder.
            ],
            makes: ["ford", "lincoln"],
            engineIncludes: ["3.3l", "3.7l", "4.6l", "5.4l", "3.0l v6 (duratec)"],
            engineExcludes: ["ecoboost", "coyote", "powerboost", "power stroke", "supercharged", "gt500", "cobra", "voodoo", "dohc"],
            years: 1994...2031
        ),
        PartCrossReference(
            application: "Chrysler / Jeep / Dodge / Ram 3.2L–3.6L Pentastar V6 cartridge",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Mopar)", partNumber: "MO-349"),
                CrossRefPart(brand: "FRAM", partNumber: "CH11665"),
                CrossRefPart(brand: "WIX", partNumber: "WL10010")
            ],
            makes: ["chrysler", "jeep", "dodge", "ram"],
            engineIncludes: ["pentastar", "3.6l", "3.2l"],
            years: 2011...2031
        ),
        PartCrossReference(
            // The other half of the Stellantis split: the 3.6L Pentastar above takes
            // a cartridge, the 5.7L HEMI a spin-on. Without this group a 5.7 Ram or
            // Charger falls through to engineDisambiguation and is asked which engine
            // it has when it has already said.
            //
            // The 6.2L and 6.4L SRT engines take their own filters, which are not on
            // file, so they are excluded rather than allowed to borrow this one.
            application: "Chrysler / Jeep / Dodge / Ram 5.7L HEMI V8 spin-on (Ram 1500, Charger R/T, Durango R/T, Grand Cherokee)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Mopar)", partNumber: "MO-899"),
                CrossRefPart(brand: "Purolator", partNumber: "L24651"),
                CrossRefPart(brand: "WIX", partNumber: "57899")
            ],
            makes: ["chrysler", "jeep", "dodge", "ram"],
            engineIncludes: ["hemi", "5.7l"],
            engineExcludes: ["6.2l", "6.4l", "srt", "hellcat", "trackhawk", "trx"],
            years: 2003...2031
        ),
        PartCrossReference(
            // GM Gen V V8 / 3.6L V6 all share ACDelco PF63E — the longer filter. It
            // physically cross-references the same long element as Ford's FL-500S, so
            // FRAM PH10575 and Mobil 1 M1-212A apply (the shorter PF48E / FRAM PH10060
            // is the pre-2014 Gen IV filter, excluded by the 2014+ year bound).
            application: "GM Gen V 5.3L/6.2L V8 & 3.6L V6 (Silverado, Tahoe, Sierra, Traverse, Camaro)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (ACDelco)", partNumber: "PF63E"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-212A"),
                CrossRefPart(brand: "FRAM", partNumber: "PH10575")
            ],
            makes: ["chevrolet", "gmc", "cadillac", "buick"],
            engineIncludes: ["5.3l", "6.2l", "6.0l", "3.6l"],
            // Exclude the Gen IV 6.2 Camaro SS (PF48, not PF63); the 2016+ LT1 stays.
            engineExcludes: ["diesel", "duramax", "(ss)"],
            years: 2014...2031
        ),
        PartCrossReference(
            // GM Gen III LS1 5.7L V8 (Camaro Z28/SS, Firebird Formula/Trans Am,
            // 1998-2002 F-body). Short PF44 filter — confirmed across ls1.com,
            // firebirdnation.com, mifbody.com forum threads and matching
            // finditparts.com / oilfilter-crossreference.com cross-ref charts.
            // ACDelco later superseded PF44 with PF46 (same filter, new part number).
            application: "GM Gen III LS1 5.7L V8 (Camaro Z28/SS, Firebird Formula/Trans Am)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (ACDelco)", partNumber: "PF44"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-107"),
                CrossRefPart(brand: "FRAM", partNumber: "PH3506"),
                CrossRefPart(brand: "WIX", partNumber: "51042"),
                CrossRefPart(brand: "Purolator", partNumber: "L14006")
            ],
            makes: ["chevrolet", "pontiac"],
            engineIncludes: ["ls1"],
            years: 1998...2002
        ),
        PartCrossReference(
            // FB/FA boxer spin-on. WIX/NAPA Gold is the only aftermarket filter
            // matching Subaru's high bypass pressure (confirmed); FRAM/Mobil numbers
            // were not confidently verified, so they defer to the finder.
            application: "Subaru FB20/FB25 & FA20/FA24 boxer spin-on (Outback, Forester, Crosstrek, Ascent)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Subaru)", partNumber: "15208AA15A"),
                CrossRefPart(brand: "WIX", partNumber: "57712")
            ],
            makes: ["subaru"],
            engineIncludes: ["fb20", "fb25", "fa20", "fa24"],
            engineExcludes: ["ej25", "ez36", "h6"],
            years: 2011...2031
        ),
        PartCrossReference(
            // Nissan small 4-cylinder spin-on (QR25/PR/MR/HR). OEM only — brand
            // crosses were not confidently verified. V6/turbo engines use a
            // different filter and are excluded.
            application: "Nissan 4-cylinder spin-on (Altima, Rogue, Sentra — QR25/PR/MR/HR)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Nissan)", partNumber: "15208-65F0E"),
                CrossRefPart(brand: "FRAM", partNumber: "PH6607")
            ],
            makes: ["nissan"],
            engineIncludes: ["qr25", "pr25", "pr20", "mra8", "hr16"],
            engineExcludes: ["turbo", "vq", "vr", "vk"],
            years: 2002...2031
        ),
        PartCrossReference(
            // EA888 Gen 3 (2014+) cartridge; genuine part is a MANN-FILTER. OEM only
            // — aftermarket numbers conflicted. Older Gen 1/2 (06J) excluded by year;
            // the 3.0 V6 (EA839) uses a different filter and is excluded by engine.
            application: "VW / Audi 1.8T–2.0T EA888 Gen 3 cartridge (Jetta GLI, GTI, Tiguan, Atlas, A4, A5, Q5)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (VW/Audi)", partNumber: "06L115562B")
            ],
            makes: ["volkswagen", "audi"],
            engineIncludes: ["ea888", "2.0l turbo", "1.8l turbo", "gti", "gli"],
            engineExcludes: ["v6", "v8", "tdi", "diesel", "vr6"],
            years: 2014...2031
        ),
        PartCrossReference(
            // 26320-3CKB0 supersedes the older 3C30A and fits 2014+ Lambda V6
            // (3.3 NA/turbo and 3.8). The 3.5 Smartstream TT uses a different filter
            // and isn't matched (no 3.3/3.8/lambda token).
            application: "Hyundai / Kia / Genesis 3.3L–3.8L Lambda V6 cartridge (Telluride, Palisade, Sorento, G80)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Hyundai/Kia)", partNumber: "26320-3CKB0"),
                CrossRefPart(brand: "FRAM", partNumber: "CH11934"),
                CrossRefPart(brand: "WIX", partNumber: "WL10033"),
                CrossRefPart(brand: "NAPA", partNumber: "Gold 100033")
            ],
            makes: ["hyundai", "kia", "genesis"],
            engineIncludes: ["lambda", "3.8l", "3.3l"],
            years: 2014...2031
        ),
        PartCrossReference(
            // 2.5L Smartstream cartridge (NA and turbo). Hyundai/Kia had no 2.5 before
            // Smartstream (2020+), so the displacement alone is unambiguous here.
            application: "Hyundai / Kia 2.5L Smartstream cartridge (Sonata, Santa Fe, K5, Sorento, Tucson)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Hyundai/Kia)", partNumber: "26350-2S000")
            ],
            makes: ["hyundai", "kia"],
            engineIncludes: ["2.5l"],
            years: 2020...2031
        ),
        PartCrossReference(
            // 1GR-FE 4.0 V6 spin-on. OEM only: the common Mobil substitute (M1-102A)
            // is shorter than the OEM filter, and M1-103A is a different application
            // (RAV4/Highlander 90915-YZZA2), so neither is asserted.
            application: "Toyota 4.0L V6 (1GR-FE) spin-on (4Runner, Tacoma V6 '05–'15, FJ Cruiser)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Toyota)", partNumber: "90915-YZZD3")
            ],
            makes: ["toyota"],
            engineIncludes: ["1gr", "4.0l"],
            years: 2003...2025
        ),
        PartCrossReference(
            // Small Ford EcoBoost (1.0-2.3 I3/I4). Checked after the FL-500S group,
            // which claims the 2.7/3.5 EcoBoost V6 and 5.0 V8.
            application: "Ford small EcoBoost 1.0–2.3L (Escape, Edge 2.0, Bronco Sport, Maverick, Mustang 2.3)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Motorcraft)", partNumber: "FL-910S"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-102A"),
                CrossRefPart(brand: "FRAM", partNumber: "PH3614"),
                CrossRefPart(brand: "WIX", partNumber: "51348"),
                CrossRefPart(brand: "K&N", partNumber: "HP-1002")
            ],
            makes: ["ford", "lincoln"],
            engineIncludes: ["ecoboost"],
            engineExcludes: ["2.7l", "3.5l", "coyote", "powerboost", "v6", "v8"],
            years: 2013...2031
        ),
        PartCrossReference(
            // Ford 2.5L Duratec I4 (non-turbo) — the base/naturally-aspirated engine
            // on 2010-2019 Escape/Fusion (and the engine the vehicle picker
            // auto-selects first for any Escape trim, since it's the first entry in
            // that era's engine list). OEM/FRAM/WIX confirmed via matching
            // finditparts.com and oilfilter-crossreference.com Motorcraft cross-ref
            // pages. Mobil 1 confirmed directly from Mobil's own vehicle-fitment
            // tool (mobil.com), and it's remarkably stable: 2010 Escape 2.5L (base,
            // engine code "(7)"), 2017 Escape 2.5L (base), and 2022 Escape 2.5L
            // Hybrid (redesigned platform, engine code "(Z)") all return the
            // identical M1-102A — so hybrid/plug-in variants are included here too
            // rather than deferred. Third-party cross-ref sites gave three
            // conflicting numbers (M1-102, M1-209, M1-211) that Mobil's own tool
            // supersedes. `oilFitment` doesn't filter by model, so this also covers
            // Fusion's shared 2.5L/2.5L Hybrid (2010-2012).
            application: "Ford 2.5L Duratec I4, incl. Hybrid/Plug-in Hybrid (Escape/Fusion 2008–2031)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Motorcraft)", partNumber: "FL-400-S"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-102A"),
                CrossRefPart(brand: "FRAM", partNumber: "PH3600"),
                CrossRefPart(brand: "WIX", partNumber: "51516")
            ],
            makes: ["ford"],
            engineIncludes: ["2.5l"],
            engineExcludes: ["ecoboost", "turbo"],
            years: 2008...2031
        ),
        PartCrossReference(
            // Ford 2.0L Duratec/Ti-VCT I4 (non-turbo), including the Fusion Hybrid/
            // Plug-in Hybrid — the base engine on the 2008-2018 Focus. Same physical
            // filter family as the small-EcoBoost group below (OEM/FRAM/WIX numbers
            // match exactly) — confirmed separately via Ford's own OEM parts listing
            // (ford.oempartsonline.com FL-910S fits Focus) and Mobil's fitment tool
            // (2015 Focus 2.0L -> M1-102A, matching the user-supplied oilfilter-
            // crossreference.com M1-102A fitment chart which lists Focus L4 2.0
            // 2012-2018). The Fusion Hybrid's "2.0L Hybrid" (same engine code "(U)"
            // for both FHEV and PHEV per Mobil's tool) returns the same M1-102A as
            // the Escape 2.5L Hybrid above, so it's included rather than excluded.
            application: "Ford 2.0L Duratec/Ti-VCT I4 non-turbo, incl. Fusion Hybrid (Focus 2008–2018, Fusion Hybrid 2013–2020)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Motorcraft)", partNumber: "FL-910S"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-102A"),
                CrossRefPart(brand: "FRAM", partNumber: "PH3614"),
                CrossRefPart(brand: "WIX", partNumber: "51348")
            ],
            makes: ["ford"],
            engineIncludes: ["2.0l"],
            engineExcludes: ["ecoboost", "turbo"],
            years: 2008...2020
        ),
        PartCrossReference(
            // Ford 3.0L Duratec V6 (non-turbo, plain "3.0L V6" — not the older
            // "(Duratec)"-labeled 2001-2012 Escape 3.0L, which uses the FL-820-S
            // group below instead) — the base engine on 2010-2012 Fusion. Confirmed
            // directly from Mobil's own vehicle-fitment tool (2011 Fusion 3.0L V6
            // -> M1-212A), the same Mobil number as the FL-500S EcoBoost/Coyote
            // group, so this reuses that group's already-verified OEM/FRAM/WIX.
            application: "Ford 3.0L Duratec V6 non-turbo (Fusion 2010–2012 base)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Motorcraft)", partNumber: "FL-500S"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-212A"),
                CrossRefPart(brand: "FRAM", partNumber: "XG10575"),
                CrossRefPart(brand: "WIX", partNumber: "57502")
            ],
            makes: ["ford"],
            engineIncludes: ["3.0l"],
            engineExcludes: ["duratec", "hybrid", "ecoboost", "diesel"],
            years: 2010...2012
        ),
        // First-generation GM 1.4L turbo cartridges (Trax, Encore, Sonic,
        // 2011–2015 Cruze). Manual lookup only: the housing decides which one a
        // vehicle takes, so the results screen asks about the cap instead of
        // matching either group. See GMTurboOilHousing for sources.
        PartCrossReference(
            application: "GM 1.4L turbo cartridge, Hengst housing (black smooth cap): Trax, Encore, Sonic, Cruze",
            category: .oilFilter,
            parts: GMTurboOilHousing.hengst.parts
        ),
        PartCrossReference(
            application: "GM 1.4L turbo cartridge, UFI housing (dark brown ribbed cap): Trax, Encore, Sonic, Cruze",
            category: .oilFilter,
            parts: GMTurboOilHousing.ufi.parts
        ),
        PartCrossReference(
            // GM Ecotec turbo (1.4/1.5/2.0L). OEM only. The 1.2/1.3L turbo I3 uses a
            // different filter and is not matched. Nor is the first-generation
            // 1.4L turbo in the Trax, Encore, Sonic and 2011–2015 Cruze, which
            // takes a cartridge (GMTurboOilHousing), not this spin-on.
            application: "GM Ecotec 1.4–2.0L turbo (Malibu, Cruze, Equinox, Terrain)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (ACDelco)", partNumber: "PF64")
            ],
            makes: ["chevrolet", "buick", "gmc", "cadillac"],
            engineIncludes: ["1.4l turbo", "1.5l turbo", "2.0l turbo"],
            years: 2011...2031
        ),
        PartCrossReference(
            // Mazda Skyactiv-G NA cartridge (2.0/2.5). The 2.5 turbo uses a different
            // filter and is excluded.
            application: "Mazda 2.0/2.5 Skyactiv-G spin-on (Mazda3, CX-5, CX-30, CX-50, Miata)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Mazda)", partNumber: "PE01-14-302"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-108A"),
                CrossRefPart(brand: "FRAM", partNumber: "PH6607"),
                CrossRefPart(brand: "WIX", partNumber: "57002"),
                CrossRefPart(brand: "K&N", partNumber: "HP-1008")
            ],
            makes: ["mazda"],
            engineIncludes: ["skyactiv"],
            engineExcludes: ["turbo", "diesel"],
            years: 2012...2031
        ),
        PartCrossReference(
            // BMW B58 3.0L turbo I6 cartridge (also the Toyota GR Supra 3.0). The B48
            // 2.0L and N63 V8 use different filters and are not matched.
            application: "BMW B58 3.0L turbo I6 (340i, 440i, 540i, X3/X4/X5 40i, GR Supra 3.0)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (BMW)", partNumber: "11428583898"),
                CrossRefPart(brand: "FRAM", partNumber: "CH12059"),
                CrossRefPart(brand: "WIX", partNumber: "WL10342")
            ],
            makes: ["bmw", "toyota"],
            engineIncludes: ["b58"],
            years: 2016...2031
        ),
        PartCrossReference(
            // Ford 6.7L Power Stroke diesel V8 (F-250/350). The 3.0 Power Stroke V6
            // uses a different filter and is excluded.
            application: "Ford 6.7L Power Stroke diesel (F-250, F-350 Super Duty)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Motorcraft)", partNumber: "FL-2051S"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-405A"),
                CrossRefPart(brand: "FRAM", partNumber: "PH10890"),
                CrossRefPart(brand: "WIX", partNumber: "57151"),
                CrossRefPart(brand: "K&N", partNumber: "HP-4005")
            ],
            makes: ["ford"],
            engineIncludes: ["power stroke"],
            engineExcludes: ["3.0l", "v6"],
            years: 2011...2031
        ),
        PartCrossReference(
            // Ram 6.7L Cummins turbo diesel I6 (2500/3500). Fleetguard LF16035 is the
            // canonical filter (= Mopar 68197867AA).
            application: "Ram 6.7L Cummins turbo diesel (2500, 3500)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Mopar/Fleetguard)", partNumber: "Fleetguard LF16035"),
                CrossRefPart(brand: "Mobil 1", partNumber: "M1-403"),
                CrossRefPart(brand: "FRAM", partNumber: "PH3976A"),
                CrossRefPart(brand: "WIX", partNumber: "57620"),
                CrossRefPart(brand: "K&N", partNumber: "HP-4003")
            ],
            makes: ["ram"],
            engineIncludes: ["cummins"],
            years: 2007...2031
        ),
        PartCrossReference(
            // GM 6.6 Duramax diesel V8 (2500/3500). PF2232 fits 2001-2019; the 2020+
            // L5P uses PF63. The 3.0 Duramax I6 (1500) uses a different filter.
            application: "GM 6.6L Duramax diesel V8 (Silverado/Sierra 2500HD, 3500HD)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (ACDelco)", partNumber: "PF2232")
            ],
            makes: ["chevrolet", "gmc"],
            engineIncludes: ["duramax"],
            engineExcludes: ["3.0l", "i6"],
            years: 2001...2019
        ),
        PartCrossReference(
            // BMW B46/B48 2.0L turbo cartridge (also Toyota GR Supra 2.0). OEM only.
            application: "BMW B48 2.0L turbo (330i, X3/X4 30i, Z4 30i, GR Supra 2.0)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (BMW)", partNumber: "11428575211")
            ],
            makes: ["bmw", "toyota"],
            engineIncludes: ["b48", "b46"],
            years: 2014...2031
        ),
        PartCrossReference(
            // Mazda 2.5T (and CX-90 3.3T) Skyactiv turbo cartridge. Distinct from the
            // NA Skyactiv filter; hybrid/PHEV use a different element.
            application: "Mazda Skyactiv turbo (2.5T / CX-90 3.3T: CX-5, CX-9, CX-50, CX-90, Mazda3 Turbo)",
            category: .oilFilter,
            parts: [
                CrossRefPart(brand: "OEM (Mazda)", partNumber: "PY8W-14-302")
            ],
            makes: ["mazda"],
            engineIncludes: ["turbo"],
            engineExcludes: ["diesel", "hybrid", "plug-in"],
            years: 2016...2031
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

    // MARK: Engine-aware fitment (used by the result pipeline)

    /// The best verified oil-filter interchange group for a vehicle's engine
    /// platform, or nil when we have no confident match (caller defers to the
    /// official finder rather than guessing).
    static func oilFitment(make: String, model: String, engine: String, year: Int) -> PartCrossReference? {
        // The first-generation 1.4L turbo takes one of two cartridges depending
        // on its housing, which no engine string can settle.
        if GMTurboOilHousing.applies(make: make, model: model, engine: engine, year: year) {
            return nil
        }
        let m = make.lowercased()
        let e = engine.lowercased()
        return groups.first { g in
            g.category == .oilFilter &&
            !g.makes.isEmpty && g.makes.contains(m) &&
            (g.years?.contains(year) ?? true) &&
            g.engineExcludes.allSatisfy { !e.contains($0) } &&
            (g.engineIncludes.isEmpty || g.engineIncludes.contains { e.contains($0) })
        }
    }

    /// The interchange part number for a brand within a group, if listed.
    static func part(in group: PartCrossReference, brand: String) -> String? {
        let key = brand.lowercased()
        if key.contains("oem") {
            return group.parts.first { $0.brand.lowercased().contains("oem") }?.partNumber
        }
        return group.parts.first { part in
            let b = part.brand.lowercased()
            return b.contains(key) || key.contains(b)
        }?.partNumber
    }
}
