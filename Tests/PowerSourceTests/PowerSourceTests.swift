// Copyright © 2026 Universal SystemKit. All rights reserved.

import XCTest
@testable import SystemKit

final class PowerSourceTests: XCTestCase {
    func testMonitorClassIdentity() throws {
        let monitor: SKClass.Type = SKPowerSourceMonitor.self
        XCTAssertEqual(monitor.label, "com.SystemKit.SKPowerSourceMonitor")
        let identifier = try XCTUnwrap(UUID(uuidString: monitor.identifier))
        XCTAssertEqual(identifier.uuidString, "8E9B8EFD-C6D3-4E7D-8421-2566E5FEC910")
    }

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
        var errors: [SKPowerSourceError] = []
        let monitor = SKPowerSourceMonitor(read: { source }, watch: { callback in
            changed = callback
            return {}
        }, reportError: { errors.append($0) })
        var values: [SKPowerSource] = []
        let first = monitor.addObserver { values.append($0) }
        let notify = try XCTUnwrap(changed)
        XCTAssertEqual(errors, [])

        source = .unknown
        notify()
        notify()
        let second = monitor.addObserver { _ in }
        XCTAssertEqual(errors, [.readingUnavailable])
        source = .external
        notify()
        XCTAssertEqual(errors, [.readingUnavailable])
        source = .unknown
        notify()
        XCTAssertEqual(errors, [.readingUnavailable, .readingUnavailable])
        XCTAssertEqual(values, [.battery, .unknown, .external, .unknown])
        monitor.removeObserver(first)
        monitor.removeObserver(second)

        let restarted = monitor.addObserver { _ in }
        let expected = Array(repeating: SKPowerSourceError.readingUnavailable, count: 3)
        XCTAssertEqual(errors, expected)
        monitor.removeObserver(restarted)
        source = .unsupported
        let unsupported = monitor.addObserver { _ in }
        XCTAssertEqual(errors, expected, "An unsupported platform is an expected result.")
        monitor.removeObserver(unsupported)
    }

    @MainActor
    func testRegistrationFailureStartsSharedPolling() async throws {
        var source = SKPowerSource.unknown
        var errors: [SKPowerSourceError] = []
        var tick: (() -> Void)?
        var starts = 0
        var stops = 0
        let monitor = SKPowerSourceMonitor(read: { source }, watch: { _ in nil }, startPolling: { callback in
            starts += 1
            tick = callback
            return { stops += 1 }
        }, reportError: { errors.append($0) })

        var values: [SKPowerSource] = []
        let first = monitor.addObserver { _ in }
        let second = monitor.addObserver { values.append($0) }
        XCTAssertEqual(starts, 1)
        XCTAssertEqual(errors, [.notificationRegistrationFailed, .readingUnavailable])
        monitor.removeObserver(first)
        XCTAssertEqual(stops, 0)

        let check = try XCTUnwrap(tick)
        check()
        source = .battery
        check()
        XCTAssertEqual(values, [.unknown, .battery])
        XCTAssertEqual(errors, [.notificationRegistrationFailed, .readingUnavailable])
        monitor.removeObserver(second)
        XCTAssertEqual(stops, 1)
    }
}
