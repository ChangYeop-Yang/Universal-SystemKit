# 📂 Resources

[![Browse folder contents](https://img.shields.io/badge/Browse-Contents-blue)](#contents)

## Overview

`SKIOBattery` opens the battery service to read charge, temperature and power state. `SKIOSystem` reads host CPU, memory and power information. `SKIOResult` collects related readings into result types.

For disk space, CPU and memory measurements exposed by `SKSystemResource`, read the additions file alongside the companion result definitions. IOKit return codes are listed separately in `SKIOReturn.swift`.

### Battery readings on macOS

Use `SKIOBatteryResult()` for a single snapshot or open an `SKIOBattery` reader for repeated measurements. The reader is a value type. Its internal service owner conforms to `SKClass` and supplies the fixed label and identifier. Copies of an open reader share one service reference. See the [battery guide](../../../../Documents/Guide/SKIOBattery.md) for cleanup and missing values.

### Power source changes

For a complete subscription example, see the [power source guide](../../../../Documents/Guide/SKPowerSourceMonitor.md).

`SKPowerSourceMonitor` conforms to `SKClass`. Its static `label` is `com.SystemKit.SKPowerSourceMonitor`. Its static `identifier` is a fixed UUID string for the type. Both properties are available outside the main actor.

On the main actor, call `SKPowerSourceMonitor.shared.addObserver` and keep the returned ID. The handler receives an initial value and subsequent changes. Call `removeObserver` when finished. The last removal releases the system observer.

macOS 10.15 and later distinguish AC, battery and UPS through IOKit. iOS and iPadOS 13 and later and visionOS 1 and later report external power for a charging or full battery. watchOS 6 and later samples battery state every ten seconds while the run loop runs, so short transitions may be missed. A device with no reading returns `.unknown`. tvOS returns `.unsupported`.

The monitor sends recoverable failures to one internal `reportError` handler. It logs `SKPowerSourceError` values as warnings. A failed IOKit registration starts polling. An unavailable reading produces one warning per run of consecutive unknown readings. The observer continues to receive `SKPowerSource` values.

## Contents

- [Power source monitor](SKPowerSourceMonitor.swift)

- [SKIOBattery.swift](SKIOBattery.swift)
- [SKIOResult.swift](SKIOResult.swift)
- [SKIOReturn.swift](SKIOReturn.swift)
- [SKIOSystem.swift](SKIOSystem.swift)
- [SKSystemResource+Additions.swift](SKSystemResource%2BAdditions.swift)
- [SKSystemResource+Define.swift](SKSystemResource%2BDefine.swift)
- [SKSystemResource.swift](SKSystemResource.swift)

---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
