#if DEBUG
import AVFoundation
import SwiftUI
import UIKit

/// 디버그 빌드에서만: 앱 문서 폴더(파일 앱 '나의 iPhone > editoroom')에 확인용 샘플을 넣어요.
enum DebugSamples {
    /// 샘플 폴더가 없으면 만들고, 그 주소를 돌려줘요(최근 목록에 올리려고).
    static func install() -> URL? {
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return nil }
        let folder = documents.appendingPathComponent("Samples", isDirectory: true)
        defer {
            installVideo(in: folder)
            installFormats(in: folder)
        }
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

    /// csv·rtf·pdf·wav 확인용 샘플. 이미 있으면 건너뛰어요.
    private static func installFormats(in folder: URL) {
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let samples: [(String, () -> Data)] = [
            ("members.csv", { Data("이름,역할,메모\n민,디자인,\"쉼표, 있는 칸\"\n준,개발,\"두 줄\n메모\"\n".utf8) }),
            ("letter.rtf", { Data(#"{\rtf1\ansi{\fonttbl\f0 Helvetica;}\f0\fs36\b Hello\b0\par\fs24 This is \i rich\i0  text.\par}"#.utf8) }),
            ("guide.pdf", {
                UIGraphicsPDFRenderer(bounds: page).pdfData { context in
                    for number in 1...3 {
                        context.beginPage()
                        ("안내서 \(number)쪽" as NSString).draw(at: CGPoint(x: 48, y: 48))
                    }
                }
            }),
            ("tone.wav", { toneWAV(seconds: 10) }),
        ]
        for (name, make) in samples {
            let url = folder.appendingPathComponent(name)
            if !FileManager.default.fileExists(atPath: url.path) { try? make().write(to: url) }
        }
    }

    /// 8kHz 16비트 모노 440Hz 소리
    private static func toneWAV(seconds: Int) -> Data {
        let rate = 8000, size = rate * seconds * 2
        var data = Data()
        func append<T: FixedWidthInteger>(_ value: T) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        data.append(contentsOf: "RIFF".utf8); append(UInt32(36 + size)); data.append(contentsOf: "WAVEfmt ".utf8)
        append(UInt32(16)); append(UInt16(1)); append(UInt16(1)); append(UInt32(rate)); append(UInt32(rate * 2)); append(UInt16(2)); append(UInt16(16))
        data.append(contentsOf: "data".utf8); append(UInt32(size))
        for index in 0..<(rate * seconds) { append(Int16(sin(Double(index) * 2 * .pi * 440 / Double(rate)) * 6000)) }
        return data
    }

    /// 영상 보기 확인용 6초짜리 H.264·AAC 영상. 이미 있으면 건너뛰어요.
    private static func installVideo(in folder: URL) {
        let url = folder.appendingPathComponent("intro.mp4")
        guard FileManager.default.fileExists(atPath: folder.path), !FileManager.default.fileExists(atPath: url.path) else { return }
        Task.detached(priority: .utility) {
            do {
                try await writeVideo(to: url)
            } catch {
                print("샘플 영상을 만들지 못했어요: \(error)")
            }
        }
    }

    private static func writeVideo(to url: URL) async throws {
        let size = CGSize(width: 640, height: 360)
        let fps: Int32 = 30, seconds: Int32 = 6, sampleRate = 44100
        let temp = url.deletingLastPathComponent().appendingPathComponent(".clip-\(UUID().uuidString).mp4")
        defer { try? FileManager.default.removeItem(at: temp) }
        let writer = try AVAssetWriter(outputURL: temp, fileType: .mp4)
        let video = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: size.width, AVVideoHeightKey: size.height,
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: size.width, kCVPixelBufferHeightKey as String: size.height,
        ])
        // 무음 AAC 트랙. 오디오가 있어야 PiP·코덱 표시를 확인할 수 있어요.
        let audio = AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: sampleRate, AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 64000,
        ])
        writer.add(video)
        writer.add(audio)
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        writer.startSession(atSourceTime: .zero)

        // 두 트랙을 각자의 큐에서 준비될 때마다 채워요. 한 루프에서 번갈아 넣으면 서로 기다리다 멈출 수 있어요.
        await withTaskGroup(of: Void.self) { group in
            group.addTask {
                await feed(video, queue: "video") { frame in
                    guard frame < Int(fps * seconds), let buffer = makeFrame(frame, fps: Int(fps), seconds: Int(seconds), size: size, pool: adaptor.pixelBufferPool) else { return false }
                    return adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: fps))
                }
            }
            group.addTask {
                let chunk = 1024
                await feed(audio, queue: "audio") { index in
                    let start = index * chunk
                    guard start < sampleRate * Int(seconds), let sample = makeSilence(start: start, count: chunk, sampleRate: sampleRate) else { return false }
                    return audio.append(sample)
                }
            }
        }
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        try FileManager.default.moveItem(at: temp, to: url)
    }

    /// 입력이 준비될 때마다 next(순번)를 불러 채워요. false를 돌려주면 끝내요.
    private static func feed(_ input: AVAssetWriterInput, queue label: String, next: @escaping @Sendable (Int) -> Bool) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let queue = DispatchQueue(label: "samples.\(label)")
            nonisolated(unsafe) var index = 0
            nonisolated(unsafe) var finished = false
            input.requestMediaDataWhenReady(on: queue) {
                while input.isReadyForMoreMediaData, !finished {
                    if next(index) {
                        index += 1
                    } else {
                        finished = true
                        input.markAsFinished()
                        continuation.resume()
                    }
                }
            }
        }
    }

    private static func makeFrame(_ frame: Int, fps: Int, seconds: Int, size: CGSize, pool: CVPixelBufferPool?) -> CVPixelBuffer? {
        guard let pool else { return nil }
        var buffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
        guard let buffer else { return nil }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let context = CGContext(data: CVPixelBufferGetBaseAddress(buffer), width: Int(size.width), height: Int(size.height),
                                      bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return buffer }
        let colors: [UIColor] = [.systemTeal, .systemOrange, .systemIndigo]
        context.setFillColor(colors[(frame / (fps * 2)) % colors.count].cgColor)
        context.fill(CGRect(origin: .zero, size: size))
        let progress = CGFloat(frame) / CGFloat(fps * seconds)
        context.setFillColor(UIColor.white.cgColor)
        context.fill(CGRect(x: 40 + progress * (size.width - 160), y: size.height / 2 - 40, width: 80, height: 80))
        return buffer
    }

    private static func makeSilence(start: Int, count: Int, sampleRate: Int) -> CMSampleBuffer? {
        var asbd = AudioStreamBasicDescription(mSampleRate: Double(sampleRate), mFormatID: kAudioFormatLinearPCM,
                                               mFormatFlags: kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked,
                                               mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1,
                                               mBitsPerChannel: 16, mReserved: 0)
        var format: CMAudioFormatDescription?
        CMAudioFormatDescriptionCreate(allocator: nil, asbd: &asbd, layoutSize: 0, layout: nil, magicCookieSize: 0,
                                       magicCookie: nil, extensions: nil, formatDescriptionOut: &format)
        var block: CMBlockBuffer?
        CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: count * 2, blockAllocator: nil,
                                           customBlockSource: nil, offsetToData: 0, dataLength: count * 2,
                                           flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block)
        guard let format, let block else { return nil }
        CMBlockBufferFillDataBytes(with: 0, blockBuffer: block, offsetIntoDestination: 0, dataLength: count * 2)
        var sample: CMSampleBuffer?
        CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: block, formatDescription: format,
                                                             sampleCount: count,
                                                             presentationTimeStamp: CMTime(value: CMTimeValue(start), timescale: CMTimeScale(sampleRate)),
                                                             packetDescriptions: nil, sampleBufferOut: &sample)
        return sample
    }
}
#endif
