import Foundation

/// A signed change in temperature. Changing scales never applies an offset.
public struct TemperatureDifference: Hashable, Comparable, Sendable {
    public let kelvin: Double
    public var celsius: Double { kelvin }
    public var fahrenheit: Double { kelvin * 1.8 }

    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.kelvin < rhs.kelvin
    }

    public static prefix func - (change: Self) -> Self {
        Self(kelvin: -change.kelvin)
    }
}

extension Measurement where UnitType == UnitTemperature {
    /// The signed change from the earlier temperature to this one.
    public func difference(from earlier: Self) -> TemperatureDifference {
        // Converting both readings first can lose small changes or round a 180 °F rise past 100 K.
        if unit == earlier.unit {
            switch unit {
            case .fahrenheit: return TemperatureDifference(kelvin: (value - earlier.value) / 1.8)
            case .celsius, .kelvin: return TemperatureDifference(kelvin: value - earlier.value)
            default: break
            }
        }
        return TemperatureDifference(kelvin: converted(to: .kelvin).value - earlier.converted(to: .kelvin).value)
    }
}

extension DimensionalMeasurement {
    /// The signed change from the earlier temperature, or `nil` unless both values are temperatures.
    public func difference(from earlier: Self) -> TemperatureDifference? {
        guard dimensions == .temperature, earlier.dimensions == .temperature else { return nil }
        return TemperatureDifference(kelvin: value - earlier.value)
    }
}
