//
//  SProtrcted.swift
//  Adapted from Alamofire Source/Core/Protected.swift.
//  Copyright © 2026 Universal SystemKit. All rights reserved.
//
//  Copyright (c) 2014-2020 Alamofire Software Foundation (http://alamofire.org/)
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
//  THE SOFTWARE.
//

import Foundation

/// Serializes synchronous access to one value.
///
/// Keep each closure short. The lock is not recursive. Calling back into the same
/// instance or waiting for work that needs its lock can cause a deadlock.
/// For a read followed by an update, use a single `write` closure.
///
/// The lock protects the stored value only while the closure runs. If the value
/// contains a reference, other owners can still access that object directly.
public final class SProtrcted<Value> {
    private let lock = NSLock()
    private var value: Value

    /// Creates a separate lock for this instance.
    ///
    /// - Parameter value: The initial value. Reference types are stored without copying.
    public init(_ value: Value) {
        self.value = value
    }

    /// Reads the value while other reads and writes wait.
    ///
    /// - Parameter body: A synchronous operation that inspects the current value.
    /// - Returns: The result of the operation.
    /// - Throws: Any error from the operation, after releasing the lock.
    public func read<Result>(_ body: (Value) throws -> Result) rethrows -> Result {
        try lock.withLock { try body(value) }
    }

    /// Updates the value and computes a result under the same lock.
    ///
    /// - Parameter body: A synchronous operation with exclusive access to the stored value.
    /// - Returns: The result computed by the operation.
    /// - Throws: Any error from the operation. Changes made before the error remain in place.
    @discardableResult
    public func write<Result>(_ body: (inout Value) throws -> Result) rethrows -> Result {
        try lock.withLock { try body(&value) }
    }

    /// Replaces the value without running the old value's final release under the lock.
    ///
    /// - Parameter newValue: The value to store.
    public func write(_ newValue: Value) {
        var previous = newValue
        lock.withLock { swap(&value, &previous) }
        withExtendedLifetime(previous) {}
    }
}

// All access to the mutable field holds the same lock. Only Sendable values may cross isolation boundaries.
extension SProtrcted: @unchecked Sendable where Value: Sendable {}

extension SProtrcted: Equatable where Value: Equatable {
    /// Compares separate snapshots to avoid holding two locks at once.
    ///
    /// A concurrent write can occur between the two reads. Self-comparison uses
    /// a single snapshot and preserves the value's own equality rules.
    public static func == (lhs: SProtrcted, rhs: SProtrcted) -> Bool {
        let left = lhs.read { $0 }
        let right = lhs === rhs ? left : rhs.read { $0 }
        return left == right
    }
}

extension SProtrcted: Hashable where Value: Hashable {
    /// Hashes a snapshot after releasing the lock.
    ///
    /// - Important: Keep the value unchanged while this instance is a dictionary key or set member.
    /// - Parameter hasher: The hasher that receives the current value.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(read { $0 })
    }
}
