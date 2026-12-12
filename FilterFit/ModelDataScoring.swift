import Foundation

/// How serious one complaint is. A complaint takes the highest tier that applies, and
/// tiers are never added together. The weights are FilterFit's own, not NHTSA's.
enum ComplaintSeverity: CaseIterable {
    case death
    case injury
    case crashOrFire
    case other

    var weight: Int {
        switch self {
        case .death: return 5
        case .injury: return 3
        case .crashOrFire: return 2
        case .other: return 1
        }
    }

    static func of(_ complaint: NHTSAComplaint) -> ComplaintSeverity {
        if complaint.deaths > 0 { return .death }
        if complaint.injuries > 0 { return .injury }
        if complaint.crash || complaint.fire { return .crashOrFire }
        return .other
    }
}

/// How much complaint evidence sits behind a model year. The bands are FilterFit's own.
enum EvidenceLevel: Equatable {
    case noComplaints
    case limited
    case moderate
    case broad

    init(complaintCount: Int) {
        if complaintCount <= 0 {
            self = .noComplaints
        } else if complaintCount < 25 {
            self = .limited
        } else if complaintCount < 100 {
            self = .moderate
        } else {
            self = .broad
        }
    }
}

/// Complaint totals for one model year. These are counts and severity only. There is
/// no per-vehicle rate, because production counts are not loaded yet.
struct ComplaintSummary: Equatable {
    let total: Int
    let deathCount: Int
    let injuryCount: Int
    let crashOrFireCount: Int
    let otherCount: Int

    init(_ complaints: [NHTSAComplaint]) {
        var counts: [ComplaintSeverity: Int] = [:]
        for complaint in complaints {
            counts[ComplaintSeverity.of(complaint), default: 0] += 1
        }
        total = complaints.count
        deathCount = counts[.death] ?? 0
        injuryCount = counts[.injury] ?? 0
        crashOrFireCount = counts[.crashOrFire] ?? 0
        otherCount = counts[.other] ?? 0
    }

    /// Each complaint's tier weight, added up.
    var weightedTotal: Int {
        let death = deathCount * ComplaintSeverity.death.weight
        let injury = injuryCount * ComplaintSeverity.injury.weight
        let crashOrFire = crashOrFireCount * ComplaintSeverity.crashOrFire.weight
        let other = otherCount * ComplaintSeverity.other.weight
        return death + injury + crashOrFire + other
    }

    /// The average weight per complaint, from 1 to 5. Zero when there are no complaints.
    var averageSeverity: Double {
        total == 0 ? 0 : Double(weightedTotal) / Double(total)
    }

    var evidence: EvidenceLevel {
        EvidenceLevel(complaintCount: total)
    }
}

/// One system named in complaints, and how many complaints name it.
struct SystemTally: Equatable, Identifiable {
    /// NHTSA's wording, upper case, such as "AIR BAGS".
    let name: String
    let count: Int
    /// How many of those complaints also reported an injury or a death.
    let injuryOrDeathCount: Int

    var id: String { name }

    /// The name as a sentence, such as "Air bags".
    var displayName: String {
        let lower = name.lowercased()
        guard let first = lower.first else { return lower }
        return first.uppercased() + String(lower.dropFirst())
    }
}

enum ComplaintSystems {
    /// The systems one complaint names. NHTSA lists them in one comma-separated field,
    /// so each is trimmed, upper-cased and kept once per complaint.
    static func names(in complaint: NHTSAComplaint) -> [String] {
        var names: [String] = []
        for piece in complaint.components.split(separator: ",") {
            let name = String(piece).trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            if !name.isEmpty && !names.contains(name) {
                names.append(name)
            }
        }
        return names
    }

    /// Systems ranked by complaint count, then by name. A complaint counts once for each
    /// system it names.
    static func tally(_ complaints: [NHTSAComplaint], limit: Int? = nil) -> [SystemTally] {
        var totals: [String: Accumulator] = [:]
        for complaint in complaints {
            let severe = complaint.deaths > 0 || complaint.injuries > 0
            for name in names(in: complaint) {
                var entry = totals[name, default: Accumulator()]
                entry.count += 1
                if severe {
                    entry.injuryOrDeath += 1
                }
                totals[name] = entry
            }
        }
        let ranked = totals
            .map { SystemTally(name: $0.key, count: $0.value.count, injuryOrDeathCount: $0.value.injuryOrDeath) }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.name < rhs.name
            }
        guard let limit else { return ranked }
        return Array(ranked.prefix(limit))
    }

    private struct Accumulator {
        var count = 0
        var injuryOrDeath = 0
    }
}

/// Recall campaigns for one model year, newest first, with the flags NHTSA sets on them.
struct RecallExposure: Equatable {
    let campaigns: [NHTSARecall]

    init(_ recalls: [NHTSARecall]) {
        var seen = Set<String>()
        var unique: [NHTSARecall] = []
        for recall in recalls {
            // NHTSA can repeat a campaign across rows, so each campaign number counts once.
            if !recall.campaignNumber.isEmpty && !seen.insert(recall.campaignNumber).inserted {
                continue
            }
            unique.append(recall)
        }
        campaigns = unique.sorted { lhs, rhs in
            let left = NHTSADate.parse(lhs.reportDate) ?? .distantPast
            let right = NHTSADate.parse(rhs.reportDate) ?? .distantPast
            if left != right { return left > right }
            return lhs.campaignNumber < rhs.campaignNumber
        }
    }

    var count: Int { campaigns.count }
    var doNotDriveCount: Int { campaigns.filter { $0.doNotDrive }.count }
    var parkOutsideCount: Int { campaigns.filter { $0.parkOutside }.count }
    var overTheAirCount: Int { campaigns.filter { $0.overTheAirUpdate }.count }
}

/// Reads NHTSA's day-first recall dates, such as "19/11/2014". The date is built in the
/// device's time zone, so the day shown is the day that was written.
enum NHTSADate {
    static func parse(_ text: String?) -> Date? {
        guard let text else { return nil }
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: "/")
        guard parts.count == 3,
              let day = Int(parts[0]),
              let month = Int(parts[1]),
              let year = Int(parts[2]),
              (1...31).contains(day),
              (1...12).contains(month),
              year >= 1900 else {
            return nil
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar.date(from: DateComponents(year: year, month: month, day: day))
    }
}
