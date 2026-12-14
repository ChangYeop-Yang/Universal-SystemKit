// Copyright © 2026 Universal SystemKit. All rights reserved.

#if os(macOS) || os(iOS)
import AppTrackingTransparency
import AVFoundation
import CoreBluetooth
import CoreLocation
import Speech
#if compiler(>=6.3)
import Accessibility
#endif
#if os(macOS)
import ApplicationServices
#else
import CoreMotion
#if canImport(AlarmKit) && !targetEnvironment(macCatalyst)
import AlarmKit
#endif
#endif
import Contacts
import EventKit
import Photos
import SystemKit
import XCTest
#if os(iOS)
import UIKit
#endif

final class SettingsTests: XCTestCase {
    func testCaptureUsesSeparateMediaTypes() {
        if #available(macCatalyst 14, *) {
            XCTAssertEqual(SKPermission.camera, AVCaptureDevice.authorizationStatus(for: .video))
            XCTAssertEqual(SKPermission.microphone, AVCaptureDevice.authorizationStatus(for: .audio))
        }
    }

    func testContactsAndEventTypes() {
        XCTAssertEqual(SKPermission.contacts, CNContactStore.authorizationStatus(for: .contacts))
        XCTAssertEqual(SKPermission.calendar, EKEventStore.authorizationStatus(for: .event))
        XCTAssertEqual(SKPermission.reminders, EKEventStore.authorizationStatus(for: .reminder))
    }

    func testPhotoAccessLevels() {
        if #available(iOS 14, macOS 11, macCatalyst 14, *) {
            XCTAssertEqual(SKPermission.photos, PHPhotoLibrary.authorizationStatus(for: .readWrite))
            XCTAssertEqual(SKPermission.addPhotos, PHPhotoLibrary.authorizationStatus(for: .addOnly))
        } else {
            XCTAssertEqual(SKPermission.photos, PHPhotoLibrary.authorizationStatus())
        }
    }

    // Core Location can update the initial status between two reads on a new manager.
    @available(iOS 14, macOS 11, *)
    private final class LocationStub: CLLocationManager {
        var access: CLAuthorizationStatus = .notDetermined
        var accuracy: CLAccuracyAuthorization = .reducedAccuracy

        override var authorizationStatus: CLAuthorizationStatus { access }
        override var accuracyAuthorization: CLAccuracyAuthorization { accuracy }
    }

    @MainActor
    func testLocationUsesExistingManager() async {
        if #available(iOS 14, macOS 11, *) {
            let manager = LocationStub()
            XCTAssertEqual(SKPermission.location(using: manager), .notDetermined)
            manager.access = .denied
            XCTAssertEqual(SKPermission.location(using: manager), .denied)

            manager.access = .authorizedAlways
            XCTAssertEqual(SKPermission.location(using: manager), .authorizedAlways)
            XCTAssertEqual(SKPermission.locationAccuracy(using: manager), .reducedAccuracy)
            manager.accuracy = .fullAccuracy
            XCTAssertEqual(SKPermission.locationAccuracy(using: manager), .fullAccuracy)
        } else {
            XCTAssertEqual(SKPermission.location(using: CLLocationManager()), CLLocationManager.authorizationStatus())
        }
    }

    func testServicePermissions() {
        if #available(iOS 13.1, macCatalyst 13.1, *) {
            XCTAssertEqual(SKPermission.bluetooth, CBManager.authorization)
        }
        XCTAssertEqual(SKPermission.speechRecognition, SFSpeechRecognizer.authorizationStatus())
        if #available(iOS 14, macOS 11, *) {
            XCTAssertEqual(SKPermission.tracking, ATTrackingManager.trackingAuthorizationStatus)
        }
        if #available(iOS 17, macOS 14, *) {
            XCTAssertEqual(SKPermission.personalVoice, AVSpeechSynthesizer.personalVoiceAuthorizationStatus)
        }
    }

    #if compiler(>=6.3)
    @MainActor
    func testAccessibilitySupportWithoutOpeningSettings() async {
        if #available(iOS 26.4, macOS 26.4, *) {
            for feature in [AccessibilitySettings.Feature.personalVoiceAllowAppsToRequestToUse,
                            .allowAppsToAddAudioToCalls, .assistiveTouch, .assistiveTouchDevices,
                            .dwellControl, .captionStyles] {
                XCTAssertEqual(SKSettings.canOpenAccessibility(feature),
                               AccessibilitySettings.canOpenSettings(for: feature))
            }
        }
    }
    #endif

    #if os(macOS)
    func testProcessAccessWithoutPrompting() {
        XCTAssertEqual(SKPermission.isAccessibilityTrusted, AXIsProcessTrusted())
        XCTAssertEqual(SKPermission.canCaptureScreen, CGPreflightScreenCaptureAccess())
        XCTAssertEqual(SKPermission.canMonitorInput, CGPreflightListenEventAccess())
        XCTAssertEqual(SKPermission.canPostEvents, CGPreflightPostEventAccess())
    }
    #elseif !targetEnvironment(macCatalyst)
    func testMobileServicePermissions() {
        XCTAssertEqual(SKPermission.motionActivity, CMMotionActivityManager.authorizationStatus())
        #if compiler(>=6.1)
        if #available(iOS 18.2, *) {
            XCTAssertEqual(SKPermission.microphoneInjection, AVAudioApplication.shared.microphoneInjectionPermission)
        }
        #endif
        #if canImport(AlarmKit)
        if #available(iOS 26, *) {
            XCTAssertEqual(SKPermission.alarms, AlarmManager.shared.authorizationState)
        }
        #endif
    }
    #endif

    #if os(iOS)
    @MainActor
    func testSettingsDestinations() {
        XCTAssertEqual(SKSettings.appURL?.absoluteString, UIApplication.openSettingsURLString)
        if #available(iOS 16, *) {
            XCTAssertEqual(SKSettings.notificationsURL?.absoluteString, UIApplication.openNotificationSettingsURLString)
        } else if #available(iOS 15.4, *) {
            XCTAssertEqual(SKSettings.notificationsURL?.absoluteString, UIApplicationOpenNotificationSettingsURLString)
        }
        #if compiler(>=6.1)
        if #available(iOS 18.3, *) {
            XCTAssertEqual(SKSettings.defaultAppsURL?.absoluteString,
                           UIApplication.openDefaultApplicationsSettingsURLString)
        }
        #endif
    }
    #endif
}
#endif
