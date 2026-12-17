// Copyright © 2026 Universal SystemKit. All rights reserved.

import Dispatch
import SystemKit
import XCTest

final class SProtrctedTests: XCTestCase {
    private enum Failure: Error {
        case expected
    }

    func testReadWriteAndReplace() {
        let items = SProtrcted(["one"])
        let count = items.write { values in
            values.append("two")
            return values.count
        }
        XCTAssertEqual(count, 2)
        XCTAssertEqual(items.read { $0.last }, "two")
        items.write([])
        XCTAssertTrue(items.read { $0.isEmpty })
    }

    private final class ReleaseProbe: Sendable {
        let onRelease: @Sendable () -> Void

        init(onRelease: @escaping @Sendable () -> Void) {
            self.onRelease = onRelease
        }

        deinit {
            onRelease()
        }
    }

    func testReplacementReleasesOldObjectAfterUnlocking() {
        let storage = SProtrcted<ReleaseProbe?>(nil)
        let released = DispatchSemaphore(value: 0)
        storage.write(ReleaseProbe { [weak storage] in
            XCTAssertTrue(storage?.read { $0 == nil } == true)
            released.signal()
        })
        DispatchQueue.global().async {
            storage.write(nil)
        }
        XCTAssertEqual(released.wait(timeout: .now() + 5), .success)
    }

    func testConcurrentUpdatesKeepEveryIncrement() {
        let counter = SProtrcted(0)
        DispatchQueue.concurrentPerform(iterations: 4_000) { _ in
            counter.write { $0 += 1 }
        }
        XCTAssertEqual(counter.read { $0 }, 4_000)
    }

    func testThrowingOperationsReleaseLockAndKeepChanges() {
        let counter = SProtrcted(1)
        XCTAssertThrowsError(try counter.read { _ in throw Failure.expected })
        XCTAssertThrowsError(try counter.write { value in
            value += 1
            throw Failure.expected
        })
        XCTAssertEqual(counter.read { $0 }, 2)
    }

    func testEqualityAndHashUseCurrentValue() {
        let left = SProtrcted(2)
        let right = SProtrcted(2)
        XCTAssertEqual(left, right)
        XCTAssertEqual(left.hashValue, right.hashValue)
        right.write(3)
        XCTAssertNotEqual(left, right)
    }

    func testSelfAndReverseComparisonsFinish() {
        let left = SProtrcted(1)
        let right = SProtrcted(1)
        let group = DispatchGroup()
        for (first, second) in [(left, left), (left, right), (right, left)] {
            DispatchQueue.global().async(group: group) {
                for _ in 0..<1_000 {
                    XCTAssertEqual(first, second)
                }
            }
        }
        XCTAssertEqual(group.wait(timeout: .now() + 5), .success)
    }
}
