/*
 * Copyright © 2026 Universal SystemKit. All rights reserved.
 * Copyright (c) 2022 Universal SystemKit. All rights reserved.
 * Copyright (C) 2014-2017  beltex <https://github.com/beltex>
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 * THE SOFTWARE.
 */

#if os(macOS)
import Foundation
import IOKit

/// Failures that can occur while reading the Mac's built-in battery.
enum SKIOBatteryError: Error, Equatable {
    case alreadyOpen
    case notOpen
    case serviceUnavailable
    case releaseFailed(kern_return_t)
    case snapshotFailed(kern_return_t)
    case invalidProperty(String)
    case invalidCapacity

    var message: String {
        switch self {
        case .alreadyOpen: return "The battery service is already open."
        case .notOpen: return "Open the battery service before reading or closing it."
        case .serviceUnavailable: return "The AppleSmartBattery service is unavailable."
        case .releaseFailed(let code): return "Could not release the battery service (code \(code))."
        case .snapshotFailed(let code): return "Could not read the battery snapshot (code \(code))."
        case .invalidProperty(let key): return "Missing or invalid battery property: \(key)."
        case .invalidCapacity: return "The battery capacity values cannot produce a valid percentage."
        }
    }
}

/// Reads battery data from the first AppleSmartBattery service on macOS.
///
/// Call ``open()`` before reading and use `defer` to call ``close()`` after a successful open.
/// Copies of an open reader share the service until the last copy closes or goes out of scope.
/// Use ``SKIOBatteryResult`` to read several fields from one registry snapshot.
public struct SKIOBattery {
    /// The SystemKit label for battery readings.
    public static let label = Service.label
    /// A fixed UUID string shared by all battery readers.
    public static let identifier = Service.identifier

    /// The scale used for the final temperature reading.
    public enum TemperatureUnit {
        case celsius
        case fahrenheit
        case kelvin
    }

    /// Owns one IOKit reference even when callers copy the reader.
    private final class Service: SKClass {
        static let label = "com.SystemKit.SKIOBattery"
        static let identifier = "046E8562-9EF4-40AF-AAE3-FC02DA15AB51"
        private(set) var handle: io_service_t
        let release: (io_service_t) -> kern_return_t
        let report: (SKIOBatteryError) -> Void

        init(_ handle: io_service_t, release: @escaping (io_service_t) -> kern_return_t,
             report: @escaping (SKIOBatteryError) -> Void) {
            self.handle = handle
            self.release = release
            self.report = report
        }

        /// Clears the handle before release so cleanup cannot release it twice.
        /// - Returns: The status from IOKit, or success if the handle was already released.
        func close() -> kern_return_t {
            guard handle != 0 else { return kIOReturnSuccess }
            let value = handle
            handle = 0
            let status = release(value)
            if status != kIOReturnSuccess { report(.releaseFailed(status)) }
            return status
        }

        deinit { _ = close() }
    }

    private var service: Service?
    private let acquire: () -> io_service_t
    private let release: (io_service_t) -> kern_return_t
    private let report: (SKIOBatteryError) -> Void
    private let snapshot: [String: Any]?

    /// Creates a closed reader. No registry lookup takes place until ``open()``.
    public init() {
        self.init(acquire: {
            guard let matching = IOServiceNameMatching("AppleSmartBattery") else { return 0 }
            if #available(macOS 12, *) {
                return IOServiceGetMatchingService(kIOMainPortDefault, matching)
            }
            return IOServiceGetMatchingService(kIOMasterPortDefault, matching)
        }, release: { IOObjectRelease($0) }, report: { error in
            logger.warning("[SKIOBattery] \(error.message)")
        })
    }

    /// Supplies service operations for live reads or a fixed property table for a single result.
    init(acquire: @escaping () -> io_service_t, release: @escaping (io_service_t) -> kern_return_t,
         report: @escaping (SKIOBatteryError) -> Void, snapshot: [String: Any]? = nil) {
        self.acquire = acquire
        self.release = release
        self.report = report
        self.snapshot = snapshot
    }

    /// Finds the battery service and keeps one reference for subsequent reads.
    ///
    /// - Returns: `kIOReturnSuccess` on success, `kIOReturnStillOpen` for a repeated call,
    ///   or `kIOReturnNotFound` when the Mac has no matching service.
    public mutating func open() -> kern_return_t {
        guard service == nil else {
            report(.alreadyOpen)
            return kIOReturnStillOpen
        }
        let handle = acquire()
        guard handle != 0 else {
            report(.serviceUnavailable)
            return kIOReturnNotFound
        }
        service = Service(handle, release: release, report: report)
        return kIOReturnSuccess
    }

    /// Detaches this reader from the service. Other copies can continue to read.
    ///
    /// - Returns: `kIOReturnNotOpen` for a closed reader, success if another copy owns
    ///   the service, or the IOKit release status for the final owner.
    public mutating func close() -> kern_return_t {
        guard service != nil else {
            report(.notOpen)
            return kIOReturnNotOpen
        }
        defer { service = nil }
        if isKnownUniquelyReferenced(&service), let service { return service.close() }
        return kIOReturnSuccess
    }

    /// Copies the property table once so all fields in a result describe the same instant.
    /// - Returns: A reader backed by the copied table, or `nil` if the copy fails.
    func snapshotReader() -> SKIOBattery? {
        guard let service else {
            report(.notOpen)
            return nil
        }
        var table: Unmanaged<CFMutableDictionary>?
        let status = IORegistryEntryCreateCFProperties(service.handle, &table, kCFAllocatorDefault, 0)
        guard status == kIOReturnSuccess, let values = table?.takeRetainedValue() as? [String: Any] else {
            report(.snapshotFailed(status))
            return nil
        }
        return SKIOBattery(acquire: acquire, release: release, report: report, snapshot: values)
    }

    /// Reads a single key from a snapshot or requests a fresh value from IOKit.
    /// The Create rule gives the caller ownership of each live property.
    ///
    /// - Parameter key: The case-sensitive registry property name.
    /// - Returns: The requested value, or `nil` if the key is missing or has the wrong type.
    private func property<Value>(_ key: String) -> Value? {
        let raw: Any?
        if let snapshot {
            raw = snapshot[key]
        } else if let service {
            raw = IORegistryEntryCreateCFProperty(service.handle, key as CFString, kCFAllocatorDefault, 0)?
                .takeRetainedValue()
        } else {
            report(.notOpen)
            return nil
        }
        guard let value = raw as? Value else {
            report(.invalidProperty(key))
            return nil
        }
        return value
    }

    /// Reads the charge currently stored in the battery.
    /// - Returns: The raw capacity or `Int.min` if unavailable. Some Macs use a scale of 0 to 100.
    public func currentCapacity() -> Int { property("CurrentCapacity") ?? .min }

    /// Reads the full capacity on the same scale as ``currentCapacity()``.
    /// - Returns: The reported maximum, or `Int.min` if unavailable.
    public func maxCapacity() -> Int { property("MaxCapacity") ?? .min }

    /// Preserves the original spelling for callers of earlier releases.
    /// - Returns: The same value as ``maxCapacity()``.
    public func maxCapactiy() -> Int { maxCapacity() }

    /// Reads the original capacity specified by the battery maker.
    /// - Returns: The raw design capacity or `Int.min` if unavailable. Its scale may differ
    ///   from the scale used for current and maximum capacity.
    public func designCapacity() -> Int { property("DesignCapacity") ?? .min }

    /// Reads the number of charge cycles recorded by the battery.
    /// - Returns: The cycle count, or `Int.min` if unavailable.
    public func cycleCount() -> Int { property("CycleCount") ?? .min }

    /// Reads the cycle count specified for this battery model.
    /// - Returns: The design cycle count, or `Int.min` when the device omits this field.
    public func designCycleCount() -> Int { property("DesignCycleCount9C") ?? .min }

    /// Checks whether an external power source is connected, even when charging is paused.
    /// - Returns: `true` when connected, or `false` when disconnected or unavailable.
    public func isACPowered() -> Bool { property("ExternalConnected") ?? false }

    /// Checks whether the battery is currently accepting a charge.
    /// - Returns: `true` while charging, or `false` when idle or unavailable.
    public func isCharging() -> Bool { property("IsCharging") ?? false }

    /// Checks whether the battery reports a full charge.
    /// - Returns: `true` for a full battery, or `false` for a partial or unavailable reading.
    public func isCharged() -> Bool { property("FullyCharged") ?? false }

    /// Calculates the percentage from the current and maximum capacities.
    /// - Returns: A whole percentage rounded down, or `-1` if either value is missing
    ///   or the pair falls outside the valid range. An empty battery returns zero.
    public func charge() -> Double {
        let current = currentCapacity()
        guard current != .min else { return -1 }
        return charge(current: current, maximum: maxCapacity())
    }

    /// Uses values already read for a result to avoid a second pair of registry lookups.
    func charge(current: Int, maximum: Int) -> Double {
        guard current != .min, maximum != .min else { return -1 }
        guard maximum > 0, current >= 0, current <= maximum else {
            report(.invalidCapacity)
            return -1
        }
        return floor(Double(current) * 100 / Double(maximum))
    }

    /// Reads the estimated minutes until the battery is full or empty.
    /// - Returns: Minutes, or `Int.min` for a missing, negative, or unknown estimate.
    public func timeRemaining() -> Int {
        guard let minutes: Int = property("TimeRemaining"),
              minutes >= 0, minutes != 65_535 else { return .min }
        return minutes
    }

    /// Formats the estimated duration with two digits for minutes.
    /// - Returns: A duration such as `1:05` for 65 minutes, or `--:--` when unavailable.
    public func timeRemainingFormatted() -> String {
        let minutes = timeRemaining()
        guard minutes != .min else { return "--:--" }
        return "\(minutes / 60):" + String(format: "%02d", minutes % 60)
    }

    /// Converts the registry reading from hundredths of a degree Celsius.
    ///
    /// - Parameter unit: The output scale. The default is Celsius.
    /// - Returns: The temperature rounded up after conversion, or zero when unavailable.
    public func temperature(_ unit: TemperatureUnit = .celsius) -> Double {
        guard let raw: NSNumber = property("Temperature") else { return 0 }
        let celsius = raw.doubleValue / 100
        switch unit {
        case .celsius: return ceil(celsius)
        case .fahrenheit: return ceil(celsius * 1.8 + 32)
        case .kelvin: return ceil(celsius + 273.15)
        }
    }
}
#endif
