import Foundation
import Testing
@testable import FilterFit

/// Decoding of the NHTSA responses the Model Data tab reads. The fixtures are trimmed
/// copies of live responses where the values were checked live. Values that were only
/// exercised as logic are marked as such in the test.
struct ModelDataParsingTests {

    @Test func complaintsSkipRecordsThatDoNotDecode() throws {
        let json = """
        {"count":3,"message":"Results returned successfully","results":[
          {"odiNumber":10001,"components":"AIR BAGS, ENGINE","crash":true,"fire":false,"numberOfInjuries":1,"numberOfDeaths":0},
          {"odiNumber":10002,"components":null,"crash":false,"fire":true},
          {"odiNumber":10003,"components":5,"crash":false,"fire":false}
        ]}
        """
        let complaints = try ModelDataService.parseComplaints(Data(json.utf8))
        #expect(complaints.count == 2)
        #expect(complaints[0].components == "AIR BAGS, ENGINE")
        #expect(complaints[0].crash)
        #expect(complaints[0].injuries == 1)
        #expect(complaints[1].components == "")
        #expect(complaints[1].fire)
    }

    @Test func recallsReadFlagsAndReportDates() throws {
        // The campaign number, component and date match the live 2011 Camry record.
        // The flag values are fixture values, chosen to exercise the decoder.
        let json = """
        {"Count":2,"Message":"Results returned successfully","results":[
          {"NHTSACampaignNumber":"14V743000","Component":"SEATS:FRONT ASSEMBLY:SEAT HEATER/COOLER","ReportReceivedDate":"19/11/2014","Summary":"s","Consequence":"c","Remedy":"r","parkIt":false,"parkOutSide":false,"overTheAirUpdate":true},
          {"NHTSACampaignNumber":"11V001000","Component":"ENGINE","ReportReceivedDate":"02/01/2011","parkIt":true,"parkOutSide":false,"overTheAirUpdate":false}
        ]}
        """
        let recalls = try ModelDataService.parseRecalls(Data(json.utf8))
        #expect(recalls.count == 2)
        #expect(recalls[0].campaignNumber == "14V743000")
        #expect(recalls[0].component == "SEATS:FRONT ASSEMBLY:SEAT HEATER/COOLER")
        #expect(recalls[0].reportDate == "19/11/2014")
        #expect(recalls[0].overTheAirUpdate)
        #expect(recalls[1].doNotDrive)
        #expect(recalls[1].remedy == "")
    }

    @Test func assemblyPlantComesFromTheDecodeRow() throws {
        // The plant fields match a live vPIC response for VIN 4T1BF1FK5CU000001.
        let json = """
        {"Count":1,"Message":"Results returned successfully","SearchCriteria":"VIN:4T1BF1FK5CU000001","Results":[
          {"PlantCountry":"UNITED STATES (USA)","PlantState":"KENTUCKY","PlantCity":"GEORGETOWN","PlantCompanyName":"Toyota Motor Manufacturing, Kentucky, Inc."}
        ]}
        """
        let record = try ModelDataService.parseAssembly(Data(json.utf8))
        #expect(record.country == "UNITED STATES (USA)")
        #expect(record.state == "KENTUCKY")
        #expect(record.city == "GEORGETOWN")
        #expect(record.plant == "Toyota Motor Manufacturing, Kentucky, Inc.")
        #expect(record.hasPlant)
    }

    @Test func assemblyWithBlankPlantFieldsHasNoPlant() throws {
        let json = #"{"Results":[{"PlantCountry":"","PlantState":null,"PlantCity":"","PlantCompanyName":""}]}"#
        let record = try ModelDataService.parseAssembly(Data(json.utf8))
        #expect(record.hasPlant == false)
    }

    @Test func decodedModelYearIsComparedWithTheSelectedVehicle() throws {
        // Logic fixture: the model year and names are not from a live response.
        let json = #"{"Results":[{"PlantCountry":"UNITED STATES (USA)","ModelYear":"2012","Make":"TOYOTA","Model":"Camry"}]}"#
        let record = try ModelDataService.parseAssembly(Data(json.utf8))
        #expect(record.decodedSummary == "2012 TOYOTA Camry")
        #expect(record.differs(fromModelYear: 2011))
        #expect(record.differs(fromModelYear: 2012) == false)
    }

    @Test func assemblyWithNoResultRowThrows() {
        #expect(throws: URLError.self) {
            _ = try ModelDataService.parseAssembly(Data(#"{"Results":[]}"#.utf8))
        }
    }

    @Test func complaintLinkCarriesMakeModelAndYear() {
        let url = ExternalLinks.nhtsaComplaints(make: "Toyota", model: "Camry", year: 2011)
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        #expect(url.host == "api.nhtsa.gov")
        #expect(items.contains(URLQueryItem(name: "make", value: "Toyota")))
        #expect(items.contains(URLQueryItem(name: "model", value: "Camry")))
        #expect(items.contains(URLQueryItem(name: "modelYear", value: "2011")))
    }

    @Test func vinPlantLinkKeepsOnlyVINCharacters() {
        let url = ExternalLinks.nhtsaVINPlant(vin: "4t1-bf1fk5cu000001/../")
        #expect(url.absoluteString == "https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/4T1BF1FK5CU000001?format=json")
    }
}
