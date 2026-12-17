# 📂 Tests

[![Browse folder contents](https://img.shields.io/badge/Browse-Contents-blue)](#contents)

## Overview

The security migration target checks whether a Swift CommonCrypto implementation can read and reproduce ciphertext from `SystemKit_Objc`. Run `swift test --filter SecurityMigrationTests` from the package root on macOS.

Run `swift test --filter SProtrctedTests` to check concurrent updates, error handling, object release, and comparisons.

## Contents

- [ConcurrencyTests](ConcurrencyTests/README.md)
- [SecurityMigrationTests](SecurityMigrationTests/README.md)

---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
