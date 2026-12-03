import Testing
@testable import SimulatorCore

struct SimulatedLocationTests {
    @Test func readsCoordinates() {
        #expect(Coordinate(pair: " -23.5505, -46.6333\n")?.argument == "-23.5505,-46.6333")
        #expect(Coordinate(latitude: "-23,5505", longitude: "-46,6333")?.argument == "-23.5505,-46.6333")
        #expect(Coordinate(latitude: "90", longitude: "-180") != nil)
    }

    @Test(arguments: ["", "1", "1,2,3", "a,b", "91,0", "0,181", "nan,0", "inf,0"])
    func refusesBadPairs(_ text: String) {
        #expect(Coordinate(pair: text) == nil)
    }

    @Test func survivesBeingSaved() throws {
        let point = try #require(Coordinate(latitude: -23.5505, longitude: -46.6333))
        for location in [SimulatedLocation.none, .custom(point), .scenario("City Run")] {
            #expect(SimulatedLocation(rawValue: location.rawValue) == location)
        }
        #expect(SimulatedLocation(rawValue: "custom:91,0") == nil)
        #expect(SimulatedLocation(rawValue: "") == nil)
    }

    @Test func buildsSimctlArguments() throws {
        let point = try #require(Coordinate(latitude: 1.5, longitude: -2))
        #expect(SimulatedLocation.none.arguments("U") == ["location", "U", "clear"])
        #expect(SimulatedLocation.custom(point).arguments("U") == ["location", "U", "set", "1.5,-2.0"])
        #expect(SimulatedLocation.scenario("City Run").arguments("U") == ["location", "U", "run", "City Run"])
    }
}
