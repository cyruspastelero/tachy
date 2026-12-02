import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Sandboxed with no other entitlement: it reads one frame from stdin and answers on stdout.
@main
nonisolated enum ClipboardTextHelper {
    static func main() async {
        guard CommandLine.arguments.count == 1, let request = try? readRequest() else { exit(2) }
        do {
            let response: Data
            switch request.mode {
            case .image, .pdf:
                let text = try await ClipboardTextExtractor.extract(
                    request.payload, isPDF: request.mode == .pdf)
                response = ClipboardHelperFrame.response(text: text)
            case .thumbnail:
                guard let png = thumbnail(of: request.payload, edge: request.edge) else { exit(1) }
                response = try ClipboardHelperFrame.response(thumbnail: png)
            }
            try FileHandle.standardOutput.write(contentsOf: response)
        } catch {
            exit(1)
        }
    }

    /// Exactly one frame and then the end of input, so trailing bytes are refused too.
    private static func readRequest() throws -> ClipboardHelperFrame.Request {
        let input = FileHandle.standardInput
        let header = try ClipboardHelperFrame.requestHeader(
            PipeFraming.readExactly(ClipboardHelperFrame.requestHeaderBytes, from: input))
        let payload = try PipeFraming.readExactly(header.length, from: input)
        guard try input.read(upToCount: 1)?.isEmpty ?? true else {
            throw ClipboardHelperFrame.Failure.malformed
        }
        return try ClipboardHelperFrame.request(header, payload: payload)
    }

    /// The full-size decode's memory leaves with this process; the app writes the copy.
    private static func thumbnail(of image: Data, edge: Int) -> Data? {
        guard let source = CGImageSourceCreateWithData(image as CFData, nil),
            let decoded = CGImageSourceCreateThumbnailAtIndex(
                source, 0,
                [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: edge
                ] as CFDictionary)
        else { return nil }
        let data = NSMutableData()
        guard
            let destination = CGImageDestinationCreateWithData(
                data, UTType.png.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(destination, decoded, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }
}
