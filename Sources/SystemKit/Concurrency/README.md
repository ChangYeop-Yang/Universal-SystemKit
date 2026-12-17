# 📂 Concurrency

[![Browse folder contents](https://img.shields.io/badge/Browse-Contents-blue)](#contents)

## Overview

`SKAtomicValue` serializes reads and writes on a private queue. Use its `mutate` method for a read-modify-write operation such as incrementing a counter. Separate reads and writes each acquire the queue independently.

`SProtrcted` uses a separate lock for each value. Use `read` to inspect the value and `write` to update it and return a result in one step. Both closures can throw. A thrown error releases the lock and leaves any earlier changes in place.

```swift
import SystemKit

let counter = SProtrcted(0)
let next = counter.write { value in
    value += 1
    return value
}
let isPositive = counter.read { $0 > 0 }
counter.write(0)
```

Keep the closures short. Do not call back into the same wrapper or wait for work that needs its lock. A reference returned from a closure can still be changed outside the lock. Share the wrapper across tasks only when its value conforms to `Sendable`.

Equality compares snapshots taken separately. Another write may run between reads. Keep the value stable while the wrapper is in a set or used as a dictionary key.

`SKAsyncOperation` exposes execution state to Foundation's operation queue. `SKDispatchTimer` schedules callbacks and keeps its timer state in the companion definition file.

## Contents

- [SKAsyncOperation.swift](SKAsyncOperation.swift)
- [SKAtomicValue.swift](SKAtomicValue.swift)
- [SKDispatchTimer+Define.swift](SKDispatchTimer%2BDefine.swift)
- [SKDispatchTimer.swift](SKDispatchTimer.swift)
- [SProtrcted.swift](SProtrcted.swift), adapted from [Alamofire Protected.swift](https://github.com/Alamofire/Alamofire/blob/e2b7fd322870326a017e5612c99d66862e4256d2/Source/Core/Protected.swift)

---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
