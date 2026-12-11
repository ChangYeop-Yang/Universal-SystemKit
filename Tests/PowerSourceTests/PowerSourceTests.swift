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
    func testOldCallbackCannotNotifyNewSubscription() async throws {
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
        XCTAssertEqual(callbacks.count, 2, "Each subscription should start its own watch.")
        let oldCallback = try XCTUnwrap(callbacks.first)
        let newCallback = try XCTUnwrap(callbacks.last)
        source = .external
        oldCallback()
        XCTAssertEqual(values, [.battery])
        newCallback()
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
        var third: [SKPowerSource] = []
        let thirdID = monitor.addObserver { third.append($0) }
        XCTAssertEqual(third, [.ups], "A new watch must deliver its initial reading before registration returns.")
        XCTAssertEqual(starts, 2)
        monitor.removeObserver(thirdID)
        XCTAssertEqual(stops, 2)
    }

    @MainActor
    func testUnavailableReadingReportsOnceUntilRecoveryOrRestart() async throws {
        var source = SKPowerSource.battery
        var changed: (() -> Void)?
        var warnings = 0
        let monitor = SKPowerSourceMonitor(read: { source }, watch: { callback in
            changed = callback
            return {}
        }, reportUnavailable: { warnings += 1 })
        var values: [SKPowerSource] = []
        let first = monitor.addObserver { values.append($0) }
        let notify = try XCTUnwrap(changed)
        XCTAssertEqual(warnings, 0)

        source = .unknown
        notify()
        notify()
        let second = monitor.addObserver { _ in }
        XCTAssertEqual(warnings, 1, "Repeated reads and a second observer share the same warning.")
        source = .external
        notify()
        XCTAssertEqual(warnings, 1)
        source = .unknown
        notify()
        XCTAssertEqual(warnings, 2)
        XCTAssertEqual(values, [.battery, .unknown, .external, .unknown])
        monitor.removeObserver(first)
        monitor.removeObserver(second)

        let restarted = monitor.addObserver { _ in }
        XCTAssertEqual(warnings, 3, "A new watch can report its initial unknown reading.")
        monitor.removeObserver(restarted)
        source = .unsupported
        let unsupported = monitor.addObserver { _ in }
        XCTAssertEqual(warnings, 3, "An unsupported platform is an expected result.")
        monitor.removeObserver(unsupported)
    }
}
