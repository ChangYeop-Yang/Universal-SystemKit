/*
 * Copyright © 2026 Universal SystemKit. All rights reserved.
 * Copyright (c) 2023 Universal SystemKit. All rights reserved.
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

/// A set of readings from one copy of the Mac's battery property table.
///
/// Individual fields use the same fallback values as ``SKIOBattery``. Each request owns
/// its service reference so overlapping requests can finish independently.
public struct SKIOBatteryResult: Codable {
    /// Estimated hours and minutes until full or empty, or `--:--` if unavailable.
    public let timeRemainingFormatted: String
    /// Whether the Mac reports an external power connection.
    public let poweredAC: Bool
    /// Whether the battery reports a full charge.
    public let charged: Bool
    /// Whether the battery is accepting a charge.
    public let charging: Bool
    /// Whole percentage from the capacity fields, or -1 for an invalid pair.
    public let charge: Double
    /// Battery temperature rounded up to whole degrees Celsius, or zero if unavailable.
    public let temperature: Double
    /// Expected cycle count for this model, or `Int.min` if unavailable.
    public let designCycleCount: Int
    /// Recorded charge cycles, or `Int.min` if unavailable.
    public let cycleCount: Int
    /// Current capacity on the scale reported by the device, or `Int.min` if unavailable.
    public let capacity: Int
    /// The original stored name keeps the same key in previously encoded results.
    public let maxCapactiy: Int
    /// Maximum capacity on the same scale as ``capacity``, or `Int.min` if unavailable.
    public var maxCapacity: Int { maxCapactiy }
    /// Original design capacity, or `Int.min` if unavailable.
    public let designCapacity: Int

    /// Opens the service, copies the table, and releases the service on every exit path.
    /// Initialization fails if the service or the property table is unavailable.
    public init?() {
        var battery = SKIOBattery()
        guard battery.open() == kIOReturnSuccess else { return nil }
        defer { _ = battery.close() }
        guard let reader = battery.snapshotReader() else { return nil }
        self.init(reader: reader)
    }

    /// Builds a result from one table and reuses both capacity fields for the percentage.
    init(reader: SKIOBattery) {
        poweredAC = reader.isACPowered()
        charging = reader.isCharging()
        charged = reader.isCharged()
        temperature = reader.temperature()
        cycleCount = reader.cycleCount()
        designCycleCount = reader.designCycleCount()
        capacity = reader.currentCapacity()
        maxCapactiy = reader.maxCapacity()
        designCapacity = reader.designCapacity()
        charge = reader.charge(current: capacity, maximum: maxCapactiy)
        timeRemainingFormatted = reader.timeRemainingFormatted()
    }
}

/**
    현재 장비에서 사용하고 있는 `처리 장치 (Central/Main processor)` 정보를 저장하고 있는 구조체 입니다.
 
     - Authors: `ChangYeop-Yang`
     - Date: `2022년도 11월 15일 화요일 22:21`
     - Since: [beltex/SystemKit](https://github.com/beltex/SystemKit)
     - Returns: `SKSystemMainControlResult`
 */
public struct SKIOSystemMainControlResult: Codable {
    
    // MARK: Static Properties
    
    private static let processCountInfo = SKIOSystem.processCounts()
    
    private static let processPowerInfo = SKIOSystem.CPUPowerLimit()
    
    // MARK: Integer Properties
    
    /// Total number of Processes
    public let processCount: Int
    
    /// Total number of Threads
    public let threadCount: Int
    
    /// Number of physical cores on this machine.
    public let physicalCores: Int
    
    /// Number of logical cores on this machine. Will be equal to physicalCores() unless it has hyper-threading, in which case it will be double.
    public let logicalCores: Int
    
    /// Defines the speed & voltage limits placed on the CPU. Represented as a percentage (0-100) of maximum CPU speed.
    public let processorSpeed: Double
    
    /// Represents the percentage (0-100) of CPU time available. 100% at normal operation. The OS may limit this time for a percentage less than 100%.
    public let schedulerTime: Double
    
    // MARK: Initalize
    public init() {

        self.logicalCores = SKIOSystem.logicalCores()
        self.physicalCores = SKIOSystem.physicalCores()

        self.processorSpeed = SKIOSystemMainControlResult.processPowerInfo.processorSpeed
        self.schedulerTime = SKIOSystemMainControlResult.processPowerInfo.schedulerTime

        self.processCount = SKIOSystemMainControlResult.processCountInfo.processCount
        self.threadCount = SKIOSystemMainControlResult.processCountInfo.threadCount
    }
}

/**
    현재 장비에서 사용하고 있는 `메모리 (Memory)` 정보를 저장하고 있는 구조체 입니다.
 
     - Authors: `ChangYeop-Yang`
     - Date: `2022년도 11월 28일 월요일 22:24`
     - Since: [beltex/SystemKit](https://github.com/beltex/SystemKit)
     - Returns: `SKSystemMemoryResult`
 */
public struct SKIOSystemMemoryResult: Codable {
    
    // MARK: Double Properties
    
    /// Size of physical memory on this machine
    public let physicalMemorySize: Double
    
    public let freeSize: Double
    
    public let activeSize: Double
    
    public let inActiveSize: Double
    
    public let compressedSize: Double
    
    public let wiredSize: Double
    
    // MARK: Initalize
    public init(unit: SKIOSystem.Unit = SKIOSystem.Unit.gigabyte) {
        
        // System memory usage [Free, Active, In-Active, Wired, Compressed]
        let usage = SKIOSystem.memoryUsage()
        
        self.freeSize = usage.free
        self.wiredSize = usage.wired
        self.activeSize = usage.active
        self.inActiveSize = usage.inactive
        self.compressedSize = usage.compressed
        
        self.physicalMemorySize = SKIOSystem.physicalMemory(unit)
    }
    
    // MARK: Method
    static func getMemoryUnit(_ value: Double) -> String {
        
        if value < 1.0 {
            let intValue: Int = Int(value * 1000.0)
            return String(format: "%d MB", intValue)
        }
        
        return String(format: "%.2f GB", value)
    }
}
#endif
