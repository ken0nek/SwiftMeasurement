# SwiftMeasurement

Fluent syntax and dimensional analysis for Foundation's `Measurement` types.

![Swift 6.0](https://img.shields.io/badge/Swift-6.0-orange)
![Platforms](https://img.shields.io/badge/Platforms-iOS%2017+%20|%20macOS%2014+%20|%20tvOS%2017+%20|%20watchOS%2010+%20|%20visionOS%201+%20|%20Linux-blue)
![License](https://img.shields.io/badge/License-MIT-green)
![CI](https://github.com/ken0nek/SwiftMeasurement/actions/workflows/ci.yml/badge.svg)

## Quick Look

```swift
// Foundation
Measurement<UnitLength>(value: 42, unit: .kilometers)

// SwiftMeasurement
42.kilometers
```

Works with `Int`, `Double`, and `Float` across all 22 Foundation unit types.

## Dimensional Analysis

`DimensionalMeasurement` tracks SI dimension exponents automatically, so you can multiply, divide, and root physical quantities across different unit types.

```swift
// Speed × Time = Distance — a typed Measurement<UnitLength>
let distance = 20.metersPerSecond * 10.minutes
print(distance.converted(to: .kilometers))  // 12.0 km

// Length × Length = Area
let area = 10.meters * 5.meters      // Measurement<UnitArea>
print(area.converted(to: .squareMeters))  // 50.0 m²

// Anything without a typed result stays a DimensionalMeasurement
let kineticEnergy = 0.5 * DimensionalMeasurement(2.kilograms) * DimensionalMeasurement(10.metersPerSecond).power(2)
if let energy = kineticEnergy.asEnergy { print(energy) }  // 100.0 J

// Square root
if let side = area.dimensionalMeasurement.squareRoot()?.asLength { print(side) }  // ≈ 7.07 m
```

Conversions use Foundation's factors, including a rounded 0.277778 m/s per km/h. At 36 km/h, the calculated distance in one second slightly exceeds a strict 10 m limit. To avoid that factor, build the speed from length and time and compare in SI.

```swift
print(36.kilometersPerHour * 1.seconds)       // 10.000008000000001 m
print((36.kilometers / 1.hours) * 1.seconds)  // 10.0 m
```

Typed accessors (`.asLength`, `.asArea`, `.asSpeed`, `.asEnergy`, etc.) convert back to `Measurement<T>` — returns `nil` if the dimensions don't match.

`+`, `-`, `+=` and `-=` on `DimensionalMeasurement` need operands with the same dimensions and trap on a mismatch in every build configuration. When the dimensions aren't known up front, use the throwing `adding(_:)` and `subtracting(_:)`, whose only error type is `DimensionalMeasurementError`, or check with `hasSameDimensions(as:)`:

```swift
let length = DimensionalMeasurement(10.meters)
let time = DimensionalMeasurement(2.seconds)

length.hasSameDimensions(as: time)  // false

do {
    let sum = try length.adding(time)
} catch {
    print(error)  // Measurements have different dimensions: L^1 vs T^1
}
```

Every product or quotient of two unit types that lands on a third one (60 in all, such as `Speed × Duration`, `Voltage × Current`, and `Energy ÷ Duration`) has a typed operator that returns that `Measurement` directly. `Frequency × Duration` returns a plain `Double`. Annotate `let x: DimensionalMeasurement = a * b` to get the dimensional value instead.

Values are computed in coherent SI units. Angles and information storage are tracked as their own dimensions, so they never convert into other dimensionless quantities.

### Adding scaled measurements

Before you add several scaled measurements, bind each one to a constant.

```swift
// Slow: the compiler takes about 2 seconds to type-check this line
let slow = 3.meters * 2 + 4.meters * 3 - 1.meters / 2  // 17.5 m

// Fast: a few milliseconds for the same sum
let a = 3.meters, b = 4.meters, c = 1.meters
let fast = a * 2 + b * 3 - c / 2  // 17.5 m
```

With one more term, such as `+ 5.meters * 4`, the slow line does not compile: the compiler reports that it is "unable to type-check this expression in reasonable time". With all four measurements bound to constants, the longer line also takes a few milliseconds. A plain sum of literals is slow from five terms, and six do not compile, so bind those to constants too. Times are from Swift 6.4 on an Apple M4.

### Temperature changes

Use `difference(from:)` for a signed change between two readings.

```swift
let change = 30.celsius.difference(from: 20.celsius)
print(change.celsius, change.kelvin, change.fahrenheit)  // 10.0 10.0 18.0
```

On `DimensionalMeasurement`, `difference(from:)` returns `nil` unless both readings are temperatures. Subtracting them with `-` gives a difference in kelvin. Reading it through `asTemperature` and converting to Celsius applies the absolute offset, turning a 10 K rise into −263.15 °C.

### Equality and collection keys

For matching dimensions, `DimensionalMeasurement` allows a relative difference of `1e-10` in `==`. Equality is nontransitive for nearby values. A can equal B and B can equal C while A differs from C. Insertion order can then change the number of keys in a `Set` or dictionary.

For finite values of one known dimension, use the coherent SI values as exact keys.

```swift
let lengths = [1.0, 1.00000000009, 1.00000000018].map { $0.meters.dimensionalMeasurement }
print(Set(lengths.map(\.value)).count)  // 3
```

## Supported Units

<details>
<summary>All 22 unit types with example properties</summary>

| Unit Type | Example Properties |
|---|---|
| `UnitAcceleration` | `.metersPerSecondSquared`, `.gravity` |
| `UnitAngle` | `.degrees`, `.radians` |
| `UnitArea` | `.squareMeters`, `.squareKilometers`, `.hectares` |
| `UnitConcentrationMass` | `.gramsPerLiter`, `.milligramsPerDeciliter` |
| `UnitDispersion` | `.partsPerMillion` |
| `UnitDuration` | `.hours`, `.minutes`, `.seconds` |
| `UnitElectricCharge` | `.coulombs`, `.ampereHours` |
| `UnitElectricCurrent` | `.amperes`, `.milliamperes` |
| `UnitElectricPotentialDifference` | `.volts`, `.millivolts` |
| `UnitElectricResistance` | `.ohms`, `.kiloohms` |
| `UnitEnergy` | `.joules`, `.kilocalories`, `.kilowattHours` |
| `UnitFrequency` | `.hertz`, `.gigahertz` |
| `UnitFuelEfficiency` | `.litersPer100Kilometers`, `.milesPerGallon` |
| `UnitIlluminance` | `.lux` |
| `UnitInformationStorage` | `.bytes`, `.gigabytes`, `.terabytes` |
| `UnitLength` | `.kilometers`, `.meters`, `.miles`, `.feet` |
| `UnitMass` | `.kilograms`, `.grams`, `.pounds` |
| `UnitPower` | `.watts`, `.kilowatts`, `.horsepower` |
| `UnitPressure` | `.newtonsPerMetersSquared`, `.bars` |
| `UnitSpeed` | `.kilometersPerHour`, `.milesPerHour`, `.knots` |
| `UnitTemperature` | `.celsius`, `.fahrenheit`, `.kelvin` |
| `UnitVolume` | `.liters`, `.milliliters`, `.gallons` |

</details>

## SwiftMeasurementCodable

A standalone product (no dependency on the `SwiftMeasurement` module) that encodes and decodes `Measurement` values as stable, portable JSON:

```json
{"value": 21.5, "unit": "gram"}
```

`unit` is a [CLDR core unit identifier](https://www.unicode.org/reports/tr35/tr35-general.html#Unit_Elements) (CLDR 48.2) — the same vocabulary JavaScript's [`Intl.NumberFormat`](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Intl/NumberFormat/NumberFormat#unit) accepts, so payloads stay locale-neutral and readable from any ecosystem. Foundation's built-in `Measurement` Codable shape (display symbols plus converter internals) is neither.

```swift
import Foundation
import SwiftMeasurementCodable

struct Recipe: Codable {
    var flour: CodableMeasurement<UnitMass>
    var oven: CodableMeasurement<UnitTemperature>
}

let recipe = Recipe(
    flour: Measurement(value: 500, unit: .grams).codable,
    oven: Measurement(value: 220, unit: .celsius).codable
)
let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys]   // stable key order on every platform
let data = try encoder.encode(recipe)
// {"flour":{"unit":"gram","value":500},"oven":{"unit":"celsius","value":220}}

let decoded = try JSONDecoder().decode(Recipe.self, from: data)
decoded.flour.measurement.converted(to: .ounces)
```

Add the product to your target:

```swift
.product(name: "SwiftMeasurementCodable", package: "SwiftMeasurement")
```

**Strict or lenient.** `CodableMeasurement` throws `DecodingError` on an unrecognized identifier. When your policy is "an unrecognized unit means the value is absent", decode `RawMeasurement` instead — it always succeeds, and typed access is failable:

```swift
let raw = try JSONDecoder().decode(RawMeasurement.self, from: json)
let mass: Measurement<UnitMass>? = raw.measurement(as: UnitMass.self)
```

**Mapping primitives.** The `UnitIdentifierRepresentable` protocol exposes both directions for custom wire shapes — `UnitMass.grams.unitIdentifier == "gram"` and `UnitMass.unit(forIdentifier: "ounce") == .ounces` — and lets you conform your own `Dimension` subclasses (see the protocol's documentation for the recipe).

Encoding preserves the current unit. Convert first to choose the wire unit. The mapping covers all 22 Foundation `Dimension` types using regular CLDR 48.2 identifiers. It leaves out `UnitVolume.cups` because Foundation uses 240 mL and CLDR's `cup` is about 236.588 mL. Some identifiers such as `bar` fall outside the [ECMA-402 sanctioned subset](https://tc39.es/ecma402/#table-sanctioned-single-unit-identifiers) that `Intl.NumberFormat` formats.

## Migrating to 3.0

- `DimensionalMeasurement` now computes in coherent SI units. Earlier versions used Foundation's base units, which are not SI for volume (liter), fuel efficiency (L/100km), angle (degree), dispersion (ppm) and, on Darwin, information storage (byte), so results involving those types change: `1 m × 1 m × 1 m` is now 1 m³, not 1 L.
- `DimensionalExponents` gains `angle` and `information`, which also appear in its `description` (`rad^n`, `bit^n`) and `debugDescription`. `UnitFuelEfficiency` is now L² (volume per length).
- `DimensionalUnit` requires `static var coherentScale: Double`, the SI value of one `baseUnit()`. Add it to your own conformances.
- `DimensionalMeasurement` equality is now relative (within 1e-10 of the larger magnitude) instead of absolute, so small SI values such as fuel efficiency compare correctly. Its hash covers only the dimensions.
- A product or quotient with a typed result is now a `Measurement` of that type, expressed in the result type's base unit. A dimensionless result, such as `Frequency × Duration`, is a plain `Double`. Annotate `DimensionalMeasurement` where you need the dimensional value.
- `Measurement` no longer conforms to `ExpressibleByIntegerLiteral` or `ExpressibleByFloatLiteral`. Write `3.5.meters` instead of `let d: Measurement<UnitLength> = 3.5`.

## Upstream contributions

SwiftMeasurement runs its tests on Linux as well as macOS, which has turned up gaps in Foundation's open-source implementation. The fixes go to swift-corelibs-foundation instead of staying as workarounds here. All four are merged. A Linux toolchain released without a fix keeps the old behavior.

- [Add `UnitFrequency.framesPerSecond`](https://github.com/swiftlang/swift-corelibs-foundation/pull/5414), which was missing on Linux. Merged 2026-02-24, released in Swift 6.4
- [Use a linear converter for `UnitFuelEfficiency.litersPer100Kilometers`](https://github.com/swiftlang/swift-corelibs-foundation/pull/5586), which inverted the value when converting out of it on Linux. Merged 2026-10-15, first in Swift 6.5 (not released yet)
- [Fix the inverted coefficient of `UnitMass.stones`](https://github.com/swiftlang/swift-corelibs-foundation/pull/5587), which converts 1 st to 0.157 kg instead of 6.35 kg on Linux. Merged 2026-12-14, not in a release yet
- [Use exact coefficients for imperial and astronomical units](https://github.com/swiftlang/swift-corelibs-foundation/pull/5588), which are rounded on Linux, so 1 mi converts to 5279.987 ft. Merged 2026-12-14, not in a release yet

## Installation

**Xcode:** File > Add Package Dependencies > enter `https://github.com/ken0nek/SwiftMeasurement.git`

**Package.swift:**

```swift
dependencies: [
    .package(url: "https://github.com/ken0nek/SwiftMeasurement.git", from: "3.1.0")
]
```

## License

MIT License. See [LICENSE](LICENSE) for details.
