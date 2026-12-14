# 📂 SettingsTests

[![Browse folder contents](https://img.shields.io/badge/Browse-Contents-blue)](#contents)

## Overview

Run `swift test --filter SettingsTests` on macOS. The tests compare two consecutive reads, so leave permissions unchanged during the run. They never request access or open Settings.

| Check | Expected result | Failure signal |
| --- | --- | --- |
| Capture | Camera matches video and microphone matches audio. | A value differs from AVFoundation. Use different grants to expose swapped media types. |
| Contacts and events | Each value matches its Contacts or EventKit entity. | A limited or write-only status changes, or events and reminders use the same grant when their settings differ. |
| Photos | Read/write and add-only match Photos separately on iOS 14 and macOS 11 or later. Older systems return the single status. | A limited selection appears as full access, or one level uses the other level's result. |
| Settings URLs (iOS test destination only) | Each available URL matches UIKit's string, including the iOS 15.4–15.x notification constant. | A URL is missing or points to another page. |

Matching grants can hide a mix-up. In a signed app, allow camera access, deny microphone access, and repeat the checks after returning from Settings. Compare notification options with the app's system settings. On macOS 13 or later, check that Login Items opens without changing registration. These app checks require a host and run separately from SwiftPM tests.

## Contents

- [SettingsTests.swift](SettingsTests.swift)

---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
