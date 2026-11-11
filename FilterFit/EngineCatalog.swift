import Foundation

/// Curated, realistic engine options for popular makes and models so the vehicle
/// picker offers the actual engines a buyer might have — instead of collapsing to
/// a single "Unspecified" choice for every live-sourced vehicle. Engine matters
/// most for oil-filter fitment, so giving real options (and letting the user say
/// "Unspecified" when unsure) directly improves match quality.
///
/// Engines are approximate modern (~2015+) lineups; older years differ, so the
/// picker still treats the choice as a hint to verify, not a guarantee.
enum EngineCatalog {

    /// Realistic engine options for a make/model/year, or `nil` when we have no
    /// curated data (the caller then keeps its existing fallback behavior).
    ///
    /// Year matters where a platform changed engine families — e.g. the Toyota
    /// Camry 2.5L went from the 2AR-FE (spin-on oil filter) to the A25A (cartridge).
    /// Year-specific entries keep older vehicles from showing a modern engine code
    /// that would mis-match the filter catalog.
    static func engines(make: String, model: String, year: Int) -> [String]? {
        let makeKey = make.lowercased().trimmingCharacters(in: .whitespaces)
        let modelKey = model.lowercased().trimmingCharacters(in: .whitespaces)

        // 1. Year-specific override for platforms whose engines changed over time.
        if let eras = modelEnginesByYear["\(makeKey)|\(modelKey)"],
           let era = eras.first(where: { $0.years.contains(year) }) {
            return era.engines
        }

        // 2. Exact year-agnostic "make|model" match.
        if let exact = modelEngines["\(makeKey)|\(modelKey)"] { return exact }

        // 3. Base-model prefix match, so a submodel like "Civic Si" resolves to
        //    the Civic engine set.
        for (key, value) in modelEngines {
            let parts = key.split(separator: "|", maxSplits: 1).map(String.init)
            guard parts.count == 2, parts[0] == makeKey else { continue }
            if modelKey.hasPrefix(parts[1] + " ") { return value }
        }

        return nil
    }

    /// Year-scoped engine lineups for platforms where the engine family (and thus
    /// the correct filter) changed. Checked before the year-agnostic map above.
    private static let modelEnginesByYear: [String: [(years: ClosedRange<Int>, engines: [String])]] = [
        "toyota|camry": [
            (2002...2006, ["2.4L I4 (2AZ-FE)", "3.0L V6 (1MZ-FE)", "3.3L V6 (3MZ-FE)"]),
            (2007...2011, ["2.4L I4 (2AZ-FE)", "3.5L V6 (2GR-FE)", "2.4L Hybrid (2AZ-FXE)"]),
            (2012...2017, ["2.5L I4 (2AR-FE)", "3.5L V6 (2GR-FE)", "2.5L Hybrid (2AR-FXE)"]),
            (2018...2031, ["2.5L I4 (A25A)", "3.5L V6 (2GR-FKS)", "2.5L Hybrid"]),
        ],
        "toyota|corolla": [
            (2003...2008, ["1.8L I4 (1ZZ-FE)"]),
            (2009...2019, ["1.8L I4 (2ZR-FE)"]),
            (2020...2031, ["2.0L I4 (M20A)", "1.8L Hybrid"]),
        ],
        "toyota|rav4": [
            (2006...2012, ["2.4L I4 (2AZ-FE)", "2.5L I4 (2AR-FE)", "3.5L V6 (2GR-FE)"]),
            (2013...2018, ["2.5L I4 (2AR-FE)"]),
            (2019...2031, ["2.5L I4 (A25A)", "2.5L Hybrid"]),
        ],
        "toyota|highlander": [
            (2008...2013, ["2.7L I4 (1AR-FE)", "3.5L V6 (2GR-FE)"]),
            (2014...2019, ["3.5L V6 (2GR-FKS)", "3.5L Hybrid (2GR-FXS)"]),
            (2020...2031, ["3.5L V6 (2GR-FKS)", "2.4L Turbo I4", "2.5L Hybrid"]),
        ],
        "honda|accord": [
            (2003...2007, ["2.4L I4 (K24)", "3.0L V6 (J30)"]),
            (2008...2012, ["2.4L I4 (K24)", "3.5L V6 (J35)"]),
            (2013...2017, ["2.4L I4 (K24)", "3.5L V6 (J35)", "2.0L Hybrid"]),
            (2018...2031, ["1.5L Turbo I4", "2.0L Turbo I4", "2.0L Hybrid"]),
        ],
        "honda|civic": [
            (2006...2011, ["1.8L I4 (R18)", "2.0L I4 (K20) (Si)"]),
            (2012...2015, ["1.8L I4 (R18)", "2.4L I4 (K24) (Si)"]),
            (2016...2031, ["2.0L I4", "1.5L Turbo I4", "2.0L Turbo I4 (Type R)", "2.0L Hybrid"]),
        ],
        "honda|cr-v": [
            (2007...2014, ["2.4L I4 (K24)"]),
            (2015...2016, ["2.4L I4 (K24)"]),
            (2017...2022, ["1.5L Turbo I4", "2.4L I4", "2.0L Hybrid"]),
            (2023...2031, ["1.5L Turbo I4", "2.0L Hybrid"]),
        ],
        "ford|f-150": [
            (2009...2010, ["4.6L V8", "5.4L V8"]),
            (2011...2014, ["3.7L V6", "5.0L V8 (Coyote)", "6.2L V8", "3.5L EcoBoost V6"]),
            (2015...2017, ["3.5L V6", "2.7L EcoBoost V6", "5.0L V8 (Coyote)", "3.5L EcoBoost V6"]),
            (2018...2020, ["3.3L V6", "2.7L EcoBoost V6", "5.0L V8 (Coyote)", "3.5L EcoBoost V6", "3.0L Power Stroke Diesel V6"]),
            (2021...2031, ["3.3L V6", "2.7L EcoBoost V6", "5.0L V8 (Coyote)", "3.5L EcoBoost V6", "3.5L PowerBoost Hybrid V6"]),
        ],
        "ford|mustang": [
            (1984...1986, ["2.3L I4", "2.3L Turbo I4 (SVO)", "3.8L V6", "5.0L V8"]),
            (1987...1993, ["2.3L I4", "5.0L V8 (302)"]),
            (1994...1998, ["3.8L V6", "5.0L V8", "4.6L V8", "4.6L DOHC V8 (Cobra)"]),
            (1999...2004, ["3.8L V6", "3.9L V6", "4.6L V8", "4.6L DOHC V8 (Cobra/Mach 1)"]),
            (2005...2010, ["4.0L V6", "4.6L V8 (GT)", "5.4L Supercharged V8 (GT500)"]),
            (2011...2014, ["3.7L V6", "5.0L V8 (Coyote)", "5.8L Supercharged V8 (GT500)"]),
            (2015...2023, ["2.3L EcoBoost I4", "5.0L V8 (Coyote)", "5.2L V8 (Voodoo)"]),
            (2024...2031, ["2.3L EcoBoost I4", "5.0L V8 (Coyote)"]),
        ],
        "chevrolet|silverado 1500": [
            (2014...2018, ["4.3L V6", "5.3L V8", "6.2L V8"]),
            (2019...2021, ["4.3L V6", "2.7L Turbo I4", "5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"]),
            (2022...2031, ["2.7L Turbo I4", "5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"]),
        ],
        "toyota|tacoma": [
            (2005...2015, ["2.7L I4 (2TR-FE)", "4.0L V6 (1GR-FE)"]),
            (2016...2023, ["2.7L I4 (2TR-FE)", "3.5L V6 (2GR-FKS)"]),
            (2024...2031, ["2.4L Turbo I4", "2.4L Turbo Hybrid"]),
        ],
        "jeep|wrangler": [
            (2007...2011, ["3.8L V6"]),
            (2012...2017, ["3.6L V6 (Pentastar)"]),
            (2018...2031, ["3.6L V6 (Pentastar)", "2.0L Turbo I4", "3.0L EcoDiesel V6", "6.4L V8 (392)"]),
        ],
        "nissan|rogue": [
            (2008...2020, ["2.5L I4 (QR25)"]),
            (2021...2031, ["2.5L I4 (PR25DD)", "1.5L VC-Turbo I3"]),
        ],
        "nissan|sentra": [
            (2013...2019, ["1.8L I4 (MRA8)"]),
            (2020...2031, ["2.0L I4 (PR20DD)"]),
        ],
        "nissan|altima": [
            (2013...2018, ["2.5L I4 (QR25)", "3.5L V6 (VQ35)"]),
            (2019...2031, ["2.5L I4 (PR25DD)", "2.0L VC-Turbo I4"]),
        ],
        "ford|explorer": [
            (2011...2015, ["3.5L V6", "2.0L EcoBoost I4", "3.5L EcoBoost V6"]),
            (2016...2019, ["3.5L V6", "2.3L EcoBoost I4", "3.5L EcoBoost V6"]),
            (2020...2031, ["2.3L EcoBoost I4", "3.0L EcoBoost V6", "3.3L Hybrid V6"]),
        ],
        "chevrolet|equinox": [
            (2010...2017, ["2.4L I4", "3.0L V6", "3.6L V6"]),
            (2018...2031, ["1.5L Turbo I4", "2.0L Turbo I4", "1.6L Turbo Diesel I4"]),
        ],
        "jeep|grand cherokee": [
            (2011...2021, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "6.4L V8 (SRT)", "6.2L Supercharged V8 (Trackhawk)", "3.0L EcoDiesel V6"]),
            (2022...2031, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "2.0L Turbo I4 (4xe)"]),
        ],
        "toyota|sienna": [
            (2011...2020, ["3.5L V6 (2GR-FE/FKS)"]),
            (2021...2031, ["2.5L Hybrid"]),
        ],
        "toyota|4runner": [
            (2010...2024, ["4.0L V6 (1GR-FE)"]),
            (2025...2031, ["2.4L Turbo I4", "2.4L Turbo Hybrid (i-FORCE MAX)"]),
        ],
        "toyota|tundra": [
            (2007...2021, ["4.0L V6 (1GR-FE)", "4.6L V8 (1UR-FE)", "5.7L V8 (3UR-FE)"]),
            (2022...2031, ["3.4L Twin-Turbo V6 (i-FORCE)", "3.4L Twin-Turbo V6 Hybrid (i-FORCE MAX)"]),
        ],
        "subaru|outback": [
            (2010...2014, ["2.5L H4 (EJ25)", "3.6L H6 (EZ36)"]),
            (2015...2019, ["2.5L H4 (FB25)", "3.6L H6 (EZ36)"]),
            (2020...2031, ["2.5L H4 (FB25)", "2.4L Turbo H4 (FA24)"]),
        ],
        "subaru|forester": [
            (2009...2013, ["2.5L H4 (EJ25)", "2.5L Turbo H4 (EJ25 XT)"]),
            (2014...2018, ["2.5L H4 (FB25)", "2.0L Turbo H4 (FA20 XT)"]),
            (2019...2031, ["2.5L H4 (FB25)"]),
        ],
        "hyundai|elantra": [
            (2011...2016, ["1.8L I4 (Nu)"]),
            (2017...2020, ["2.0L I4 (Nu)", "1.4L Turbo I4 (Eco)", "1.6L Turbo I4 (Sport)"]),
            (2021...2031, ["2.0L I4", "1.6L Turbo I4 (N Line)", "2.0L Turbo I4 (N)", "1.6L Hybrid"]),
        ],
        "hyundai|sonata": [
            (2011...2014, ["2.4L I4 (Theta II)", "2.0L Turbo I4"]),
            (2015...2019, ["2.4L I4", "1.6L Turbo I4 (Eco)", "2.0L Turbo I4"]),
            (2020...2031, ["2.5L I4", "1.6L Turbo I4", "2.5L Turbo I4 (N Line)", "2.0L Hybrid"]),
        ],
        "kia|sorento": [
            (2011...2015, ["2.4L I4", "3.5L V6"]),
            (2016...2020, ["2.4L I4", "3.3L V6", "2.0L Turbo I4"]),
            (2021...2031, ["2.5L I4", "2.5L Turbo I4", "1.6L Turbo Hybrid"]),
        ],
        "ford|escape": [
            (2001...2007, ["2.0L I4 (Zetec)", "3.0L V6 (Duratec)"]),
            (2008...2012, ["2.5L I4 (Duratec)", "3.0L V6 (Duratec)", "2.5L Hybrid"]),
            (2013...2016, ["2.5L I4", "1.6L EcoBoost I4", "2.0L EcoBoost I4"]),
            (2017...2019, ["2.5L I4", "1.5L EcoBoost I4", "2.0L EcoBoost I4"]),
            (2020...2031, ["1.5L EcoBoost I3", "2.0L EcoBoost I4", "2.5L Hybrid", "2.5L Plug-in Hybrid"]),
        ],
        "gmc|sierra 1500": [
            (2014...2018, ["4.3L V6", "5.3L V8", "6.2L V8"]),
            (2019...2021, ["4.3L V6", "2.7L Turbo I4", "5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"]),
            (2022...2031, ["2.7L Turbo I4", "5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"]),
        ],
        "ram|1500": [
            // The 3.6L Pentastar was first offered for 2013 and the 3.0L EcoDiesel for 2014.
            // The 2011-2012 lineup is inferred from the 2009-2010 lineup; verify it.
            (2011...2012, ["3.7L V6", "4.7L V8", "5.7L V8 HEMI"]),
            (2013...2013, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI"]),
            (2014...2018, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "3.0L EcoDiesel V6"]),
            (2019...2031, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "3.0L EcoDiesel V6", "6.2L Supercharged V8 (TRX)"]),
        ],
        "hyundai|tucson": [
            (2010...2015, ["2.0L I4", "2.4L I4"]),
            (2016...2021, ["2.0L I4", "1.6L Turbo I4", "2.4L I4"]),
            (2022...2031, ["2.5L I4", "1.6L Turbo Hybrid", "1.6L Turbo Plug-in Hybrid"]),
        ],
        "hyundai|santa fe": [
            (2013...2018, ["2.4L I4", "2.0L Turbo I4", "3.3L V6"]),
            (2019...2023, ["2.4L I4", "2.0L Turbo I4", "1.6L Turbo Hybrid"]),
            (2024...2031, ["2.5L Turbo I4", "1.6L Turbo Hybrid"]),
        ],
        "kia|sportage": [
            (2011...2016, ["2.4L I4", "2.0L Turbo I4"]),
            (2017...2022, ["2.4L I4", "2.0L I4", "1.6L Turbo I4"]),
            (2023...2031, ["2.5L I4", "1.6L Turbo Hybrid"]),
        ],
        "subaru|crosstrek": [
            (2013...2017, ["2.0L H4 (FB20)"]),
            (2018...2023, ["2.0L H4 (FB20)", "2.5L H4 (FB25)"]),
            (2024...2031, ["2.0L H4 (FB20)", "2.5L H4 (FB25)"]),
        ],
        "mazda|cx-5": [
            (2013...2016, ["2.0L I4 (Skyactiv-G)", "2.5L I4 (Skyactiv-G)"]),
            (2017...2031, ["2.5L I4 (Skyactiv-G)", "2.5L Turbo I4", "2.2L Diesel I4"]),
        ],
        "toyota|prius": [
            (2010...2015, ["1.8L Hybrid (2ZR-FXE)"]),
            (2016...2022, ["1.8L Hybrid (2ZR-FXE)"]),
            (2023...2031, ["2.0L Hybrid (M20A-FXS)"]),
        ],
        "ford|edge": [
            (2011...2014, ["3.5L V6", "2.0L EcoBoost I4", "3.7L V6 (Sport)"]),
            (2015...2018, ["2.0L EcoBoost I4", "3.5L V6", "2.7L EcoBoost V6 (Sport)"]),
            (2019...2024, ["2.0L EcoBoost I4", "2.7L EcoBoost V6 (ST)"]),
        ],
        "chevrolet|malibu": [
            (2008...2012, ["2.4L I4", "3.5L V6", "3.6L V6"]),
            (2013...2015, ["2.5L I4", "2.0L Turbo I4", "2.4L Hybrid (Eco)"]),
            (2016...2024, ["1.5L Turbo I4", "2.0L Turbo I4", "1.8L Hybrid"]),
        ],
        "dodge|charger": [
            (2011...2014, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "6.4L V8 (SRT8)"]),
            (2015...2023, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "6.4L V8 HEMI", "6.2L Supercharged V8 (Hellcat)"]),
        ],
        "jeep|cherokee": [
            (2014...2018, ["2.4L I4", "3.2L V6", "2.0L Turbo I4"]),
            (2019...2023, ["2.4L I4", "3.2L V6", "2.0L Turbo I4"]),
        ],
        "volkswagen|jetta": [
            (2011...2018, ["2.0L I4", "1.4L Turbo I4", "1.8L Turbo I4", "2.0L Turbo I4 (GLI)", "2.0L TDI Diesel I4"]),
            (2019...2031, ["1.4L Turbo I4", "1.5L Turbo I4", "2.0L Turbo I4 (GLI)"]),
        ],
        "chevrolet|tahoe": [
            (2007...2014, ["5.3L V8", "6.0L V8 (Hybrid)"]),
            (2015...2020, ["5.3L V8", "6.2L V8"]),
            (2021...2031, ["5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"]),
        ],
        "honda|hr-v": [
            (2016...2022, ["1.8L I4"]),
            (2023...2031, ["2.0L I4"]),
        ],
        "ford|fusion": [
            (2010...2012, ["2.5L I4", "3.0L V6", "3.5L V6 (Sport)", "2.5L Hybrid"]),
            (2013...2016, ["2.5L I4", "1.6L EcoBoost I4", "1.5L EcoBoost I4", "2.0L EcoBoost I4", "2.0L Hybrid"]),
            (2017...2020, ["2.5L I4", "1.5L EcoBoost I4", "2.0L EcoBoost I4", "2.7L EcoBoost V6 (Sport)", "2.0L Hybrid"]),
        ],
        "ford|focus": [
            (2008...2011, ["2.0L I4"]),
            (2012...2018, ["2.0L I4", "1.0L EcoBoost I3", "2.0L EcoBoost I4 (ST)", "2.3L EcoBoost I4 (RS)"]),
        ],
        "ford|expedition": [
            (2007...2014, ["5.4L V8"]),
            (2015...2031, ["3.5L EcoBoost V6"]),
        ],
        "chevrolet|traverse": [
            (2009...2017, ["3.6L V6"]),
            (2018...2023, ["3.6L V6", "2.0L Turbo I4 (RS)"]),
            (2024...2031, ["2.5L Turbo I4"]),
        ],
        "chevrolet|colorado": [
            (2015...2022, ["2.5L I4", "3.6L V6", "2.8L Duramax Diesel I4"]),
            (2023...2031, ["2.7L Turbo I4"]),
        ],
        "chevrolet|camaro": [
            (1982...1992, ["2.5L I4 (Iron Duke)", "2.8L V6", "3.1L V6", "5.0L V8", "5.7L V8 (TPI)"]),
            (1993...2002, ["3.4L V6", "3.8L V6", "5.7L V8 (LT1)", "5.7L V8 (LS1)"]),
            (2010...2015, ["3.6L V6", "6.2L V8 (SS)", "6.2L Supercharged V8 (ZL1)"]),
            (2016...2024, ["2.0L Turbo I4", "3.6L V6", "6.2L V8 (LT1)", "6.2L Supercharged V8 (ZL1)"]),
        ],
        "gmc|acadia": [
            (2007...2016, ["3.6L V6"]),
            (2017...2023, ["2.5L I4", "3.6L V6", "2.0L Turbo I4"]),
            (2024...2031, ["2.5L Turbo I4"]),
        ],
        "gmc|terrain": [
            (2010...2012, ["2.4L I4", "3.0L V6"]),
            (2013...2017, ["2.4L I4", "3.6L V6"]),
            (2018...2031, ["1.5L Turbo I4", "2.0L Turbo I4", "1.6L Turbo Diesel I4"]),
        ],
        "nissan|frontier": [
            (2005...2019, ["2.5L I4 (QR25)", "4.0L V6 (VQ40)"]),
            (2020...2031, ["3.8L V6 (VQ38)"]),
        ],
        "dodge|challenger": [
            (2008...2014, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "6.4L V8 (SRT8)"]),
            (2015...2023, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "6.4L V8 HEMI", "6.2L Supercharged V8 (Hellcat)"]),
        ],
        "dodge|durango": [
            (2011...2020, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "6.4L V8 (SRT)"]),
            (2021...2031, ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "6.4L V8 (SRT 392)", "6.2L Supercharged V8 (Hellcat)"]),
        ],
        "kia|soul": [
            (2010...2013, ["1.6L I4", "2.0L I4"]),
            (2014...2019, ["1.6L I4", "2.0L I4", "1.6L Turbo I4"]),
            (2020...2031, ["2.0L I4", "1.6L Turbo I4"]),
        ],
        "kia|forte": [
            (2010...2018, ["1.8L I4", "2.0L I4", "1.6L Turbo I4 (SX)"]),
            (2019...2031, ["2.0L I4", "1.6L Turbo I4 (GT)"]),
        ],
        "hyundai|kona": [
            (2018...2023, ["2.0L I4", "1.6L Turbo I4", "2.0L Turbo I4 (N)"]),
            (2024...2031, ["2.0L I4", "1.6L Turbo I4"]),
        ],
        "volkswagen|tiguan": [
            (2009...2017, ["2.0L Turbo I4 (EA888)"]),
            (2018...2031, ["2.0L Turbo I4 (EA888)"]),
        ],
        "volkswagen|passat": [
            (2012...2019, ["2.5L I5", "1.8L Turbo I4 (EA888)", "3.6L VR6", "2.0L TDI Diesel I4"]),
            (2020...2031, ["2.0L Turbo I4 (EA888)"]),
        ],
        "subaru|legacy": [
            (2010...2014, ["2.5L H4 (EJ25)", "2.5L Turbo H4 (EJ25 GT)", "3.6L H6 (EZ36)"]),
            (2015...2019, ["2.5L H4 (FB25)", "3.6L H6 (EZ36)"]),
            (2020...2031, ["2.5L H4 (FB25)", "2.4L Turbo H4 (FA24)"]),
        ],
        "toyota|avalon": [
            (2013...2018, ["3.5L V6 (2GR-FE)", "2.5L Hybrid"]),
            (2019...2031, ["3.5L V6 (2GR-FKS)", "2.5L Hybrid"]),
        ],
        "chevrolet|cruze": [
            (2011...2015, ["1.4L Turbo I4", "1.8L I4", "2.0L Turbo Diesel I4"]),
            (2016...2031, ["1.4L Turbo I4", "1.6L Turbo Diesel I4"]),
        ],
        "toyota|sequoia": [
            (2008...2022, ["5.7L V8 (3UR-FE)"]),
            (2023...2031, ["3.4L Twin-Turbo V6 Hybrid (i-FORCE MAX)"]),
        ],
        "ford|ranger": [
            (2019...2023, ["2.3L EcoBoost I4"]),
            (2024...2031, ["2.3L EcoBoost I4", "2.7L EcoBoost V6", "3.0L EcoBoost V6 (Raptor)"]),
        ],
        "chevrolet|trax": [
            (2015...2022, ["1.4L Turbo I4"]),
            (2024...2031, ["1.2L Turbo I3"]),
        ],
        "chevrolet|suburban": [
            (2007...2014, ["5.3L V8", "6.0L V8"]),
            (2015...2020, ["5.3L V8", "6.2L V8"]),
            (2021...2031, ["5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"]),
        ],
        "gmc|yukon": [
            (2007...2014, ["5.3L V8", "6.2L V8"]),
            (2015...2020, ["5.3L V8", "6.2L V8"]),
            (2021...2031, ["5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"]),
        ],
        "gmc|canyon": [
            (2015...2022, ["2.5L I4", "3.6L V6", "2.8L Duramax Diesel I4"]),
            (2023...2031, ["2.7L Turbo I4"]),
        ],
        "ram|2500": [
            (2010...2018, ["5.7L V8 HEMI", "6.4L V8 HEMI", "6.7L Cummins Turbo Diesel I6"]),
            (2019...2031, ["6.4L V8 HEMI", "6.7L Cummins Turbo Diesel I6"]),
        ],
        "ram|3500": [
            (2010...2018, ["5.7L V8 HEMI", "6.4L V8 HEMI", "6.7L Cummins Turbo Diesel I6"]),
            (2019...2031, ["6.4L V8 HEMI", "6.7L Cummins Turbo Diesel I6"]),
        ],
        "mazda|mazda3": [
            (2010...2013, ["2.0L I4", "2.5L I4", "2.3L Turbo I4 (Mazdaspeed)"]),
            (2014...2018, ["2.0L I4 (Skyactiv-G)", "2.5L I4 (Skyactiv-G)"]),
            (2019...2031, ["2.5L I4 (Skyactiv-G)", "2.5L Turbo I4"]),
        ],
        "mazda|cx-9": [
            (2007...2015, ["3.7L V6"]),
            (2016...2031, ["2.5L Turbo I4 (Skyactiv-G)"]),
        ],
        "jeep|compass": [
            (2007...2016, ["2.0L I4", "2.4L I4"]),
            (2017...2031, ["2.4L I4", "2.0L Turbo I4"]),
        ],
        "volkswagen|atlas": [
            (2018...2023, ["2.0L Turbo I4 (EA888)", "3.6L VR6"]),
            (2024...2031, ["2.0L Turbo I4 (EA888)"]),
        ],
        "subaru|wrx": [
            (2015...2021, ["2.0L Turbo H4 (FA20)", "2.5L Turbo H4 (EJ25 STI)"]),
            (2022...2031, ["2.4L Turbo H4 (FA24)"]),
        ],
        "subaru|brz": [
            (2013...2020, ["2.0L H4 (FA20)"]),
            (2022...2031, ["2.4L H4 (FA24)"]),
        ],
        "lexus|rx": [
            (2010...2015, ["3.5L V6 (2GR-FE)", "3.5L Hybrid (450h)"]),
            (2016...2022, ["3.5L V6 (2GR-FKS)", "3.5L Hybrid"]),
            (2023...2031, ["2.4L Turbo I4", "2.5L Hybrid", "2.4L Turbo Hybrid", "3.5L Plug-in Hybrid V6"]),
        ],
        "lexus|es": [
            (2013...2018, ["3.5L V6 (2GR-FE)", "2.5L Hybrid"]),
            (2019...2031, ["2.5L I4 (A25A)", "3.5L V6 (2GR-FKS)", "2.5L Hybrid"]),
        ],
        "lexus|nx": [
            (2015...2021, ["2.0L Turbo I4 (8AR)", "2.5L Hybrid"]),
            (2022...2031, ["2.5L I4 (A25A)", "2.4L Turbo I4", "2.5L Hybrid", "2.5L Plug-in Hybrid"]),
        ],
        "lexus|gx": [
            (2010...2023, ["4.6L V8 (1UR-FE)"]),
            (2024...2031, ["3.4L Twin-Turbo V6 (i-FORCE MAX)"]),
        ],
        "acura|mdx": [
            (2014...2020, ["3.5L V6 (J35)"]),
            (2022...2031, ["3.5L V6 (J35)", "3.0L Turbo V6 (Type S)"]),
        ],
        "acura|tlx": [
            (2015...2020, ["2.4L I4 (K24)", "3.5L V6 (J35)"]),
            (2021...2031, ["2.0L Turbo I4", "3.0L Turbo V6 (Type S)"]),
        ],
        "acura|rdx": [
            (2013...2018, ["3.5L V6 (J35)"]),
            (2019...2031, ["2.0L Turbo I4 (K20C)"]),
        ],
        "bmw|3 series": [
            (2012...2015, ["2.0L Turbo I4 (N20)", "3.0L Turbo I6 (N55)"]),
            (2016...2018, ["2.0L Turbo I4 (B46)", "3.0L Turbo I6 (B58)"]),
            (2019...2031, ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)"]),
        ],
        "bmw|5 series": [
            (2010...2016, ["2.0L Turbo I4 (N20)", "3.0L Turbo I6 (N55)", "4.4L Twin-Turbo V8 (N63)"]),
            (2017...2023, ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)", "4.4L Twin-Turbo V8 (N63)"]),
            (2024...2031, ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)"]),
        ],
        "bmw|x3": [
            (2011...2017, ["2.0L Turbo I4 (N20)", "3.0L Turbo I6 (N55)"]),
            (2018...2024, ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)"]),
            (2025...2031, ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)"]),
        ],
        "bmw|x5": [
            (2014...2018, ["3.0L Turbo I6 (N55)", "4.4L Twin-Turbo V8 (N63)"]),
            (2019...2031, ["3.0L Turbo I6 (B58)", "4.4L Twin-Turbo V8 (N63)"]),
        ],
        "mercedes-benz|c-class": [
            (2015...2021, ["2.0L Turbo I4 (M274)", "3.0L Twin-Turbo V6 (AMG 43)", "4.0L Twin-Turbo V8 (AMG 63)"]),
            (2022...2031, ["2.0L Turbo I4 (M254)", "2.0L Turbo I4 + EQ Boost (AMG 43)"]),
        ],
        "audi|a4": [
            (2009...2016, ["2.0L Turbo I4 (EA888)", "3.0L Supercharged V6 (S4)"]),
            (2017...2031, ["2.0L Turbo I4 (EA888)", "3.0L Turbo V6 (S4)"]),
        ],
        "audi|q5": [
            (2009...2017, ["2.0L Turbo I4 (EA888)", "3.0L Supercharged V6 (SQ5)"]),
            (2018...2031, ["2.0L Turbo I4 (EA888)", "3.0L Turbo V6 (SQ5)"]),
        ],
        "ford|f-250": [
            (2008...2010, ["5.4L V8", "6.8L V10", "6.4L Power Stroke Diesel V8"]),
            (2011...2019, ["6.2L V8", "6.7L Power Stroke Diesel V8"]),
            (2020...2031, ["6.2L V8", "7.3L V8 (Godzilla)", "6.7L Power Stroke Diesel V8"]),
        ],
        "ford|f-350": [
            (2008...2010, ["5.4L V8", "6.8L V10", "6.4L Power Stroke Diesel V8"]),
            (2011...2019, ["6.2L V8", "6.7L Power Stroke Diesel V8"]),
            (2020...2031, ["6.2L V8", "7.3L V8 (Godzilla)", "6.7L Power Stroke Diesel V8"]),
        ],
        "ford|taurus": [
            (2008...2009, ["3.5L V6"]),
            (2010...2013, ["3.5L V6", "3.5L EcoBoost V6 (SHO)"]),
            (2014...2019, ["3.5L V6", "2.0L EcoBoost I4", "3.5L EcoBoost V6 (SHO)"]),
        ],
        "ford|flex": [
            (2009...2009, ["3.5L V6"]),
            (2010...2019, ["3.5L V6", "3.5L EcoBoost V6"]),
        ],
        "ford|transit connect": [
            (2010...2013, ["2.0L I4"]),
            (2014...2018, ["2.5L I4", "1.6L EcoBoost I4"]),
            (2019...2023, ["2.5L I4", "2.0L I4"]),
        ],
    ]

    /// Engine lineups keyed by "make|model" (both lowercased). Strings include
    /// displacement, configuration, and a well-known engine code where it helps
    /// cross-referencing.
    private static let modelEngines: [String: [String]] = [
        // Honda
        "honda|civic": ["2.0L I4", "1.5L Turbo I4", "2.0L Turbo I4 (Type R)", "2.0L Hybrid"],
        "honda|accord": ["1.5L Turbo I4", "2.0L Turbo I4", "2.0L Hybrid"],
        "honda|cr-v": ["1.5L Turbo I4", "2.0L Hybrid"],
        "honda|pilot": ["3.5L V6 (J35)"],
        "honda|odyssey": ["3.5L V6 (J35)"],
        "honda|hr-v": ["1.8L I4", "2.0L I4"],

        // Toyota
        "toyota|camry": ["2.5L I4 (A25A)", "3.5L V6 (2GR-FKS)", "2.5L Hybrid"],
        "toyota|corolla": ["1.8L I4", "2.0L I4 (M20A)", "1.8L Hybrid"],
        "toyota|rav4": ["2.5L I4 (A25A)", "2.5L Hybrid", "2.5L Plug-in Hybrid (Prime)"],
        "toyota|tacoma": ["2.7L I4", "3.5L V6 (2GR-FKS)", "2.4L Turbo I4", "2.4L Turbo Hybrid"],
        "toyota|tundra": ["3.4L Twin-Turbo V6 (i-FORCE)", "3.4L Twin-Turbo V6 Hybrid (i-FORCE MAX)"],
        "toyota|highlander": ["3.5L V6", "2.4L Turbo I4", "2.5L Hybrid"],
        "toyota|4runner": ["4.0L V6 (1GR-FE)"],
        "toyota|prius": ["2.0L Hybrid", "1.8L Hybrid"],

        // Ford
        "ford|f-150": ["3.3L V6", "2.7L EcoBoost V6", "5.0L V8", "3.5L EcoBoost V6", "3.5L PowerBoost Hybrid V6"],
        "ford|mustang": ["2.3L EcoBoost I4", "5.0L V8 (Coyote)", "5.2L V8 (Voodoo)"],
        "ford|explorer": ["2.3L EcoBoost I4", "3.0L EcoBoost V6", "3.3L Hybrid V6"],
        "ford|escape": ["1.5L EcoBoost I3", "2.0L EcoBoost I4", "2.5L Hybrid"],
        "ford|edge": ["2.0L EcoBoost I4", "2.7L EcoBoost V6 (ST)"],
        "ford|bronco": ["2.3L EcoBoost I4", "2.7L EcoBoost V6", "3.0L EcoBoost V6 (Raptor)"],

        // Chevrolet
        "chevrolet|silverado 1500": ["2.7L Turbo I4", "5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"],
        "chevrolet|equinox": ["1.5L Turbo I4"],
        "chevrolet|malibu": ["1.5L Turbo I4", "2.0L Turbo I4"],
        "chevrolet|tahoe": ["5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"],
        "chevrolet|traverse": ["3.6L V6", "2.5L Turbo I4"],
        "chevrolet|colorado": ["2.7L Turbo I4", "3.6L V6", "2.8L Duramax Diesel I4"],

        // GMC
        "gmc|sierra 1500": ["2.7L Turbo I4", "5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"],

        // Ram
        "ram|1500": ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "3.0L EcoDiesel V6", "6.2L Supercharged V8 (TRX)"],

        // Jeep
        "jeep|wrangler": ["3.6L V6 (Pentastar)", "2.0L Turbo I4", "6.4L V8 (392)", "3.0L EcoDiesel V6"],
        "jeep|grand cherokee": ["3.6L V6", "5.7L V8 HEMI", "2.0L Turbo I4 (4xe)"],
        "jeep|cherokee": ["2.4L I4", "3.2L V6", "2.0L Turbo I4"],
        "jeep|compass": ["2.4L I4", "2.0L Turbo I4"],

        // Nissan
        "nissan|altima": ["2.5L I4 (PR25DD)", "2.0L VC-Turbo I4"],
        "nissan|rogue": ["1.5L VC-Turbo I3", "2.5L I4 (QR25)"],
        "nissan|sentra": ["2.0L I4 (PR20DD)"],
        "nissan|frontier": ["3.8L V6 (VQ38)"],

        // Subaru
        "subaru|outback": ["2.5L H4 (FB25)", "2.4L Turbo H4 (FA24)"],
        "subaru|forester": ["2.5L H4 (FB25)"],
        "subaru|crosstrek": ["2.0L H4 (FB20)", "2.5L H4 (FB25)"],
        "subaru|impreza": ["2.0L H4 (FB20)", "2.5L H4 (FB25)"],

        // Hyundai
        "hyundai|elantra": ["2.0L I4", "1.6L Turbo I4 (N Line)", "2.0L Turbo I4 (N)", "1.6L Hybrid"],
        "hyundai|sonata": ["2.5L I4", "1.6L Turbo I4", "2.5L Turbo I4 (N Line)", "2.0L Hybrid"],
        "hyundai|tucson": ["2.5L I4", "1.6L Turbo Hybrid", "1.6L Turbo Plug-in Hybrid"],
        "hyundai|santa fe": ["2.5L I4", "2.5L Turbo I4", "1.6L Turbo Hybrid"],

        // Kia
        "kia|sorento": ["2.5L I4", "2.5L Turbo I4", "1.6L Turbo Hybrid"],
        "kia|telluride": ["3.8L V6 (Lambda II)"],
        "kia|sportage": ["2.5L I4", "1.6L Turbo Hybrid"],
        "kia|forte": ["2.0L I4", "1.6L Turbo I4 (GT)"],

        // Volkswagen
        "volkswagen|jetta": ["1.5L Turbo I4", "2.0L Turbo I4 (GLI)"],
        "volkswagen|tiguan": ["2.0L Turbo I4"],

        // Mazda
        "mazda|cx-5": ["2.5L I4 (Skyactiv-G)", "2.5L Turbo I4"],
        "mazda|cx-50": ["2.5L I4 (Skyactiv-G)", "2.5L Turbo I4"],
        "mazda|mazda3": ["2.5L I4 (Skyactiv-G)", "2.5L Turbo I4"],
        "mazda|cx-30": ["2.5L I4 (Skyactiv-G)", "2.5L Turbo I4"],
        "mazda|cx-9": ["2.5L Turbo I4 (Skyactiv-G)"],
        "mazda|cx-90": ["3.3L Turbo I6 (e-Skyactiv-G)", "2.5L Plug-in Hybrid I4"],
        "mazda|mazda6": ["2.5L I4 (Skyactiv-G)", "2.5L Turbo I4"],
        "mazda|mx-5 miata": ["2.0L I4 (Skyactiv-G)"],

        // Honda (additional)
        "honda|passport": ["3.5L V6 (J35)"],
        "honda|ridgeline": ["3.5L V6 (J35)"],
        "honda|fit": ["1.5L I4 (L15)"],
        "honda|insight": ["1.5L Hybrid"],

        // Toyota (additional)
        "toyota|sienna": ["2.5L Hybrid"],
        "toyota|venza": ["2.5L Hybrid"],
        "toyota|avalon": ["3.5L V6 (2GR-FKS)", "2.5L Hybrid"],
        "toyota|corolla cross": ["2.0L I4 (M20A)", "2.0L Hybrid"],
        "toyota|sequoia": ["3.4L Twin-Turbo V6 Hybrid (i-FORCE MAX)"],
        "toyota|gr86": ["2.4L H4 (FA24)"],
        "toyota|supra": ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)"],
        "toyota|c-hr": ["2.0L I4"],
        "toyota|land cruiser": ["2.4L Turbo Hybrid (i-FORCE MAX)", "5.7L V8 (3UR-FE)"],

        // Ford (additional)
        "ford|f-250": ["6.2L V8", "7.3L V8 (Godzilla)", "6.7L Power Stroke Diesel V8"],
        "ford|f-350": ["6.2L V8", "7.3L V8 (Godzilla)", "6.7L Power Stroke Diesel V8"],
        "ford|f-450": ["6.7L Power Stroke Diesel V8", "7.3L V8 (Godzilla)"],
        "ford|ecosport": ["1.0L EcoBoost I3", "2.0L I4"],
        "ford|transit": ["3.5L V6 (PFDi)", "3.5L EcoBoost V6", "3.2L Power Stroke Diesel I5", "2.0L EcoBlue Diesel I4"],
        "ford|e-350": ["5.4L V8", "6.8L V10", "7.3L Power Stroke Diesel V8", "6.0L Power Stroke Diesel V8"],
        "ford|excursion": ["5.4L V8", "6.8L V10", "7.3L Power Stroke Diesel V8", "6.0L Power Stroke Diesel V8"],
        "ford|crown victoria": ["4.6L V8 (Modular)"],
        "ford|five hundred": ["3.0L V6 (Duratec)"],
        "ford|freestyle": ["3.0L V6 (Duratec)"],
        "ford|freestar": ["3.9L V6", "4.2L V6"],
        "ford|c-max": ["2.0L Hybrid", "2.0L Plug-in Hybrid (Energi)"],
        "ford|thunderbird": ["3.9L V8 (AJ-V8)"],
        "ford|ranger": ["2.3L EcoBoost I4", "2.7L EcoBoost V6 (Raptor)"],
        "ford|expedition": ["3.5L EcoBoost V6"],
        "ford|bronco sport": ["1.5L EcoBoost I3", "2.0L EcoBoost I4"],
        "ford|maverick": ["2.5L Hybrid I4", "2.0L EcoBoost I4"],
        "ford|fusion": ["2.5L I4", "1.5L EcoBoost I4", "2.0L EcoBoost I4", "2.0L Hybrid"],
        "ford|focus": ["2.0L I4", "1.0L EcoBoost I3", "2.3L EcoBoost I4 (RS)"],

        // Chevrolet (additional)
        "chevrolet|silverado 2500hd": ["6.6L V8 (L8T)", "6.6L Duramax Diesel V8"],
        "chevrolet|suburban": ["5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"],
        "chevrolet|blazer": ["2.0L Turbo I4", "3.6L V6"],
        "chevrolet|trailblazer": ["1.2L Turbo I3", "1.3L Turbo I3"],
        "chevrolet|trax": ["1.2L Turbo I3"],
        "chevrolet|camaro": ["2.0L Turbo I4", "3.6L V6", "6.2L V8 (LT1)", "6.2L Supercharged V8 (LT4)"],
        "chevrolet|corvette": ["6.2L V8 (LT2)", "5.5L V8 (LT6)"],
        "chevrolet|impala": ["2.5L I4", "3.6L V6"],
        "chevrolet|cruze": ["1.4L Turbo I4", "1.6L Turbo Diesel I4"],
        "chevrolet|spark": ["1.4L I4"],

        // GMC (additional)
        "gmc|sierra 2500hd": ["6.6L V8 (L8T)", "6.6L Duramax Diesel V8"],
        "gmc|yukon": ["5.3L V8", "6.2L V8", "3.0L Duramax Diesel I6"],
        "gmc|acadia": ["2.5L Turbo I4", "3.6L V6"],
        "gmc|terrain": ["1.5L Turbo I4"],
        "gmc|canyon": ["2.7L Turbo I4"],

        // Ram (additional)
        "ram|2500": ["6.4L V8 HEMI", "6.7L Cummins Turbo Diesel I6"],
        "ram|3500": ["6.4L V8 HEMI", "6.7L Cummins Turbo Diesel I6"],

        // Jeep (additional)
        "jeep|gladiator": ["3.6L V6 (Pentastar)", "3.0L EcoDiesel V6"],
        "jeep|renegade": ["1.3L Turbo I4", "2.4L I4"],
        "jeep|wagoneer": ["5.7L V8 HEMI eTorque", "3.0L Twin-Turbo I6 (Hurricane)"],
        "jeep|grand wagoneer": ["6.4L V8 HEMI", "3.0L Twin-Turbo I6 (Hurricane)"],

        // Nissan (additional)
        "nissan|murano": ["3.5L V6 (VQ35)"],
        "nissan|pathfinder": ["3.5L V6 (VQ35)"],
        "nissan|kicks": ["1.6L I4 (HR16)"],
        "nissan|maxima": ["3.5L V6 (VQ35)"],
        "nissan|titan": ["5.6L V8 (VK56)"],
        "nissan|versa": ["1.6L I4 (HR16)"],
        "nissan|armada": ["5.6L V8 (VK56)", "3.5L Twin-Turbo V6 (VR35)"],

        // Subaru (additional)
        "subaru|ascent": ["2.4L Turbo H4 (FA24)"],
        "subaru|legacy": ["2.5L H4 (FB25)", "2.4L Turbo H4 (FA24)"],
        "subaru|wrx": ["2.4L Turbo H4 (FA24)"],
        "subaru|brz": ["2.4L H4 (FA24)"],

        // Hyundai (additional)
        "hyundai|kona": ["2.0L I4", "1.6L Turbo I4", "2.0L Turbo I4 (N)"],
        "hyundai|palisade": ["3.8L V6 (Lambda II)"],
        "hyundai|venue": ["1.6L I4"],
        "hyundai|accent": ["1.6L I4"],
        "hyundai|santa cruz": ["2.5L I4", "2.5L Turbo I4"],
        "hyundai|ioniq": ["1.6L Hybrid", "1.6L Plug-in Hybrid"],

        // Kia (additional)
        "kia|soul": ["2.0L I4", "1.6L Turbo I4"],
        "kia|seltos": ["2.0L I4", "1.6L Turbo I4"],
        "kia|carnival": ["3.5L V6 (Lambda II)", "1.6L Turbo Hybrid"],
        "kia|optima": ["2.4L I4", "1.6L Turbo I4", "2.0L Turbo I4"],
        "kia|rio": ["1.6L I4"],
        "kia|niro": ["1.6L Hybrid", "1.6L Plug-in Hybrid"],
        "kia|k5": ["1.6L Turbo I4", "2.5L Turbo I4 (GT)"],

        // Volkswagen (additional)
        "volkswagen|atlas": ["2.0L Turbo I4"],
        "volkswagen|passat": ["2.0L Turbo I4"],
        "volkswagen|golf": ["1.4L Turbo I4", "2.0L Turbo I4 (GTI)"],
        "volkswagen|gti": ["2.0L Turbo I4"],
        "volkswagen|taos": ["1.5L Turbo I4"],
        "volkswagen|arteon": ["2.0L Turbo I4"],

        // Dodge
        "dodge|charger": ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "6.4L V8 HEMI", "6.2L Supercharged V8 (Hellcat)"],
        "dodge|challenger": ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "6.4L V8 HEMI", "6.2L Supercharged V8 (Hellcat)"],
        "dodge|durango": ["3.6L V6 (Pentastar)", "5.7L V8 HEMI", "6.4L V8 HEMI", "6.2L Supercharged V8 (Hellcat)"],
        "dodge|hornet": ["2.0L Turbo I4", "1.3L Turbo Plug-in Hybrid I4"],

        // Chrysler
        "chrysler|pacifica": ["3.6L V6 (Pentastar)", "3.6L Plug-in Hybrid V6"],
        "chrysler|300": ["3.6L V6 (Pentastar)", "5.7L V8 HEMI"],

        // Buick
        "buick|encore": ["1.4L Turbo I4"],
        "buick|encore gx": ["1.2L Turbo I3", "1.3L Turbo I3"],
        "buick|enclave": ["3.6L V6"],
        "buick|envision": ["2.0L Turbo I4"],

        // Lexus
        "lexus|rx": ["2.4L Turbo I4", "2.5L Hybrid", "2.4L Turbo Hybrid", "3.5L Plug-in Hybrid V6"],
        "lexus|nx": ["2.5L I4", "2.4L Turbo I4", "2.5L Hybrid", "2.5L Plug-in Hybrid"],
        "lexus|es": ["2.5L I4 (A25A)", "3.5L V6 (2GR-FKS)", "2.5L Hybrid"],
        "lexus|gx": ["3.4L Twin-Turbo V6 (i-FORCE MAX)", "4.6L V8 (1UR-FE)"],
        "lexus|is": ["2.0L Turbo I4", "3.5L V6 (2GR-FKS)", "5.0L V8 (2UR-GSE)"],
        "lexus|ux": ["2.0L Hybrid"],

        // Acura
        "acura|mdx": ["3.5L V6 (J35)", "3.0L Turbo V6 (Type S)"],
        "acura|rdx": ["2.0L Turbo I4 (K20C)"],
        "acura|tlx": ["2.0L Turbo I4", "3.0L Turbo V6 (Type S)"],
        "acura|integra": ["1.5L Turbo I4", "2.0L Turbo I4 (Type S)"],

        // BMW
        "bmw|3 series": ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)"],
        "bmw|5 series": ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)", "4.4L Twin-Turbo V8 (N63)"],
        "bmw|x1": ["2.0L Turbo I4 (B48)"],
        "bmw|x3": ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)"],
        "bmw|x5": ["3.0L Turbo I6 (B58)", "4.4L Twin-Turbo V8 (N63)"],
        "bmw|x7": ["3.0L Turbo I6 (B58)", "4.4L Twin-Turbo V8 (N63)"],

        // Mercedes-Benz
        "mercedes-benz|c-class": ["2.0L Turbo I4 (M254)", "2.0L Turbo I4 + EQ Boost (AMG)"],
        "mercedes-benz|e-class": ["2.0L Turbo I4 (M254)", "3.0L Turbo I6 (M256)"],
        "mercedes-benz|gle": ["2.0L Turbo I4", "3.0L Turbo I6 (M256)", "4.0L Twin-Turbo V8 (M177)"],
        "mercedes-benz|glc": ["2.0L Turbo I4 (M254)"],
        "mercedes-benz|gla": ["2.0L Turbo I4 (M260)"],

        // Audi
        "audi|a3": ["2.0L Turbo I4 (EA888)"],
        "audi|a4": ["2.0L Turbo I4 (EA888)"],
        "audi|a6": ["2.0L Turbo I4", "3.0L Turbo V6 (EA839)"],
        "audi|q3": ["2.0L Turbo I4 (EA888)"],
        "audi|q5": ["2.0L Turbo I4 (EA888)", "3.0L Turbo V6 (SQ5)"],
        "audi|q7": ["2.0L Turbo I4", "3.0L Turbo V6 (EA839)"],

        // Volvo
        "volvo|xc90": ["2.0L Turbo I4 (B5/B6)", "2.0L Turbo Plug-in Hybrid I4 (T8)"],
        "volvo|xc60": ["2.0L Turbo I4 (B5/B6)", "2.0L Turbo Plug-in Hybrid I4 (T8)"],
        "volvo|xc40": ["2.0L Turbo I4 (B5)"],
        "volvo|s60": ["2.0L Turbo I4 (B5)", "2.0L Turbo Plug-in Hybrid I4 (T8)"],

        // Tesla (electric — motor configuration, no combustion engine)
        "tesla|model 3": ["Single Motor (RWD)", "Dual Motor (AWD)", "Dual Motor Performance"],
        "tesla|model y": ["Single Motor (RWD)", "Dual Motor (AWD)", "Dual Motor Performance"],
        "tesla|model s": ["Dual Motor (AWD)", "Tri Motor (Plaid)"],
        "tesla|model x": ["Dual Motor (AWD)", "Tri Motor (Plaid)"],

        // Cadillac
        "cadillac|escalade": ["6.2L V8 (L87)", "3.0L Duramax Diesel I6"],
        "cadillac|xt5": ["2.0L Turbo I4", "3.6L V6"],
        "cadillac|xt4": ["2.0L Turbo I4"],
        "cadillac|ct5": ["2.0L Turbo I4", "3.0L Twin-Turbo V6", "6.2L Supercharged V8 (Blackwing)"],

        // Infiniti
        "infiniti|qx60": ["3.5L V6 (VQ35)"],
        "infiniti|qx50": ["2.0L VC-Turbo I4 (KR20)"],
        "infiniti|q50": ["3.0L Twin-Turbo V6 (VR30)"],

        // Lincoln
        "lincoln|navigator": ["3.5L Twin-Turbo EcoBoost V6"],
        "lincoln|aviator": ["3.0L Twin-Turbo V6", "3.0L Plug-in Hybrid V6 (Grand Touring)"],
        "lincoln|corsair": ["2.0L Turbo I4", "2.5L Plug-in Hybrid I4 (Grand Touring)"],
        "lincoln|nautilus": ["2.0L Turbo I4", "2.0L Turbo Hybrid I4"],

        // Mitsubishi
        "mitsubishi|outlander": ["2.5L I4", "2.4L Plug-in Hybrid I4"],
        "mitsubishi|outlander sport": ["2.0L I4", "2.4L I4"],
        "mitsubishi|eclipse cross": ["1.5L Turbo I4"],
        "mitsubishi|mirage": ["1.2L I3"],

        // Ford / Lincoln (additional)
        "ford|taurus": ["3.5L V6", "2.0L EcoBoost I4", "3.5L EcoBoost V6 (SHO)"],
        "ford|flex": ["3.5L V6", "3.5L EcoBoost V6"],
        "ford|fiesta": ["1.6L I4", "1.0L EcoBoost I3", "1.6L Turbo I4 (ST)"],
        "ford|transit connect": ["2.0L I4", "2.5L I4"],
        "lincoln|mkz": ["2.0L EcoBoost I4", "3.0L Twin-Turbo V6", "2.0L Hybrid"],
        "lincoln|mkx": ["3.7L V6", "2.7L EcoBoost V6"],
        "lincoln|mkc": ["2.0L EcoBoost I4", "2.3L EcoBoost I4"],
        "lincoln|continental": ["3.7L V6", "2.7L EcoBoost V6", "3.0L Twin-Turbo V6"],

        // GM (additional)
        "chevrolet|sonic": ["1.8L I4", "1.4L Turbo I4"],
        "chevrolet|hhr": ["2.2L I4", "2.4L I4", "2.0L Turbo I4 (SS)"],
        "gmc|savana": ["4.3L V6", "6.6L V8"],
        "buick|lacrosse": ["2.4L I4", "3.6L V6", "2.5L Hybrid"],
        "buick|regal": ["2.0L Turbo I4", "2.5L I4"],
        "buick|verano": ["2.4L I4", "2.0L Turbo I4"],
        "pontiac|g6": ["2.4L I4", "3.5L V6", "3.6L V6"],
        "pontiac|grand prix": ["3.8L V6", "5.3L V8 (GXP)"],
        "pontiac|vibe": ["1.8L I4 (2ZR-FE)", "2.4L I4 (2AZ-FE)"],
        "saturn|vue": ["2.4L I4", "3.5L V6", "3.6L V6"],
        "saturn|aura": ["2.4L I4", "3.5L V6", "3.6L V6"],

        // Classic / older models (~1984-2002)
        "pontiac|firebird": ["2.5L I4 (Iron Duke)", "2.8L V6", "3.1L V6", "3.4L V6", "3.8L V6", "5.0L V8", "5.7L V8 (LT1)", "5.7L V8 (LS1)"],
        "pontiac|grand am": ["2.3L I4 (Quad 4)", "2.4L I4 (Twin Cam)", "2.2L I4 (Ecotec)", "3.0L V6", "3.1L V6", "3.4L V6"],
        "pontiac|bonneville": ["3.8L V6", "3.8L Supercharged V6"],
        "pontiac|sunfire": ["2.2L I4", "2.3L I4 (Quad 4)", "2.4L I4 (Twin Cam)"],
        "pontiac|sunbird": ["1.8L I4", "2.0L I4", "2.0L Turbo I4"],
        "pontiac|fiero": ["2.5L I4 (Iron Duke)", "2.8L V6"],
        "pontiac|6000": ["2.5L I4 (Iron Duke)", "2.8L V6", "3.1L V6"],
        "pontiac|trans sport": ["3.1L V6", "3.4L V6", "3.8L V6"],
        "pontiac|montana": ["3.4L V6", "3.5L V6"],
        "pontiac|aztek": ["3.4L V6"],
        "saturn|s-series": ["1.9L I4 SOHC", "1.9L I4 DOHC"],
        "saturn|l-series": ["2.2L I4 (Ecotec)", "3.0L V6"],
        "nissan|240sx": ["2.4L I4 (KA24DE)"],
        "nissan|300zx": ["3.0L V6 (VG30DE)", "3.0L Twin-Turbo V6 (VG30DETT)"],
        "nissan|stanza": ["2.0L I4 (CA20)", "2.4L I4 (KA24)"],
        "nissan|200sx": ["1.6L I4 (GA16DE)", "2.0L I4 (SR20DE)"],
        "nissan|pulsar": ["1.6L I4 (GA16)", "1.8L I4 (CA18)"],
        "nissan|pickup": ["2.4L I4 (KA24)", "3.0L V6 (VG30)"],
        "ford|escort": ["1.9L I4", "2.0L I4 (Zetec/SPI)"],
        "ford|tempo": ["2.3L I4 (HSC)", "3.0L V6 (Vulcan)"],
        "ford|probe": ["2.2L I4", "2.2L Turbo I4", "3.0L V6", "2.0L I4 (Zetec)", "2.5L V6"],
        "ford|contour": ["2.0L I4 (Zetec)", "2.5L V6 (Duratec)"],
        "ford|windstar": ["3.0L V6 (Vulcan)", "3.8L V6 (Essex)"],
        "ford|aerostar": ["3.0L V6 (Vulcan)", "4.0L V6 (Cologne)"],
        "chevrolet|cavalier": ["2.0L I4", "2.2L I4", "2.4L I4 (Twin Cam)", "2.8L V6", "3.1L V6"],
        "chevrolet|monte carlo": ["3.1L V6", "3.4L V6", "3.5L V6", "3.8L V6"],
        "chevrolet|lumina": ["2.2L I4", "3.1L V6", "3.4L V6 (Z34)", "3.8L V6"],
        "chevrolet|s-10": ["2.2L I4", "2.5L I4 (Iron Duke)", "2.8L V6", "4.3L V6 (Vortec)"],
        "chevrolet|caprice": ["4.3L V8", "5.0L V8", "5.7L V8 (LT1)"],
        "chevrolet|beretta": ["2.0L I4", "2.2L I4", "2.3L I4 (Quad 4)", "2.8L V6", "3.1L V6"],
        "chevrolet|corsica": ["2.0L I4", "2.2L I4", "2.8L V6", "3.1L V6"],
        "chevrolet|astro": ["4.3L V6 (Vortec)"],
        "chevrolet|prizm": ["1.6L I4", "1.8L I4 (1ZZ-FE)"],

        // Stellantis (additional)
        "dodge|grand caravan": ["3.6L V6 (Pentastar)"],
        "dodge|journey": ["2.4L I4", "3.6L V6 (Pentastar)"],
        "dodge|dart": ["2.0L I4", "1.4L Turbo I4", "2.4L I4"],
        "dodge|avenger": ["2.4L I4", "3.6L V6 (Pentastar)"],
        "chrysler|town & country": ["3.6L V6 (Pentastar)"],
        "chrysler|200": ["2.4L I4", "3.6L V6 (Pentastar)"],
        "jeep|liberty": ["3.7L V6"],
        "jeep|patriot": ["2.0L I4", "2.4L I4"],
        "jeep|commander": ["3.7L V6", "4.7L V8", "5.7L V8 HEMI"],

        // Nissan / Honda (additional)
        "nissan|juke": ["1.6L Turbo I4 (HR16DDT)"],
        "nissan|xterra": ["4.0L V6 (VQ40)"],
        "nissan|quest": ["3.5L V6 (VQ35)"],
        "honda|element": ["2.4L I4 (K24)"],
        "honda|crosstour": ["2.4L I4 (K24)", "3.5L V6 (J35)"],

        // Genesis
        "genesis|g70": ["2.0L Turbo I4", "2.5L Turbo I4", "3.3L Twin-Turbo V6"],
        "genesis|g80": ["2.5L Turbo I4", "3.5L Twin-Turbo V6"],
        "genesis|g90": ["3.3L Twin-Turbo V6", "3.5L Twin-Turbo V6", "5.0L V8"],
        "genesis|gv70": ["2.5L Turbo I4", "3.5L Twin-Turbo V6"],
        "genesis|gv80": ["2.5L Turbo I4", "3.5L Twin-Turbo V6"],

        // Acura / Infiniti (additional)
        "acura|tsx": ["2.4L I4 (K24)", "3.5L V6 (J35)"],
        "acura|tl": ["3.5L V6 (J35)", "3.7L V6 (J37)"],
        "acura|ilx": ["2.0L I4", "2.4L I4 (K24)"],
        "infiniti|g37": ["3.7L V6 (VQ37)"],
        "infiniti|q60": ["2.0L Turbo I4", "3.0L Twin-Turbo V6 (VR30)"],
        "infiniti|qx80": ["5.6L V8 (VK56)", "3.5L Twin-Turbo V6 (VR35)"],

        // Lexus (additional)
        "lexus|ls": ["4.6L V8 (1UR-FE)", "3.4L Twin-Turbo V6", "3.5L Hybrid"],
        "lexus|gs": ["3.5L V6 (2GR-FKS)", "3.5L Hybrid", "5.0L V8 (2UR-GSE, GS F)"],
        "lexus|rc": ["2.0L Turbo I4", "3.5L V6 (2GR-FKS)", "5.0L V8 (2UR-GSE, RC F)"],
        "lexus|lx": ["5.7L V8 (3UR-FE)", "3.4L Twin-Turbo V6 (i-FORCE MAX)"],

        // BMW / Mercedes / Audi (additional)
        "bmw|2 series": ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)"],
        "bmw|4 series": ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)"],
        "bmw|7 series": ["3.0L Turbo I6 (B58)", "4.4L Twin-Turbo V8 (N63)"],
        "bmw|x4": ["2.0L Turbo I4 (B48)", "3.0L Turbo I6 (B58)"],
        "bmw|x6": ["3.0L Turbo I6 (B58)", "4.4L Twin-Turbo V8 (N63)"],
        "mercedes-benz|s-class": ["3.0L Turbo I6 (M256)", "4.0L Twin-Turbo V8 (M177)"],
        "mercedes-benz|a-class": ["2.0L Turbo I4 (M260)"],
        "mercedes-benz|cla": ["2.0L Turbo I4 (M260)"],
        "mercedes-benz|glb": ["2.0L Turbo I4 (M260)"],
        "audi|a5": ["2.0L Turbo I4 (EA888)", "3.0L Turbo V6 (S5)"],
        "audi|a7": ["3.0L Turbo V6 (EA839)"],
        "audi|q8": ["3.0L Turbo V6 (EA839)", "4.0L Twin-Turbo V8 (SQ8)"],

        // Porsche / Land Rover / Mini / Volvo (additional)
        "porsche|cayenne": ["3.0L Turbo V6", "2.9L Twin-Turbo V6", "4.0L Twin-Turbo V8"],
        "porsche|macan": ["2.0L Turbo I4", "2.9L Twin-Turbo V6", "3.0L Turbo V6"],
        "porsche|911": ["3.0L Twin-Turbo H6", "3.7L Twin-Turbo H6 (Turbo)", "4.0L H6 (GT3)"],
        "porsche|panamera": ["2.9L Twin-Turbo V6", "4.0L Twin-Turbo V8"],
        "land rover|range rover": ["3.0L Turbo I6 (Ingenium)", "4.4L Twin-Turbo V8", "5.0L Supercharged V8"],
        "land rover|discovery": ["2.0L Turbo I4", "3.0L Turbo I6 (Ingenium)"],
        "land rover|defender": ["2.0L Turbo I4", "3.0L Turbo I6 (Ingenium)", "5.0L Supercharged V8"],
        "mini|cooper": ["1.5L Turbo I3", "2.0L Turbo I4 (S/JCW)"],
        "mini|countryman": ["1.5L Turbo I3", "2.0L Turbo I4 (S/JCW)"],
        "volvo|s90": ["2.0L Turbo I4 (B5/B6)", "2.0L Turbo Plug-in Hybrid I4 (T8)"],
        "volvo|v60": ["2.0L Turbo I4 (B5)", "2.0L Turbo Plug-in Hybrid I4 (T8)"],

        // Scion / Mercury (additional)
        "scion|tc": ["2.4L I4 (2AZ-FE)", "2.5L I4 (2AR-FE)"],
        "scion|xb": ["1.5L I4 (1NZ-FE)", "2.4L I4 (2AZ-FE)"],
        "scion|frs": ["2.0L H4 (FA20)"],
        "mercury|grand marquis": ["4.6L V8 (Modular)"],
        "mercury|milan": ["2.3L I4", "2.5L I4", "3.0L V6"],
        "mazda|cx-3": ["2.0L I4 (Skyactiv-G)"],
    ]
}
