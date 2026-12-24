# editoroom 개발 계획서

2026-12-07 · 강민 · Swift(iOS) 버전 · 이전 Flutter 버전 원본: https://claude.ai/artifact/XGVo6bU3iF1UoQHgH5Tnca

## 개요

editoroom(편집실)은 마크다운·HTML·소스 코드를 열어 보고 바로 고치고, 사진과 영상도 같은 앱에서 확인하는 가벼운 파일 편집기예요. 첫 출시는 iPhone과 iPad이고, Swift와 SwiftUI로 만들어요.

- **누구를 위한 앱인가**: 메신저나 메일로 받은 README, HTML 시안, 코드 조각을 IDE 없이 빠르게 열고 조금 고쳐야 하는 개발자와 기획자
- **핵심 약속**: 파일 하나를 열면 1초 안에 보이고, 고치면 바로 미리보기에 반영되며, 저장하지 않은 변경은 잃지 않아요.
- **왜 Swift인가**: 핵심 가치가 iOS 파일 연동(파일 앱, '다른 앱으로 열기', 공유 시트, 원래 위치 저장)에 달려 있고, HTML(WKWebView)·영상(AVKit)·결제(StoreKit 2)를 시스템 기능으로 바로 쓸 수 있어요. 지금 쓸 수 있는 기기도 iPhone과 iPad예요.
- **Android는**: iOS 출시 반응을 본 뒤 Kotlin(Jetpack Compose)으로 따로 만들어요. 그래서 UI 없는 로직은 처음부터 `EditoRoomCore` 패키지로 분리해, 옮길 때 기준으로 삼아요. 일반 화면은 [Skip](https://github.com/skiptools/skip)(SwiftUI → Compose, 무료·오픈소스)으로 옮길 수 있는지 작게 시험해 봐요.
- **데스크톱은**: macOS·Windows는 무료 도구와의 경쟁이 세서 지금 범위에서 빼요. 나중에 Mac을 다시 검토하면 SwiftUI 코드를 상당 부분 재사용할 수 있어요.
- **디자인 산출물**: [화면 디자인 캔버스](https://claude.ai/artifact/DpGYzDAU1De45o8kY6eaNJ)(모바일 5개 화면, 데스크톱 2개 화면은 iPad 넓은 화면 참고용), [editoroom 디자인 시스템](https://claude.ai/artifact/2gjteX5ouVsL5LPLMBjCQg)(우드&화이트, Pretendard, 짝수 규칙)
- **출시 준비**: 결제·광고·스토어 관련 내용은 [editoroom 유료 출시 준비](https://claude.ai/artifact/T6zbu8CRUvPckj7hLkRvsR) 문서에서 관리해요.

## MVP 범위

세 번에 나눠 내보내요. 각 버전은 iPhone과 iPad 실기기에서 모두 돌아가야 '완료'예요. 최소 지원 버전은 iOS·iPadOS 17로 잡아요(Observation 사용).

| 버전 | 들어가는 것 | 대표 화면 |
| --- | --- | --- |
| v0.1 보기 | 파일 열기(파일 앱 선택, '다른 앱으로 열기', 공유 시트, iPad 드래그 앤 드롭), 최근 파일 목록과 필터, 마크다운 렌더링, 소스 코드 문법 강조(10개 언어), 사진 보기(확대·회전·같은 폴더 넘기기), 라이트·다크 테마 | 파일 목록, 마크다운 보기, 소스 코드, 사진 보기 |
| v0.2 편집 | 텍스트 편집과 원래 위치에 저장, 저장 안 됨 표시와 자동 백업, 마크다운 서식 툴바, HTML 소스+미리보기(폰은 전환, iPad는 분할), iPad 2단 레이아웃과 외부 키보드 단축키 | 마크다운 편집, HTML 편집(iPad 분할은 데스크톱 시안 참고) |
| v0.3 미디어 | 영상 재생(AVKit: 탐색, 속도, 음량, 전체 화면, PiP), 영상 정보, 즐겨찾기 | 영상 보기(컨트롤은 데스크톱 시안 참고) |

**이번에는 하지 않는 것**

- 클라우드 동기화와 계정(파일 앱의 iCloud Drive는 그대로 열 수 있음)
- 사진·영상 편집(자르기, 필터, 트리밍)
- 플러그인, 확장 기능
- Office 문서
- Android(iOS 출시 뒤 별도 프로젝트), macOS, Windows, 웹

## 기술 검증

가장 큰 위험은 코드 편집기와 마크다운 렌더러예요. HTML·영상·결제는 시스템 기능이라 위험이 낮아요. 아래 후보는 2026년 12월 7일 기준이고, 0단계에서 실기기로 확인해요.

| 영역 | 1순위 | 대안 | 확인할 점 |
| --- | --- | --- | --- |
| 파일 열기·저장 | `fileImporter` + 보안 범위 북마크로 직접 구현(캔버스의 '최근 파일' 화면을 살리기 위해) | SwiftUI `DocumentGroup` | 파일 앱·다른 앱에서 연 파일을 원래 위치에 저장, 앱 재시작 후 최근 파일 다시 열기 |
| 코드 편집기 | [Runestone](https://github.com/simonbs/Runestone)(Tree-sitter, MIT) | `UITextView` + TextKit 2 + 직접 문법 강조 | 릴리스가 드물어 유지보수 위험(0단계 검증 시점 최신 0.5.2), 1MB 파일 스크롤, 한글 입력(IME) |
| 마크다운 렌더링 | 마크다운 → HTML 변환 후 WKWebView로 표시(HTML 미리보기와 렌더러 통일, 스타일은 토큰으로 만든 CSS) | [Textual](https://github.com/gonzalezreal/textual)(SwiftUI 네이티브, MarkdownUI 후속) | GFM 표·체크박스·코드 블록, 변환 라이브러리(swift-markdown, cmark-gfm 등) 선택 |
| HTML 미리보기 | `WKWebView` | — | HTML 문자열 로드, 스크립트 끄기, 상대 경로 이미지·CSS 접근 |
| 영상 재생 | AVKit(`VideoPlayer`/`AVPlayerViewController`) | — | MP4·MOV 재생, 구간 이동, PiP |
| 사진 보기 | SwiftUI 이미지 + 확대 제스처 | `UIScrollView` 래핑 | 큰 이미지 메모리, HEIC |
| 결제 | StoreKit 2 비소모성 'editoroom Pro' | — | 구매·복원, StoreKit 구성 파일로 로컬 테스트 |
| 광고·동의 | Google Mobile Ads iOS SDK + UMP(SPM) | — | 배너 표시, EEA 동의, ATT, Pro 구매 시 SDK 초기화 안 함 |
| 글꼴 | Pretendard 정적 OTF 4개(400·500·600·700) | 가변 글꼴 1개 | 굵기별 PostScript 이름, 한글 렌더링 |

**검증 체크리스트** (iPhone·iPad 실기기 각각에서 통과해야 해요)

- [x] 파일 앱과 다른 앱('다른 앱으로 열기')에서 받은 파일을 열고, 수정 후 원래 위치에 저장
- [x] 앱을 다시 실행해도 최근 파일을 북마크로 다시 열기
- [x] 1MB 텍스트 파일을 편집기에서 열고 스크롤·한글 입력이 끊기지 않음
- [x] 마크다운(GFM 표·체크박스·코드 블록)과 HTML 문자열을 스크립트를 끈 상태로 렌더링, 입력 후 300ms 안에 갱신
- [x] 1080p MP4를 재생하고 구간 이동
- [x] StoreKit 구성 파일로 Pro 구매·복원, 구매 후 광고 SDK 초기화 안 함
- [x] Pretendard 4개 굵기와 다크 모드가 토큰대로 렌더링

**검증 결과** (2026-12-07): iPhone·iPad 실기기에서 7개 모두 통과했어요. 쓴 버전은 Runestone 0.5.2, swift-markdown 0.9.0, Google Mobile Ads 13.13.0, UMP 3.1.0이에요. 편집기는 문법 강조 없이(일반 텍스트) 시험해서, Tree-sitter 강조의 성능은 4단계에서 확인해요.

## 아키텍처

앱 타깃과 UI 없는 로직 패키지를 나눠요. 화면은 '파일 종류 → 뷰어' 매핑만 알고, 파일을 어떻게 읽고 저장하는지는 EditoRoomCore가 맡아요.

- **상태 관리**: Observation(`@Observable`)과 SwiftUI 환경 값. 외부 아키텍처 프레임워크는 쓰지 않아요.
- **화면 이동**: iPhone은 `NavigationStack`, iPad 가로 화면은 `NavigationSplitView`(목록+내용 2단).
- **문서 모델**(EditoRoomCore): `Document`(북마크, 종류, 인코딩, 줄바꿈 방식, 원본 내용, 편집 중 내용, 저장 안 됨 여부). 편집 내용은 2초마다 앱 컨테이너에 백업하고, 저장하면 지워요.
- **뷰어 선택**: 확장자와 `UTType`으로 `FileKind`(markdown, html, code, image, video, unknown)를 정하고, 종류마다 뷰어·편집기 뷰를 등록해요. 앱이 열 수 있는 파일 형식은 Info.plist의 문서 형식으로 선언해요.
- **수익화**(Monetization): StoreKit 2 엔타이틀먼트가 있으면 광고 SDK를 초기화하지 않아요. 광고는 파일 목록 하단 배너 하나뿐이에요.
- **디자인 토큰**: `design/tokens.json`을 `tool/gen_tokens.swift`가 읽어 `EditoRoom/Design/RoomTokens.swift`를 만들어요. 색은 라이트·다크 동적 `Color`, 글자는 `RoomTextStyle`, 나머지는 상수예요. 뷰에서 hex 색을 직접 쓰지 않아요.

```text
editor_room/
├─ EditoRoom.xcodeproj
├─ EditoRoom/
│  ├─ App/                      진입점, 라우팅, 설정
│  ├─ Design/                   RoomTokens.swift(생성), 공통 뷰
│  ├─ Features/                 Library · Markdown · Code · HTML · Image · Video
│  ├─ Monetization/             StoreKit 2, 광고 배너, 동의
│  └─ Resources/Fonts/          Pretendard OTF 4개, JetBrains Mono
├─ EditoRoomCore/               Swift Package: FileKind, 인코딩·줄바꿈, Document, 백업, 최근 파일
├─ design/tokens.json
├─ tool/gen_tokens.swift
└─ docs/PLAN.md
```

## 개발 단계

기능 하나를 iPhone과 iPad에서 끝까지 완성한 뒤 다음으로 넘어가요. 각 단계는 '완료 기준'을 통과해야 닫혀요. 일정은 기술 검증이 끝난 뒤 단계별로 다시 잡아요.

0. **기술 검증 앱**: 빈 Xcode 프로젝트에 위 후보만 넣어 체크리스트를 돌려요. Flutter 파일은 `flutter-prototype` 브랜치에 보관해요.
    - 완료 기준: 체크리스트 7개가 iPhone·iPad에서 통과, 실패 항목은 대안 확정
    - 결과: 2026-12-07 통과
1. **뼈대**: Xcode 프로젝트, EditoRoomCore 패키지, 토큰 생성기 연결, 글꼴 등록, 라이트·다크, iPhone/iPad 레이아웃 셸, String Catalog(한·영), CI 빌드
    - 완료 기준: 빈 화면이 iPhone·iPad에서 빌드되고 다크 모드 전환 동작
    - 결과: 2026-12-07 구현, 시뮬레이터·실기기 확인 완료
2. **파일 목록**: 파일 열기, 최근 파일(북마크) 저장, 필터와 검색, 파일 종류 배지
    - 완료 기준: 캔버스 '모바일 · 파일 목록' 화면과 일치, 앱 재시작 후에도 최근 목록 유지
    - 결과: 2026-12-07 구현, 시뮬레이터·실기기 확인 완료
3. **마크다운 보기**: GFM 렌더링, 코드 블록 강조, 체크박스, 목차, 글자 크기
    - 결과: 2026-12-07 구현, 시뮬레이터·실기기 확인 완료
4. **소스 코드 보기**: 10개 언어 문법 강조, 줄 번호, 줄바꿈 전환, 복사
    - 결과: 2026-12-07 구현, 시뮬레이터·실기기 확인 완료
5. **사진 보기**: 확대·축소, 회전, 같은 폴더 사진 넘기기, 정보
    - 결과: 2026-12-07 구현, 시뮬레이터·실기기 확인 완료
    - 여기까지가 v0.1이에요.
6. **편집과 저장**: 마크다운·코드 편집, 서식 툴바, 저장 안 됨 표시, 자동 백업과 복구
    - 완료 기준: 앱을 강제 종료해도 다시 열면 편집 내용이 복구됨
    - 결과: 2026-12-07 구현, 시뮬레이터·실기기 확인 완료
7. **HTML 편집**: 소스 편집 + 미리보기 즉시 반영(폰은 전환, iPad는 분할), 스크립트 차단
    - 결과: 2026-12-07 구현, 시뮬레이터·실기기 확인 완료
8. **iPad 레이아웃**: 가로 2단 화면, 외부 키보드 단축키(Cmd+S, F), 드래그 앤 드롭
    - 결과: 2026-12-07 구현, 시뮬레이터·실기기 확인 완료
    - 여기까지가 v0.2예요.
9. **영상 재생**: AVKit 재생, 속도, PiP, 정보
    - 결과: 2026-12-07 구현, 시뮬레이터 확인(재생·속도·정보·iPad 패널·즐겨찾기), 실기기 확인 완료(PiP 포함)
    - 재생 컨트롤은 캔버스의 직접 그린 컨트롤 대신 시스템 플레이어(`AVPlayerViewController`)를 써요. PiP를 위해 백그라운드 모드 `audio`를 켰어요.
    - 여기까지가 v0.3이에요.
10. **수익화와 출시**: Pro 구매·복원, 광고 배너, 동의 화면, App Store 제출 준비('유료 출시 준비' 문서의 체크리스트)
    - 10-1 Pro 구매·복원: 2026-12-08 구현(StoreKit 2, 시스템 `ProductView`, 설정의 '광고 제거')
    - 10-2 광고 배너·동의: 2026-12-08 구현. Google Mobile Ads 13.13.0, UMP 3.1.0. 추적 허용(ATT) 팝업 없이 비맞춤 광고만 요청하고, 배너는 파일 목록 아래 막대 위에 하나만 둬요. EEA 등에서는 설정에 '개인정보 옵션'이 생겨요.
    - 10-3 출시 준비 파일: 2026-12-08 작성. `EditoRoom/Resources/PrivacyInfo.xcprivacy`(앱 자체는 수집·추적 없음, UserDefaults·파일 시각 API 사유), `docs/release/`에 개인정보 라벨 초안, 개인정보 처리방침·지원 페이지(한·영), 스토어 문구, 스크린샷 초안(iPhone 6.9형, iPad 13형)
    - 출시 전: 빌드 설정 `ADMOB_APP_ID`·`ADMOB_BANNER_ID`(지금은 Google 테스트 ID)를 AdMob에서 만든 실제 값으로 바꾸고, AdMob 콘솔에서 동의 메시지(GDPR)를 게시해요.
11. **파일 형식 확장**(2026-12-23 결정): 앱 크기를 늘리지 않게 외부 패키지 없이 시스템 프레임워크만 써요. PDF는 처음 계획에서 뺐다가 넣었어요.
    - 11-1 폴더 정렬: 이름·수정한 날짜·만든 날짜·최근 열어본 날짜·크기, 순서 뒤집기(폴더는 항상 위)
    - 11-2 PDF: PDFKit 보기, 시스템 찾기 막대로 검색, 비밀번호로 잠긴 파일 열기
    - 11-3 오디오(m4a·mp3·wav·aac·aiff): 영상 화면과 시스템 플레이어를 같이 써요. 파일 목록 필터 이름은 '미디어'로 바꿨어요.
    - 11-4 csv·tsv 표, json 접기, rtf 서식 보기: 보기 전용이고, 편집은 소스에서 해요(편집기 Runestone에 접기 기능이 없고, rtf 서식을 잃지 않으려고요). csv는 앞 5,000줄까지 보여요.

## Claude Code 작업 방식

저장소 루트의 `CLAUDE.md`가 규칙의 원본이에요.

- **작업 단위**: 하나의 이슈 = 하나의 화면 또는 기능 조각. 이슈에는 캔버스 화면 링크, 완료 기준, 대상 기기(iPhone/iPad)를 적어요.
- **요청 형식**: '무엇을, 어느 화면처럼, 어떤 기준으로 끝낸다'를 한 번에 주고, 계획을 먼저 받은 뒤 구현을 맡겨요.
- **검증 루프**: 구현마다 `xcodebuild build`·`test`와 `swift test --package-path EditoRoomCore`를 통과시키고, 화면은 SwiftUI Preview(라이트·다크, iPhone·iPad)로 캔버스와 비교해요.
- **토큰 규칙**: 뷰에 hex 색, 홀수·소수 글자 크기, 홀수 선 굵기가 들어가면 안 돼요. 간단한 검사 스크립트(grep 기반)를 CI에 넣어요.
- **실기기 확인**: 시뮬레이터에서 안 보이는 파일 권한·한글 입력·성능은 사람이 실기기로 확인해요.

## 출시 준비와 리스크

| 리스크 | 영향 | 대응 |
| --- | --- | --- |
| Runestone 유지보수 중단 가능성 | 새 iOS에서 편집기 버그 | 0단계에서 최신 iOS로 검증, 필요하면 포크하거나 TextKit 2 직접 구현으로 전환 |
| Swift·SwiftUI 학습 곡선 | 초반 속도 저하 | Claude Code에 계획 먼저 받기, EditoRoomCore 테스트로 로직 안정화 |
| 파일 권한(보안 범위 URL) | 원본 위치에 저장 실패 | 검증 단계에서 확인, 안 되면 '다른 이름으로 저장' 기본 |
| Android를 나중에 다시 만드는 비용 | 두 코드베이스 유지 | EditoRoomCore를 UI 없이 유지, 일반 화면은 Skip 시험 |
| 이름 충돌 | 스토어 검색에서 'Editroom' 앱과 섞임 | KIPRIS 상표 검색, 스토어 부제 '편집실' 병기 |

**출시 전 할 일**

- [ ] KIPRIS에서 'editoroom', '편집실' 상표 검색
- [x] 앱 아이콘(디자인 시스템 색으로)
- [ ] Apple Developer 개인 가입, 인증서와 프로비저닝
- [ ] TestFlight 내부 테스트
- [x] 개인정보 라벨의 기기 ID '추적' 여부 결정: 아니요(`docs/release/privacy-label.md`)
- [ ] 처리방침·지원 페이지의 운영자·이메일·도메인 채워서 게시
- [x] 오픈소스 라이선스 화면(Pretendard·JetBrains Mono는 SIL OFL 1.1, Runestone 등은 MIT)

**열린 결정**

- 결제·광고·가격·공개 연락처 등 출시 결정은 [editoroom 유료 출시 준비](https://claude.ai/artifact/T6zbu8CRUvPckj7hLkRvsR) 문서의 '남은 결정'에서 관리해요.
- 코드 편집기: 0단계를 통과해 Runestone으로 진행해요. 4단계에서 문법 강조 성능이 부족하면 포크나 TextKit 2 직접 구현을 다시 검토해요.
- 마크다운 렌더러: 0단계를 통과해 HTML 변환(swift-markdown) + WKWebView로 진행해요.
- 문법 강조 문법: Runestone과 같은 저자의 TreeSitterLanguages 0.1.10(MIT)을 SPM으로 추가했어요. 앱 편집기와 마크다운 코드 블록 안 강조에 써요.
