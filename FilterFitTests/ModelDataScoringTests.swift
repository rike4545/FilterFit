import Foundation
import Testing
@testable import FilterFit

/// The scoring rules behind the Model Data tab. Pure functions, no network.
struct ModelDataScoringTests {

    private func complaint(
        _ components: String = "ENGINE",
        crash: Bool = false,
        fire: Bool = false,
        injuries: Int = 0,
        deaths: Int = 0
    ) throws -> NHTSAComplaint {
        let json = """
        {"components":"\(components)","crash":\(crash),"fire":\(fire),"numberOfInjuries":\(injuries),"numberOfDeaths":\(deaths)}
        """
        return try JSONDecoder().decode(NHTSAComplaint.self, from: Data(json.utf8))
    }

    private func recall(
        _ number: String,
        date: String,
        doNotDrive: Bool = false,
        overTheAir: Bool = false
    ) throws -> NHTSARecall {
        let json = """
        {"NHTSACampaignNumber":"\(number)","Component":"ENGINE","ReportReceivedDate":"\(date)","parkIt":\(doNotDrive),"parkOutSide":false,"overTheAirUpdate":\(overTheAir)}
        """
        return try JSONDecoder().decode(NHTSARecall.self, from: Data(json.utf8))
    }

    // MARK: Severity tiers

    @Test func deathOutranksInjuryAndCrash() throws {
        let deadly = try complaint(crash: true, injuries: 2, deaths: 1)
        #expect(ComplaintSeverity.of(deadly) == .death)
        #expect(ComplaintSeverity.death.weight == 5)
    }

    @Test func injuryTakesItsOwnTierWithoutAddingTheCrash() throws {
        let injured = try complaint(crash: true, injuries: 1)
        #expect(ComplaintSeverity.of(injured) == .injury)
        #expect(ComplaintSeverity.injury.weight == 3)
    }

    @Test func crashOrFireIsTierTwo() throws {
        let fire = try complaint(fire: true)
        let crash = try complaint(crash: true)
        #expect(ComplaintSeverity.of(fire) == .crashOrFire)
        #expect(ComplaintSeverity.of(crash) == .crashOrFire)
        #expect(ComplaintSeverity.crashOrFire.weight == 2)
    }

    @Test func aComplaintWithNoHarmIsTierOne() throws {
        let plain = try complaint()
        #expect(ComplaintSeverity.of(plain) == .other)
        #expect(ComplaintSeverity.other.weight == 1)
    }

    // MARK: Summary and evidence

    @Test func summaryCountsEachTierAndWeightsThem() throws {
        let complaints = try [
            complaint(deaths: 1),
            complaint(injuries: 1),
            complaint(fire: true),
            complaint(),
            complaint()
        ]
        let summary = ComplaintSummary(complaints)
        #expect(summary.total == 5)
        #expect(summary.deathCount == 1)
        #expect(summary.injuryCount == 1)
        #expect(summary.crashOrFireCount == 1)
        #expect(summary.otherCount == 2)
        #expect(summary.weightedTotal == 12)
        #expect(abs(summary.averageSeverity - 2.4) < 0.0001)
    }

    @Test func anEmptySummaryHasNoAverageAndNoEvidence() {
        let summary = ComplaintSummary([])
        #expect(summary.total == 0)
        #expect(summary.averageSeverity == 0)
        #expect(summary.evidence == .noComplaints)
    }

    @Test func evidenceBandsFollowTheComplaintCount() {
        #expect(EvidenceLevel(complaintCount: 0) == .noComplaints)
        #expect(EvidenceLevel(complaintCount: 1) == .limited)
        #expect(EvidenceLevel(complaintCount: 24) == .limited)
        #expect(EvidenceLevel(complaintCount: 25) == .moderate)
        #expect(EvidenceLevel(complaintCount: 99) == .moderate)
        #expect(EvidenceLevel(complaintCount: 100) == .broad)
    }

    // MARK: Systems

    @Test func systemNamesAreTrimmedUppercasedAndKeptOnce() throws {
        let messy = try complaint(" air bags, AIR BAGS ,engine")
        #expect(ComplaintSystems.names(in: messy) == ["AIR BAGS", "ENGINE"])
    }

    @Test func blankPiecesAreIgnored() throws {
        let blanks = try complaint("ENGINE,, ,")
        #expect(ComplaintSystems.names(in: blanks) == ["ENGINE"])
    }

    @Test func tallyCountsEachComplaintOncePerSystemAndRanksThem() throws {
        let complaints = try [
            complaint("AIR BAGS, ENGINE", injuries: 1),
            complaint("ENGINE"),
            complaint("SUSPENSION")
        ]
        let tally = ComplaintSystems.tally(complaints)
        #expect(tally.map(\.name) == ["ENGINE", "AIR BAGS", "SUSPENSION"])
        #expect(tally[0].count == 2)
        #expect(tally[0].injuryOrDeathCount == 1)
        #expect(tally[1].injuryOrDeathCount == 1)
        #expect(tally[2].injuryOrDeathCount == 0)
    }

    @Test func tallyLimitKeepsTheTopSystems() throws {
        let complaints = try [
            complaint("ENGINE"),
            complaint("ENGINE"),
            complaint("AIR BAGS")
        ]
        let top = ComplaintSystems.tally(complaints, limit: 1)
        #expect(top.map(\.name) == ["ENGINE"])
    }

    @Test func systemNamesReadAsSentences() throws {
        let airBags = try [complaint("AIR BAGS")]
        #expect(ComplaintSystems.tally(airBags).first?.displayName == "Air bags")
    }

    // MARK: Recalls

    @Test func recallExposureCountsFlagsOnceAndSortsNewestFirst() throws {
        let recalls = try [
            recall("11V001000", date: "02/01/2011", doNotDrive: true),
            recall("14V743000", date: "19/11/2014", overTheAir: true),
            recall("11V001000", date: "02/01/2011", doNotDrive: true)
        ]
        let exposure = RecallExposure(recalls)
        #expect(exposure.count == 2)
        #expect(exposure.doNotDriveCount == 1)
        #expect(exposure.overTheAirCount == 1)
        #expect(exposure.campaigns.first?.campaignNumber == "14V743000")
    }

    // MARK: Dates

    @Test func recallDatesReadDayFirst() throws {
        let date = try #require(NHTSADate.parse("19/11/2014"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        #expect(parts.day == 19)
        #expect(parts.month == 11)
        #expect(parts.year == 2014)
    }

    @Test func recallDatesRejectOtherLayoutsAndImpossibleDays() {
        #expect(NHTSADate.parse("11/19/2014") == nil)
        #expect(NHTSADate.parse("2014-11-19") == nil)
        #expect(NHTSADate.parse("32/01/2014") == nil)
        #expect(NHTSADate.parse(nil) == nil)
    }
}
