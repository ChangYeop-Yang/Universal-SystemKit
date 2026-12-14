// Copyright © 2026 Universal SystemKit. All rights reserved.

#if os(macOS) || os(iOS)
import AVFoundation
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
