# 📂 Concurrency

[![Browse folder contents](https://img.shields.io/badge/Browse-Contents-blue)](#contents)

## Overview

`SKAtomicValue` serializes reads and writes on a private queue. Use its `mutate` method for a read-modify-write operation such as incrementing a counter. Separate reads and writes each acquire the queue independently.

`SProtrcted` uses a separate lock for each value. Use `read` to inspect the value and `write` to update it and return a result in one step. Both closures can throw. A thrown error releases the lock and leaves any earlier changes in place.

```swift
import SystemKit

struct State: Sendable {
    @SProtrcted var count = 0
    @SProtrcted var entries: [String] = []
}

let state = State()
state.count += 1
state.entries.append("first")
let previous = state.$count.write { count in
    let old = count
    count = 0
    return old
}
let total = state.$entries.read { $0.count }

let counter = SProtrcted(0)
let next = counter.write { value in
    value += 1
    return value
}
let isPositive = counter.read { $0 > 0 }
counter.write(0)
```

| Operation | Lock scope |
| --- | --- |
| `state.count += 1` or `state.entries.append("next")` | One lock covers the entire synchronous mutation through Swift's `_modify` accessor. |
| `state.count = state.count + 1` | The read and assignment lock separately. Another writer can change the count between them. Use `+=` or `$count.write` instead. |
| `state.$count.write { ... }` | The projection uses the same lock as the property. Use the closure argument for every step. |
| `state.count = 0` | The setter replaces the value and releases the previous value after unlocking. |

Each declaration creates its own lock. For an update that must change multiple fields together, wrap one structure containing those fields. Copying a structure with a wrapped property shares the wrapper. Create a new instance for independent storage.

Keep all mutations synchronous. Do not pass a wrapped property as `inout` across `await`. The lock must be released on the thread that acquired it. While a mutation is in progress, a callback or a released object's `deinit` must not reenter the same wrapper.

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
