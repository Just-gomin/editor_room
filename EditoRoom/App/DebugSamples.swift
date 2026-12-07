#if DEBUG
import SwiftUI
import UIKit

/// 디버그 빌드에서만: 앱 문서 폴더(파일 앱 '나의 iPhone > editoroom')에 확인용 샘플을 넣어요.
enum DebugSamples {
    /// 샘플 폴더가 없으면 만들고, 그 주소를 돌려줘요(최근 목록에 올리려고).
    static func install() -> URL? {
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return nil }
        let folder = documents.appendingPathComponent("Samples", isDirectory: true)
        guard !FileManager.default.fileExists(atPath: folder.path) else { return folder }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let files: [String: String] = [
            "README.md": """
            # 할 일 앱

            간단한 **할 일** 목록 앱이에요. *마크다운* 보기를 확인해요. [링크](https://example.com)

            ## 설치

            ```swift
            import SwiftUI

            struct ContentView: View {
                let items = ["우유", "빵"]
                var body: some View { List(items, id: \\.self) { Text($0) } }
            }
            ```

            ## 할 일

            - [x] 목록 보기
            - [ ] 동기화
            - [ ] 알림

            | 기능 | 상태 |
            | --- | --- |
            | 보기 | 완료 |
            | 편집 | 진행 중 |

            > 인용문은 나무색 막대로 보여요.

            ### 세부 사항

            본문 문단이에요. 한글과 English가 섞여도 잘 보여야 해요.
            """,
            "index.html": """
            <!doctype html>
            <html lang="ko">
            <head>
              <meta charset="utf-8">
              <title>소개</title>
              <style>
                body { font-family: -apple-system; padding: 24px; }
                .lead { color: #8a6a4a; }
              </style>
            </head>
            <body>
              <h1>안녕하세요</h1>
              <p class="lead">편집하면 바로 미리보기에 반영돼요.</p>
              <p id="probe">스크립트 차단됨</p>
              <script>document.getElementById('probe').textContent = '스크립트가 실행됐어요';</script>
            </body>
            </html>
            """,
            "main.py": """
            import os

            # 할 일 목록을 읽어요
            def load(path: str) -> list[str]:
                if not os.path.exists(path):
                    return []
                with open(path, encoding="utf-8") as f:
                    return [line.strip() for line in f if line.strip()]

            if __name__ == "__main__":
                items = load("todo.txt")
                print(f"{len(items)}개 남았어요")
            """,
            "config.json": "{\n  \"name\": \"todo-app\",\n  \"version\": 2,\n  \"debug\": true\n}\n",
        ]
        for (name, text) in files {
            try? Data(text.utf8).write(to: folder.appendingPathComponent(name))
        }
        let colors: [(String, UIColor)] = [("IMG_2041.png", .systemTeal), ("IMG_2042.png", .systemOrange), ("IMG_2043.png", .systemIndigo)]
        for (name, color) in colors {
            let image = UIGraphicsImageRenderer(size: CGSize(width: 1200, height: 900)).image { context in
                color.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 1200, height: 900))
                UIColor.white.setFill()
                context.fill(CGRect(x: 100, y: 100, width: 300, height: 200))
            }
            try? image.pngData()?.write(to: folder.appendingPathComponent(name))
        }
        return folder
    }
}
#endif
