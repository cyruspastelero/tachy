// Standalone test for the bytes the clipboard helper speaks, compiling the real frame and limits.
import Foundation

@main
@MainActor
struct ClipboardHelperFrameTests {
    typealias Frame = ClipboardHelperFrame

    static var failures = 0
    static var passes = 0

    static func main() {
        requestsRoundTrip()
        oversizeInputIsRefused()
        emptyInputIsRefused()
        thumbnailEdgeIsBounded()
        malformedRequestsAreRejected()
        textIsTruncatedOnACharacterBoundary()
        oversizeOutputIsRefused()
        malformedResponsesAreRejected()
        thumbnailsMustBePNG()

        print("\(passes)/\(passes + failures) passed")
        if failures > 0 { exit(1) }
    }

    // MARK: - Requests

    static func requestsRoundTrip() {
        let payload = Data("%PDF-1.7 body".utf8)
        let request = try? Frame.decodeRequest(Frame.request(.pdf, payload: payload))
        expect(request?.mode == .pdf && request?.payload == payload, "a PDF request round-trips")
        let thumbnail = try? Frame.decodeRequest(Frame.request(.thumbnail, edge: 256, payload: payload))
        expect(thumbnail?.mode == .thumbnail && thumbnail?.edge == 256, "a thumbnail keeps its edge")
        let image = try? Frame.decodeRequest(Frame.request(.image, payload: payload))
        expect(image?.mode == .image && image?.edge == 0, "an image request has no edge")
    }

    static func oversizeInputIsRefused() {
        let image = Data(count: ClipboardPayloadPolicy.maxImageBytes + 1)
        expect(failure { try Frame.request(.image, payload: image) } == .inputTooLarge, "an oversize image is refused")
        expect(
            failure { try Frame.request(.thumbnail, edge: 256, payload: image) } == .inputTooLarge,
            "an oversize thumbnail source is refused")
        let pdf = Data(count: ClipboardPayloadPolicy.maxPDFBytes + 1)
        expect(failure { try Frame.request(.pdf, payload: pdf) } == .inputTooLarge, "an oversize PDF is refused")
        expect(
            (try? Frame.request(.pdf, payload: Data(count: ClipboardPayloadPolicy.maxPDFBytes))) != nil,
            "a PDF at the cap is sent")
        var header = header(mode: 1, edge: 0, length: UInt32(ClipboardPayloadPolicy.maxImageBytes + 1))
        expect(
            failure { try Frame.requestHeader(header) } == .inputTooLarge,
            "a header announcing an oversize image is refused before its body is read")
        header = self.header(mode: 2, edge: 0, length: UInt32.max)
        expect(failure { try Frame.requestHeader(header) } == .inputTooLarge, "a 4 GB announcement is refused")
    }

    static func emptyInputIsRefused() {
        expect(failure { try Frame.request(.image, payload: Data()) } == .malformed, "an empty input is refused")
        expect(
            failure { try Frame.requestHeader(header(mode: 1, edge: 0, length: 0)) } == .malformed,
            "a header announcing no body is rejected")
    }

    static func thumbnailEdgeIsBounded() {
        let payload = Data([1, 2, 3])
        for edge in [0, -1, Frame.maximumEdge + 1, Int(UInt32.max) + 1] {
            expect(
                failure { try Frame.request(.thumbnail, edge: edge, payload: payload) } == .malformed,
                "a thumbnail edge of \(edge) is refused")
        }
        expect(
            (try? Frame.request(.thumbnail, edge: Frame.maximumEdge, payload: payload)) != nil,
            "the largest copy edge is allowed")
        expect(
            failure { try Frame.request(.image, edge: 256, payload: payload) } == .malformed,
            "text modes take no edge")
        expect(
            failure { try Frame.requestHeader(header(mode: 3, edge: 100_000, length: 3)) } == .malformed,
            "a header with an unbounded edge is rejected")
    }

    static func malformedRequestsAreRejected() {
        let valid = (try? Frame.request(.image, payload: Data([9, 9, 9]))) ?? Data()
        expect(failure { try Frame.decodeRequest(Data()) } == .malformed, "an empty stream is rejected")
        expect(
            failure { try Frame.decodeRequest(valid.prefix(Frame.requestHeaderBytes - 1)) } == .malformed,
            "a short header is rejected")
        expect(failure { try Frame.decodeRequest(valid.dropLast()) } == .malformed, "a short body is rejected")
        expect(failure { try Frame.decodeRequest(valid + [0]) } == .malformed, "trailing bytes are rejected")
        for mode: UInt8 in [0, 4, 255] {
            expect(
                failure { try Frame.requestHeader(header(mode: mode, edge: 0, length: 3)) } == .malformed,
                "mode \(mode) is rejected")
        }
        expect(
            failure { try Frame.decodeRequest((Data([7]) + valid).dropFirst()) } == nil,
            "a frame sliced from a larger buffer still decodes")
    }

    // MARK: - Responses

    static func textIsTruncatedOnACharacterBoundary() {
        let short = Frame.response(text: "receipt 7391")
        expect(
            (try? Frame.text(fromResponse: short)) == "receipt 7391", "a text response round-trips")
        let long = String(repeating: "é", count: Frame.maximumTextBytes)
        let bounded = (try? Frame.text(fromResponse: Frame.response(text: long))) ?? ""
        expect(
            bounded.utf8.count <= Frame.maximumTextBytes && bounded.utf8.count >= Frame.maximumTextBytes - 4,
            "long text is truncated to the cap")
        expect(bounded.allSatisfy { $0 == "é" }, "truncation never splits a character")
        expect((try? Frame.text(fromResponse: Frame.response(text: ""))) == "", "no text is an empty answer")
    }

    static func oversizeOutputIsRefused() {
        let text = responseHeader(UInt32(Frame.maximumTextBytes + 1))
        expect(
            failure { try Frame.responseLength(text, for: .image) } == .outputTooLarge,
            "a text answer over 32 KB is refused from its header")
        let png = responseHeader(UInt32(Frame.maximumThumbnailBytes + 1))
        expect(
            failure { try Frame.responseLength(png, for: .thumbnail) } == .outputTooLarge,
            "an oversize thumbnail is refused from its header")
        expect(
            failure { try Frame.response(thumbnail: Frame.pngSignature + Data(count: Frame.maximumThumbnailBytes)) }
                == .outputTooLarge,
            "the helper will not send an oversize thumbnail")
        expect(
            Frame.maximumResponseBytes(for: .pdf) == Frame.responseHeaderBytes + Frame.maximumTextBytes,
            "the parent buffers at most one header and the text cap")
    }

    static func malformedResponsesAreRejected() {
        let valid = Frame.response(text: "hello")
        expect(failure { try Frame.text(fromResponse: Data()) } == .malformed, "an empty answer is rejected")
        expect(failure { try Frame.text(fromResponse: valid.prefix(3)) } == .malformed, "a short header is rejected")
        expect(failure { try Frame.text(fromResponse: valid.dropLast()) } == .malformed, "a short body is rejected")
        expect(failure { try Frame.text(fromResponse: valid + [0]) } == .malformed, "trailing bytes are rejected")
        let invalid = responseHeader(2) + Data([0xC3, 0x28])
        expect(failure { try Frame.text(fromResponse: invalid) } == .malformed, "invalid UTF-8 is rejected")
    }

    static func thumbnailsMustBePNG() {
        let png = Frame.pngSignature + Data([1, 2, 3])
        expect(
            (try? Frame.thumbnail(fromResponse: Frame.response(thumbnail: png))) == png,
            "a PNG thumbnail round-trips")
        expect(
            failure { try Frame.response(thumbnail: Data("GIF89a".utf8)) } == .malformed,
            "the helper sends only PNG")
        let gif = responseHeader(6) + Data("GIF89a".utf8)
        expect(failure { try Frame.thumbnail(fromResponse: gif) } == .malformed, "a non-PNG answer is rejected")
        expect(
            failure { try Frame.thumbnail(fromResponse: responseHeader(0)) } == .malformed,
            "an empty thumbnail is rejected")
    }

    // MARK: - Fixtures

    static func header(mode: UInt8, edge: UInt32, length: UInt32) -> Data {
        Data([mode]) + littleEndian(edge) + littleEndian(length)
    }

    static func responseHeader(_ length: UInt32) -> Data {
        littleEndian(length)
    }

    static func littleEndian(_ value: UInt32) -> Data {
        withUnsafeBytes(of: value.littleEndian) { Data($0) }
    }

    /// The frame error a call threw, or nil when it succeeded.
    static func failure(_ body: () throws -> Any) -> Frame.Failure? {
        do {
            _ = try body()
            return nil
        } catch let error as Frame.Failure {
            return error
        } catch {
            return .malformed
        }
    }

    static func expect(_ condition: Bool, _ label: String) {
        if condition {
            passes += 1
        } else {
            print("FAIL: \(label)")
            failures += 1
        }
    }
}
