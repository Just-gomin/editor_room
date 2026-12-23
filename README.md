# editoroom (편집실)

마크다운·HTML·소스 코드를 보고 고치고, PDF·사진·영상·오디오를 여는 iPhone·iPad 앱이에요. Swift와 SwiftUI로 만들어요. 처음 만든 Flutter 버전은 `flutter-prototype` 브랜치에 있어요.

- 개발 계획서: [docs/PLAN.md](docs/PLAN.md)
- 작업 규칙: [CLAUDE.md](CLAUDE.md)

지금은 0단계(기술 검증 앱)예요. `EditoRoom.xcodeproj`를 Xcode로 열고, Signing & Capabilities에서 팀을 고른 뒤 iPhone이나 iPad에서 실행하면 검증 항목 7개 목록이 나와요. 6번(결제)은 Xcode에서 실행할 때만 스킴의 StoreKit 구성 파일(`EditoRoom.storekit`)로 시험할 수 있어요.

글꼴: Pretendard(SIL OFL 1.1), JetBrains Mono(SIL OFL 1.1). 라이선스 전문은 `EditoRoom/Resources/Fonts/`에 있어요.
