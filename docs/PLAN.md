# editoroom 개발 계획서

2026-12-05 · 강민 · 원본 문서: https://claude.ai/artifact/XGVo6bU3iF1UoQHgH5Tnca

## 개요

editoroom(편집실)은 마크다운·HTML·소스 코드를 열어 보고 바로 고치고, 사진과 영상도 같은 앱에서 확인하는 가벼운 파일 편집기예요. Flutter 하나로 Android와 iOS(iPhone·iPad)를 지원해요. 데스크톱(macOS·Windows)은 무료 도구와의 경쟁이 세서 이번 범위에서 빼고, 모바일 반응을 본 뒤 다시 판단해요.

- **누구를 위한 앱인가**: 메신저나 메일로 받은 README, HTML 시안, 코드 조각을 IDE 없이 빠르게 열고 조금 고쳐야 하는 개발자와 기획자
- **핵심 약속**: 파일 하나를 열면 1초 안에 보이고, 고치면 바로 미리보기에 반영되며, 저장하지 않은 변경은 잃지 않아요.
- **디자인 산출물**: [화면 디자인 캔버스](https://claude.ai/artifact/DpGYzDAU1De45o8kY6eaNJ)(모바일 5개 화면, 데스크톱 2개 화면은 iPad 넓은 화면 참고용), [editoroom 디자인 시스템](https://claude.ai/artifact/2gjteX5ouVsL5LPLMBjCQg)(우드&화이트, Pretendard, 짝수 규칙)
- **기술 스택**: Flutter(Dart), 상태 관리와 패키지는 아래 '기술 검증'에서 확정해요.
- **출시 준비**: 결제·광고·스토어 관련 내용은 [editoroom 유료 출시 준비](https://claude.ai/artifact/T6zbu8CRUvPckj7hLkRvsR) 문서에서 관리해요.

## MVP 범위

세 번에 나눠 내보내요. 각 버전은 Android와 iOS에서 모두 돌아가야 '완료'예요.

| 버전 | 들어가는 것 | 대표 화면 |
| --- | --- | --- |
| v0.1 보기 | 파일 열기(파일 선택기, 공유 받기, 드래그 앤 드롭), 최근 파일 목록과 필터, 마크다운 렌더링, 소스 코드 문법 강조(10개 언어), 사진 보기(확대·회전·같은 폴더 넘기기), 라이트·다크 테마 | 파일 목록, 마크다운 보기, 소스 코드, 사진 보기 |
| v0.2 편집 | 텍스트 편집과 저장, 저장 안 됨 표시와 자동 백업, 마크다운 서식 툴바, HTML 소스+미리보기(입력 즉시 반영, 폰은 전환·iPad는 분할) | 마크다운 편집, HTML 편집(iPad 분할은 데스크톱 시안 참고) |
| v0.3 미디어 | 영상 재생(탐색, 속도, 음량, 전체 화면), 영상 정보 패널, 즐겨찾기 | 영상 보기(컨트롤은 데스크톱 시안 참고) |

**이번에는 하지 않는 것**

- 클라우드 동기화와 계정
- 사진·영상 편집(자르기, 필터, 트리밍)
- 플러그인, 확장 기능
- PDF, Office 문서
- 데스크톱(macOS·Windows), 웹, Linux 버전
- 협업(공유 편집, 댓글)

## 기술 검증

가장 큰 위험은 HTML 미리보기예요. 모바일 두 플랫폼만 다루면서 웹뷰 선택지가 넓어졌어요. 공식 webview_flutter와 flutter_inappwebview 모두 Android·iOS를 지원해요. 나머지(영상, 편집기, 마크다운, 파일 접근)도 두 플랫폼을 모두 지원하는 후보가 있어요. 아래 내용은 pub.dev 페이지 기준이고, 검증 단계에서 최신 버전을 다시 확인해요.

| 영역 | 1순위 후보 | 지원 플랫폼 | 확인할 점 |
| --- | --- | --- | --- |
| HTML 미리보기 | [webview_flutter](https://pub.dev/packages/webview_flutter)(공식), 부족하면 [flutter_inappwebview](https://pub.dev/packages/flutter_inappwebview) | Android, iOS | HTML 문자열 로드와 스크립트 차단이 되는지 공식 패키지부터 확인 |
| 영상 재생 | [media_kit](https://pub.dev/packages/media_kit) 1.2.6 + media_kit_video + media_kit_libs_video | Android, iOS | 네이티브 라이브러리가 포함돼 앱 용량 증가 |
| 코드 편집기 | [re_editor](https://pub.dev/packages/re_editor) 0.10.0 (문법 강조는 re_highlight) | Android, iOS | 찾기·바꾸기 UI는 직접 만들어야 함 |
| 마크다운 렌더링 | [flutter_markdown_plus](https://pub.dev/packages/flutter_markdown_plus) 1.0.12 | Android, iOS | 기존 [flutter_markdown](https://pub.dev/packages/flutter_markdown)은 중단됨, 코드 블록 강조는 builder로 직접 연결 |
| 파일 열기·저장 | [file_picker](https://pub.dev/packages/file_picker) 13.3.0 | Android, iOS | iOS 보안 범위 접근, Android SAF로 원본 덮어쓰기 가능 여부 |

**HTML 미리보기 대안**: 웹뷰가 불안정하면 HTML을 Flutter 위젯으로 그리는 방식으로 대체할 수 있어요. 다만 CSS와 스크립트 지원이 제한돼요.

**검증 체크리스트** (iOS는 실기기, Android는 에뮬레이터에서 통과해야 해요. 성능 항목인 2·3·4번은 7단계 전에 Android 실기기에서도 확인해요)

- [ ] HTML 문자열을 웹뷰에 로드하고, 스크립트를 끈 상태로 렌더링
- [ ] 소스를 입력하면 300ms 안에 미리보기 갱신(디바운스)
- [ ] 1MB 텍스트 파일을 편집기에서 열고 스크롤이 끊기지 않음
- [ ] 1080p MP4를 재생하고 구간 이동
- [ ] 외부 앱에서 받은 파일을 열어 수정 후 원래 위치에 저장
- [ ] Pretendard 가변 글꼴이 400·500·600·700 굵기로 렌더링

조사 기준일: 2026년 12월 5일

## 아키텍처

기능별 폴더(feature-first)로 나누고, 플랫폼마다 다른 부분은 인터페이스 하나 뒤에 숨겨요. 화면은 '파일 종류 → 뷰어' 매핑만 알고, 웹뷰나 영상 엔진이 무엇인지는 몰라요.

- **상태 관리**: Riverpod. 열린 문서, 최근 파일, 설정을 provider로 관리해요.
- **라우팅**: go_router. 폰은 화면 이동, iPad 가로 화면은 같은 경로를 목록+내용 2단 레이아웃으로 보여줘요.
- **문서 모델**: `Document`(경로, 종류, 인코딩, 줄바꿈 방식, 원본 내용, 편집 중 내용, 저장 안 됨 여부). 편집 내용은 2초마다 앱 전용 폴더에 백업하고, 저장하면 지워요.
- **뷰어 선택**: 확장자와 MIME으로 `FileKind`(markdown, html, code, image, video, unknown)를 정하고, 종류마다 뷰어 위젯과 편집기 위젯을 등록해요.
- **플랫폼 차이**: `HtmlPreview`, `VideoPlayerView`, `FileAccess` 세 인터페이스만 플랫폼별 구현을 가져요. 나머지는 공통 코드예요.
- **디자인 토큰**: `design/tokens.json`(디자인 시스템에서 내려받은 파일)을 `tool/gen_tokens.dart`가 읽어 `lib/design/tokens.g.dart`를 만들어요. 색은 라이트·다크 `ThemeExtension<RoomColors>`, 나머지는 `RoomText`, `RoomSpace`, `RoomRadius`, `RoomStroke` 상수예요. 위젯에서 색 hex를 직접 쓰지 않아요.

**레이어 구조** (원본 문서의 다이어그램을 글로 옮김)

```text
features/ (파일 목록 · 마크다운 · 코드 · HTML · 사진 · 영상)
   │
   ├─▶ 문서 모델 (Document · 백업)
   ├─▶ 디자인 토큰 (tokens.g.dart)
   ├─▶ HtmlPreview      ─▶ webview_flutter (Android · iOS)
   ├─▶ VideoPlayerView  ─▶ media_kit (Android · iOS)
   └─▶ FileAccess       ─▶ file_picker (Android · iOS)
```

인터페이스마다 패키지 하나가 두 플랫폼을 모두 덮어요. 나중에 데스크톱을 붙일 때도 이 세 인터페이스에 구현만 추가하면 돼요.

```text
editoroom/
├─ design/tokens.json            # 디자인 시스템 원본
├─ assets/fonts/                 # PretendardVariable, JetBrains Mono
├─ tool/gen_tokens.dart          # tokens.json → tokens.g.dart
└─ lib/
   ├─ main.dart
   ├─ app/                       # 라우터, 테마, 반응형 레이아웃(폰/iPad)
   ├─ design/                    # tokens.g.dart, 공통 위젯(버튼, 칩, 목록 행, 배지)
   ├─ core/
   │  ├─ document/               # Document, FileKind, 인코딩·줄바꿈 감지, 백업
   │  └─ platform/               # HtmlPreview, VideoPlayerView, FileAccess 인터페이스와 구현
   └─ features/
      ├─ library/                # 최근 파일, 필터, 검색
      ├─ markdown/               # 보기, 편집, 서식 툴바
      ├─ code/                   # 문법 강조 보기, 편집, 찾기·바꾸기
      ├─ html/                   # 소스+미리보기 분할
      ├─ image/                  # 확대, 회전, 같은 폴더 넘기기
      └─ video/                  # 재생, 정보 패널
```

## 개발 단계

기능 하나를 Android와 iOS에서 끝까지 완성한 뒤 다음으로 넘어가요. 각 단계는 '완료 기준'을 통과해야 닫혀요. 일정은 기술 검증이 끝난 뒤 단계별로 다시 잡아요.

0. **기술 검증 앱**: 빈 앱에 웹뷰, media_kit, re_editor, file_picker, Pretendard만 넣어 체크리스트를 돌려요.
    - 완료 기준: 위 체크리스트 6개가 iOS 실기기와 Android 에뮬레이터에서 통과, 실패 항목은 대안 확정
    - Android 실기기 확인 보류: 2·3·4번(성능)은 7단계 전에 Android 실기기에서 확인해요
1. **뼈대**: 저장소, 토큰 생성기, 테마(라이트·다크), 라우터, 폰/iPad 레이아웃 셸, CI 빌드
    - 완료 기준: 빈 화면이 Android·iOS에서 빌드되고 다크 모드 전환 동작
2. **파일 목록**: 파일 열기, 최근 파일 저장, 필터와 검색, 파일 종류 배지
    - 완료 기준: 캔버스 '모바일 · 파일 목록' 화면과 일치, 앱 재시작 후에도 최근 목록 유지
3. **마크다운 보기**: GFM 렌더링, 코드 블록 강조, 체크박스, 목차, 글자 크기
4. **소스 코드 보기**: 10개 언어 문법 강조, 줄 번호, 줄바꿈 전환, 복사
5. **사진 보기**: 확대·축소, 회전, 같은 폴더 사진 넘기기, 정보
    - 여기까지가 v0.1이에요.
6. **편집과 저장**: 마크다운·코드 편집, 서식 툴바, 저장 안 됨 표시, 자동 백업과 복구
    - 완료 기준: 앱을 강제 종료해도 다시 열면 편집 내용이 복구됨
7. **HTML 편집**: 소스 편집 + 미리보기 즉시 반영(폰은 전환, iPad는 분할), 스크립트 차단
    - 시작 전: 0단계 2·3·4번을 Android 실기기에서 확인
8. **iPad 레이아웃**: 가로 2단 화면, 외부 키보드 단축키(Cmd+S, F)
    - 여기까지가 v0.2예요.
9. **영상 재생**: 재생 컨트롤, 속도, 음량, 전체 화면, 정보 패널
    - 여기까지가 v0.3이에요.

## Claude Code 작업 방식

저장소 루트의 `CLAUDE.md`가 규칙의 원본이에요.

- **작업 단위**: 하나의 이슈 = 하나의 화면 또는 기능 조각. 이슈에는 캔버스 화면 링크, 완료 기준, 대상 플랫폼을 적어요.
- **요청 형식**: '무엇을, 어느 화면처럼, 어떤 기준으로 끝낸다'를 한 번에 주고, 계획을 먼저 받은 뒤 구현을 맡겨요.
- **검증 루프**: 구현마다 `dart format`, `flutter analyze`, `flutter test`를 통과시키고, 화면은 골든 테스트로 캔버스와 비교해요.
- **토큰 규칙 강제**: 위젯에 hex 색, 홀수·소수 글자 크기, 홀수 선 굵기가 들어가면 테스트가 실패하도록 `test/design_rules_test.dart`를 두어요.
- **플랫폼 확인**: 기능 단계가 끝나면 GitHub Actions에서 Android·iOS 빌드를 돌리고, 실기기 확인은 사람이 해요.

## 출시 준비와 리스크

| 리스크 | 영향 | 대응 |
| --- | --- | --- |
| 웹뷰 패키지 선택 | 패키지마다 HTML 로드·스크립트 차단 방식이 다름 | 0단계에서 webview_flutter부터 검증, 부족하면 flutter_inappwebview로 교체(인터페이스 뒤라 화면 코드는 그대로) |
| Google Play 신규 개인 계정 14일 비공개 테스트 | 출시가 2주 이상 늦어짐 | 테스터 15명 이상을 미리 모으고 일정에 반영 |
| 앱 용량 | Pretendard(약 2MB woff2, TTF는 더 큼)와 media_kit 네이티브 라이브러리로 용량 증가 | 가변 글꼴 파일 하나만 포함, 빌드 후 플랫폼별 용량 측정 |
| iOS·Android 파일 권한 | 원본 위치에 저장 실패 | 검증 단계에서 확인, 안 되면 '다른 이름으로 저장' 기본 |
| 이름 충돌 | 스토어 검색에서 'Editroom' 앱과 섞임 | KIPRIS 상표 검색, 스토어 부제 '편집실' 병기 |

**출시 전 할 일**

- [ ] KIPRIS에서 'editoroom', '편집실' 상표 검색
- [ ] 앱 아이콘(디자인 시스템 색으로)
- [ ] 코드 서명: Apple Developer 인증서, Android 업로드 키
- [ ] GitHub Actions Android·iOS 빌드와 산출물 업로드
- [ ] 오픈소스 라이선스 화면(Pretendard·JetBrains Mono는 SIL OFL 1.1)

**열린 결정**

- 결제·광고·가격·공개 연락처 등 출시 결정은 [editoroom 유료 출시 준비](https://claude.ai/artifact/T6zbu8CRUvPckj7hLkRvsR) 문서의 '남은 결정'에서 관리해요.
- Android·iOS 최소 지원 OS 버전
