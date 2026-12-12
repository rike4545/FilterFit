import Foundation

/// Maps a filter brand to the company that actually manufactures it, for the
/// widely-documented cases. Surfacing this helps users see that several
/// "different" brands share one maker — e.g. WIX, Purolator, MANN-FILTER,
/// FILTRON and NAPA Gold are all MANN+HUMMEL — which makes cross-references
/// between them especially trustworthy.
///
/// Only relationships that are well-established are included; brands whose maker
/// is uncertain return nil (no caption shown) rather than asserting a guess.
enum FilterBrandInfo {
    static func manufacturer(for brand: String) -> String? {
        let b = brand.lowercased()

        // MANN+HUMMEL group: MANN-FILTER (flagship), WIX (acq. 2016),
        // Purolator (acq. 2013), FILTRON, and NAPA Gold (built by WIX).
        if b.contains("mann") || b.contains("wix") || b.contains("purolator")
            || b.contains("filtron") || b.contains("napa") {
            return "MANN+HUMMEL"
        }

        // Mobil 1 is left out on purpose. Highline Warren became Mobil's exclusive
        // filter supplier in 2025, but no source on file says it makes the filters,
        // so no "Made by" caption is shown.

        // FRAM: parent First Brands Group filed Chapter 11 (Sept 2025); Premium Guard
        // Inc. (PGI) acquired the FRAM brand and assets (2026) — same parent as EcoGard.
        if b.contains("fram") {
            return "Premium Guard (PGI)"
        }

        // Baldwin and Hastings are Clarcor brands, owned by Parker Hannifin (2017).
        if b.contains("baldwin") {
            return "Parker Hannifin (Clarcor)"
        }

        // EcoGard (and the PG line) are Premium Guard, Inc. brands.
        if b.contains("ecogard") || b == "pg" || b.contains("premium guard") {
            return "Premium Guard (PGI)"
        }

        // NOTE: AMSOIL, K&N, Mopar, and STP are deliberately omitted — their filters
        // are contract-manufactured and vary by application/era, so there is no single
        // stable maker to assert:
        //  - AMSOIL full-flow: Clarcor/Champion; bypass: in-house; air: founder-owned
        //    company; plus rebadged WIX/Donaldson/MANN.
        //  - Mopar OEM: MANN+HUMMEL, Purolator, WIX, or Champion Labs by application.
        //  - STP: Energizer-owned, AutoZone-exclusive, built by Champion Labs /
        //    First Brands (occasionally Premium Guard).
        // OEM cards also carry no maker caption by design — the brand string is "OEM".

        return nil
    }
}
