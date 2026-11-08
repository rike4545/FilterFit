# FilterFit

**Find the right filter and maintenance part for your vehicle.**

FilterFit is an iOS vehicle-fitment utility for looking up automotive and powersports filters, comparing part-number cross-references, scanning parts, and keeping maintenance information together. The project is built with SwiftUI and targets modern iOS, with adaptive layouts for iPhone and iPad.

## Features

- **Vehicle-aware lookups** for oil, engine-air, cabin-air, fuel and transmission filters.
- **Wiper and tire tools** with category-specific sizing and retailer lookup flows.
- **OEM and aftermarket cross-references** where the project has a curated match; unknown matches are sent to the manufacturer's finder rather than guessed.
- **Part scanning** and VIN-related vehicle lookup workflows.
- **Tire DOT code reader** that scans the sidewall automatically, decodes the week and year of manufacture, shows the tire's age against published replacement guidance, and links to the USTMA and NHTSA recall lookups.
- **Garage and maintenance tracking**, including saved vehicles and reminders.
- **Brand and retailer links** to verify fitment and continue shopping.
- **Accessibility** including Dynamic Type, VoiceOver-friendly presentation, and an optional dyslexia-friendly font.
- **Responsive UI** designed for iPhone and iPad.

## Filter brands

The app includes curated data and/or official lookup handoffs for brands such as OEM, Mobil 1, Purolator, FRAM, WIX, K&N, STP, Premium Guard, EcoGard, Bosch, NAPA and others. Brand availability depends on the part category and the verified catalog coverage.

### Motorcraft support

Motorcraft oil-filter recommendations are shown for Ford, Lincoln and Mercury vehicles only. Published Ford-family engine-aware cross-references can return an exact catalog number (for example, FL-500S for supported EcoBoost/Coyote applications); when FilterFit does not have a verified match, the result directs users to Ford's official Motorcraft parts catalog rather than guessing. Confirm fitment by exact year, engine and OEM reference.

- [Official Motorcraft products and parts catalog](https://www.ford.com/support/category/motorcraft/products/)
- [Ford oil-filter catalog](https://www.ford.com/cl/parts/filters/oil-filters)

### Purolator support

Purolator recommendations are resolved from curated OEM interchange numbers rather than a make/model guess. Supported data includes oil-filter families and selected cabin-air and engine-air applications. For example, the catalog includes cabin-air cross-references for Toyota OEM numbers 87139-06030 and 87139-50100, plus a published PurolatorTECH engine-air reference for Honda OEM 17220-5BA-A00. Where a specific number is not in the curated data, FilterFit links to Purolator's official finder instead of fabricating a part number.

- [Purolator official Part Finder](https://www.purolatornow.com/en/part-finder.html)
- [Purolator oil filters](https://www.purolatornow.com/en/products/oil-filters.html)
- [Purolator engine air filters](https://www.purolatornow.com/en/products/air-filters.html)
- [Purolator cabin air filters](https://www.purolatornow.com/en/products/cabin-air-filters.html)

These are curated examples, not a claim of complete vehicle coverage. Always confirm the exact year, engine and part number with Purolator before purchase.

### K&N support

K&N is supported for oil-filter and engine-air-filter lookups, and cabin-air-filter lookup is included as well. FilterFit uses published K&N cross-references when it has a matching curated entry; otherwise, it links to K&N's official catalog so the exact year, make, model, engine and product category can be confirmed.

- [K&N official vehicle/product finder](https://www.knfilters.com/vehicle-search)
- [K&N oil-filter finder](https://www.knfilters.com/oil-filters/search-by-manufacturer)
- [K&N product catalog](https://www.knfilters.com/)

K&N offers oil, engine-air and cabin-air filters, but availability varies by vehicle. A brand appearing in FilterFit does not mean that K&N makes a filter for every vehicle or category.

## Project structure

- `FilterFit/` — SwiftUI app, vehicle/catalog data, fitment and cross-reference logic, views, and integrations.
- `FilterFitTests/` — unit tests.
- `FilterFitUITests/` — UI tests.
- `docs/` — project notes and implementation/readiness documentation.

Important catalog and fitment code includes `AppModel.swift`, `FilterInterchange.swift`, `CrossReferenceCatalog.swift`, and the individual brand catalogs. Treat curated data and source notes as part of the fitment contract: do not add a part number merely because its format looks plausible.

## Build

1. Install a current version of Xcode compatible with the project's deployment target.
2. Clone this repository and open `FilterFit/FilterFit.xcodeproj`.
3. Allow Swift Package Manager to resolve the project's dependencies.
4. Select the `FilterFit` scheme and an iOS simulator or connected device.
5. Build with **Product → Build** (`⌘B`).

Some integrations, including advertising and Firebase-related features, may require the project's configured SDK setup. Do not commit API keys, signing credentials, provisioning profiles, or other secrets.

## Fitment and data disclaimer

FilterFit is a reference and shopping aid, not a substitute for the vehicle owner's manual or a manufacturer's fitment catalog. Fitment can vary by model year, engine, trim, production date and equipment. Always verify the complete vehicle and part number with the manufacturer or a trusted parts supplier before purchase or installation.

When a number is not supported by a curated reference, FilterFit should say so and offer an official finder rather than fabricate a match. Third-party trademarks and product names belong to their respective owners; this project is not affiliated with or endorsed by those brands unless expressly stated.

## Contributing

- Keep catalog changes traceable to a manufacturer catalog or reliable published cross-reference.
- Include engine/year constraints where fitment differs by application.
- Prefer a clear “verify with manufacturer” result over an inferred part number.
- Run the relevant unit/UI tests and build in Xcode before submitting a pull request.

## License

No license has been specified in this repository yet. Unless and until a license is added, all rights are reserved and reuse is not automatically permitted.
