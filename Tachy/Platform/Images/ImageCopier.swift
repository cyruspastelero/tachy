import Foundation

/// A bundled helper that downscales an image handed to it as bytes, so it never needs a path.
struct ImageCopier: Sendable {
    let executable: URL
    let maximumInputBytes: Int
    let maximumOutputBytes: Int
    /// Nil refuses the image: the frame the helper expects for these bytes at this edge.
    let request: @Sendable (_ image: Data, _ edge: Int) -> Data?
    /// Nil refuses the answer: the copy's bytes out of the helper's whole output.
    let copy: @Sendable (_ output: Data) -> Data?
}
