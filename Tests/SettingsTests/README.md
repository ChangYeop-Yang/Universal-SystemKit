# 📂 SettingsTests

[![Browse folder contents](https://img.shields.io/badge/Browse-Contents-blue)](#contents)

## Overview

Run `swift test --filter SettingsTests` on macOS. Most tests compare two consecutive reads, so leave permissions unchanged during the run. They never request access or open Settings.

| Check | Expected result | Failure signal |
| --- | --- | --- |
| Capture | Camera matches video and microphone matches audio. | A value differs from AVFoundation. Use different grants to expose swapped media types. |
| Contacts and events | Each value matches its Contacts or EventKit entity. | A limited or write-only status changes, or events and reminders use the same grant when their settings differ. |
| Photos | Read/write and add-only match Photos separately on iOS 14 and macOS 11 or later. Older systems return the single status. | A limited selection appears as full access, or one level uses the other level's result. |
| Location | On iOS 14 and macOS 11 or later, a test manager changes from undetermined to denied to always authorized, then from reduced to full accuracy. Older systems use the class method. | The wrapper creates its own manager, returns a stale value, or loses an accuracy change. |
| Shared services | Bluetooth, speech, tracking, and Personal Voice match their own frameworks. | A status changes during conversion or the test triggers a prompt. |
| Process access (macOS) | Accessibility trust and each Core Graphics check match the current process. | Input monitoring and event posting differ from their respective checks. A denied result alone is valid. |
| Mobile services (iOS test destination only) | Activity, call audio, and alarms match the available system services. | A disabled service looks like a user denial or alarm access follows notification access. |
| Accessibility pages (Swift 6.3 and OS 26.4 or later) | All six results must match AccessibilitySettings. | A device without a destination reports support or a page opens during the check. |
| Settings URLs (iOS test destination only) | Each available URL matches UIKit's string, including the iOS 15.4–15.x notification constant. | A URL is missing or points to another page. |

A new location manager can update its status between reads. The test controls these changes so the first system update cannot affect the result.

Matching grants can hide a mix-up. In a signed app, allow camera access, deny microphone access, and repeat the checks after returning from Settings. Compare notification options with the app's system settings. On macOS 13 or later, check that Login Items opens without changing registration. Open AutoFill and verification code settings separately and verify the provider list. For each supported accessibility page, check the destination after a tap. An unsupported page should be hidden or produce a handled error. These app checks require a host and run separately from SwiftPM tests.

## Contents

- [SettingsTests.swift](SettingsTests.swift)

---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
