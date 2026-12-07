import Foundation

public enum TextEncoding: String, Codable, Hashable, Sendable {
    case utf8, utf8BOM, utf16LE, utf16BE, eucKR, latin1

    public var label: String {
        switch self {
        case .utf8: "UTF-8"
        case .utf8BOM: "UTF-8 BOM"
        case .utf16LE: "UTF-16 LE"
        case .utf16BE: "UTF-16 BE"
        case .eucKR: "EUC-KR"
        case .latin1: "ISO-8859-1"
        }
    }

    var stringEncoding: String.Encoding {
        switch self {
        case .utf8, .utf8BOM: .utf8
        case .utf16LE: .utf16LittleEndian
        case .utf16BE: .utf16BigEndian
        case .eucKR: String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.dosKorean.rawValue)))
        case .latin1: .isoLatin1
        }
    }

    var bom: [UInt8] {
        switch self {
        case .utf8BOM: [0xEF, 0xBB, 0xBF]
        case .utf16LE: [0xFF, 0xFE]
        case .utf16BE: [0xFE, 0xFF]
        default: []
        }
    }
}

public enum LineEnding: String, Codable, Hashable, Sendable {
    case lf, crlf, cr

    public var label: String {
        switch self {
        case .lf: "LF"
        case .crlf: "CRLF"
        case .cr: "CR"
        }
    }

    public var characters: String {
        switch self {
        case .lf: "\n"
        case .crlf: "\r\n"
        case .cr: "\r"
        }
    }
}

/// 읽은 텍스트. 줄바꿈은 편집하기 쉽게 모두 \n으로 바꿔 두고, 저장할 때 원래대로 돌려요.
public struct DecodedText: Equatable, Sendable {
    public var text: String
    public var encoding: TextEncoding
    public var lineEnding: LineEnding

    public init(text: String, encoding: TextEncoding, lineEnding: LineEnding) {
        self.text = text
        self.encoding = encoding
        self.lineEnding = lineEnding
    }
}

public enum TextCodecError: Error, Equatable {
    case binary
    case undecodable
    case unencodable(TextEncoding)
}

public enum TextCodec {
    public static func decode(_ data: Data) throws -> DecodedText {
        let bytes = [UInt8](data.prefix(4))
        let encoding: TextEncoding
        var body = data
        if bytes.starts(with: TextEncoding.utf8BOM.bom) {
            encoding = .utf8BOM
            body = data.dropFirst(3)
        } else if bytes.starts(with: TextEncoding.utf16LE.bom) {
            encoding = .utf16LE
            body = data.dropFirst(2)
        } else if bytes.starts(with: TextEncoding.utf16BE.bom) {
            encoding = .utf16BE
            body = data.dropFirst(2)
        } else if looksBinary(data) {
            throw TextCodecError.binary
        } else if String(data: data, encoding: .utf8) != nil {
            encoding = .utf8
        } else if String(data: data, encoding: TextEncoding.eucKR.stringEncoding) != nil {
            encoding = .eucKR
        } else {
            encoding = .latin1
        }
        guard let raw = String(data: Data(body), encoding: encoding.stringEncoding) else {
            throw TextCodecError.undecodable
        }
        let lineEnding = detectLineEnding(raw)
        return DecodedText(text: normalize(raw), encoding: encoding, lineEnding: lineEnding)
    }

    public static func encode(_ text: String, encoding: TextEncoding, lineEnding: LineEnding) throws -> Data {
        let restored = lineEnding == .lf ? text : text.replacingOccurrences(of: "\n", with: lineEnding.characters)
        guard let body = restored.data(using: encoding.stringEncoding, allowLossyConversion: false) else {
            throw TextCodecError.unencodable(encoding)
        }
        return Data(encoding.bom) + body
    }

    /// 가장 먼저 나오는 줄바꿈을 따라요. 줄바꿈이 없으면 LF.
    public static func detectLineEnding(_ text: String) -> LineEnding {
        let scalars = text.unicodeScalars
        var index = scalars.startIndex
        while index < scalars.endIndex {
            let scalar = scalars[index]
            if scalar == "\r" {
                let next = scalars.index(after: index)
                return next < scalars.endIndex && scalars[next] == "\n" ? .crlf : .cr
            }
            if scalar == "\n" { return .lf }
            index = scalars.index(after: index)
        }
        return .lf
    }

    public static func normalize(_ text: String) -> String {
        // "\r\n"은 Swift에서 글자(Character) 하나라서 String.contains("\r")로는 못 찾을 수 있어요.
        // 툴체인에 따라 결과가 달라지지 않게 유니코드 스칼라 단위로 봐요.
        let scalars = text.unicodeScalars
        guard scalars.contains("\r") else { return text }
        var result = String.UnicodeScalarView()
        var index = scalars.startIndex
        while index < scalars.endIndex {
            let scalar = scalars[index]
            index = scalars.index(after: index)
            if scalar == "\r" {
                result.append("\n")
                if index < scalars.endIndex, scalars[index] == "\n" { index = scalars.index(after: index) }
            } else {
                result.append(scalar)
            }
        }
        return String(result)
    }

    /// 앞 8KB에 NUL 바이트가 있으면 바이너리로 봐요.
    public static func looksBinary(_ data: Data) -> Bool {
        data.prefix(8192).contains(0)
    }
}
