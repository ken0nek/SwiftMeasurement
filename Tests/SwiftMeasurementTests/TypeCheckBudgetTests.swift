import Foundation
import SwiftMeasurement
import Testing

// Why not the README's slow line here: CI fails when one expression in this package passes
// the type-check budget, and that line is several times over it.
@Suite("Type-check budget")
struct TypeCheckBudgetTests {
    @Test("Expressions the README shows")
    func readme() throws {
        let foundation = Measurement<UnitLength>(value: 42, unit: .kilometers)
        let fluent = 42.kilometers
        #expect(fluent == foundation)

        let distance = 20.metersPerSecond * 10.minutes
        #expect(distance.converted(to: .kilometers).value == 12)

        let area = 10.meters * 5.meters
        #expect(area.converted(to: .squareMeters).value == 50)

        let kineticEnergy = 0.5 * DimensionalMeasurement(2.kilograms) * DimensionalMeasurement(10.metersPerSecond).power(2)
        #expect(kineticEnergy.asEnergy?.value == 100)

        let side = try #require(area.dimensionalMeasurement.squareRoot()?.asLength)
        #expect(abs(side.value - 50.0.squareRoot()) < 1e-9)

        let roundedSpeed = 36.kilometersPerHour * 1.seconds
        let builtSpeed = (36.kilometers / 1.hours) * 1.seconds
        #expect(roundedSpeed.value > builtSpeed.value)

        let a = 3.meters, b = 4.meters, c = 1.meters
        let three = a * 2 + b * 3 - c / 2
        let four = a * 2 + b * 3 - c / 2 + 5.meters * 4
        #expect(three.value == 17.5)
        #expect(four.value == 37.5)

        let change = 30.celsius.difference(from: 20.celsius)
        #expect(change.fahrenheit == 18)

        let lengths = [1.0, 1.00000000009, 1.00000000018].map { $0.meters.dimensionalMeasurement }
        #expect(Set(lengths.map(\.value)).count == 3)

        let dimensional: DimensionalMeasurement = 20.metersPerSecond * 10.minutes
        #expect(dimensional.asLength?.value == 12000)
    }

    @Test("Chains across units")
    func chains() throws {
        let volume = (2.meters * 3.meters) * 4.meters
        #expect(abs(volume.converted(to: .cubicMeters).value - 24) < 1e-9)

        let journey = 20.metersPerSecond * 10.minutes + 3.meters - 1.kilometers
        #expect(abs(journey.converted(to: .meters).value - 11003) < 1e-9)

        let energy = 10.volts * 2.amperes * 3.seconds
        #expect(abs(energy.converted(to: .joules).value - 60) < 1e-9)

        let ratio = 2 * 3.meters * 4.meters * 5.meters / 2.liters
        #expect(abs(ratio.value - 60000) < 1e-6)

        let total = 1.5.kilowatts * 2.hours / 3.0 + 1.joules * 4.0
        #expect(abs(total.converted(to: .joules).value - 3_600_004) < 1e-6)

        let acceleration = (5.newtonsPerMetersSquared * 2.squareMeters) / DimensionalMeasurement(2.kilograms)
        #expect(try abs(#require(acceleration.asAcceleration).value - 5) < 1e-9)

        let mass = (6.grams / 1.seconds) * DimensionalMeasurement(30.seconds)
        #expect(try abs(#require(mass.asMass).converted(to: .grams).value - 180) < 1e-9)

        let data = (25.megabits / 1.seconds) * DimensionalMeasurement(2.hours)
        #expect(try abs(#require(data.asInformationStorage).converted(to: .gigabits).value - 180) < 1e-9)

        let fall = 9.8.metersPerSecondSquared * 2.seconds * 3.seconds
        #expect(abs(fall.converted(to: .meters).value - 58.8) < 1e-9)
    }
}
