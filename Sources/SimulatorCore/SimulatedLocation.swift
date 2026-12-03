import Foundation

/// A point on the map, as `simctl location set` takes it.
public struct Coordinate: Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double

    /// Nil when out of range. simctl accepts such values without an error, so they are caught here.
    public init?(latitude: Double, longitude: Double) {
        guard (-90...90).contains(latitude), (-180...180).contains(longitude) else { return nil }
        self.latitude = latitude
        self.longitude = longitude
    }

    public init?(latitude: String, longitude: String) {
        guard let latitude = Self.number(latitude), let longitude = Self.number(longitude) else { return nil }
        self.init(latitude: latitude, longitude: longitude)
    }

    /// Reads a pair such as "-23.5505, -46.6333", the way map sites copy it.
    public init?(pair: String) {
        let parts = pair.split(separator: ",", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        self.init(latitude: String(parts[0]), longitude: String(parts[1]))
    }

    /// A decimal comma is accepted, since many keyboards and locales use one.
    private static func number(_ text: String) -> Double? {
        Double(text.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: "."))
    }

    /// Always with a decimal point, whatever the Mac's locale.
    public var argument: String { "\(latitude),\(longitude)" }
}

/// What the Location menu can set. The raw value is what Preferences keeps for each device.
public enum SimulatedLocation: Equatable, Sendable, RawRepresentable {
    case none
    case custom(Coordinate)
    case scenario(String)

    /// The scenarios every iOS runtime ships, named as `simctl location list` names them.
    public static let scenarios = ["Apple", "City Run", "City Bicycle Ride", "Freeway Drive"]

    public init?(rawValue: String) {
        if rawValue == "none" {
            self = .none
        } else if rawValue.hasPrefix("custom:"), let point = Coordinate(pair: String(rawValue.dropFirst(7))) {
            self = .custom(point)
        } else if rawValue.hasPrefix("scenario:") {
            self = .scenario(String(rawValue.dropFirst(9)))
        } else {
            return nil
        }
    }

    public var rawValue: String {
        switch self {
        case .none: "none"
        case .custom(let point): "custom:\(point.argument)"
        case .scenario(let name): "scenario:\(name)"
        }
    }

    func arguments(_ udid: String) -> [String] {
        switch self {
        case .none: ["location", udid, "clear"]
        case .custom(let point): ["location", udid, "set", point.argument]
        case .scenario(let name): ["location", udid, "run", name]
        }
    }
}

extension Simctl {
    /// Lasts until the device shuts down.
    public func setLocation(_ udid: String, _ location: SimulatedLocation) async throws {
        try await run(location.arguments(udid))
    }
}
