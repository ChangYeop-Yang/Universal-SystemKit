// Copyright © 2026 Universal SystemKit. All rights reserved.

import Foundation
#if os(macOS)
import IOKit.ps
#elseif os(watchOS)
import WatchKit
#elseif os(iOS) || os(visionOS)
import UIKit
#endif

public enum SKPowerSource: Equatable {
    case battery, external, ups, unknown, unsupported
}

/// Delivers the current source when an observer joins, then reports changes on the main actor.
@MainActor
public final class SKPowerSourceMonitor {
    public static let shared = SKPowerSourceMonitor()
    public typealias Handler = (SKPowerSource) -> Void

    private var handlers: [UUID: Handler] = [:]
    private var lastSource: SKPowerSource?
    private var stopWatching: (() -> Void)?
    private let read: () -> SKPowerSource
    private let watch: (@escaping () -> Void) -> (() -> Void)

    internal init(read: @escaping () -> SKPowerSource,
                  watch: @escaping (@escaping () -> Void) -> (() -> Void)) {
        self.read = read
        self.watch = watch
    }

    private convenience init() {
        self.init(read: Self.currentSource, watch: Self.observeChanges)
    }

    /// Keep the returned ID and pass it to removeObserver when observation ends.
    public func addObserver(_ handler: @escaping Handler) -> UUID {
        let id = UUID()
        if handlers.isEmpty {
            stopWatching = watch { [weak self] in self?.refresh() }
        }
        handlers[id] = handler
        let initial = read()
        if lastSource == initial {
            handler(initial)
        } else {
            deliver(initial)
        }
        return id
    }

    public func removeObserver(_ id: UUID) {
        handlers.removeValue(forKey: id)
        if handlers.isEmpty {
            stopWatching?()
            stopWatching = nil
            lastSource = nil
        }
    }

    private func refresh() {
        guard !handlers.isEmpty else { return }
        deliver(read())
    }

    private func deliver(_ source: SKPowerSource) {
        guard source != lastSource else { return }
        lastSource = source
        for id in Array(handlers.keys) where lastSource == source {
            handlers[id]?(source)
        }
    }

    private static func currentSource() -> SKPowerSource {
        #if os(macOS)
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let source = IOPSGetProvidingPowerSourceType(snapshot)?.takeUnretainedValue() else { return .unknown }
        switch source as String {
        case kIOPMACPowerKey: return .external
        case kIOPMBatteryPowerKey: return .battery
        case kIOPMUPSPowerKey: return .ups
        default: return .unknown
        }
        #elseif os(iOS) || os(visionOS) || os(watchOS)
        #if os(watchOS)
        let state = WKInterfaceDevice.current().batteryState
        #else
        let state = UIDevice.current.batteryState
        #endif
        switch state {
        case .charging, .full: return .external
        case .unplugged: return .battery
        default: return .unknown
        }
        #else
        return .unsupported
        #endif
    }

    private static func observeChanges(_ changed: @escaping () -> Void) -> () -> Void {
        #if os(macOS)
        let callback = PowerSourceCallback(changed)
        let context = Unmanaged.passUnretained(callback).toOpaque()
        guard let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            Unmanaged<PowerSourceCallback>.fromOpaque(context).takeUnretainedValue().changed()
        }, context)?.takeRetainedValue() else { return poll(changed) }
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        return {
            // IOKit borrows the context until the source is removed.
            withExtendedLifetime(callback) {
                CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
                CFRunLoopSourceInvalidate(source)
            }
        }
        #elseif os(watchOS)
        let device = WKInterfaceDevice.current()
        let enabled = device.isBatteryMonitoringEnabled
        device.isBatteryMonitoringEnabled = true
        let stop = poll(changed)
        return {
            stop()
            if !enabled { device.isBatteryMonitoringEnabled = false }
        }
        #elseif os(iOS) || os(visionOS)
        let device = UIDevice.current
        let enabled = device.isBatteryMonitoringEnabled
        device.isBatteryMonitoringEnabled = true
        let center = NotificationCenter.default
        let observer = center.addObserver(forName: UIDevice.batteryStateDidChangeNotification,
                                          object: device, queue: .main) { _ in changed() }
        return {
            center.removeObserver(observer)
            if !enabled { device.isBatteryMonitoringEnabled = false }
        }
        #else
        return {}
        #endif
    }

    #if os(macOS) || os(watchOS)
    private static func poll(_ changed: @escaping () -> Void) -> () -> Void {
        let timer = Timer(timeInterval: 10, repeats: true) { _ in changed() }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        return { timer.invalidate() }
    }
    #endif
}

#if os(macOS)
private final class PowerSourceCallback {
    let changed: () -> Void

    init(_ changed: @escaping () -> Void) {
        self.changed = changed
    }
}
#endif
