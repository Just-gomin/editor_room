# editoroom (편집실)

마크다운·HTML·소스 코드를 보고 고치고, 사진·영상을 여는 Flutter 앱. Android와 iOS(iPhone·iPad)를 하나의 코드로 지원한다. macOS, Windows, Linux, Web은 지금 범위에서 지원하지 않는다.

- 개발 계획서: docs/PLAN.md (원본 문서: https://claude.ai/artifact/XGVo6bU3iF1UoQHgH5Tnca)
- 유료 출시 준비(결제·광고·스토어): https://claude.ai/artifact/T6zbu8CRUvPckj7hLkRvsR
- 화면 디자인 캔버스: https://claude.ai/artifact/DpGYzDAU1De45o8kY6eaNJ
- 디자인 시스템: https://claude.ai/artifact/2gjteX5ouVsL5LPLMBjCQg

화면을 만들거나 고칠 때는 캔버스의 해당 화면을 기준으로 삼는다. 캔버스의 데스크톱 시안 2개(HTML 분할 편집, 영상 보기)는 iPad 넓은 화면을 만들 때 참고한다. 캔버스와 이 문서가 다르면 작업을 멈추고 사용자에게 묻는다.

## 명령

```bash
flutter pub get
dart run tool/gen_tokens.dart        # design/tokens.json → lib/design/tokens.g.dart
dart format .
flutter analyze
flutter test
flutter run -d <ios|android>
```

작업을 끝내기 전에 `dart format .`, `flutter analyze`, `flutter test`가 모두 통과해야 한다.

## 구조

```text
design/tokens.json      디자인 시스템 원본 (손으로 고치지 않음, 디자인 시스템에서 다시 내려받음)
tool/gen_tokens.dart    토큰 → Dart 생성기
lib/app/                라우터(go_router), 테마, 폰/iPad 레이아웃 셸
lib/design/             tokens.g.dart(생성됨), 공통 위젯(버튼, 칩, 목록 행, 파일 종류 배지)
lib/core/document/      Document, FileKind, 인코딩·줄바꿈 감지, 자동 백업
lib/core/platform/      HtmlPreview, VideoPlayerView, FileAccess 인터페이스와 플랫폼별 구현
lib/features/<기능>/     library, markdown, code, html, image, video
test/                   단위·위젯·골든 테스트, design_rules_test.dart
```

- 상태 관리는 Riverpod, 라우팅은 go_router.
- 기능 폴더끼리 서로 import하지 않는다. 공유가 필요하면 `core/`나 `design/`으로 올린다.
- 플랫폼 분기(`Platform.isIOS` 등)는 `lib/core/platform/` 안에서만 한다. 화면 코드는 인터페이스만 쓴다.

## 디자인 규칙 (테스트로 강제)

- 색은 `Theme.of(context).extension<RoomColors>()!`에서만 가져온다. 위젯에 `Color(0x…)`, `Colors.*` hex를 쓰지 않는다.
- 글자 스타일은 `RoomText`, 간격은 `RoomSpace`, 반경은 `RoomRadius`, 선 굵기는 `RoomStroke`, 그림자는 `RoomShadow`를 쓴다.
- 글자 크기와 선 굵기는 모두 짝수 정수(px). 아이콘 선 2, 구분선 2, 캐럿·포커스 2, 굵은 막대 4.
- 터치 대상은 최소 44×44.
- `primary`를 글자로 쓸 때: 흰 바탕(`bgSurface`, `bgApp`)에서는 `primary`, 크림·회색·선택 바탕에서는 `primaryStrong`.
- 링크는 `wood` 색 + 밑줄. 저장 안 됨 표시는 `edited`(파랑) 6px 점.
- UI 글꼴은 `Pretendard Variable`(가변 글꼴 하나, 굵기는 fontVariations 'wght'), 코드는 `JetBrains Mono`.
- 상태 표시줄, 신호등 버튼 등 특정 OS 모양을 흉내 내지 않는다.

## 문구

- 해요체, 짧게. 버튼은 동사로 끝낸다(저장, 열기, 공유).
- 메타 정보는 가운뎃점으로 잇는다: `todo-app · 오후 2:02 · 2.4KB`.
- 앱 이름은 소문자 `editoroom`, 한글로는 '편집실'.

## 작업 방식

1. 작업 하나 = 화면 하나 또는 기능 조각 하나. 먼저 계획(바꿀 파일, 추가할 테스트)을 말하고 승인을 받은 뒤 구현한다.
2. 새 화면은 캔버스 화면과 비교하는 골든 테스트를 함께 만든다(라이트·다크 둘 다).
3. 패키지를 추가하기 전에 Android·iOS 지원 여부를 pub.dev에서 확인하고, docs/PLAN.md의 '기술 검증' 표와 다르면 알린다.
4. 사용자 파일은 절대 몰래 덮어쓰지 않는다. 저장은 명시적인 저장 동작이나 사용자가 켠 자동 저장에서만 한다.
5. HTML 미리보기는 기본으로 스크립트를 끈다.
6. 지원 플랫폼은 android, ios뿐이다. 이미 만들어진 macos/, windows/ 폴더는 사용자에게 확인한 뒤 지운다.

## 현재 단계

0단계: 기술 검증 앱. docs/PLAN.md '기술 검증' 체크리스트 6개를 iOS 실기기와 Android 에뮬레이터에서 확인한다. Android 실기기 성능 확인(2·3·4번)은 7단계 전으로 미룬다.
