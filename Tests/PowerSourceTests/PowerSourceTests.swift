// Copyright © 2026 Universal SystemKit. All rights reserved.

import XCTest
@testable import SystemKit

final class PowerSourceTests: XCTestCase {
    @MainActor
    func testObserverCanStopDuringDelivery() async {
        var source = SKPowerSource.battery
        var changed: (() -> Void)?
        var stops = 0
        let monitor = SKPowerSourceMonitor(read: { source }, watch: { callback in
            changed = callback
            return { stops += 1 }
        })
        var values: [SKPowerSource] = []
        var observerID: UUID?
        observerID = monitor.addObserver { value in
            values.append(value)
            if value == .external, let observerID { monitor.removeObserver(observerID) }
        }
        source = .external
        changed?()
        source = .unknown
        changed?()
        XCTAssertEqual(values, [.battery, .external])
        XCTAssertEqual(stops, 1)
    }

    @MainActor
    func testObserverLifecycle() async {
        var source = SKPowerSource.unknown
        var changed: (() -> Void)?
        var starts = 0
        var stops = 0
        let monitor = SKPowerSourceMonitor(read: { source }, watch: { callback in
            starts += 1
            changed = callback
            return { stops += 1 }
        })
        var first: [SKPowerSource] = []
        var second: [SKPowerSource] = []
        let firstID = monitor.addObserver { first.append($0) }
        source = .external
        changed?()
        let secondID = monitor.addObserver { second.append($0) }
        changed?()
        XCTAssertEqual(starts, 1)
        monitor.removeObserver(firstID)
        XCTAssertEqual(stops, 0)
        source = .battery
        changed?()
        XCTAssertEqual(first, [.unknown, .external])
        XCTAssertEqual(second, [.external, .battery])
        monitor.removeObserver(secondID)
        monitor.removeObserver(secondID)
        XCTAssertEqual(stops, 1)
        source = .ups
        let thirdID = monitor.addObserver { XCTAssertEqual($0, .ups) }
        XCTAssertEqual(starts, 2)
        monitor.removeObserver(thirdID)
    }
}
