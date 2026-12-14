# 📂 Settings

[![Browse folder contents](https://img.shields.io/badge/Browse-Contents-blue)](#contents)

## Overview

`SKPermission` reads the current app's camera, microphone, contacts, calendar, reminders, photos, and notification settings without asking for access. It also checks location and accuracy, Bluetooth, speech recognition, tracking, and Personal Voice. On iOS it covers motion activity, audio added to calls, and alarms. On macOS it checks accessibility trust, screen capture, input monitoring, and event posting for the current process.

`SKSettings` supplies UIKit URLs on iOS and iPadOS and opens Login Items on macOS 13 or later. On both platforms, it opens AutoFill and verification code provider settings and supported accessibility pages. The deprecated enums keep old strings readable. Do not use those strings to check access or navigate to settings.

## Contents

- [SKPermissionDefine.swift](SKPermissionDefine.swift)
- [SKPreferencePaneDefine.swift](SKPreferencePaneDefine.swift)

---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
