import Combine
import SwiftUI
import UIKit

/// 시스템 찾기 막대를 띄우는 컨트롤러
@MainActor
protocol FindBarPresenting: AnyObject {
    var isFindBarVisible: Bool { get }
}

extension View {
    /// 시스템 찾기 막대가 떠 있는지 `isFinding`에 알려 줘요. 찾는 동안 화면 아래 막대를 비켜 줄 때 써요.
    func tracksFindBar(of presenters: [any FindBarPresenting], isFinding: Binding<Bool>) -> some View {
        modifier(FindBarTracker(presenters: presenters, isFinding: isFinding))
    }
}

/// 찾기 막대는 키보드에 붙어 움직이고 열림·닫힘을 따로 알려 주지 않아요.
/// 그래서 키보드가 움직일 때와 앱으로 돌아왔을 때 실제 상태를 다시 읽어요.
private struct FindBarTracker: ViewModifier {
    let presenters: [any FindBarPresenting]
    @Binding var isFinding: Bool

    private static let changes = Publishers.MergeMany([
        UIResponder.keyboardWillChangeFrameNotification,
        UIResponder.keyboardDidChangeFrameNotification,
        UIResponder.keyboardWillHideNotification,
        UIResponder.keyboardDidHideNotification,
        UIApplication.didBecomeActiveNotification,
    ].map { NotificationCenter.default.publisher(for: $0) })

    func body(content: Content) -> some View {
        content.onReceive(Self.changes) { _ in
            let visible = presenters.contains { $0.isFindBarVisible }
            guard visible != isFinding else { return }
            withAnimation(.easeOut(duration: 0.2)) { isFinding = visible }
        }
    }
}
