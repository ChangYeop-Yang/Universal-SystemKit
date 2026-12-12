// Copyright © 2026 Universal SystemKit. All rights reserved.

import Foundation
#if os(macOS)
import IOKit.ps
#elseif os(watchOS)
import WatchKit
#elseif os(iOS) || os(visionOS)
import UIKit
#endif

/// The source of power reported by the device.
public enum SKPowerSource: Equatable {
    /// The device is running on battery power.
    case battery
    /// The device is connected to external power, even if the battery is already full.
    case external
    /// An uninterruptible power supply is providing power to the Mac.
    case ups
    /// The platform supports monitoring, but the current reading is missing or unrecognized.
    case unknown
    /// The monitor has no power source API for this platform.
    case unsupported
}

/// A recoverable failure that the monitor reports while observation continues.
enum SKPowerSourceError: Error, Equatable {
    case readingUnavailable
    case notificationRegistrationFailed

    var message: String {
        switch self {
        case .readingUnavailable:
            return "Could not determine the current power source."
        case .notificationRegistrationFailed:
            return "Could not register for IOKit notifications. Switching to polling."
        }
    }
}

/// Reports the current power source and delivers changes on the main actor.
///
/// All observers share one system subscription. It starts when the first observer
/// registers and ends when the last observer is removed.
@MainActor
public final class SKPowerSourceMonitor: SKClass {
    /// The SystemKit label for this monitor type.
    public nonisolated static let label = "com.SystemKit.SKPowerSourceMonitor"
    /// A stable UUID for the monitor type. Each observer receives its own ID.
    public nonisolated static let identifier = "8E9B8EFD-C6D3-4E7D-8421-2566E5FEC910"

    /// The monitor shared by callers throughout the app.
    public static let shared = SKPowerSourceMonitor()
    /// A closure that receives the initial power source and each observed change.
    public typealias Handler = (SKPowerSource) -> Void

    private var handlers: [UUID: Handler] = [:]
    private var watchID: UUID?
    private var pending: [(source: SKPowerSource, recipients: [UUID])] = []
    private var isDelivering = false
    private var lastSource: SKPowerSource?
    private var stopWatching: (() -> Void)?
    private let read: () -> SKPowerSource
    private let watch: (@escaping () -> Void) -> (() -> Void)?
    private let startPolling: @MainActor (@escaping () -> Void) -> (() -> Void)
    private let reportError: (SKPowerSourceError) -> Void

    /// Creates a monitor with a source reader and a way to watch for changes.
    ///
    /// - Parameters:
    ///   - read: Returns the source at the time of the call.
    ///   - watch: Returns a stop closure, or `nil` if notification setup fails.
    ///   - startPolling: Starts periodic checks after a setup failure and returns a stop closure.
    ///   - reportError: Receives setup failures and the first unknown reading in each series.
    internal init(read: @escaping () -> SKPowerSource,
                  watch: @escaping (@escaping () -> Void) -> (() -> Void)?,
                  startPolling: @escaping @MainActor (@escaping () -> Void) -> (() -> Void) = { poll($0) },
                  reportError: @escaping (SKPowerSourceError) -> Void = { error in
                      logger.warning("[SKPowerSourceMonitor] \(error.message)")
                  }) {
        self.read = read
        self.watch = watch
        self.startPolling = startPolling
        self.reportError = reportError
    }

    private convenience init() {
        self.init(read: Self.currentSource, watch: Self.observeChanges)
    }

    /// Registers a handler and calls it with the current source before returning.
    ///
    /// After the first call, the handler receives a value only when the monitor
    /// reads a different source. On an unsupported platform, the initial value
    /// is ``SKPowerSource/unsupported``.
    ///
    /// - Parameter handler: A closure the monitor keeps and calls on the main actor
    ///   until you remove the observer.
    /// - Returns: The ID to pass to ``removeObserver(_:)`` to end this subscription.
    public func addObserver(_ handler: @escaping Handler) -> UUID {
        let id = UUID()
        if handlers.isEmpty {
            watchID = id
            let changed = { [weak self] in
                guard let self, self.watchID == id else { return }
                self.record(self.read())
                self.deliverPending()
            }
            if let stop = watch(changed) {
                stopWatching = stop
            } else {
                stopWatching = startPolling(changed)
                reportError(.notificationRegistrationFailed)
            }
        }
        let initial = read()
        record(initial)
        handlers[id] = handler
        handler(initial)
        deliverPending()
        return id
    }

    /// Stops delivery to an observer, including changes still waiting to be delivered.
    ///
    /// You can remove an observer from inside its handler. Removing the last
    /// observer also releases the system subscription.
    ///
    /// - Parameter id: The ID returned by ``addObserver(_:)``. An unknown or
    ///   previously removed ID has no effect.
    public func removeObserver(_ id: UUID) {
        guard handlers.removeValue(forKey: id) != nil, handlers.isEmpty else { return }
        watchID = nil
        lastSource = nil
        pending.removeAll()
        let stop = stopWatching
        stopWatching = nil
        stop?()
    }

    /// Saves a new reading and queues it for the observers registered at that point.
    ///
    /// - Parameter source: The latest reading. Consecutive equal readings count as one.
    private func record(_ source: SKPowerSource) {
        guard source != lastSource else { return }
        lastSource = source
        if !handlers.isEmpty {
            pending.append((source, Array(handlers.keys)))
        }
        if source == .unknown { reportError(.readingUnavailable) }
    }

    /// Delivers queued changes in the order they were recorded.
    ///
    /// If a handler triggers another change, the current delivery finishes before
    /// the next one starts. Looking up each handler just before calling it lets an
    /// observer leave while a change is being delivered.
    private func deliverPending() {
        guard !isDelivering else { return }
        isDelivering = true
        defer { isDelivering = false }
        while !pending.isEmpty {
            let batch = pending
            pending.removeAll(keepingCapacity: true)
            for event in batch {
                for id in event.recipients {
                    handlers[id]?(event.source)
                }
            }
        }
    }

    /// Reads the source from IOKit on macOS or from the battery state on iOS,
    /// iPadOS, visionOS, and watchOS. A charging or full battery indicates external power.
    ///
    /// - Returns: The reported source, ``SKPowerSource/unknown`` if the reading is
    ///   unavailable or unrecognized, or ``SKPowerSource/unsupported`` on other platforms.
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

    /// Starts listening for system notifications on macOS, iOS, iPadOS, and visionOS.
    ///
    /// watchOS uses a timer. macOS also uses a timer if IOKit cannot create a
    /// notification source. Other platforms do not schedule any callbacks.
    ///
    /// - Parameter changed: A closure called on the main thread to request a fresh reading.
    /// - Returns: `nil` if IOKit setup fails, or a closure that stops observation. On platforms with
    ///   battery monitoring, it turns monitoring off only if this call turned it on.
    private static func observeChanges(_ changed: @escaping () -> Void) -> (() -> Void)? {
        #if os(macOS)
        let callback = PowerSourceCallback(changed)
        let context = Unmanaged.passUnretained(callback).toOpaque()
        guard let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            Unmanaged<PowerSourceCallback>.fromOpaque(context).takeUnretainedValue().changed()
        }, context)?.takeRetainedValue() else {
            return nil
        }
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

    /// Schedules a check every ten seconds on the main run loop, with one second of tolerance.
    ///
    /// A source change that starts and ends between checks can go undetected.
    ///
    /// - Parameter changed: A closure that requests a reading each time the timer fires.
    /// - Returns: A closure that stops the timer.
    private static func poll(_ changed: @escaping () -> Void) -> () -> Void {
        let timer = Timer(timeInterval: 10, repeats: true) { _ in changed() }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        return { timer.invalidate() }
    }
}

#if os(macOS)
/// Holds the Swift closure passed to IOKit through its context pointer.
private final class PowerSourceCallback {
    let changed: () -> Void

    init(_ changed: @escaping () -> Void) {
        self.changed = changed
    }
}
#endif
