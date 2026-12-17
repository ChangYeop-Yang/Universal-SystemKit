// Copyright © 2026 Universal SystemKit. All rights reserved.

import Dispatch
import SystemKit
import XCTest

final class SProtrctedTests: XCTestCase {
    private enum Failure: Error {
        case expected
    }

    private struct State: Sendable {
        @SProtrcted var count = 0
        @SProtrcted var entries: [Int] = []
        @SProtrcted var selection: Int?
    }

    func testProjectionSharesStorageAcrossCopiesOnly() {
        let state = State()
        let copy = state
        let other = State()
        XCTAssertTrue(copy.$count === state.$count)
        XCTAssertFalse(other.$count === state.$count)
        XCTAssertNil(state.selection)
        state.selection = 4
        XCTAssertEqual(copy.$selection.read { $0 }, 4)
        copy.$selection.write(nil)
        XCTAssertNil(state.selection)
        state.count = 10
        copy.$count.write { $0 += 1 }
        XCTAssertEqual(state.count, 11)
        XCTAssertEqual(other.count, 0)
    }

    func testWrappedAndProjectedUpdatesUseOneLock() {
        let state = State()
        DispatchQueue.concurrentPerform(iterations: 4_000) { index in
            if index.isMultiple(of: 2) {
                state.count += 1
            } else {
                state.$count.write { $0 += 1 }
            }
        }
        XCTAssertEqual(state.count, 4_000)
    }

    func testWrappedArrayKeepsEveryAppend() {
        let state = State()
        DispatchQueue.concurrentPerform(iterations: 1_000) { index in
            state.entries.append(index)
        }
        XCTAssertEqual(state.entries.sorted(), Array(0..<1_000))
    }

    func testThrowingInoutReleasesLock() {
        func incrementAndThrow(_ value: inout Int) throws {
            value += 1
            throw Failure.expected
        }
        let state = State()
        XCTAssertThrowsError(try incrementAndThrow(&state.count))
        state.count += 1
        XCTAssertEqual(state.$count.read { $0 }, 2)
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

    func testWrappedAssignmentReleasesOldObjectAfterUnlocking() {
        struct Owner: Sendable {
            @SProtrcted var item: ReleaseProbe?
        }

        let owner = Owner()
        let released = DispatchSemaphore(value: 0)
        owner.item = ReleaseProbe { [weak storage = owner.$item] in
            XCTAssertTrue(storage?.read { $0 == nil } == true)
            released.signal()
        }
        DispatchQueue.global().async {
            owner.item = nil
        }
        XCTAssertEqual(released.wait(timeout: .now() + 5), .success)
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
