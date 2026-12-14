# 🔐 앱 권한 확인과 설정 열기

[![권한 조회](https://img.shields.io/badge/Guide-Permissions-blue)](#permissions)
[![설정 열기](https://img.shields.io/badge/Guide-Settings-green)](#settings)

<a id="permissions"></a>
## 🔎 현재 앱의 권한 확인

iOS·iPadOS 13 이상과 macOS 10.15 이상에서 `SKPermission`으로 현재 상태를 읽습니다. 조회만으로는 권한 요청 창이 뜨지 않습니다. 실제로 접근할 때는 앱에서 해당 기능의 사용 목적을 Info.plist에 작성하고 필요한 권한을 요청하세요.

| 인터페이스 | 반환값과 해석 |
| --- | --- |
| `camera`, `microphone` | [AVAuthorizationStatus](https://developer.apple.com/documentation/avfoundation/avcapturedevice/authorizationstatus(for:))로 영상과 음성 권한을 따로 확인합니다. 장치 연결 여부는 별도로 확인하세요. |
| `contacts` | [CNAuthorizationStatus](https://developer.apple.com/documentation/contacts/cncontactstore/authorizationstatus(for:))의 제한 접근은 사용자가 선택한 연락처만 허용합니다. |
| `calendar`, `reminders` | [EKAuthorizationStatus](https://developer.apple.com/documentation/eventkit/ekeventstore/authorizationstatus(for:))를 각각 반환합니다. 일정 쓰기 전용 권한으로 기존 일정을 읽을 수 없습니다. |
| `photos`, `addPhotos` | [PHAuthorizationStatus](https://developer.apple.com/documentation/photos/phphotolibrary/authorizationstatus(for:))로 읽기·쓰기와 추가 전용을 구분합니다. iOS 13과 macOS 10.15에서는 `photos`만 사용할 수 있습니다. |
| `await notificationSettings()` | 앱에서 [UNNotificationSettings](https://developer.apple.com/documentation/usernotifications/unnotificationsettings)를 받아 알림 승인 상태와 소리·배너 설정을 별도로 확인합니다. |

### 기기와 서비스별 추가 조회

| `SKPermission` 멤버 | iOS·iPadOS | macOS | 확인하는 내용 |
| --- | --- | --- | --- |
| `location(using:)` | 13+ | 10.15+ | 앱에서 사용 중인 [CLLocationManager](https://developer.apple.com/documentation/corelocation/cllocationmanager/authorizationstatus-swift.property)의 접근 범위 |
| `locationAccuracy(using:)` | 14+ | 11+ | 위치 접근이 허용된 경우 정확한 위치와 대략적인 위치 구분 |
| `bluetooth` | 13.1+ | 10.15+ | [Bluetooth 접근](https://developer.apple.com/documentation/corebluetooth/cbmanager/authorization-swift.type.property) 여부. 전원 상태와 별개 |
| `speechRecognition` | 13+ | 10.15+ | 음성 인식 권한. 실시간 녹음 시 마이크 권한도 확인 |
| `tracking` | 14+ | 11+ | 다른 회사의 앱과 웹사이트 간 추적에 대한 [ATT 상태](https://developer.apple.com/documentation/apptrackingtransparency/attrackingmanager/trackingauthorizationstatus) |
| `personalVoice` | 17+ | 14+ | 사용자가 만든 개인 음성의 사용 권한 |
| `motionActivity` | 13+ | — | 동작 및 피트니스 활동 기록 접근 |
| `microphoneInjection` | 18.2+ | — | 통화 중 앱 오디오 추가 권한. 시스템 전체에서 기능이 꺼진 경우도 구분 |
| `alarms` | 26+ | — | [AlarmKit](https://developer.apple.com/documentation/alarmkit/alarmmanager/authorizationstate-swift.property) 알람 예약 권한. 일반 알림 승인과 독립적 |
| `isAccessibilityTrusted` | — | 10.15+ | 손쉬운 사용을 통한 다른 앱 제어 허용 여부 |
| `canCaptureScreen` | — | 10.15+ | 현재 프로세스의 [화면 기록 접근](https://developer.apple.com/documentation/coregraphics/cgpreflightscreencaptureaccess()) 여부 |
| `canMonitorInput`, `canPostEvents` | — | 10.15+ | 다른 앱의 입력 감시와 입력 이벤트 전송을 각각 확인 |

위치 조회에는 기존 매니저를 생성한 스레드에서 같은 인스턴스를 전달하세요. 생성 직후에는 아직 상태가 결정되지 않았을 수 있습니다. iOS 14·macOS 11 이상에서는 [locationManagerDidChangeAuthorization(_:)](https://developer.apple.com/documentation/corelocation/cllocationmanagerdelegate/locationmanagerdidchangeauthorization(_:))에서 접근 범위와 정확도를 다시 읽으세요. 이전 버전에서는 `locationManager(_:didChangeAuthorization:)`을 사용하세요. macOS 전용 네 가지 검사에서 `false`는 현재 접근할 수 없다는 뜻이며 사용자가 명시적으로 거부했는지는 구분하지 않습니다. 통화 오디오 조회는 Swift 6.1 이상, 알람 조회는 AlarmKit을 포함하는 SDK가 필요합니다. 알람 권한을 요청하는 앱은 `NSAlarmKitUsageDescription`을 작성하세요.

```swift
import SystemKit

func checkAccess() async {
    print(SKPermission.camera, SKPermission.microphone)
    if #available(iOS 14, macOS 11, *) {
        print(SKPermission.photos, SKPermission.addPhotos)
    }
    let settings = await SKPermission.notificationSettings()
    print(settings.authorizationStatus, settings.alertSetting)
}
```

<a id="settings"></a>
## ⚙️ 사용자가 선택한 설정 열기

### 자동 완성 및 손쉬운 사용

아래 메뉴는 iOS·iPadOS와 macOS에서 [ASSettingsHelper](https://developer.apple.com/documentation/authenticationservices/assettingshelper) 또는 [AccessibilitySettings](https://developer.apple.com/documentation/accessibility/accessibilitysettings/opensettings(for:))로 엽니다. 메뉴를 열어도 제공자가 자동으로 선택되거나 권한이 부여되지는 않습니다.

| 목적지 | `SKSettings` 호출 | iOS·iPadOS / macOS |
| --- | --- | --- |
| 자동 완성 제공자 | `openAutoFillProviders()` | 17 / 14 |
| 인증 코드 제공자 | `openVerificationCodeProviders()` | 17 / 14 |
| 개인 음성 사용 요청 허용 | `openAccessibility(.personalVoiceAllowAppsToRequestToUse)` | 18 / 15 |
| 통화에 앱 오디오 추가 허용 | `openAccessibility(.allowAppsToAddAudioToCalls)` | 18.2 / 15.2 |
| AssistiveTouch | `openAccessibility(.assistiveTouch)` | 26 / 26 |
| AssistiveTouch 기기 | `openAccessibility(.assistiveTouchDevices)` | 26 / 26 |
| 머무르기 제어 | `openAccessibility(.dwellControl)` | 26 / 26 |
| 자막 스타일 | `openAccessibility(.captionStyles)` | 26.4 / 26.4 |

표의 버전은 API가 도입된 시점입니다. 기기에 따라 실제로 열 수 있는 메뉴가 다릅니다. 손쉬운 사용 메뉴는 Swift 6.0 이상과 해당 항목이 포함된 SDK가 필요합니다. Swift 6.3 이상과 OS 26.4 이상에서는 메뉴를 표시하기 전에 지원 여부를 확인할 수 있습니다. 이 검사는 설정 화면을 여는 앱 안에서 실행하세요.

```swift
import SystemKit

#if compiler(>=6.0)
@MainActor
@available(iOS 18, macOS 15, *)
func reviewPersonalVoice() async throws {
    #if compiler(>=6.3)
    if #available(iOS 26.4, macOS 26.4, *),
       !SKSettings.canOpenAccessibility(.personalVoiceAllowAppsToRequestToUse) {
        return
    }
    #endif
    try await SKSettings.openAccessibility(.personalVoiceAllowAppsToRequestToUse)
}
#endif
```

호출부에서 오류를 받으면 사용자에게 해당 메뉴를 직접 찾는 방법을 안내하세요.

### iOS와 iPadOS

사용자가 버튼을 누르면 [알림 설정](https://developer.apple.com/documentation/uikit/uiapplication/opennotificationsettingsurlstring)을 엽니다. iOS 15.4 미만에서는 [앱 설정](https://developer.apple.com/documentation/uikit/uiapplication/opensettingsurlstring)에서 직접 이동하도록 안내합니다.

```swift
import SystemKit
import UIKit

@MainActor
func openNotifications() async -> Bool {
    let destination: URL?
    if #available(iOS 15.4, *) {
        destination = SKSettings.notificationsURL
    } else {
        destination = SKSettings.appURL
    }
    guard let url = destination else { return false }
    return await UIApplication.shared.open(url)
}
```

iOS 18.3 이상에서 Swift 6.1 이상으로 빌드하면 `SKSettings.defaultAppsURL`로 [기본 앱 선택 화면](https://developer.apple.com/documentation/uikit/uiapplication/opendefaultapplicationssettingsurlstring)을 열 수 있습니다. URL 열기에 성공해도 권한이 바뀌었다고 볼 수 없으므로 앱이 활성화되면 다시 조회하세요.

### macOS

```swift
import SystemKit

@MainActor
func reviewLoginItems() {
    if #available(macOS 13, *) {
        SKSettings.openLoginItems()
    }
}
```

[SMAppService](https://developer.apple.com/documentation/servicemanagement/smappservice/opensystemsettingsloginitems())는 로그인 항목 화면을 엽니다. 항목 등록이나 승인 결과는 반환하지 않습니다. 이전 버전에서는 시스템 환경설정의 사용자 및 그룹에서 로그인 항목을 확인하세요.

## ⚠️ 기존 코드 이전

기존 서비스 이름과 설정 URL 열거형은 저장된 문자열을 읽기 위해 남겨 두었습니다. 새 코드에서는 위 API를 사용하세요. `managePrivacyPermission(service:bundlePath:)` 호출은 컴파일되지 않으므로 제거해야 합니다. 다른 앱의 권한 초기화나 전체 디스크 접근 여부를 판정하는 기능은 제공하지 않습니다. 사용자가 시스템 설정에서 직접 변경하도록 안내하세요.

## License

`SystemKit` is released under the MIT license. [See LICENSE](https://github.com/ChangYeop-Yang/Apple-SystemKit/blob/main/LICENSE) for details.

</br>

```TEXT
MIT License

Copyright (c) 2022 Universal-SystemKit

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```


---

> **Copyright © 2026 Universal SystemKit.** All rights reserved.
