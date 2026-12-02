import Foundation

/// Size limits on what another app's copy can make Tachy parse or keep.
enum ClipboardPayloadPolicy {
    static let maxImageBytes = 25 * 1024 * 1024
    static let maxPDFBytes = 32_000_000
    static let maxImagePixels = 40_000_000
    static let maxRichTextBytes = 2 * 1024 * 1024
    static let imageHistoryBudget: Int64 = 500 * 1024 * 1024

    struct StoredImage: Equatable, Sendable {
        let id: UUID
        let byteCount: Int64
        let isPinned: Bool
    }

    /// Checked against the header's size, so a decompression bomb is refused before any decode.
    static func acceptsImage(byteCount: Int, pixelWidth: Int?, pixelHeight: Int?) -> Bool {
        guard byteCount <= maxImageBytes, let pixelWidth, let pixelHeight,
            pixelWidth > 0, pixelHeight > 0
        else { return false }
        let (pixels, overflow) = pixelWidth.multipliedReportingOverflow(by: pixelHeight)
        return !overflow && pixels <= maxImagePixels
    }

    static func acceptsRichText(byteCount: Int) -> Bool {
        byteCount <= maxRichTextBytes
    }

    /// Oldest first, skipping pins, until the rest fits; a pin is a deliberate keep.
    static func evictions(newestFirst images: [StoredImage], budget: Int64) -> [UUID] {
        var total = images.reduce(Int64(0)) { $0 + $1.byteCount }
        var evicted: [UUID] = []
        for image in images.reversed() where total > budget && !image.isPinned {
            total -= image.byteCount
            evicted.append(image.id)
        }
        return evicted
    }
}
