import Foundation

/// The sandboxed clipboard helper opens no path, so a file goes in and its answer comes out as bytes.
nonisolated enum ClipboardHelperFrame {
    enum Mode: UInt8, Sendable {
        case image = 1, pdf = 2, thumbnail = 3
    }

    enum Failure: Error, Equatable {
        case inputTooLarge, outputTooLarge, malformed
    }

    struct Header: Equatable, Sendable {
        let mode: Mode
        let edge: Int
        let length: Int
    }

    struct Request: Equatable, Sendable {
        let mode: Mode
        let edge: Int
        let payload: Data
    }

    static let requestHeaderBytes = 9
    static let responseHeaderBytes = 4
    static let maximumTextBytes = 32_000
    static let maximumThumbnailBytes = 8 * 1024 * 1024
    /// The largest `ImageDerivative` edge: past it the app shows the original.
    static let maximumEdge = 1080
    static let pngSignature = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])

    static func maximumInputBytes(for mode: Mode) -> Int {
        mode == .pdf ? ClipboardPayloadPolicy.maxPDFBytes : ClipboardPayloadPolicy.maxImageBytes
    }

    static func maximumResponseBytes(for mode: Mode) -> Int {
        responseHeaderBytes + (mode == .thumbnail ? maximumThumbnailBytes : maximumTextBytes)
    }

    // MARK: - Requests

    static func request(_ mode: Mode, edge: Int = 0, payload: Data) throws -> Data {
        guard payload.count <= maximumInputBytes(for: mode) else { throw Failure.inputTooLarge }
        guard !payload.isEmpty, isValid(edge: edge, for: mode) else { throw Failure.malformed }
        return Data([mode.rawValue]) + littleEndian(UInt32(edge)) + littleEndian(UInt32(payload.count))
            + payload
    }

    /// Checked before the body is read, so an announced size alone can make the reader allocate nothing.
    static func requestHeader(_ bytes: Data) throws -> Header {
        guard bytes.count == requestHeaderBytes, let mode = Mode(rawValue: bytes[bytes.startIndex]) else {
            throw Failure.malformed
        }
        let edge = Int(uint32(in: bytes, at: 1))
        let length = Int(uint32(in: bytes, at: 5))
        guard length <= maximumInputBytes(for: mode) else { throw Failure.inputTooLarge }
        guard length > 0, isValid(edge: edge, for: mode) else { throw Failure.malformed }
        return Header(mode: mode, edge: edge, length: length)
    }

    static func request(_ header: Header, payload: Data) throws -> Request {
        guard payload.count == header.length else { throw Failure.malformed }
        return Request(mode: header.mode, edge: header.edge, payload: payload)
    }

    static func decodeRequest(_ data: Data) throws -> Request {
        guard data.count >= requestHeaderBytes else { throw Failure.malformed }
        let header = try requestHeader(data.prefix(requestHeaderBytes))
        return try request(header, payload: Data(data.dropFirst(requestHeaderBytes)))
    }

    // MARK: - Responses

    static func response(text: String) -> Data {
        let bytes = Data(bounded(text).utf8)
        return littleEndian(UInt32(bytes.count)) + bytes
    }

    static func response(thumbnail png: Data) throws -> Data {
        guard png.count <= maximumThumbnailBytes else { throw Failure.outputTooLarge }
        guard png.starts(with: pngSignature) else { throw Failure.malformed }
        return littleEndian(UInt32(png.count)) + png
    }

    static func responseLength(_ bytes: Data, for mode: Mode) throws -> Int {
        guard bytes.count == responseHeaderBytes else { throw Failure.malformed }
        let length = Int(uint32(in: bytes, at: 0))
        guard length <= maximumResponseBytes(for: mode) - responseHeaderBytes else {
            throw Failure.outputTooLarge
        }
        return length
    }

    static func text(fromResponse data: Data) throws -> String {
        guard let text = String(data: try body(of: data, for: .image), encoding: .utf8) else {
            throw Failure.malformed
        }
        return text
    }

    static func thumbnail(fromResponse data: Data) throws -> Data {
        let png = try body(of: data, for: .thumbnail)
        guard png.starts(with: pngSignature) else { throw Failure.malformed }
        return png
    }

    // MARK: - Bytes

    private static func body(of data: Data, for mode: Mode) throws -> Data {
        guard data.count >= responseHeaderBytes else { throw Failure.malformed }
        let length = try responseLength(data.prefix(responseHeaderBytes), for: mode)
        guard data.count == responseHeaderBytes + length else { throw Failure.malformed }
        return Data(data.dropFirst(responseHeaderBytes))
    }

    private static func isValid(edge: Int, for mode: Mode) -> Bool {
        mode == .thumbnail ? (1...maximumEdge).contains(edge) : edge == 0
    }

    /// Cut on a character boundary, so a truncated answer is still valid UTF-8.
    private static func bounded(_ text: String) -> String {
        var prefix = text.utf8.prefix(maximumTextBytes)
        while !prefix.isEmpty, String(bytes: prefix, encoding: .utf8) == nil {
            prefix = prefix.dropLast()
        }
        return String(bytes: prefix, encoding: .utf8) ?? ""
    }

    private static func littleEndian(_ value: UInt32) -> Data {
        withUnsafeBytes(of: value.littleEndian) { Data($0) }
    }

    private static func uint32(in bytes: Data, at offset: Int) -> UInt32 {
        (0..<4).reduce(UInt32(0)) { value, index in
            value | UInt32(bytes[bytes.startIndex + offset + index]) << (index * 8)
        }
    }
}
