import Foundation
import SwiftMeasurement
import Testing

@Suite("Temperature differences")
struct TemperatureDifferenceTests {
    @Test("A change of ten degrees Celsius is ten kelvin or eighteen degrees Fahrenheit")
    func scales() {
        let change: TemperatureDifference = 30.celsius.difference(from: 20.celsius)
        #expect(change.celsius == 10)
        #expect(change.kelvin == 10)
        #expect(change.fahrenheit == 18)
    }

    @Test("The change from 32 °F to 212 °F is exactly 100 K")
    func fahrenheitPair() {
        let change = 212.fahrenheit.difference(from: 32.fahrenheit)
        #expect(change.kelvin == 100)
        #expect(change.fahrenheit == 180)
    }

    @Test("Cooling reverses warming across scales")
    func cooling() {
        let cooling = 273.15.kelvin.difference(from: 10.celsius)
        let warming = 50.fahrenheit.difference(from: 32.fahrenheit)
        #expect(cooling.celsius == -10)
        #expect(cooling == -warming)
        #expect(cooling < warming)
        #expect(Set([cooling, -warming, warming]).count == 2)
    }

    @Test("Only two dimensional temperatures yield a temperature difference")
    func dimensionalTemperatures() {
        let hot = 30.celsius.dimensionalMeasurement
        let cold = 20.celsius.dimensionalMeasurement
        let length = 10.meters.dimensionalMeasurement
        #expect(hot.difference(from: cold)?.fahrenheit == 18)
        #expect(hot.difference(from: length) == nil)
        #expect(length.difference(from: cold) == nil)
        #expect(length.difference(from: length) == nil)
    }
}
