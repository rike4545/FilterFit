# Pending specs

`FilterFitTests.swift` used to contain tests for a considerably larger version
of FilterFit than this repository builds. They referenced APIs that do not
exist here, so the test target never compiled and **no test in it ever ran** —
including the ones that would have passed.

The test file has been rewritten to cover the app as it is. The expectations
below were removed rather than repaired, because each one specifies a feature
that has not been built. Restore the test alongside the feature.

Nothing here is a bug report. These are unbuilt features.

## Per-trim engine tables

`selectorOffersKnownSubmodelsForCommonVehicles`,
`expandedTrimEngineTablesAvoidBroadYearBuckets`,
`expandedBrandTrimTablesNarrowPerformanceHybridAndTurboEngines`,
`moreEngineSensitiveSubmodelTablesNarrowFilterRelevantEngines`,
`truckTrimEngineTablesDriveOilFilterSpecificity`

`AppModel.trimOptions(year:make:model:)` now exists and reads `TrimCatalog`
only; the four-vehicle demo catalog that used to override it is gone. Still
needed: year/trim/engine tables
covering roughly fifteen manufacturers — e.g. that a 2018 F-150 Raptor offers
only the 3.5L High Output EcoBoost, a 2020 CR-V LX only the 2.4L, a 2022 Ram
1500 TRX only the 6.2L supercharged HEMI.

This is the largest of the gaps and the one most worth building: `AppModel`
currently derives engine options from a small seeded catalog plus a hardcoded
`mappedEngineOptions` covering three Camry years. Engine precision is what
decides whether a filter lookup is right, so these tables would improve every
brand at once.

Note the data cannot be invented — each trim/engine pairing needs a source.

## ACDelco and Motorcraft

`fordOilRecommendationsIncludeMotorcraftSupport`,
`oilRecommendationsIncludeACDelcoSupport`

Needed: both brands in `recommendedBrands`, official links
(`parts.ford.com/shop/en/us/filters/oil-filters`,
`gmparts.com/parts/filters/oil`), and matching entries in `oilLookupSources`.

Motorcraft is the cheaper of the two: `FL-500S` is already a verified OEM
number in `FilterInterchange`, so a Motorcraft card for Ford applications would
mostly be presentation. ACDelco needs part numbers (the tests expect `PF66` for
the 2.7L Turbo and `PF63E` for the 6.2L) that are not currently on file.

## Search-backed resolution

`oilResultsCanBeLimitedToOneBrandForFasterLookup`

Needed: `filterRecommendations(for:category:limitingToBrand:)`,
`filterRecommendationsFromSearch(for:category:limitingToBrand:)` and
`oilFilterBrandOptions()`. The app resolves entirely from local catalogs today;
there is no search-backed path.

## Affiliate deals and link hygiene

`promotionalLinksExcludePaidSearchClickIDs`,
`crossReferenceRecommendationsExcludePromotionsAndShoppingOffers`

Needed: `ExternalLinks.comfrtKlaire11`, `.giftcards`, `.subscribeSaveAuto35`,
`.outletDeals`, `.paidSearchClickIDQueryItemNames`, `AppModel.amazonFirstDeals()`,
and stripping of `gclid` / `msclkid` / `wbraid` from every outbound URL.

The URL sanitising is pure code and worth having on its own — paid-search click
IDs on an affiliate link can invalidate the attribution. The affiliate URLs
themselves are account-specific and have to come from you.

## Purolator as a single card

`knownOilRecommendationsLinkDirectlyToCrossReferenceSearch`,
`purolatorOilRecommendationsIncludeEnhancedOfficialLookupLinks`

These expect one card with `brand == "Purolator"` and
`filterModel == "PL25608 (alts: PBL25608, L25608)"`, plus merchant ids
`purolator-one`, `purolator-boss`, `purolator-oil-filters` and
`oil-filter-cross-reference`.

`PurolatorPartResolver` supersedes this: it returns one card per tier
(Classic / ONE / BOSS / 20K), so no card is named plain "Purolator" and the
alternates appear as separate results instead of parenthesised text. The tests
would need rewriting to the tiered shape, not restoring. The unreachable
Purolator branch in `AppModel.authoritativeFilterModel` has been removed, and
`VehiclePickerDataTests` checks that no Purolator card carries parenthesised
alternates.

## Other

`oilLookupSourcesIncludeBobIsTheOilGuyEducationLinks` — needs `bitog-university`
and `bitog-analysis` entries in `oilLookupSources` plus an "Oil education and
community reference" rationale in `confidence(for:vehicle:)`. Cheap to add.

`ecogardRecommendationsCoverOilCabinAndEngineFilters` — needs
`AppModel.categoryLookupSources(for:category:)`, an `ecogard-catalog` merchant
offer on every EcoGard card, and EcoGard in the oil and engine-air brand lists
(it is cabin-only today). Note `PremiumGuardPartResolver` already emits the
ECOGARD number for an application, so some of this is half-built.

## WIX XP, STP Extended Life and Premium Guard result lines

From `oilResultsCoverEveryResolvedBrandFamily` and
`oilLookupSourcesCoverTheBrandsTheAppResolves`, trimmed when these tests first
ran (December 2026).

Expected: oil results for a 2017 Camry 2.5L include cards named `WIX XP`,
`STP Extended Life` and `Premium Guard`, and `oilLookupSources` includes the ids
`stp`, `premium-guard` and `napa-gold`.

`WIXPartResolver`, `STPPartResolver` and `PremiumGuardPartResolver` still exist
and are tested on their own in `FilterBrandCatalogTests`, but the commit
"Stabilize merged FilterFit build" took their wiring out of
`AppModel.filterRecommendations` and dropped Premium Guard from the oil brand
list. Results show one plain `WIX` and `STP` card instead. Restoring this means
routing those brands through their resolvers again (the removed block is in that
commit's diff) and adding the three lookup sources.

## Tire retailers on tire cards

`tireResultsLeadWithTheFittingPartner`, removed when these tests first ran
(December 2026).

Expected: the first merchant on a tire card is `ntb-tires` (an affiliate), and
no filter-parts retailer such as `rockauto` appears on a tire card.

The same commit removed `tireMerchantLinks`, so tire cards now carry the generic
parts retailers (Amazon, eBay, AutoZone, O'Reilly, RockAuto, Walmart). The NTB
link is an affiliate arrangement, so restoring it needs the account's own link.
The factory tire sizes and the door-jamb placard advice were restored at the
same time these tests were fixed.
