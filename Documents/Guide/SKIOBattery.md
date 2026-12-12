# 🔋 macOS 배터리 정보 읽기

[![Swift 사용 예제](https://img.shields.io/badge/Swift-Example-orange)](#swift-예제)

macOS 10.15 이상에서 내장 배터리의 충전율, 온도, 충전 상태와 사이클 수를 확인합니다. 전원 공급원이 바뀌는 시점에만 알림을 받으려면 [전원 공급원 관찰 가이드](SKPowerSourceMonitor.md)를 참고하세요.

## Swift 예제

화면에 여러 값을 함께 표시할 때는 `SKIOBatteryResult()`를 사용합니다. 호출마다 IOKit 속성 표를 한 번 복사하고 연결을 해제합니다. 배터리 서비스가 없거나 속성 표를 복사할 수 없으면 초기화 결과는 `nil`입니다.

```swift
#if os(macOS)
import SystemKit

if let battery = SKIOBatteryResult(), battery.charge >= 0 {
    print("충전율", Int(battery.charge), "%")
    print("예상 시간", battery.timeRemainingFormatted)
}
#endif
```

한 항목을 반복해서 읽을 때는 열린 연결을 재사용할 수 있습니다. 아래 함수는 두 번째 조회 전에 첫 번째 값을 확인하고, 함수가 끝날 때 연결을 해제합니다.

```swift
#if os(macOS)
import IOKit
import SystemKit

func chargingTemperature() -> Double? {
    var reader = SKIOBattery()
    guard reader.open() == kIOReturnSuccess else { return nil }
    defer { _ = reader.close() }
    guard reader.isCharging() else { return nil }
    return reader.temperature(.celsius)
}
#endif
```

## 📊 결과 해석

| 항목 | 의미와 예외 처리 |
| --- | --- |
| `charge` | 현재 용량을 최대 용량으로 나눈 백분율의 소수점을 버립니다. 0은 방전 상태이며 -1은 계산에 필요한 값이 없거나 유효하지 않은 경우입니다. |
| `capacity`, `maxCapacity`, `designCapacity` | 장치가 제공한 원시 값입니다. 일부 Mac은 현재·최대 용량에 0~100 척도를 사용합니다. 설계 용량과 단위가 같은지 확인한 후 비교하세요. 기존 `maxCapactiy` 이름과 JSON 키도 지원합니다. |
| 용량·사이클 수 | 정수 필드의 `Int.min`은 값을 읽지 못했다는 뜻입니다. |
| `timeRemainingFormatted` | 충전 또는 방전까지의 예상 시간입니다. 65분은 `1:05`, 추정 불가는 `--:--`로 표시됩니다. |
| `temperature` | 기본 단위는 섭씨입니다. 단위 변환 후 올림하며 읽기에 실패하면 0을 반환합니다. |
| `poweredAC`, `charging`, `charged` | 각각 외부 전원 연결, 충전 진행, 완충 여부입니다. 값을 읽지 못해도 `false`를 반환합니다. |

## 🔎 연결과 오류

열린 구조체를 복사하면 같은 서비스 참조를 공유합니다. 각 복사본은 따로 닫을 수 있고 마지막 참조가 사라질 때 실제 서비스가 해제됩니다. 이미 열려 있으면 `kIOReturnStillOpen`, 서비스가 없으면 `kIOReturnNotFound`, 닫힌 연결을 다시 닫으면 `kIOReturnNotOpen`을 반환합니다.

내부 `SKIOBatteryError`는 연결 상태, 서비스 조회·해제, 속성 표 복사, 개별 속성 및 용량 계산 오류를 구분합니다. 경고 로그는 `[SKIOBattery]`로 검색할 수 있습니다. 개별 속성은 기기와 운영체제에 따라 제공 여부가 다릅니다.

---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
