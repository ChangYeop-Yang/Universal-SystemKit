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
