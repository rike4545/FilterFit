import Foundation

/// One NHTSA owner complaint. Every field is read tolerantly, so a missing or null
/// value takes a neutral default instead of dropping the record.
struct NHTSAComplaint: Decodable, Equatable {
    /// NHTSA's system list for the complaint: comma-separated, upper case.
    let components: String
    let crash: Bool
    let fire: Bool
    let deaths: Int
    let injuries: Int

    private enum CodingKeys: String, CodingKey {
        case components
        case crash
        case fire
        case deaths = "numberOfDeaths"
        case injuries = "numberOfInjuries"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        components = try container.decodeIfPresent(String.self, forKey: .components) ?? ""
        crash = try container.decodeIfPresent(Bool.self, forKey: .crash) ?? false
        fire = try container.decodeIfPresent(Bool.self, forKey: .fire) ?? false
        deaths = try container.decodeIfPresent(Int.self, forKey: .deaths) ?? 0
        injuries = try container.decodeIfPresent(Int.self, forKey: .injuries) ?? 0
    }
}

/// One NHTSA recall campaign for a make, model and model year.
struct NHTSARecall: Decodable, Equatable {
    let campaignNumber: String
    let component: String
    /// Day-first text from NHTSA, such as "19/11/2014".
    let reportDate: String?
    let summary: String
    let consequence: String
    let remedy: String
    /// NHTSA's "Do Not Drive" advisory.
    let doNotDrive: Bool
    /// NHTSA's "Park Outside" advisory.
    let parkOutside: Bool
    let overTheAirUpdate: Bool

    private enum CodingKeys: String, CodingKey {
        case campaignNumber = "NHTSACampaignNumber"
        case component = "Component"
        case reportDate = "ReportReceivedDate"
        case summary = "Summary"
        case consequence = "Consequence"
        case remedy = "Remedy"
        case doNotDrive = "parkIt"
        case parkOutside = "parkOutSide"
        case overTheAirUpdate
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        campaignNumber = try container.decodeIfPresent(String.self, forKey: .campaignNumber) ?? ""
        component = try container.decodeIfPresent(String.self, forKey: .component) ?? ""
        reportDate = try container.decodeIfPresent(String.self, forKey: .reportDate)
        summary = try container.decodeIfPresent(String.self, forKey: .summary) ?? ""
        consequence = try container.decodeIfPresent(String.self, forKey: .consequence) ?? ""
        remedy = try container.decodeIfPresent(String.self, forKey: .remedy) ?? ""
        doNotDrive = try container.decodeIfPresent(Bool.self, forKey: .doNotDrive) ?? false
        parkOutside = try container.decodeIfPresent(Bool.self, forKey: .parkOutside) ?? false
        overTheAirUpdate = try container.decodeIfPresent(Bool.self, forKey: .overTheAirUpdate) ?? false
    }
}

/// The `results` list that NHTSA's APIs return. A record that does not decode is
/// skipped, so one malformed row does not empty the whole list.
struct NHTSAResults<Item: Decodable>: Decodable {
    let items: [Item]

    private enum CodingKeys: String, CodingKey {
        case results
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rows = try container.decodeIfPresent([LossyRow<Item>].self, forKey: .results) ?? []
        items = rows.compactMap { $0.value }
    }
}

private struct LossyRow<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}

/// One row of NHTSA's vPIC `DecodeVinValues` response. The raw keys are vPIC's own.
private struct VINDecodeRow: Decodable {
    let plantCountry: String?
    let plantState: String?
    let plantCity: String?
    let plantCompany: String?
    let make: String?
    let model: String?
    let modelYear: String?

    private enum CodingKeys: String, CodingKey {
        case plantCountry = "PlantCountry"
        case plantState = "PlantState"
        case plantCity = "PlantCity"
        case plantCompany = "PlantCompanyName"
        case make = "Make"
        case model = "Model"
        case modelYear = "ModelYear"
    }
}

private struct VINDecodeResponse: Decodable {
    let results: [VINDecodeRow]?

    private enum CodingKeys: String, CodingKey {
        case results = "Results"
    }
}

/// Where a VIN was assembled, from NHTSA's vPIC decoder, plus the make, model and year
/// the same VIN decodes to. An empty string means the decoder had nothing for it.
struct AssemblyRecord: Equatable {
    let country: String
    let state: String
    let city: String
    let plant: String
    let decodedMake: String
    let decodedModel: String
    let decodedModelYear: String

    var hasPlant: Bool {
        !(country.isEmpty && state.isEmpty && city.isEmpty && plant.isEmpty)
    }

    /// The make, model and year the VIN decodes to, such as "2011 TOYOTA Camry".
    var decodedSummary: String {
        [decodedModelYear, decodedMake, decodedModel]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// Whether the VIN decodes to a different model year than the vehicle selected.
    func differs(fromModelYear year: Int) -> Bool {
        guard let decoded = Int(decodedModelYear) else { return false }
        return decoded != year
    }

    fileprivate init(row: VINDecodeRow) {
        country = AssemblyRecord.clean(row.plantCountry)
        state = AssemblyRecord.clean(row.plantState)
        city = AssemblyRecord.clean(row.plantCity)
        plant = AssemblyRecord.clean(row.plantCompany)
        decodedMake = AssemblyRecord.clean(row.make)
        decodedModel = AssemblyRecord.clean(row.model)
        decodedModelYear = AssemblyRecord.clean(row.modelYear)
    }

    private static func clean(_ value: String?) -> String {
        (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Loads NHTSA's public records for one model year. Each request uses the same URL
/// that `ExternalLinks` builds for the source links, so the page a person opens is
/// the page the numbers came from.
struct ModelDataService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func complaints(make: String, model: String, year: Int) async throws -> [NHTSAComplaint] {
        let data = try await fetch(ExternalLinks.nhtsaComplaints(make: make, model: model, year: year))
        return try Self.parseComplaints(data)
    }

    func recalls(make: String, model: String, year: Int) async throws -> [NHTSARecall] {
        let data = try await fetch(ExternalLinks.nhtsaRecalls(make: make, model: model, year: year))
        return try Self.parseRecalls(data)
    }

    func assembly(vin: String) async throws -> AssemblyRecord {
        let data = try await fetch(ExternalLinks.nhtsaVINPlant(vin: vin))
        return try Self.parseAssembly(data)
    }

    static func parseComplaints(_ data: Data) throws -> [NHTSAComplaint] {
        try JSONDecoder().decode(NHTSAResults<NHTSAComplaint>.self, from: data).items
    }

    static func parseRecalls(_ data: Data) throws -> [NHTSARecall] {
        try JSONDecoder().decode(NHTSAResults<NHTSARecall>.self, from: data).items
    }

    static func parseAssembly(_ data: Data) throws -> AssemblyRecord {
        let response = try JSONDecoder().decode(VINDecodeResponse.self, from: data)
        guard let row = response.results?.first else {
            throw URLError(.cannotParseResponse)
        }
        return AssemblyRecord(row: row)
    }

    private func fetch(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, 200..<300 ~= http.statusCode else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}
