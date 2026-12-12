// Copyright © 2026 Universal SystemKit. All rights reserved.

#if os(macOS)
import Darwin
import XCTest
@testable import struct SystemKit.SKIOBattery
@testable import struct SystemKit.SKIOBatteryResult
@testable import enum SystemKit.SKIOBatteryError
// Darwin also exports these names. Use the return codes defined by this package.
import let SystemKit.kIOReturnError
import let SystemKit.kIOReturnNotFound
import let SystemKit.kIOReturnNotOpen
import let SystemKit.kIOReturnStillOpen

extension PowerSourceTests {
    func testBatteryServiceLifetime() {
        var releases: [mach_port_t] = []
        var errors: [SKIOBatteryError] = []
        var reader = SKIOBattery(acquire: { 42 }, release: { handle in
            releases.append(handle)
            return KERN_SUCCESS
        }, report: { errors.append($0) })
        XCTAssertEqual(reader.open(), KERN_SUCCESS)
        XCTAssertEqual(reader.open(), kIOReturnStillOpen)
        var copy = reader
        XCTAssertEqual(reader.close(), KERN_SUCCESS)
        XCTAssertTrue(releases.isEmpty)
        XCTAssertEqual(copy.close(), KERN_SUCCESS)
        XCTAssertEqual(copy.close(), kIOReturnNotOpen)
        XCTAssertEqual(releases, [42])
        XCTAssertEqual(errors, [.alreadyOpen, .notOpen])
        XCTAssertEqual(reader.open(), KERN_SUCCESS)
        XCTAssertEqual(reader.close(), KERN_SUCCESS)
        XCTAssertEqual(releases, [42, 42])
    }

    func testBatteryAutomaticCleanup() {
        var releases = 0
        func readAndReturn() {
            var reader = SKIOBattery(acquire: { 5 }, release: { _ in
                releases += 1
                return KERN_SUCCESS
            }, report: { XCTFail($0.message) })
            XCTAssertEqual(reader.open(), KERN_SUCCESS)
        }
        readAndReturn()
        XCTAssertEqual(releases, 1)
    }

    func testBatteryServiceFailures() {
        var errors: [SKIOBatteryError] = []
        var handle: mach_port_t = 0
        var reader = SKIOBattery(acquire: { handle }, release: { _ in kIOReturnError },
                                 report: { errors.append($0) })
        XCTAssertEqual(reader.open(), kIOReturnNotFound)
        XCTAssertEqual(reader.charge(), -1)
        handle = 1
        XCTAssertEqual(reader.open(), KERN_SUCCESS)
        XCTAssertEqual(reader.close(), kIOReturnError)
        XCTAssertEqual(errors, [.serviceUnavailable, .notOpen, .releaseFailed(kIOReturnError)])
    }

    func testBatterySnapshotAndCoding() throws {
        let reader = SKIOBattery(acquire: { 0 }, release: { _ in KERN_SUCCESS },
                                 report: { XCTFail($0.message) }, snapshot: [
                                    "CurrentCapacity": 29, "MaxCapacity": 100, "DesignCapacity": 5000,
                                    "CycleCount": 77, "DesignCycleCount9C": 1000, "Temperature": 2510,
                                    "TimeRemaining": 65, "FullyCharged": false, "IsCharging": true,
                                    "ExternalConnected": true
                                 ])
        let result = SKIOBatteryResult(reader: reader)
        XCTAssertEqual(result.charge, 29)
        XCTAssertEqual(result.maxCapacity, reader.maxCapactiy())
        XCTAssertEqual(result.timeRemainingFormatted, "1:05")
        XCTAssertEqual(result.temperature, 26)
        XCTAssertEqual(reader.temperature(.fahrenheit), 78)
        XCTAssertEqual(reader.temperature(.kelvin), 299)
        XCTAssertTrue(result.poweredAC)
        XCTAssertTrue(result.charging)
        XCTAssertFalse(result.charged)
        XCTAssertEqual(result.cycleCount, 77)
        XCTAssertEqual(result.designCycleCount, 1000)
        XCTAssertEqual(result.designCapacity, 5000)
        let data = try JSONEncoder().encode(result)
        let fields = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(fields["maxCapactiy"] as? Int, 100)
        XCTAssertNil(fields["maxCapacity"])
        XCTAssertEqual(try JSONDecoder().decode(SKIOBatteryResult.self, from: data).maxCapacity, 100)
    }

    func testBatteryInvalidReadings() {
        var errors: [SKIOBatteryError] = []
        let reader = SKIOBattery(acquire: { 0 }, release: { _ in KERN_SUCCESS },
                                 report: { errors.append($0) }, snapshot: [
                                    "MaxCapacity": "invalid", "TimeRemaining": 65_535
                                 ])
        XCTAssertEqual(reader.charge(), -1)
        XCTAssertEqual(reader.maxCapacity(), .min)
        XCTAssertEqual(reader.timeRemainingFormatted(), "--:--")
        XCTAssertEqual(reader.charge(current: 0, maximum: 100), 0)
        XCTAssertEqual(reader.charge(current: 1, maximum: 3), 33)
        XCTAssertEqual(reader.charge(current: 1, maximum: 0), -1)
        XCTAssertEqual(reader.charge(current: 101, maximum: 100), -1)
        XCTAssertEqual(errors, [.invalidProperty("CurrentCapacity"), .invalidProperty("MaxCapacity"),
                                .invalidCapacity, .invalidCapacity])
    }
}
#endif
