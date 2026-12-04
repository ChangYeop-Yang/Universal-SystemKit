# 🔋 전원 공급원 변경 관찰하기

[![Swift 사용 예제](https://img.shields.io/badge/Swift-Example-orange)](#swift-예제)

배터리로 전환되면 작업 빈도를 낮추거나, 외부 전원이 연결되면 화면의 전원 표시를 바꿀 때 `SKPowerSourceMonitor`를 사용합니다. Swift Package Manager에서 이 API를 포함한 리비전의 `SystemKit` 제품을 앱 타깃에 추가하고 `import SystemKit`으로 불러옵니다.

## Swift 예제

아래 객체를 화면이나 작업의 소유자가 보관하고, 관찰이 필요할 때 `start()`, 화면이 닫히거나 작업이 끝날 때 `stop()`을 호출합니다. 구독 등록·해제와 콜백은 모두 메인 액터에서 처리됩니다.

```swift
import Foundation
import SystemKit

@MainActor
final class PowerStatus {
    private var observerID: UUID?

    func start() {
        guard observerID == nil else { return }
        observerID = SKPowerSourceMonitor.shared.addObserver { source in
            switch source {
            case .battery:     print("배터리 사용 중")
            case .external:    print("외부 전원 연결됨")
            case .ups:         print("무정전 전원 장치 사용 중")
            case .unknown:     print("전원 상태 확인 중")
            case .unsupported: print("전원 관찰 미지원")
            }
        }
    }

    func stop() {
        guard let observerID else { return }
        SKPowerSourceMonitor.shared.removeObserver(observerID)
        self.observerID = nil
    }
}
```

각 구독자는 등록 즉시 현재 상태를 한 번 받습니다. 첫 콜백은 `addObserver`가 ID를 반환하기 전에 실행되므로, 예제에서는 콜백 밖에서 ID를 보관하고 해제합니다. 이후에는 상태가 바뀔 때만 콜백이 실행됩니다. 여러 화면이 동시에 관찰한다면 각 화면이 자신의 ID를 해제하세요. 마지막 구독이 끝나면 시스템 관찰도 종료됩니다.

## 플랫폼별 동작

| 플랫폼 | 최소 버전 | 앱에서 받는 상태 |
| --- | --- | --- |
| macOS | 10.15 | IOKit이 알려주는 현재 공급원을 배터리·외부 전원·UPS로 구분합니다. 알림 등록이 실패하면 약 10초마다 조회합니다. |
| iOS·iPadOS | 13.0 | 배터리 상태 변경 알림을 받습니다. 충전 중이거나 완충 상태이면 `.external`, 전원을 분리하면 `.battery`입니다. |
| visionOS | 1.0 | UIKit 배터리 상태를 같은 방식으로 해석합니다. 장치가 판독값을 제공하지 않으면 `.unknown`입니다. |
| watchOS | 6.0 | 메인 런 루프가 실행되는 동안 약 10초마다 확인합니다. 조회 사이 또는 앱이 일시 중단된 동안의 짧은 전환은 놓칠 수 있습니다. |
| tvOS | 13.0 | 등록 시 `.unsupported`를 받습니다. |

실기기에서 동작을 확인하려면 화면을 연 상태에서 초기 표시를 확인한 뒤 충전기를 분리하고 다시 연결하세요. watchOS에서는 각 상태를 한 번의 조회 주기보다 길게 유지하세요. `.unknown`은 지원 플랫폼에서 현재 값을 읽을 수 없다는 뜻이므로 이 값만으로 배터리 절약 동작을 시작하지 않는 편이 좋습니다.

---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
