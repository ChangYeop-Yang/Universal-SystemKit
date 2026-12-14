/*
 * Copyright © 2026 Universal SystemKit. All rights reserved.
 * Copyright (c) 2022 Universal-SystemKit. All rights reserved.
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

#if os(iOS) || os(macOS)
import AppTrackingTransparency
import AVFoundation
import CoreBluetooth
import CoreLocation
import Speech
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
import UserNotifications

/// Reads the current app's access without asking the user for permission.
///
/// Read the status again when the app returns from Settings. A user can
/// change access while the app is in the background. Each framework keeps
/// its own status values, including limited and write-only access.
public enum SKPermission {

    /// The app's access to video capture. This does not check for a connected camera.
    @available(macCatalyst 14.0, *)
    public static var camera: AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .video)
    }

    /// The app's access to audio capture, independent of camera access.
    @available(macCatalyst 14.0, *)
    public static var microphone: AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .audio)
    }

    /// Access to contact records. Limited access covers only the contacts the user selected.
    public static var contacts: CNAuthorizationStatus {
        CNContactStore.authorizationStatus(for: .contacts)
    }

    /// Access to calendar events. Write-only access lets the app add events without reading existing ones.
    public static var calendar: EKAuthorizationStatus {
        EKEventStore.authorizationStatus(for: .event)
    }

    /// Access to reminders. A calendar grant does not cover reminders.
    public static var reminders: EKAuthorizationStatus {
        EKEventStore.authorizationStatus(for: .reminder)
    }

    /// Read and write access to the photo library, including access to selected photos.
    ///
    /// Older systems have a single status. Use it only when the system cannot
    /// report separate access levels, so limited access stays visible.
    public static var photos: PHAuthorizationStatus {
        if #available(iOS 14, macOS 11, macCatalyst 14, *) {
            return PHPhotoLibrary.authorizationStatus(for: .readWrite)
        }
        return PHPhotoLibrary.authorizationStatus()
    }

    /// Permission to save photos without requesting access to existing items.
    @available(iOS 14, macOS 11, macCatalyst 14, *)
    public static var addPhotos: PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .addOnly)
    }

    /// Reads location access without starting location updates.
    ///
    /// A new manager may report an initial value before Core Location sends its first update.
    /// Read the status again when the manager's delegate receives an authorization change.
    ///
    /// - Parameter manager: The app's existing manager. Call this on the thread that created it.
    /// - Returns: The app's current access, including when it can receive updates.
    public static func location(using manager: CLLocationManager) -> CLAuthorizationStatus {
        if #available(iOS 14, macOS 11, *) {
            return manager.authorizationStatus
        }
        return CLLocationManager.authorizationStatus()
    }

    /// Reads the level of detail allowed for location updates.
    ///
    /// - Parameter manager: The same manager used to check location access.
    /// - Returns: Full or reduced accuracy. Check location access before interpreting this value.
    @available(iOS 14, macOS 11, *)
    public static func locationAccuracy(using manager: CLLocationManager) -> CLAccuracyAuthorization {
        manager.accuracyAuthorization
    }

    /// Bluetooth access for the app. This check does not start a scan or report radio power.
    @available(iOS 13.1, macCatalyst 13.1, *)
    public static var bluetooth: CBManagerAuthorization {
        CBManager.authorization
    }

    /// Permission to recognize speech. Live input also requires microphone access.
    public static var speechRecognition: SFSpeechRecognizerAuthorizationStatus {
        SFSpeechRecognizer.authorizationStatus()
    }

    /// The user's choice about tracking across other companies' apps and websites.
    @available(iOS 14, macOS 11, *)
    public static var tracking: ATTrackingManager.AuthorizationStatus {
        ATTrackingManager.trackingAuthorizationStatus
    }

    /// Access to the user's Personal Voice. A grant does not mean a voice is available.
    @available(iOS 17, macOS 14, *)
    public static var personalVoice: AVSpeechSynthesizer.PersonalVoiceAuthorizationStatus {
        AVSpeechSynthesizer.personalVoiceAuthorizationStatus
    }

    #if os(macOS)
    /// Whether macOS trusts this process to use accessibility features to control other apps.
    public static var isAccessibilityTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Whether this process already has screen capture access. This check does not record the screen.
    public static var canCaptureScreen: Bool {
        CGPreflightScreenCaptureAccess()
    }

    /// Whether the process can listen to input events from other apps.
    public static var canMonitorInput: Bool {
        CGPreflightListenEventAccess()
    }

    /// Whether the process can send input events. Listening and sending use separate checks.
    public static var canPostEvents: Bool {
        CGPreflightPostEventAccess()
    }
    #elseif !targetEnvironment(macCatalyst)
    /// Access to motion activity records. Device support is a separate check.
    public static var motionActivity: CMAuthorizationStatus {
        CMMotionActivityManager.authorizationStatus()
    }

    #if compiler(>=6.1)
    /// Access to add app audio to calls. The system can disable the service for all apps.
    @available(iOS 18.2, *)
    public static var microphoneInjection: AVAudioApplication.MicrophoneInjectionPermission {
        AVAudioApplication.shared.microphoneInjectionPermission
    }
    #endif

    #if canImport(AlarmKit)
    /// Permission to schedule AlarmKit alarms. Notification access does not grant this permission.
    @available(iOS 26, *)
    public static var alarms: AlarmManager.AuthorizationState {
        AlarmManager.shared.authorizationState
    }
    #endif
    #endif

    /// Reads notification access and delivery options for the current app.
    ///
    /// Check individual options such as alerts and sounds even when the user
    /// allows notifications. Call this method from an app with a bundle identifier.
    ///
    /// - Returns: The system's current notification settings, including provisional access.
    public static func notificationSettings() async -> UNNotificationSettings {
        await UNUserNotificationCenter.current().notificationSettings()
    }
}

/// Legacy identifiers for reading values saved by earlier versions of SystemKit.
@available(*, deprecated, message: "Use SKPermission to read the current app's access.")
public enum SKPermissionServiceName: String, CaseIterable {

    case All = "All"
    
    case AddressBook = "kTCCServiceAddressBook"
    case AppleEvents = "kTCCServiceAppleEvents"
    case Bluetooth = "kTCCServiceBluetoothAlways"
    case Calendar = "kTCCServiceCalendar"
    case Camera = "kTCCServiceCamera"
    case ContactsFull = "kTCCServiceContactsFull"
    case ContactsLimited = "kTCCServiceContactsLimited"
    case FileProviderDomain = "kTCCServiceFileProviderDomain"
    case FileProviderPresence = "kTCCServiceFileProviderPresence"
    case Location = "kTCCServiceLocation"
    case MediaLibrary = "kTCCServiceMediaLibrary"
    case Microphone = "kTCCServiceMicrophone"
    case Motion = "kTCCServiceMotion"
    case Photos = "kTCCServicePhotos"
    case PhotosAdd = "kTCCServicePhotosAdd"
    case Prototype3Rights = "kTCCServicePrototype3Rights"
    case Prototype4Rights = "kTCCServicePrototype4Rights"
    case Reminders = "kTCCServiceReminders"
    case ScreenCapture = "kTCCServiceScreenCapture"
    case Siri = "kTCCServiceSiri"
    case SpeechRecognition = "kTCCServiceSpeechRecognition"
    case Willow = "kTCCServiceWillow"
    case Accessibility = "kTCCServiceAccessibility"
    case PostEvent = "kTCCServicePostEvent"
    case ListenEvent = "kTCCServiceListenEvent"
    case DeveloperTool = "kTCCServiceDeveloperTool"
    case HomeKit = "kTCCServiceHomeKit"
    case SocialService = "kTCCServiceSocial"
    case TVProvider = "kTCCServiceTVProvider"
    
    /* These seem to be carry-overs from macOS */
    case SystemPolicyFullDiskAccess = "kTCCServiceSystemPolicyAllFiles"
    case SystemPolicyDeveloperFiles = "kTCCServiceSystemPolicyDeveloperFiles"
    case SystemPolicyRemovableVolumes = "kTCCServiceSystemPolicyRemovableVolumes"
    case SystemPolicyNetworkVolumes = "kTCCServiceSystemPolicyNetworkVolumes"
    case SystemPolicyDesktopFolder = "kTCCServiceSystemPolicyDesktopFolder"
    case SystemPolicyDownloadsFolder = "kTCCServiceSystemPolicyDownloadsFolder"
    case SystemPolicyDocumentsFolder = "kTCCServiceSystemPolicyDocumentsFolder"
    case SystemPolicySysAdminFiles = "kTCCServiceSystemPolicySysAdminFiles"
    
    /* These seem to be carry-overs from iOS */
    case LiverPool = "kTCCServiceLiverpool"
    case Ubiquity = "kTCCServiceUbiquity"
    case ShareKit = "kTCCServiceShareKit"
    case LinkedIn = "kTCCServiceLinkedIn"
    case Twitter = "kTCCServiceTwitter"
    case FaceBook = "kTCCServiceFacebook"
    case SinaWeibo = "kTCCServiceSinaWeibo"
    case TencentWeibo = "kTCCServiceTencentWeibo"
    
    // MARK: Enum Computed Properties
    public var name: String { self.rawValue }
}
#endif
