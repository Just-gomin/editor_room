#!/usr/bin/env swift
// design/tokens.json → EditoRoom/Resources/Assets.xcassets/AppIcon.appiconset/*.png
//
// 사용법 (저장소 루트에서):
//   swift tool/gen_app_icon.swift
//
// 앱 아이콘 'D · 열린 문'(https://claude.ai/artifact/CMx4xK16xCF424pRQyc4hV)을 그려요.
// 회갈색 벽에 아치형 문이 바깥으로 열려 있고, 안쪽은 흰 방이에요.
// 도형은 100×100 격자로 정의하고 1024px로 키워 그려요. 모서리는 iOS가 잘라요.
// 색은 tokens.json에서 읽으니, 토큰을 바꾸면 다시 실행해요.
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let tokensPath = "design/tokens.json"
let outputDir = "EditoRoom/Resources/Assets.xcassets/AppIcon.appiconset"
let size = 1024

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("gen_app_icon: \(message)\n".utf8))
    exit(1)
}

// MARK: - 토큰

struct Tokens: Decodable {
    struct ColorGroup: Decodable {
        struct Token: Decodable {
            let name: String
            let value: [String: String]
        }

        let tokens: [Token]
    }

    let color: ColorGroup
}

guard let data = FileManager.default.contents(atPath: tokensPath),
      let tokens = try? JSONDecoder().decode(Tokens.self, from: data)
else { fail("\(tokensPath)를 읽지 못했어요. 저장소 루트에서 실행해요.") }

func token(_ name: String, _ theme: String) -> String {
    guard let value = tokens.color.tokens.first(where: { $0.name == name })?.value[theme] else {
        fail("토큰 \(name)(\(theme))이 없어요.")
    }
    return value
}

func cgColor(_ hex: String) -> CGColor {
    let h = hex.replacingOccurrences(of: "#", with: "")
    guard h.count == 6, let v = UInt32(h, radix: 16) else { fail("색 \(hex)를 읽지 못했어요.") }
    return CGColor(
        srgbRed: CGFloat((v >> 16) & 0xFF) / 255,
        green: CGFloat((v >> 8) & 0xFF) / 255,
        blue: CGFloat(v & 0xFF) / 255,
        alpha: 1
    )
}

// MARK: - 팔레트

struct Palette {
    let wall, floor, room, leaf, knob: String
}

let light = Palette(
    wall: token("primary", "light"),
    floor: token("primary-strong", "light"),
    room: token("bg-surface", "light"),
    leaf: token("wood", "light"),
    knob: token("wood-soft", "light")
)
let dark = Palette(
    wall: token("bg-surface", "dark"),
    floor: token("border", "dark"),
    room: token("ink", "dark"),
    leaf: token("wood", "dark"),
    knob: token("wood-soft", "dark")
)
// iOS 18 '색조' 아이콘: 흑백 명도만 쓰고 색은 시스템이 입혀요.
let tinted = Palette(wall: "#000000", floor: "#404040", room: "#FFFFFF", leaf: "#A0A0A0", knob: "#404040")

// MARK: - 도형 (100×100 격자, y는 아래로)

/// 중심 (cx, cy), 반지름 (rx, ry)인 타원의 윗부분 반쪽: 왼쪽 끝 → 꼭대기 → 오른쪽 끝
func upperHalfEllipse(_ path: CGMutablePath, cx: CGFloat, cy: CGFloat, rx: CGFloat, ry: CGFloat) {
    let steps = 96
    for i in 0 ... steps {
        let t = CGFloat.pi + CGFloat.pi * CGFloat(i) / CGFloat(steps)
        path.addLine(to: CGPoint(x: cx + rx * cos(t), y: cy + ry * sin(t)))
    }
}

func draw(_ palette: Palette, in ctx: CGContext) {
    let scale = CGFloat(size) / 100
    // y를 아래로 향하게 뒤집고 100 격자로 맞춰요.
    ctx.translateBy(x: 0, y: CGFloat(size))
    ctx.scaleBy(x: scale, y: -scale)

    // 벽
    ctx.setFillColor(cgColor(palette.wall))
    ctx.fill(CGRect(x: 0, y: 0, width: 100, height: 100))

    // 바닥선
    ctx.setFillColor(cgColor(palette.floor))
    ctx.addPath(CGPath(roundedRect: CGRect(x: 18, y: 80, width: 64, height: 4), cornerWidth: 2, cornerHeight: 2, transform: nil))
    ctx.fillPath()

    // 아치형 문틀 안쪽(흰 방)
    let opening = CGMutablePath()
    opening.move(to: CGPoint(x: 26, y: 82))
    opening.addLine(to: CGPoint(x: 26, y: 36))
    upperHalfEllipse(opening, cx: 44, cy: 36, rx: 18, ry: 18)
    opening.addLine(to: CGPoint(x: 62, y: 82))
    opening.closeSubpath()
    ctx.setFillColor(cgColor(palette.room))
    ctx.addPath(opening)
    ctx.fillPath()

    // 바깥으로 열린 아치형 문짝(오른쪽 경첩)
    let leaf = CGMutablePath()
    leaf.move(to: CGPoint(x: 62, y: 82))
    leaf.addLine(to: CGPoint(x: 62, y: 36))
    upperHalfEllipse(leaf, cx: 68, cy: 36, rx: 6, ry: 18)
    leaf.addLine(to: CGPoint(x: 74, y: 86))
    leaf.closeSubpath()
    ctx.setFillColor(cgColor(palette.leaf))
    ctx.addPath(leaf)
    ctx.fillPath()

    // 손잡이
    ctx.setFillColor(cgColor(palette.knob))
    ctx.fillEllipse(in: CGRect(x: 69, y: 58, width: 4, height: 4))
}

// MARK: - PNG

func write(_ palette: Palette, to name: String) {
    guard let ctx = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    ) else { fail("그림판을 만들지 못했어요.") }
    draw(palette, in: ctx)
    guard let image = ctx.makeImage() else { fail("이미지를 만들지 못했어요.") }

    let url = URL(fileURLWithPath: "\(outputDir)/\(name)")
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fail("\(url.path)에 쓸 수 없어요.")
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fail("\(url.path)를 저장하지 못했어요.") }
    print("만들었어요: \(url.path)")
}

try? FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)
write(light, to: "AppIcon.png")
write(dark, to: "AppIcon-Dark.png")
write(tinted, to: "AppIcon-Tinted.png")
