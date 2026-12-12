import Foundation

/// A type-erased measurement that can be converted to a specific unit type
public struct DimensionalMeasurement: Equatable, Hashable, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    /// The value of the quantity in coherent SI units
    public let value: Double

    /// The dimensional signature of the quantity
    public let dimensions: DimensionalExponents

    /// Relative tolerance for floating-point comparison in ==; exact zero equals only zero
    private static let epsilon: Double = 1e-10

    /// Initialize with a value and dimension exponents
    public init(value: Double, dimensions: DimensionalExponents) {
        self.value = value
        self.dimensions = dimensions
    }

    /// Uses Foundation's conversion factors, some of which are rounded. For example,
    /// 0.277778 m/s per km/h puts 36 km/h just above a strict 10 m/s limit.
    /// Build the speed from `36.kilometers / 1.hours` to avoid that factor.
    public init<UnitType: Dimension & DimensionalUnit>(_ measurement: Measurement<UnitType>) {
        self.value = measurement.converted(to: UnitType.baseUnit()).value * UnitType.coherentScale
        self.dimensions = UnitType.dimensions
    }

    // MARK: - Mathematical Operations

    /// Multiply two measurements
    public static func * (lhs: DimensionalMeasurement, rhs: DimensionalMeasurement) -> DimensionalMeasurement {
        return DimensionalMeasurement(
            value: lhs.value * rhs.value,
            dimensions: lhs.dimensions + rhs.dimensions
        )
    }

    /// Divide two measurements
    public static func / (lhs: DimensionalMeasurement, rhs: DimensionalMeasurement) -> DimensionalMeasurement {
        return DimensionalMeasurement(
            value: lhs.value / rhs.value,
            dimensions: lhs.dimensions - rhs.dimensions
        )
    }

    /// Multiply by a scalar
    public static func * (lhs: DimensionalMeasurement, rhs: Double) -> DimensionalMeasurement {
        return DimensionalMeasurement(value: lhs.value * rhs, dimensions: lhs.dimensions)
    }

    /// Multiply a scalar by a measurement
    public static func * (lhs: Double, rhs: DimensionalMeasurement) -> DimensionalMeasurement {
        return DimensionalMeasurement(value: lhs * rhs.value, dimensions: rhs.dimensions)
    }

    /// Divide by a scalar
    public static func / (lhs: DimensionalMeasurement, rhs: Double) -> DimensionalMeasurement {
        return DimensionalMeasurement(value: lhs.value / rhs, dimensions: lhs.dimensions)
    }

    /// Divide a scalar by a measurement (reciprocal)
    public static func / (lhs: Double, rhs: DimensionalMeasurement) -> DimensionalMeasurement {
        return DimensionalMeasurement(value: lhs / rhs.value, dimensions: DimensionalExponents() - rhs.dimensions)
    }

    /// Add two measurements with the same dimensions.
    /// Traps if dimensions don't match, in every build configuration.
    public static func + (lhs: DimensionalMeasurement, rhs: DimensionalMeasurement) -> DimensionalMeasurement {
        guard lhs.hasSameDimensions(as: rhs) else {
            fatalError("Cannot add measurements with different dimensions: \(lhs.dimensions) vs \(rhs.dimensions)")
        }
        return DimensionalMeasurement(value: lhs.value + rhs.value, dimensions: lhs.dimensions)
    }

    /// Subtract two measurements with the same dimensions.
    /// Traps if dimensions don't match, in every build configuration.
    /// For temperatures, the result is a difference in kelvin. Converting it as an
    /// absolute temperature applies an offset. Use `difference(from:)` to change scales.
    public static func - (lhs: DimensionalMeasurement, rhs: DimensionalMeasurement) -> DimensionalMeasurement {
        guard lhs.hasSameDimensions(as: rhs) else {
            fatalError("Cannot subtract measurements with different dimensions: \(lhs.dimensions) vs \(rhs.dimensions)")
        }
        return DimensionalMeasurement(value: lhs.value - rhs.value, dimensions: lhs.dimensions)
    }

    /// Negate a measurement
    public static prefix func - (measurement: DimensionalMeasurement) -> DimensionalMeasurement {
        return DimensionalMeasurement(value: -measurement.value, dimensions: measurement.dimensions)
    }

    /// Raise to a power
    public func power(_ exponent: Int) -> DimensionalMeasurement {
        return DimensionalMeasurement(
            value: pow(value, Double(exponent)),
            dimensions: dimensions * exponent
        )
    }

    /// Take the square root
    public func squareRoot() -> DimensionalMeasurement? {
        // Check if all exponents are even numbers
        let halfExponents = DimensionalExponents(
            length: dimensions.length / 2,
            time: dimensions.time / 2,
            mass: dimensions.mass / 2,
            current: dimensions.current / 2,
            temperature: dimensions.temperature / 2,
            amount: dimensions.amount / 2,
            luminosity: dimensions.luminosity / 2,
            angle: dimensions.angle / 2,
            information: dimensions.information / 2
        )

        // Verify that we don't have fractional exponents
        guard halfExponents * 2 == dimensions else {
            return nil
        }

        return DimensionalMeasurement(
            value: value.squareRoot(),
            dimensions: halfExponents
        )
    }

    // MARK: - Conversion Methods

    /// Convert to a specific Foundation Measurement type
    public func convert<T: Dimension & DimensionalUnit>(to unitType: T.Type) -> Measurement<T>? {
        // Check if dimensions match
        guard T.dimensions == dimensions else {
            return nil
        }

        return Measurement(value: value / T.coherentScale, unit: T.baseUnit())
    }

    /// Convert directly to a specific unit (e.g., `.kilometers`).
    /// Returns `nil` if the dimensions don't match.
    public func convert<T: Dimension & DimensionalUnit>(to unit: T) -> Measurement<T>? {
        guard T.dimensions == dimensions else {
            return nil
        }
        // Not `converted(to:)` from the base unit: on Linux, L/100km has a reciprocal converter and inverts the value
        // (swiftlang/swift-corelibs-foundation#5586). Removable once every supported Linux toolchain ships that fix.
        return Measurement(value: unit.converter.value(fromBaseUnitValue: value / T.coherentScale), unit: unit)
    }

    /// Create dimensionless quantity (scalar)
    public static func dimensionless(_ value: Double) -> DimensionalMeasurement {
        return DimensionalMeasurement(value: value, dimensions: DimensionalExponents())
    }

    // MARK: - Equatable Protocol Implementation

    /// Requires matching dimensions and allows a difference of `1e-10` times the larger
    /// magnitude for finite values. This can make equality nontransitive, so set and
    /// dictionary counts can depend on insertion order. For finite measurements of one
    /// known dimension, use `value` as an exact key.
    public static func == (lhs: DimensionalMeasurement, rhs: DimensionalMeasurement) -> Bool {
        // First check if dimensions match
        guard lhs.dimensions == rhs.dimensions else {
            return false
        }

        // The relative bound is itself infinite for an infinite operand, so compare those exactly
        guard lhs.value.isFinite && rhs.value.isFinite else {
            return lhs.value == rhs.value
        }

        return abs(lhs.value - rhs.value) <= Self.epsilon * max(abs(lhs.value), abs(rhs.value))
    }

    // MARK: - Hashable Protocol Implementation

    public func hash(into hasher: inout Hasher) {
        // A relative tolerance cannot be bucketed, so only dimensions keep a == b ⇒ equal hashes.
        hasher.combine(dimensions)
    }

    // MARK: - Safe Addition and Subtraction

    /// Whether two measurements have the same dimensions, so `+` and `-` don't trap.
    public func hasSameDimensions(as other: DimensionalMeasurement) -> Bool {
        return dimensions == other.dimensions
    }

    /// Add two measurements with the same dimensions.
    /// Throws `DimensionalMeasurementError.dimensionMismatch` if the dimensions don't match.
    public func adding(_ other: DimensionalMeasurement) throws(DimensionalMeasurementError) -> DimensionalMeasurement {
        guard hasSameDimensions(as: other) else {
            throw DimensionalMeasurementError.dimensionMismatch(lhs: dimensions, rhs: other.dimensions)
        }
        return self + other
    }

    /// Subtract two measurements with the same dimensions.
    /// Throws `DimensionalMeasurementError.dimensionMismatch` if the dimensions don't match.
    /// For temperatures, use `difference(from:)` to convert the change in kelvin without an offset.
    public func subtracting(_ other: DimensionalMeasurement) throws(DimensionalMeasurementError) -> DimensionalMeasurement {
        guard hasSameDimensions(as: other) else {
            throw DimensionalMeasurementError.dimensionMismatch(lhs: dimensions, rhs: other.dimensions)
        }
        return self - other
    }

    // MARK: - Safe Comparison

    /// Compare two measurements with the same dimensions.
    /// Returns `nil` if the dimensions don't match.
    public func isLessThan(_ other: DimensionalMeasurement) -> Bool? {
        guard dimensions == other.dimensions else {
            return nil
        }
        return value < other.value
    }

    /// Compare two measurements with the same dimensions.
    /// Returns `nil` if the dimensions don't match.
    public func isGreaterThan(_ other: DimensionalMeasurement) -> Bool? {
        guard dimensions == other.dimensions else {
            return nil
        }
        return value > other.value
    }

    /// Compare two measurements with the same dimensions.
    /// Returns `nil` if the dimensions don't match.
    public func isLessThanOrEqual(to other: DimensionalMeasurement) -> Bool? {
        guard dimensions == other.dimensions else {
            return nil
        }
        return value <= other.value
    }

    /// Compare two measurements with the same dimensions.
    /// Returns `nil` if the dimensions don't match.
    public func isGreaterThanOrEqual(to other: DimensionalMeasurement) -> Bool? {
        guard dimensions == other.dimensions else {
            return nil
        }
        return value >= other.value
    }

    // MARK: - Magnitude

    /// The absolute value of this measurement, preserving dimensions.
    public var magnitude: DimensionalMeasurement {
        return DimensionalMeasurement(value: abs(value), dimensions: dimensions)
    }

    // MARK: - Compound Assignment Operators

    /// Multiply-assign by a scalar
    public static func *= (lhs: inout DimensionalMeasurement, rhs: Double) {
        lhs = lhs * rhs
    }

    /// Divide-assign by a scalar
    public static func /= (lhs: inout DimensionalMeasurement, rhs: Double) {
        lhs = lhs / rhs
    }

    /// Add-assign a same-dimension measurement.
    /// Traps if dimensions don't match, in every build configuration.
    public static func += (lhs: inout DimensionalMeasurement, rhs: DimensionalMeasurement) {
        lhs = lhs + rhs
    }

    /// Subtract-assign a same-dimension measurement.
    /// Traps if dimensions don't match, in every build configuration.
    /// For temperatures, use `difference(from:)` to convert the change in kelvin without an offset.
    public static func -= (lhs: inout DimensionalMeasurement, rhs: DimensionalMeasurement) {
        lhs = lhs - rhs
    }

    // MARK: - CustomStringConvertible

    public var description: String {
        return "\(value) [\(dimensions)]"
    }

    // MARK: - CustomDebugStringConvertible

    public var debugDescription: String {
        return "DimensionalMeasurement(value: \(value), dimensions: \(dimensions.debugDescription))"
    }

    // MARK: - Convenience Type Conversions

    public var asLength: Measurement<UnitLength>? {
        return convert(to: UnitLength.self)
    }

    public var asArea: Measurement<UnitArea>? {
        return convert(to: UnitArea.self)
    }

    public var asVolume: Measurement<UnitVolume>? {
        return convert(to: UnitVolume.self)
    }

    public var asDispersion: Measurement<UnitDispersion>? {
        return convert(to: UnitDispersion.self)
    }

    public var asDuration: Measurement<UnitDuration>? {
        return convert(to: UnitDuration.self)
    }

    public var asFrequency: Measurement<UnitFrequency>? {
        return convert(to: UnitFrequency.self)
    }

    public var asSpeed: Measurement<UnitSpeed>? {
        return convert(to: UnitSpeed.self)
    }

    public var asAcceleration: Measurement<UnitAcceleration>? {
        return convert(to: UnitAcceleration.self)
    }

    public var asMass: Measurement<UnitMass>? {
        return convert(to: UnitMass.self)
    }

    public var asConcentrationMass: Measurement<UnitConcentrationMass>? {
        return convert(to: UnitConcentrationMass.self)
    }

    public var asEnergy: Measurement<UnitEnergy>? {
        return convert(to: UnitEnergy.self)
    }

    public var asPower: Measurement<UnitPower>? {
        return convert(to: UnitPower.self)
    }

    public var asPressure: Measurement<UnitPressure>? {
        return convert(to: UnitPressure.self)
    }

    public var asElectricCurrent: Measurement<UnitElectricCurrent>? {
        return convert(to: UnitElectricCurrent.self)
    }

    public var asElectricPotentialDifference: Measurement<UnitElectricPotentialDifference>? {
        return convert(to: UnitElectricPotentialDifference.self)
    }

    public var asElectricResistance: Measurement<UnitElectricResistance>? {
        return convert(to: UnitElectricResistance.self)
    }

    public var asElectricCharge: Measurement<UnitElectricCharge>? {
        return convert(to: UnitElectricCharge.self)
    }

    /// Treats the value as an absolute temperature. Converting a difference in kelvin
    /// this way applies the Celsius or Fahrenheit offset. Use `difference(from:)` instead.
    public var asTemperature: Measurement<UnitTemperature>? {
        return convert(to: UnitTemperature.self)
    }

    public var asIlluminance: Measurement<UnitIlluminance>? {
        return convert(to: UnitIlluminance.self)
    }

    public var asAngle: Measurement<UnitAngle>? {
        return convert(to: UnitAngle.self)
    }

    public var asInformationStorage: Measurement<UnitInformationStorage>? {
        return convert(to: UnitInformationStorage.self)
    }

    public var asFuelEfficiency: Measurement<UnitFuelEfficiency>? {
        return convert(to: UnitFuelEfficiency.self)
    }
}

// MARK: - Errors

/// An error thrown by the checked `DimensionalMeasurement` operations
public enum DimensionalMeasurementError: Error, Equatable, Hashable, CustomStringConvertible, Sendable {
    /// The operands have different dimensions; `lhs` is the receiver's and `rhs` the argument's
    case dimensionMismatch(lhs: DimensionalExponents, rhs: DimensionalExponents)

    public var description: String {
        switch self {
        case .dimensionMismatch(let lhs, let rhs):
            return "Measurements have different dimensions: \(lhs) vs \(rhs)"
        }
    }
}

// MARK: - Operator Overloads for Foundation Measurements

/// Multiply Foundation measurements with different unit types
public func * <T: Dimension & DimensionalUnit, U: Dimension & DimensionalUnit>(
    lhs: Measurement<T>,
    rhs: Measurement<U>
) -> DimensionalMeasurement {
    return DimensionalMeasurement(lhs) * DimensionalMeasurement(rhs)
}

/// Divide Foundation measurements with different unit types
public func / <T: Dimension & DimensionalUnit, U: Dimension & DimensionalUnit>(
    lhs: Measurement<T>,
    rhs: Measurement<U>
) -> DimensionalMeasurement {
    return DimensionalMeasurement(lhs) / DimensionalMeasurement(rhs)
}

// MARK: - Extension Methods for Foundation.Measurement

extension Measurement where UnitType: Dimension & DimensionalUnit {
    /// Convert to a dimensional measurement
    public var dimensionalMeasurement: DimensionalMeasurement {
        return DimensionalMeasurement(self)
    }
}
