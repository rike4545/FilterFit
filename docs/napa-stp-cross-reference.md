# NAPA cross-reference check for STP oil filters

Checked 2026-12-12. Scope: the STP oil filter base numbers that the app's catalogs pair with NAPA numbers (S4967, S7317, S10590). This is a source check, not a code change. No app data was edited.

## Sources

| Source | Status | What it showed |
| --- | --- | --- |
| napafilters.com | Not reached | robots.txt could not be read on two attempts (one retry, as the coordinator asked). No page text. |
| napaonline.com product pages | Reached for FIL1394, FIL1395, FIL1356, FIL7045, FIL7047, FIL7060 | Each page lists the part number and "Sub Brand: Gold". The fitment section is empty in the text we received, and none lists a competitor or STP number. Pages are stored copies dated Sep to Oct 2026. |
| napaonline.com FIL41394, FIL7502, FIL1065 | Not reached (client error) | No text. |
| oilfilter-crossreference.com, STP S4967 | Reached | Lists NAPA 1065, 1394, 1395 among about 500 entries. Lists no Platinum number. |
| oilfilter-crossreference.com, STP S10590 | Reached | Lists NAPA 7045 and 7502. The page does not say which NAPA line each belongs to. |
| oilfilter-crossreference.com, STP S7317 | Reached, no list | Says "There are 2 replacement oil filters" and links to Amazon. No NAPA number is in the text. |

## Comparison with the app's catalogs

| STP base | Vehicle application in app | App's NAPA numbers | What the sources confirm | Gap |
| --- | --- | --- | --- | --- |
| S4967 (Toyota 90915-YZZF2) | Toyota spin-on, `CrossReferenceCatalog` | Gold 1394, 1395, 1065; Platinum 41394 | Gold 1394 and 1395 are on NAPA pages as Gold. Cross-reference lists 1065, 1394 and 1395. | Platinum 41394 is not confirmed by any source reached. |
| S7317 (Honda 15400-PLM-A02) | Honda/Acura spin-on, `CrossReferenceCatalog` and `ACCOilInterchange` | Gold 1356; Platinum 41356 (ACC also lists 7356, 47356) | NAPA 1356 is on a NAPA page as Gold. The S7317 cross-reference page shows no NAPA list, so the S7317-to-1356 link is not confirmed by it. | Platinum 41356 is not confirmed. |
| S10590 (Ford 2.7L to 3.5L EcoBoost, FL-500S) | Ford/Lincoln EcoBoost and Coyote, `CrossReferenceCatalog` | Gold 7502; Platinum 47502 | The cross-reference lists NAPA 7502. NAPA 7045 is a Gold product page but is not in the app. | NAPA 7045 is missing from the app's list for this application. Platinum 47502 is not confirmed. |

Notes:
- Cross-reference sites list every filter that fits a base number, across many vehicles. The app lists only the NAPA numbers for the application it covers. A NAPA number missing from the app is not automatically an error. The S4967 list on the cross-reference site includes NAPA 1360, 1366, 1391, 1396, 1625, 1785 and 7094, which the app does not carry for that application.
- No source reached gives a NAPA Platinum number for an STP base. Platinum numbers in the app come from the WIX XP conversion (`WIXCatalog.napaPlatinumNumber`), so they are derived, not published. Treat them as unverified until a NAPA page confirms them.
- No source reached gives fitment (vehicle years and engines) on the NAPA pages, so the NAPA side is confirmed for the number and line only.

## Not checked
- The full Bosch, Motorcraft, FRAM and WIX lists on the cross-reference pages.
- Any STP number in the app beyond S4967, S7317 and S10590.
- NAPA fitment for any number.

## Suggested follow-up
1. Add NAPA 7045 to the S10590 application only after a NAPA fitment page confirms it fits the same EcoBoost and Coyote engines as 7502.
2. Confirm 41394, 41356 and 47502 on NAPA pages, or on a NAPA catalogue, before any Platinum number is shown as published.
3. Retry napafilters.com later. Its robots.txt was unreachable from this check.
