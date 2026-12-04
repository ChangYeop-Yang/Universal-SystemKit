// Copyright © 2026 Universal SystemKit. All rights reserved.

import XCTest
@testable import SystemKit

final class PowerSourceTests: XCTestCase {
    @MainActor
    func testNestedChangesReachBothObserversInOrder() async {
        var source = SKPowerSource.battery
        var changed: (() -> Void)?
        let monitor = SKPowerSourceMonitor(read: { source }, watch: { callback in
            changed = callback
            return {}
        })
        var values = [[SKPowerSource](), [SKPowerSource]()]
        var triggered = false
        for index in values.indices {
            _ = monitor.addObserver { value in
                values[index].append(value)
                if value == .external && !triggered {
                    triggered = true
                    source = .ups
                    changed?()
                    source = .external
                    changed?()
                }
            }
        }
        source = .external
        changed?()
        let expected: [SKPowerSource] = [.battery, .external, .ups, .external]
        XCTAssertEqual(values, [expected, expected])
    }

    @MainActor
    func testOldCallbackCannotNotifyNewSubscription() async {
        var source = SKPowerSource.battery
        var callbacks: [() -> Void] = []
        let monitor = SKPowerSourceMonitor(read: { source }, watch: { callback in
            callbacks.append(callback)
            return {}
        })
        let old = monitor.addObserver { _ in }
        monitor.removeObserver(old)
        var values: [SKPowerSource] = []
        _ = monitor.addObserver { values.append($0) }
        source = .external
        callbacks[0]()
        XCTAssertEqual(values, [.battery])
        callbacks[1]()
        XCTAssertEqual(values, [.battery, .external])
    }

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
