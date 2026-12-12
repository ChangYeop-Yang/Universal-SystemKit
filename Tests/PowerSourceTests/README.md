# 📂 PowerSourceTests

[![Browse folder contents](https://img.shields.io/badge/Browse-Contents-blue)](#contents)

## Overview

The suite checks class identity and exercises the observer API on the main actor. Each observer test creates its own monitor. A local variable supplies the current power source, and the test calls the watch callback to simulate a system notification. This lets a test deliver two changes within one handler call or fire an old callback after a watch ends. The tests need no battery, timer, or sleep.

## Contents

- [PowerSourceTests.swift](PowerSourceTests.swift) covers class identity and observation in seven cases.
- [BatteryTests.swift](BatteryTests.swift) covers service ownership, readings, and saved results in five macOS cases.

## ▶️ Run the suite

From the package root on macOS with Xcode, run:

```sh
swift test --filter PowerSourceTests
```

Check that XCTest reports twelve tests on macOS and zero failures. To repeat a single case, use its full name, for example:

```sh
swift test --filter PowerSourceTests.testOldCallbackCannotNotifyNewSubscription
```

## 🧪 Cases and failure criteria

### `testMonitorClassIdentity`

Read the monitor type through `SKClass.Type` outside the main actor. The label must be `com.SystemKit.SKPowerSourceMonitor`, and the identifier must parse as a UUID and match the fixed value in the test. Removing protocol support prevents the test from compiling. A malformed or newly generated identifier fails the UUID checks.

### `testObserverLifecycle`

Two observers join the same watch at different times. The test counts system starts and stops and records each observer’s values.

| Action | Expected result | What a failure can reveal |
| --- | --- | --- |
| Register the first observer at `.unknown`, change to `.external`, register the second, and signal `.external` again. | One system start. The first observer receives `[.unknown, .external]`. The second starts at `.external`. | A second start means observers are opening separate watches. An extra `.external` means an unchanged reading was delivered twice. |
| Remove the first observer, then signal `.battery`. | Zero stops so far. Only the second observer receives `.battery`, giving it `[.external, .battery]`. | A stop here cuts off an active observer. A third value for the first observer means removal did not take effect. |
| Remove the second observer twice. Register a third at `.ups`, then remove it. | The repeated removal leaves the stop count at one. Registration immediately delivers `[.ups]` and raises the start count to two. The final removal raises the stop count to two. | An empty list or an old value exposes a missing or stale initial reading. An extra stop exposes duplicate cleanup. |

### `testNestedChangesReachBothObserversInOrder`

Both observers start at `.battery`. When the first handler to receive `.external` runs, it signals `.ups` and then `.external` before returning. Each observer must receive exactly `[.battery, .external, .ups, .external]`. If one sees `.ups` before the first `.external`, delivery of a nested change overtook the original change. A missing `.ups` means an intermediate reading was lost. Either handler can run first.

### `testOldCallbackCannotNotifyNewSubscription`

Register and remove one observer, then register another at `.battery`. The test expects two watch callbacks. Set the reader to `.external` and invoke the old callback first. The new observer’s list must still be `[.battery]`. Invoke the new callback and the list must become `[.battery, .external]`. The first check catches a stopped watch delivering to a new subscriber. The second catches a monitor that also ignores the active watch.

### `testObserverCanStopDuringDelivery`

A single observer starts at `.battery` and removes itself from inside its handler when it receives `.external`. The test then signals `.unknown` through the saved callback. The final list must be `[.battery, .external]` and the stop count must be one. A third value means delivery continued after removal. A stop count of zero means the last observer left the watch running.

### `testUnavailableReadingReportsOnceUntilRecoveryOrRestart`

The test captures each error sent to `reportError`. Every entry must be `.readingUnavailable`. A different case fails the test even if the count matches. It also records delivered readings so a change to the logging policy cannot silently hide an unavailable reading from observers.

| Action | Total errors | Failure signal |
| --- | ---: | --- |
| Start at `.battery`. | 0 | A normal reading produced a warning. |
| Signal `.unknown` twice, then add a second observer while the reading is still unknown. | 1 | Zero means the first failure was silent. More than one means a repeat read or another observer repeated the warning. |
| Recover to `.external`, then signal `.unknown` again. | 1 after recovery, 2 after the next failure | Recovery itself produced a warning, or the next failure went unreported. The first observer must have received exactly `[.battery, .unknown, .external, .unknown]`. |
| Remove both observers and start a new watch while the reading is still `.unknown`. | 3 | The previous watch suppressed the new watch’s first warning. |
| End that watch and start another at `.unsupported`. | 3 | Expected lack of platform support was reported as a read failure. |

### `testRegistrationFailureStartsSharedPolling`

The simulated watch returns `nil` to model a failed IOKit registration. The reader starts at `.unknown`. A manual callback replaces the timer so each check runs at a known point.

| Action | Expected result | Failure signal |
| --- | --- | --- |
| Register two observers. | Polling starts once. The error list is exactly `[.notificationRegistrationFailed, .readingUnavailable]`. | Two starts mean the observers failed to share a timer. A missing or reversed entry means the monitor lost the order of the setup and read failures. |
| Remove the first observer and trigger a check while the source is still unknown. Then change to `.battery` and check again. | Zero stops after the first removal. The second observer receives `[.unknown, .battery]`. The error list stays the same. | A missing callback or battery reading exposes a broken fallback. An extra error means the monitor reported the same failure again. |
| Remove the last observer. | Exactly one stop. | Zero stops would leave the timer running. Multiple stops indicate repeated cleanup. |

## 🔋 Battery readings on macOS

The tests supply fake service handles and property tables. The release callback records which handles the reader gives back. The tables contain values in the same units as the registry keys.

### `testBatteryServiceLifetime`

Open handle 42 twice. The second call must return `kIOReturnStillOpen`. Copy the open reader and close the original. The release list must still be empty. Closing the copy releases 42 once. A second close returns `kIOReturnNotOpen`. The errors must be exactly `[.alreadyOpen, .notOpen]`. Reopening and closing the original adds one more release. An early release leaves the copy with an invalid handle. An extra release could affect a later user of the same handle.

### `testBatteryAutomaticCleanup`

A local reader opens handle 5 and leaves scope without an explicit close. Expect exactly one release when the function returns. Zero indicates a leaked reference. More than one indicates duplicate cleanup.

### `testBatteryServiceFailures`

Return handle zero, attempt a charge read, then retry with a valid handle whose release fails. Expect `kIOReturnNotFound`, a charge of `-1`, a successful retry, and `kIOReturnError` from close. The errors must arrive in order as `.serviceUnavailable`, `.notOpen`, and `.releaseFailed(kIOReturnError)`. A second release error would indicate an unsafe retry during cleanup.

### `testBatterySnapshotAndCoding`

| Input | Expected result | Failure signal |
| --- | --- | --- |
| Current 29, maximum 100, design 5000 | 29% and design capacity 5000 | A result of 28% indicates rounding loss. Using the design value mixes scales. |
| Temperature 2510 and time 65 | 26 °C, 78 °F, 299 K, and `1:05` | Different values can expose rounding before conversion or missing minute padding. |
| External power and charging enabled, full flag off, cycle counts 77 and 1000 | Both connection and charging flags true, full flag false, counts 77 and 1000 | A swapped flag or count points to the wrong registry key. |
| Encode the result and decode it again | The stored key is `maxCapactiy` with value 100. The decoded `maxCapacity` is 100. | Adding a second key or dropping the original key breaks the expected storage format. |

### `testBatteryInvalidReadings`

Omit current capacity, give maximum capacity a string, and set the time to 65535. Expect `-1`, `Int.min`, and `--:--` respectively. Zero of 100 must yield 0%, and one of three must yield 33%. A zero maximum or a current value above the maximum must yield -1. Expect two property errors in key order followed by two capacity errors. A nonfinite percentage, a time of 1092 hours, or an extra error for the unknown time fails the test.

## 🔎 Coverage limits

The battery cases exercise simulated reads. Actual registry keys, units, and device access require a Mac with a battery.

The suite checks observer delivery, error types and order, and the start and stop of simulated polling. Tests capture errors before the default handler writes to the log. Actual IOKit registration, physical power changes, timer timing, and log output depend on the device and the app’s logging setup.

---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
