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
import AuthenticationServices
import Foundation
#if compiler(>=6.0)
import Accessibility
#endif

public extension SKSettings {
    /// Opens the page where the user selects AutoFill providers.
    ///
    /// - Throws: The system error if the page cannot open. The user chooses whether to enable a provider.
    @MainActor
    @available(iOS 17, macOS 14, *)
    static func openAutoFillProviders() async throws {
        try await ASSettingsHelper.openCredentialProviderAppSettings()
    }

    /// Opens the provider list for verification codes without changing the selection.
    ///
    /// - Throws: The error returned by Authentication Services if the page cannot open.
    @MainActor
    @available(iOS 17, macOS 14, *)
    static func openVerificationCodeProviders() async throws {
        try await ASSettingsHelper.openVerificationCodeAppSettings()
    }

    #if compiler(>=6.0)
    /// Opens a system accessibility page after the user selects a feature.
    ///
    /// - Parameter feature: An Apple settings destination available in the app's SDK.
    /// - Throws: The system error if the device cannot open the requested page.
    @MainActor
    @available(iOS 18, macOS 15, *)
    static func openAccessibility(_ feature: AccessibilitySettings.Feature) async throws {
        try await AccessibilitySettings.openSettings(for: feature)
    }

    #if compiler(>=6.3)
    /// Checks a destination before showing a link on devices with different accessibility features.
    ///
    /// - Parameter feature: The page the app plans to open.
    /// - Returns: Whether the app can open this page. A command-line process or test runner
    ///   without a host app returns `false` without contacting the system settings service.
    @MainActor
    @available(iOS 26.4, macOS 26.4, *)
    static func canOpenAccessibility(_ feature: AccessibilitySettings.Feature) -> Bool {
        guard Bundle.main.bundleURL.pathExtension == "app" else { return false }
        return AccessibilitySettings.canOpenSettings(for: feature)
    }
    #endif
    #endif
}
#endif

#if os(iOS)
import UIKit

/// Settings destinations that the app can open after a user action.
///
/// Pass the URL to UIApplication.open and check its result. Opening a page
/// does not grant access. Read the relevant permission when the app returns.
@MainActor
public enum SKSettings {
    /// The current app's page in Settings.
    public static var appURL: URL? {
        URL(string: UIApplication.openSettingsURLString)
    }

    /// Notification options for the current app. Before iOS 15.4, use the app page instead.
    @available(iOS 15.4, *)
    public static var notificationsURL: URL? {
        if #available(iOS 16, *) {
            return URL(string: UIApplication.openNotificationSettingsURLString)
        }
        return URL(string: UIApplicationOpenNotificationSettingsURLString)
    }

    #if compiler(>=6.1)
    /// The system page where the user can choose default apps by category.
    @available(iOS 18.3, *)
    public static var defaultAppsURL: URL? {
        URL(string: UIApplication.openDefaultApplicationsSettingsURLString)
    }
    #endif
}
#elseif os(macOS)
import ServiceManagement

/// System Settings actions provided by macOS.
public enum SKSettings {
    /// Asks macOS to show Login Items so the user can review background services.
    ///
    /// This call does not register a service or report whether the user changed it.
    /// Check the service's status when the app becomes active again.
    @MainActor
    @available(macOS 13, *)
    public static func openLoginItems() {
        SMAppService.openSystemSettingsLoginItems()
    }
}

/// Legacy strings for saved preferences. Apple does not guarantee these destinations.
@available(*, deprecated, message: "Use SKSettings for supported destinations.")
public enum SKDefaultPreferencePane: String, CaseIterable {
    
    case Battery = "x-apple.systempreferences:com.apple.preference.battery"
    case Password = "x-apple.systempreferences:com.apple.preferences.password"
    case Notifications = "x-apple.systempreferences:com.apple.preference.notifications"
    case SoftwareUpdate = "x-apple.systempreferences:com.apple.preferences.softwareupdate?client=softwareupdateapp"
    case FamilySharingPrefPane = "x-apple.systempreferences:com.apple.preferences.FamilySharingPrefPane"
    case AppleID = "x-apple.systempreferences:com.apple.preferences.AppleIDPrefPane"
    case Wallet = "x-apple.systempreferences:com.apple.preferences.wallet"
    case Profile = "x-apple.systempreferences:com.apple.preferences.configurationprofiles"
    case Screentime = "x-apple.systempreferences:com.apple.preference.screentime"
    
    // MARK: macOS Ventura (Version 13.*)
    case LoginItems = "x-apple.systempreferences:com.apple.LoginItems-Settings.extension"
    case DesktopScreenEffect = "x-apple.systempreferences:com.apple.preference.desktopscreeneffect"
}

/// Legacy strings for saved preferences. Apple does not guarantee these destinations.
@available(*, deprecated, message: "Use SKSettings for supported destinations.")
public enum SKAccessibilityPreferencePane: String, CaseIterable {

    case Display = "x-apple.systempreferences:com.apple.preference.universalaccess?Seeing_Display"
    case Zoom = "x-apple.systempreferences:com.apple.preference.universalaccess?Seeing_Zoom"
    case VoiceOver = "x-apple.systempreferences:com.apple.preference.universalaccess?Seeing_VoiceOver"
    case Descriptions = "x-apple.systempreferences:com.apple.preference.universalaccess?Media_Descriptions"
    case Captions = "x-apple.systempreferences:com.apple.preference.universalaccess?Captioning"
    case Audio = "x-apple.systempreferences:com.apple.preference.universalaccess?Hearing"
    case Keyboard = "x-apple.systempreferences:com.apple.preference.universalaccess?Keyboard"
    case Mouse = "x-apple.systempreferences:com.apple.preference.universalaccess?Mouse"
    case Switch = "x-apple.systempreferences:com.apple.preference.universalaccess?Switch"
    case Dictation = "x-apple.systempreferences:com.apple.preference.universalaccess?SpeakableItems"
}

/// Legacy strings for saved preferences. Apple does not guarantee these destinations.
@available(*, deprecated, message: "Use SKSettings for supported destinations.")
public enum SKSharingPreferencePane: String, CaseIterable {
    
    case Main = "x-apple.systempreferences:com.apple.preferences.sharing"
    
    case ShareScreen = "x-apple.systempreferences:com.apple.preferences.sharing?Services_ScreenSharing"
    case SharePrint = "x-apple.systempreferences:com.apple.preferences.sharing?Services_PrinterSharing"
    case ShareFile = "x-apple.systempreferences:com.apple.preferences.sharing?Services_PersonalFileSharing"
    case ShareInternet = "x-apple.systempreferences:com.apple.preferences.sharing?Internet"
    case ShareBluetooth = "x-apple.systempreferences:com.apple.preferences.sharing?Services_BluetoothSharing"
    
    case RemoteLogin = "x-apple.systempreferences:com.apple.preferences.sharing?Services_RemoteLogin"
    case RemoteAppleEvents = "x-apple.systempreferences:com.apple.preferences.sharing?Services_RemoteAppleEvent"
    case RemoteManagement = "x-apple.systempreferences:com.apple.preferences.sharing?Services_ARDService"
}

/// Legacy strings for saved preferences. Apple does not guarantee these destinations.
@available(*, deprecated, message: "Use SKSettings for supported destinations.")
public enum SKDictationSpeechPreferencePane: String, CaseIterable {
    
    case Dictation = "x-apple.systempreferences:com.apple.preference.speech?Dictation"
    case TextToSpeech = "x-apple.systempreferences:com.apple.preference.speech?TTS"
}

/// Legacy strings for saved preferences. Apple does not guarantee these destinations.
@available(*, deprecated, message: "Use SKSettings for supported destinations.")
public enum SKSecurityPrivacyPreferencePane: String, CaseIterable {
    
    case Main = "x-apple.systempreferences:com.apple.preference.security"
    
    case General = "x-apple.systempreferences:com.apple.preference.security?General"
    case FileVault = "x-apple.systempreferences:com.apple.preference.security?FDE"
    case Firewall = "x-apple.systempreferences:com.apple.preference.security?Firewall"
    case Advanced = "x-apple.systempreferences:com.apple.preference.security?Advanced"
    case Privacy = "x-apple.systempreferences:com.apple.preference.security?Privacy"
    
    case PrivacyAccessibility = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    case PrivacyAssistive = "x-apple.systempreferences:com.apple.preference.security?Privacy_Assistive"
    case PrivacyLocationServices = "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices"
    case PrivacyContacts = "x-apple.systempreferences:com.apple.preference.security?Privacy_Contacts"
    case PrivacyDiagnosticsUsage = "x-apple.systempreferences:com.apple.preference.security?Privacy_Diagnostics"
    case PrivacyCalendars = "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars"
    case PrivacyReminders = "x-apple.systempreferences:com.apple.preference.security?Privacy_Reminders"
    case PrivacyTencentWeibo = "x-apple.systempreferences:com.apple.preference.security?Privacy_TencentWeibo"
    case PrivacyAutomation = "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation"
    case PrivacyAdvertising = "x-apple.systempreferences:com.apple.preference.security?Privacy_Advertising"
    
    case PrivacyFacebook = "x-apple.systempreferences:com.apple.preference.security?Privacy_Facebook"
    case PrivacyLinkedIn = "x-apple.systempreferences:com.apple.preference.security?Privacy_LinkedIn"
    case PrivacyTwitter = "x-apple.systempreferences:com.apple.preference.security?Privacy_Twitter"
    case PrivacyWeibo = "x-apple.systempreferences:com.apple.preference.security?Privacy_Weibo"
    
    case PrivacyFullDiskAccess = "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
    
    // MARK: macOS Catalina (Version: 10.15)
    case PrivacyDevTools = "x-apple.systempreferences:com.apple.preference.security?Privacy_DevTools"
    case PrivacyDesktopFolder = "x-apple.systempreferences:com.apple.preference.security?Privacy_DesktopFolder"
    case PrivacyDocumentsFolder = "x-apple.systempreferences:com.apple.preference.security?Privacy_DocumentsFolder"
    case PrivacyDownloadsFolder = "x-apple.systempreferences:com.apple.preference.security?Privacy_DownloadsFolder"
    case PrivacyNetworkVolume = "x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkVolume"
    case PrivacyRemovableVolume = "x-apple.systempreferences:com.apple.preference.security?Privacy_RemovableVolume"
    case PrivacyInputMonitoring = "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent"
    case PrivacyScreenCapture = "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
}
#endif
