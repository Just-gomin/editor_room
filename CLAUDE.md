# editoroom (편집실)

마크다운·HTML·소스 코드를 보고 고치고, 사진·영상을 여는 iPhone·iPad 앱. Swift와 SwiftUI로 만든다. Android는 iOS 출시 뒤 Kotlin(Jetpack Compose)으로 따로 만들 예정이고, macOS·Windows·Web은 지금 범위가 아니다.

- 개발 계획서: docs/PLAN.md
- 유료 출시 준비(결제·광고·스토어): https://claude.ai/artifact/T6zbu8CRUvPckj7hLkRvsR
- 화면 디자인 캔버스: https://claude.ai/artifact/DpGYzDAU1De45o8kY6eaNJ
- 디자인 시스템: https://claude.ai/artifact/2gjteX5ouVsL5LPLMBjCQg

화면을 만들거나 고칠 때는 캔버스의 해당 화면을 기준으로 삼는다. 캔버스의 데스크톱 시안 2개(HTML 분할 편집, 영상 보기)는 iPad 넓은 화면을 만들 때 참고한다. 캔버스와 이 문서가 다르면 작업을 멈추고 사용자에게 묻는다.

## 저장소 상태

이 폴더에는 처음 시작했던 Flutter 프로젝트(pubspec.yaml, pubspec.lock, lib/, android/, ios/, assets/, test/, build/, analysis_options.yaml, tool/gen_tokens.dart)가 남아 있다. 사용자에게 확인을 받은 뒤 `flutter-prototype` 브랜치에 보관하고 main에서는 지운다. 그 전에는 Flutter 파일을 고치지 않는다.

## 명령

```bash
swift tool/gen_tokens.swift                     # design/tokens.json → EditoRoom/Design/RoomTokens.swift
xcodebuild -scheme EditoRoom -destination 'platform=iOS Simulator,name=iPhone 16' build
xcodebuild -scheme EditoRoom -destination 'platform=iOS Simulator,name=iPhone 16' test
swift test --package-path EditoRoomCore         # UI 없는 로직 테스트
./tool/check_design.sh                          # 디자인 규칙(hex 색, 글자 크기, 선 굵기)
swiftformat . && swiftlint                      # 설치돼 있으면
```

작업을 끝내기 전에 빌드와 테스트가 모두 통과해야 한다. 시뮬레이터 이름은 `xcrun simctl list devices`로 확인해 맞춘다.

## 구조

```text
EditoRoom.xcodeproj
EditoRoom/                 앱 타깃 (iOS 17+, iPhone·iPad)
  App/                     진입점, 라우팅(NavigationSplitView/Stack), 설정
  Design/                  RoomTokens.swift(생성됨), 공통 뷰(버튼, 칩, 목록 행, 파일 종류 배지)
  Features/
    Library/               최근 파일, 필터, 검색, 파일 열기
    Markdown/              보기, 편집, 서식 툴바
    Code/                  문법 강조 보기·편집, 찾기·바꾸기, csv·json·rtf 보기
    HTML/                  소스+미리보기(WKWebView)
    PDF/                   보기·찾기(PDFKit)
    Image/                 확대, 회전, 같은 폴더 넘기기
    Video/                 영상·오디오 재생(AVKit), 정보
  Monetization/            StoreKit 2(Pro 구매·복원), 광고 배너, 동의(UMP·ATT)
  Resources/Fonts/         Pretendard 정적 OTF 4개, JetBrains Mono
EditoRoomCore/             Swift Package. UI·UIKit 없이 Foundation만 쓰는 로직
                           (FileKind 판별, 인코딩·줄바꿈 감지, 문서 상태, 백업, 최근 파일 저장)
design/tokens.json         디자인 시스템 원본 (손으로 고치지 않음)
tool/gen_tokens.swift      토큰 → Swift 생성기
docs/PLAN.md               개발 계획서
```

- 상태 관리는 Observation(`@Observable`). 외부 아키텍처 프레임워크는 쓰지 않는다.
- EditoRoomCore에는 SwiftUI·UIKit을 import하지 않는다. Android로 옮길 때 이 패키지가 Kotlin으로 옮길 기준이 된다.
- 기능 폴더끼리 서로 참조하지 않는다. 공유가 필요하면 Design/이나 EditoRoomCore로 올린다.
- 외부 패키지는 Swift Package Manager로만 추가하고, 추가 전에 사용자에게 알린다.

## 디자인 규칙

- 색은 `RoomColor`, 글자는 `.roomText(RoomTextStyle.body)`, 간격 `RoomSpace`, 반경 `RoomRadius`, 선 굵기 `RoomStroke`, 그림자 `.roomShadow(RoomShadow.page)`만 쓴다. 뷰에 hex 색이나 숫자 글자 크기를 직접 쓰지 않는다.
- 글자 크기와 선 굵기는 모두 짝수 정수(pt). 아이콘 선 2, 구분선 2, 캐럿·포커스 2, 굵은 막대 4.
  - 예외: 파일 목록처럼 시스템 `List`(plain)로 그린 목록의 행 구분선은 시스템 굵기를 그대로 써요(색만 `RoomColor.border`). 카드 테두리로 감싸지 않아요.
- 아이콘은 SF Symbols를 쓰되 굵기를 `.medium` 이하로 맞추고, 시안에 없는 아이콘은 사용자에게 묻는다.
- 터치 대상은 최소 44×44.
- `primary`를 글자로 쓸 때: 흰 바탕에서는 `primary`, 크림·회색·선택 바탕에서는 `primaryStrong`.
- 링크는 `wood` 색 + 밑줄. 저장 안 됨 표시는 `edited`(파랑) 6pt 점.
- 글자 크기 조절(Dynamic Type)을 막지 않는다. `RoomTextStyle`이 `relativeTo`로 따라간다.
- 상태 표시줄, 홈 인디케이터를 그리지 않는다. 시스템 것을 쓴다.

## 문구

- 해요체, 짧게. 버튼은 동사로 끝낸다(저장, 열기, 공유).
- 메타 정보는 가운뎃점으로 잇는다: `todo-app · 오후 2:02 · 2.4KB`.
- 앱 이름은 소문자 `editoroom`, 한글로는 '편집실'.
- 모든 문구는 String Catalog(`Localizable.xcstrings`)에 한국어·영어로 넣는다.

## 작업 방식

1. 작업 하나 = 화면 하나 또는 기능 조각 하나. 먼저 계획(바꿀 파일, 추가할 테스트)을 말하고 승인을 받은 뒤 구현한다.
2. 로직은 EditoRoomCore에 넣고 XCTest(또는 Swift Testing)로 테스트한다. 화면은 SwiftUI Preview를 라이트·다크, iPhone·iPad로 만든다.
3. 사용자 파일은 절대 몰래 덮어쓰지 않는다. 저장은 명시적인 저장 동작이나 사용자가 켠 자동 저장에서만 한다. 파일 접근은 보안 범위 URL(`startAccessingSecurityScopedResource`)과 북마크로 한다.
4. HTML 미리보기는 기본으로 스크립트를 끈다(`WKWebpagePreferences.allowsContentJavaScript = false`).
5. 패키지 버전이나 API 지원 여부가 docs/PLAN.md와 다르면 알린다.

## 현재 단계

1~9단계(v0.3)를 구현하고 실기기 확인까지 마쳤고, 10단계 수익화(Pro 구매·광고·동의)와 출시 준비 파일(`docs/release/`)까지 만들었어요. 남은 건 계정·ID 같은 출시 작업이에요(docs/PLAN.md '출시 전 할 일').

- DEBUG 빌드는 처음 실행할 때 `Documents/Samples`에 샘플 파일(md·html·py·json·png·mp4)을 만들고 최근 목록에 폴더를 올려요(`App/DebugSamples.swift`). 출시 빌드에는 들어가지 않아요.
- `UIFileSharingEnabled`를 켜서 파일 앱의 '나의 iPhone'에서 앱 폴더가 보여요.
- 디자인 규칙 검사: `./tool/check_design.sh` (CI에서도 돌아요)
- DEBUG 빌드의 설정 → Debug → 'Hide ads (screenshots)'로 광고 배너를 숨기고 스토어 스크린샷을 찍어요.
- 광고 SDK를 올리면 `docs/release/privacy-label.md`를 SDK의 `PrivacyInfo.xcprivacy`와 다시 대조해요.
- 문구를 추가하면 빌드 뒤 `EditoRoom/Resources/Localizable.xcstrings`에 영어를 채워요.
