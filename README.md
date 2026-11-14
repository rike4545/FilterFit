# FilterFit

**Find the right filter and maintenance part for your vehicle.**

FilterFit is an iOS app for looking up automotive and powersports filters and maintenance parts by vehicle. It compares part-number cross-references, scans parts with the camera, decodes VINs, and keeps your garage, service records and deals in one place. It is built with SwiftUI for iPhone and iPad.

## Screens

| Tab | What it's for |
| --- | --- |
| **Lookup** | Choose a vehicle and browse filters by category. Scan a part, decode a VIN, cross-reference a part, or open deals. |
| **Garage** | Save vehicles and jump straight to their parts. |
| **Service** | Oil-change status and due dates for every vehicle, service logging, and tire rotation and replacement guidance. |
| **Recents** | Revisit past lookups. |
| **Settings** | Appearance, accessibility options, language, brand and retailer preferences, saved parts, and data export. |

## Features

- **Vehicle-aware lookups** for oil, engine-air, cabin-air, fuel, transmission, wiper-blade and tire categories.
- **Tire guidance by drivetrain** for front-wheel, rear-wheel and all-wheel drive. It asks for your drivetrain and how many tires you are replacing, then gives rotation and replacement advice.
- **Engine oil specs** (viscosity and capacity) where the catalog has a figure from the owner's manual. Currently this is Ram 1500 only; other vehicles are directed to their manual.
- **OEM and aftermarket cross-references** where the project has a curated match. Unknown matches go to the manufacturer's finder instead of being guessed.
- **Part scanning** and **VIN decoding**.
- **Garage, service and reminders**: saved vehicles, oil-change tracking, and per-vehicle service reminders.
- **Brand and retailer links**, some of them affiliate links, to verify fitment and keep shopping.
- **Accessibility**: Dynamic Type, VoiceOver labels, an optional dyslexia-friendly font, higher contrast, larger tap targets, and system, light and dark display modes.
- **Adaptive layouts** for iPhone and iPad.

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

## Requirements

- Xcode 26 or later, with the iOS 26 SDK.
- iOS 26 or later on a simulator or device. This is the app's deployment target.
- Swift 6.

## Project structure

- `FilterFit/` — SwiftUI app, vehicle/catalog data, fitment and cross-reference logic, views, and integrations.
- `FilterFitTests/` — unit tests.
- `FilterFitUITests/` — UI tests.
- `docs/` — project notes, including the iPhone Duo readiness checklist.

Important catalog and fitment code includes `AppModel.swift`, `FilterInterchange.swift`, `CrossReferenceCatalog.swift`, and the individual brand catalogs. Treat curated data and source notes as part of the fitment contract: do not add a part number merely because its format looks plausible.

## Build

1. Install a current version of Xcode that meets the requirements above.
2. Clone this repository and open `FilterFit/FilterFit.xcodeproj`.
3. Allow Swift Package Manager to resolve the project's dependencies, including Google Mobile Ads, Firebase and the ad-mediation adapters.
4. Select the `FilterFit` scheme and an iOS simulator or connected device.
5. Build with **Product → Build** (`⌘B`). Run the tests with **Product → Test** (`⌘U`).

Some integrations, including advertising and Firebase-related features, may require the project's configured SDK setup. The Firebase config file, `FilterFit/GoogleService-Info.plist`, is ignored by git and is not included. Do not commit API keys, signing credentials, provisioning profiles, or other secrets.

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
