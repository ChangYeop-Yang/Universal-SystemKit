# 📂 ConcurrencyTests

[![Browse folder contents](https://img.shields.io/badge/Browse-Contents-blue)](#contents)

## Overview

Run `swift test --filter SProtrctedTests` from the package root on macOS. The tests use the public interface and require no device permissions.

| Check | Expected result | Failure signal |
| --- | --- | --- |
| Read, update, replace | Appending a second item returns 2. A read sees the new item. Replacing the array removes both items. | A result is stale or the replacement is incomplete. |
| Concurrent updates | 4,000 increments produce exactly 4,000. | A lower total indicates a lost update. |
| Errors | Both closures pass their errors to the caller. A later read returns 2. | A call blocks, an error disappears, or the change made before the throw is lost. |
| Object release | The old object's release handler reads the replacement within five seconds. | A timeout can mean the handler tried to read while the lock was held. |
| Equality and hashing | Equal values have equal hashes. Replacing one value makes the two wrappers unequal. | Equality uses object identity or ignores an update. |
| Lock order | Self-comparison and comparisons in both directions finish within five seconds. | A timeout can indicate that a comparison acquired the same lock twice or held two locks in opposite order. |

The timeouts limit the wait for a possible deadlock. They do not measure performance. Concurrent tests cover specific schedules and cannot rule out every race.

## Contents

- [SProtrctedTests.swift](SProtrctedTests.swift)

---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
