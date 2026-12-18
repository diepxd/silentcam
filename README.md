# 조용한 카메라 (SilentCam)

한국 정발 iPhone용 **완전 무음 카메라 앱**. iPhone 13 mini 등 iOS 16 이상 전 기종 지원.

## 무음 원리

Apple의 셔터음 강제는 **기본 카메라 앱에만** 적용됩니다. 이 앱은 AVFoundation 촬영 API를 직접 사용해서 시스템 셔터음 채널을 아예 거치지 않습니다. 그래서 국내 정발 기기에서도 무음 스위치·볼륨 설정과 무관하게 촬영음이 전혀 나지 않습니다.

## 기능

- 완전 무음 사진 / 동영상 촬영 (기본 카메라 화질 수준)
- 전면·후면 전환, 플래시(끔/켬/자동), 영상 촬영 중 손전등
- 화면 터치 초점, 핀치 줌, 촬영 시 진동 햅틱(소리 없음)
- 촬영물은 사진 앱에 바로 저장

## 사용 전 주의

무음 촬영 기술 자체는 합법입니다(TTA 셔터음 표준은 법이 아닌 민간 규약). 하지만 **타인을 무단 촬영하면 무음 여부와 무관하게 성폭력처벌법 제14조 범죄**입니다. 강의·회의 자료, 문서, 잠든 아기·반려동물, 허락받은 촬영 등 조용한 기록용으로만 쓰세요.

## 설치: Windows에서 (권장)

준비물: GitHub 계정, Windows PC, USB 케이블, Apple ID(무료 계정으로 충분)

1. **GitHub에 이 폴더를 올린다**
   - github.com에서 새 저장소 생성(Private 권장)
   - 이 폴더 내용을 업로드하거나, git으로:
     ```
     git remote add origin https://github.com/<내아이디>/silentcam.git
     git push -u origin main
     ```
2. **IPA 빌드**: 저장소의 `Actions` 탭 → 왼쪽에서 "Build iOS IPA" 선택 → `Run workflow`
3. 빌드 완료 후(약 3~5분) 하단 **Artifacts**에서 `SilentCam-ipa` 다운로드 → 압축 해제 → `SilentCam.ipa`
4. **Sideloadly 설치** (sideloadly.io에서만 받기)
   - Windows는 Apple 공식 사이트판 iTunes·iCloud 필요 (Microsoft Store 버전은 삭제 후 설치)
5. iPhone을 USB로 연결 → Sideloadly에 IPA 드래그 → Apple ID 입력 → `Start`
6. **iPhone에서 신뢰 설정**
   - 설정 → 개인정보 보호 및 보안 → 개발자 모드 켜기 (iOS 16 이상, 기기 재부팅됨)
   - 설정 → 일반 → VPN 및 기기 관리 → 내 Apple ID → **신뢰**
7. 홈 화면의 **조용한 카메라** 실행

## 설치: Mac에서

1. `brew install xcodegen`
2. 이 폴더에서 `xcodegen generate` → `SilentCam.xcodeproj` 생성
3. `open SilentCam.xcodeproj`
4. Xcode → 프로젝트 → Signing & Capabilities → Team에서 Apple ID 로그인(무료 계정 가능)
5. iPhone USB 연결 → 상단에서 내 기기 선택 → ▶ Run
6. iPhone 신뢰 설정은 위 6번과 동일

## 7일 만료 (무료 Apple ID 기준)

- 무료 계정으로 서명한 앱은 **7일마다 만료**되고, 만료되면 앱이 열리지 않습니다.
- **Sideloadly**: `Automatic Refresh` 옵션을 켜두면 PC에 USB/Wi-Fi로 연결될 때마다 자동 재서명
- **AltStore**(altstore.io) 대안: AltServer를 PC에 상주시키면 Wi-Fi로 자동 갱신
- Mac + Xcode: 7일마다 iPhone을 연결해 다시 ▶ Run
- 만료 후 같은 Apple ID로 재설치하면 사진·데이터 유지됨
- 무료 계정 제한(Apple 정책): 기기당 앱 3개, 7일당 새 앱 ID 10개
- 유료 개발자 계정($99/년)이면 1년 만료 + 개수 무제한

## 직접 수정

- UI: `SilentCam/CameraView.swift`
- 촬영 로직: `SilentCam/CameraController.swift`
- 프로젝트 설정: `project.yml` (수정 후 `xcodegen generate`)

## FAQ

- **Q. iPhone 13 mini에서 되나요?** A. 네. iOS 16 이상이면 전 기종 호환 (13 mini는 iOS 26/27까지 지원).
- **Q. 소리가 정말 안 나나요?** A. 네. 촬영음이 발생하지 않는 API를 사용하므로 기기 무음 설정·볼륨과도 무관합니다.
- **Q. 기본 카메라와 차이는?** A. 야간 모드, 인물 모드, HDR 등 고급 연산 촬영 기능은 없습니다. 일반 촬영 화질은 동일 수준.
- **Q. 재부팅하면 사라지나요?** A. 아니요. 7일 만료만 신경 쓰면 됩니다.
- **Q. App Store 버전이 없나요?** A. 셔터음 강제 표준 때문에 국내 App Store 배포가 어렵습니다. 사이드로드가 유일한 경로입니다.
