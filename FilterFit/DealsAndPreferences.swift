import Foundation
import FirebaseAnalytics

// MARK: - Models

/// A saved or surfaced shopping deal. Amazon affiliate offers are ranked first.
struct DealRecord: Identifiable, Hashable {
    let id: UUID
    let timestamp: Date
    let title: String
    let category: FilterCategory?
    let merchant: String
    let url: URL
    let note: String
    let isAmazonFirst: Bool
    /// Checkout code the user has to enter for the discount, when the offer
    /// needs one. A link alone carries most offers, so this is usually nil.
    let promoCode: String?

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        title: String,
        category: FilterCategory?,
        merchant: String,
        url: URL,
        note: String,
        isAmazonFirst: Bool,
        promoCode: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.title = title
        self.category = category
        self.merchant = merchant
        self.url = url
        self.note = note
        self.isAmazonFirst = isAmazonFirst
        self.promoCode = promoCode
    }
}

/// A part the user has saved to their reusable shelf. Kept on the device.
struct SavedPart: Identifiable, Hashable, Codable {
    let id: UUID
    let category: FilterCategory
    let brand: String
    let partNumber: String?
    let vehicle: VehicleSpec
    /// The affiliate merchant and link captured when the part is saved, so the
    /// shelf can offer Buy without going back to Results.
    let buyMerchant: String?
    let buyURL: URL?

    init(
        id: UUID = UUID(),
        category: FilterCategory,
        brand: String,
        partNumber: String?,
        vehicle: VehicleSpec,
        buyMerchant: String? = nil,
        buyURL: URL? = nil
    ) {
        self.id = id
        self.category = category
        self.brand = brand
        self.partNumber = partNumber
        self.vehicle = vehicle
        self.buyMerchant = buyMerchant
        self.buyURL = buyURL
    }
}

/// Whether the user confirmed or rejected a part's fitment.
enum FitmentVerdict: String, Hashable {
    case confirmed
    case rejected

    var label: String {
        switch self {
        case .confirmed: return String.localized("fitment.confirmed", defaultValue: "Confirmed Fit")
        case .rejected: return String.localized("fitment.rejected", defaultValue: "Did Not Fit")
        }
    }

    var systemImage: String {
        switch self {
        case .confirmed: return "checkmark.seal.fill"
        case .rejected: return "xmark.seal.fill"
        }
    }
}

/// A user-reported fitment outcome for a specific part and vehicle.
struct FitmentRecord: Identifiable, Hashable {
    let id: UUID
    let verdict: FitmentVerdict
    let brand: String
    let partNumber: String?
    let vehicle: VehicleSpec
    let category: FilterCategory
    let note: String?

    init(
        id: UUID = UUID(),
        verdict: FitmentVerdict,
        brand: String,
        partNumber: String?,
        vehicle: VehicleSpec,
        category: FilterCategory,
        note: String?
    ) {
        self.id = id
        self.verdict = verdict
        self.brand = brand
        self.partNumber = partNumber
        self.vehicle = vehicle
        self.category = category
        self.note = note
    }
}

/// Why a user is flagging a filter recommendation as wrong or incomplete.
enum FilterIssueReason: String, CaseIterable, Identifiable, Hashable {
    case wrongPartNumber
    case doesNotFit
    case missingFilter
    case other

    var id: String { rawValue }

    var label: String {
        switch self {
        case .wrongPartNumber: return String.localized("report.reason.wrong_part_number", defaultValue: "Wrong part number")
        case .doesNotFit: return String.localized("report.reason.does_not_fit", defaultValue: "Doesn't fit my vehicle")
        case .missingFilter: return String.localized("report.reason.missing_filter", defaultValue: "No filter listed for my vehicle")
        case .other: return String.localized("report.reason.other", defaultValue: "Other issue")
        }
    }
}

/// A category of logged maintenance.
enum ServiceType: String, Codable, CaseIterable, Identifiable {
    case oilChange
    case engineAirFilter
    case cabinAirFilter
    case tireRotation
    case brakes
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .oilChange: return "Oil Change"
        case .engineAirFilter: return "Engine Air Filter"
        case .cabinAirFilter: return "Cabin Air Filter"
        case .tireRotation: return "Tire Rotation"
        case .brakes: return "Brakes"
        case .other: return "Other"
        }
    }

    var systemImage: String {
        switch self {
        case .oilChange: return "drop.fill"
        case .engineAirFilter: return "wind"
        case .cabinAirFilter: return "aqi.low"
        case .tireRotation: return "tire"
        case .brakes: return "octagon.fill"
        case .other: return "wrench.and.screwdriver.fill"
        }
    }
}

/// A single entry in a vehicle's service log. The odometer reading is stored in kilometres.
struct ServiceLogRecord: Identifiable, Hashable, Codable {
    let id: UUID
    let type: ServiceType
    let note: String
    let kilometres: Int
    let cost: Double?
    let timestamp: Date

    /// The reading in miles, for the mileage-based service maths.
    var mileage: Int { Distance.miles(fromKilometres: kilometres) }

    private enum CodingKeys: String, CodingKey {
        case id, type, note, kilometres, cost, timestamp
    }

    init(
        id: UUID = UUID(),
        type: ServiceType = .oilChange,
        note: String,
        kilometres: Int,
        cost: Double? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.type = type
        self.note = note
        self.kilometres = kilometres
        self.cost = cost
        self.timestamp = timestamp
    }

    init(
        id: UUID = UUID(),
        type: ServiceType = .oilChange,
        note: String,
        mileage: Int,
        cost: Double? = nil,
        timestamp: Date = Date()
    ) {
        self.init(
            id: id,
            type: type,
            note: note,
            kilometres: Distance.kilometres(fromMiles: mileage),
            cost: cost,
            timestamp: timestamp
        )
    }
}

extension ServiceLogRecord {
    private enum LegacyKeys: String, CodingKey {
        case mileage
    }

    /// Reads `kilometres`, or the miles `mileage` key that earlier builds saved.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let legacy = try decoder.container(keyedBy: LegacyKeys.self)
        let legacyMiles = try legacy.decodeIfPresent(Int.self, forKey: .mileage) ?? 0

        id = try container.decode(UUID.self, forKey: .id)
        type = try container.decode(ServiceType.self, forKey: .type)
        note = try container.decode(String.self, forKey: .note)
        kilometres = try container.decodeIfPresent(Int.self, forKey: .kilometres)
            ?? Distance.kilometres(fromMiles: legacyMiles)
        cost = try container.decodeIfPresent(Double.self, forKey: .cost)
        timestamp = try container.decode(Date.self, forKey: .timestamp)
    }
}

// MARK: - AppModel: preferences, deals, saved parts, service log

extension AppModel {
    // MARK: Brand preferences

    func resetBrandPreferences() {
        favoriteBrands.removeAll()
        hiddenBrands.removeAll()
    }

    // MARK: Retailer preferences

    func isPreferredRetailer(_ merchant: String) -> Bool {
        preferredRetailers.contains(merchant)
    }

    func togglePreferredRetailer(_ merchant: String) {
        if preferredRetailers.contains(merchant) {
            preferredRetailers.remove(merchant)
        } else {
            preferredRetailers.insert(merchant)
        }
    }

    func resetRetailerPreferences() {
        preferredRetailers.removeAll()
    }

    // MARK: Deals

    func saveDeal(title: String, category: FilterCategory?, merchant: String, url: URL, note: String, promoCode: String? = nil) {
        let deal = DealRecord(
            title: title,
            category: category,
            merchant: merchant,
            url: url,
            note: note,
            isAmazonFirst: merchant.localizedCaseInsensitiveContains("amazon"),
            promoCode: promoCode
        )
        savedDeals.removeAll { $0.url == url && $0.title == title }
        savedDeals.insert(deal, at: 0)
    }

    /// Saved deals ordered so Amazon affiliate offers always come first.
    func amazonFirstDeals() -> [DealRecord] {
        savedDeals.sorted { lhs, rhs in
            if lhs.isAmazonFirst != rhs.isAmazonFirst { return lhs.isAmazonFirst }
            return lhs.timestamp > rhs.timestamp
        }
    }

    /// Built-in offers so the Deals screen has content out of the box. These are
    /// not persisted — they're merged with the user's saved deals for display.
    func curatedDeals() -> [DealRecord] {
        [
            DealRecord(
                title: "Shop Filters on Amazon",
                category: nil,
                merchant: "Amazon",
                url: ExternalLinks.amazonReferralBase,
                note: "Oil, air & cabin filters",
                isAmazonFirst: true
            ),
            DealRecord(
                title: "eBay Parts & Accessories Coupon",
                category: nil,
                merchant: "eBay",
                url: ExternalLinks.ebayCoupon,
                note: "Coupon savings on parts",
                isAmazonFirst: false
            ),
            DealRecord(
                title: "Up to 27% Off Portable Power",
                category: nil,
                merchant: "Amazon",
                url: ExternalLinks.bluettiAmazon,
                note: "Bluetti generators",
                isAmazonFirst: true
            ),
            DealRecord(
                title: "12% Off Tires at SimpleTire",
                category: .tires,
                merchant: "SimpleTire",
                url: ExternalLinks.simpleTire,
                note: "Code BRYAN12 at checkout",
                isAmazonFirst: false,
                promoCode: "BRYAN12"
            ),
            DealRecord(
                title: "Discount Codes & Deals",
                category: nil,
                merchant: "Linktree",
                url: ExternalLinks.teslaFiLinks,
                note: "Discount codes and deals on one page",
                isAmazonFirst: false
            )
        ]
    }

    /// Curated offers plus the user's saved deals, de-duplicated by link and
    /// ordered so Amazon affiliate offers always come first.
    func featuredDeals() -> [DealRecord] {
        var seen = Set<URL>()
        let combined = (curatedDeals() + savedDeals).filter { seen.insert($0.url).inserted }
        return combined.sorted { lhs, rhs in
            if lhs.isAmazonFirst != rhs.isAmazonFirst { return lhs.isAmazonFirst }
            return lhs.timestamp > rhs.timestamp
        }
    }

    /// Promotional lookup sources for a category. No curated sources yet.
    func categoryLookupSources(for vehicle: VehicleSpec, category: FilterCategory) -> [LiveLookupSource] {
        guard category == .tires else { return [] }

        let query = "\(vehicle.year) \(vehicle.make) \(vehicle.model) tires"
        return [
            LiveLookupSource(
                id: "ntb-tires",
                title: "NTB (Affiliate)",
                subtitle: "Brand-name tires at the guaranteed lowest price, fitted",
                url: ExternalLinks.ntbTires
            ),
            LiveLookupSource(
                id: "simpletire-12",
                title: "SimpleTire — 12% off with BRYAN12",
                subtitle: "Enter the code at checkout; it is not carried by the link",
                url: ExternalLinks.simpleTire
            ),
            LiveLookupSource(
                id: "tire-rack-specs",
                title: "Tire Rack",
                subtitle: "Independent test data and reviews for this size",
                url: ExternalLinks.sourceSearch(domain: "tirerack.com", query: query)
            )
        ]
    }

    // MARK: Fitment feedback & reporting

    /// Quick thumbs-up: the user confirms a recommended part actually fit.
    /// Kept locally so it shows up under Settings > Confirmed Fitment.
    func confirmFitment(brand: String, partNumber: String?, vehicle: VehicleSpec, category: FilterCategory) {
        fitmentFeedback.insert(
            FitmentRecord(verdict: .confirmed, brand: brand, partNumber: partNumber, vehicle: vehicle, category: category, note: nil),
            at: 0
        )
    }

    /// Reports a wrong, non-fitting, or missing filter recommendation. This is
    /// the app's "self-healing" feedback loop: the report is kept locally (so
    /// the user can see what they've flagged under Settings > Confirmed
    /// Fitment) and also sent as an anonymous, structured analytics event so
    /// catalog data can be corrected as real usage surfaces bad entries —
    /// there's no live backend behind this yet, so a human still reviews the
    /// events and pushes the fix, but every report makes the next catalog
    /// update more targeted instead of guesswork.
    func reportFilterIssue(
        reason: FilterIssueReason,
        brand: String,
        partNumber: String?,
        vehicle: VehicleSpec,
        category: FilterCategory,
        confidence: FitConfidence?,
        note: String?
    ) {
        let trimmedNote = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        let noteParts = [reason.label, (trimmedNote?.isEmpty == false ? trimmedNote : nil)].compactMap { $0 }
        fitmentFeedback.insert(
            FitmentRecord(
                verdict: .rejected,
                brand: brand,
                partNumber: partNumber,
                vehicle: vehicle,
                category: category,
                note: noteParts.joined(separator: " — ")
            ),
            at: 0
        )

        Analytics.logEvent("filter_issue_reported", parameters: [
            "reason": reason.rawValue,
            "category": category.rawValue,
            "brand": brand,
            "part_number": partNumber ?? "none",
            "confidence": confidence?.rawValue ?? "none",
            "make": vehicle.make,
            "model": vehicle.model,
            "year": vehicle.year,
            "engine": vehicle.engine
        ])
    }

    // MARK: Service log

    func markOilChanged(for vehicle: VehicleSpec, mileage: Int) {
        logService(.oilChange, for: vehicle, kilometres: Distance.kilometres(fromMiles: mileage))
    }

    /// One-tap oil change: records it in history at the vehicle's current odometer
    /// AND resets the service interval (last-change reading and date) so the
    /// maintenance plan immediately reflects the work. Returns the reading in
    /// kilometres so callers can surface a confirmation.
    @discardableResult
    func logOilChangeNow(for vehicle: VehicleSpec) -> Int {
        var profile = serviceProfile(for: vehicle)
        let kilometres = profile.currentKilometres
        profile.lastOilChangeKilometres = kilometres
        profile.lastOilChangeDate = Date()
        updateServiceProfile(profile, for: vehicle)
        logService(.oilChange, for: vehicle, kilometres: kilometres)
        refreshReminders()
        return kilometres
    }

    /// Records a maintenance entry at an odometer reading in kilometres and persists the log.
    func logService(
        _ type: ServiceType,
        for vehicle: VehicleSpec,
        kilometres: Int,
        cost: Double? = nil,
        note: String? = nil
    ) {
        let record = ServiceLogRecord(
            type: type,
            note: (note?.isEmpty == false ? note! : type.title),
            kilometres: kilometres,
            cost: cost
        )
        serviceLog[vehicle.id, default: []].insert(record, at: 0)
        persistServiceLog()
    }

    func serviceHistory(for vehicle: VehicleSpec) -> [ServiceLogRecord] {
        (serviceLog[vehicle.id] ?? []).sorted { $0.timestamp > $1.timestamp }
    }

    func deleteServiceRecord(_ record: ServiceLogRecord, for vehicle: VehicleSpec) {
        serviceLog[vehicle.id]?.removeAll { $0.id == record.id }
        if serviceLog[vehicle.id]?.isEmpty == true { serviceLog[vehicle.id] = nil }
        persistServiceLog()
    }

    // MARK: Data management

    func exportDataSummary() -> String {
        var lines: [String] = ["FilterFit Garage Summary"]
        if let vehicle = selectedVehicle {
            lines.append("Current vehicle: \(vehicle.displayName)")
        }
        lines.append("Recent lookups: \(recentLookups.count)")
        lines.append("Saved parts: \(savedParts.count)")
        lines.append("Saved deals: \(savedDeals.count)")
        lines.append("Confirmed fitment records: \(fitmentFeedback.count)")
        if !favoriteBrands.isEmpty {
            lines.append("Favorite brands: \(favoriteBrands.sorted().joined(separator: ", "))")
        }
        if !hiddenBrands.isEmpty {
            lines.append("Hidden brands: \(hiddenBrands.sorted().joined(separator: ", "))")
        }
        if !preferredRetailers.isEmpty {
            lines.append("Preferred retailers: \(preferredRetailers.sorted().joined(separator: ", "))")
        }
        return lines.joined(separator: "\n")
    }

    func clearUserData() {
        favoriteBrands.removeAll()
        hiddenBrands.removeAll()
        preferredRetailers.removeAll()
        savedParts.removeAll()
        fitmentFeedback.removeAll()
        savedDeals.removeAll()
        serviceLog.removeAll()
        persistServiceLog()
    }
}
