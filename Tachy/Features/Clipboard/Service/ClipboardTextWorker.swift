import Foundation

/// Runs one `ClipboardTextHelper` per item, so Vision's allocations leave with the child process.
nonisolated enum ClipboardTextWorker {
    enum Failure: Error { case recognition, outputLimit }

    /// The read loop and the exit wait block, so they stay off the cooperative pool.
    private static let queue = DispatchQueue(
        label: "com.tachy.clipboard-text", qos: .background, attributes: .concurrent)
    static let executable = Bundle.main.bundleURL.appendingPathComponent(
        "Contents/Helpers/ClipboardTextHelper")

    /// The helper's thumbnail mode, for `ImageThumbnail`: bytes in, one bounded PNG out.
    static let imageCopier = ImageCopier(
        executable: executable,
        maximumInputBytes: ClipboardHelperFrame.maximumInputBytes(for: .thumbnail),
        maximumOutputBytes: ClipboardHelperFrame.maximumResponseBytes(for: .thumbnail),
        request: { image, edge in try? ClipboardHelperFrame.request(.thumbnail, edge: edge, payload: image) },
        copy: { output in try? ClipboardHelperFrame.thumbnail(fromResponse: output) })

    static func extract(_ item: ClipboardItem) async throws -> String {
        guard let path = item.imagePath ?? item.filePath else { return "" }
        let kind = item.kind == .image ? ClipboardFileKind.image : ClipboardFileKind.of(path: path)
        guard kind == .image || kind == .pdf else { return "" }
        return try await extract(at: URL(fileURLWithPath: path), isPDF: kind == .pdf, executable: executable)
    }

    /// The app reads the file, so the sandboxed helper never needs to open a path.
    static func extract(
        at url: URL, isPDF: Bool, executable: URL, timeout: Duration = .seconds(60)
    ) async throws -> String {
        try Task.checkCancellation()
        let mode: ClipboardHelperFrame.Mode = isPDF ? .pdf : .image
        let limit = ClipboardHelperFrame.maximumInputBytes(for: mode)
        // A deleted, empty or oversize file is final, while an unreadable one may be allowed later.
        guard let input = try await blocking({ try HelperExchange.contents(of: url, maximum: limit) }),
            let request = try? ClipboardHelperFrame.request(mode, payload: input)
        else { return "" }
        let output = try await exchange(
            request, maximum: ClipboardHelperFrame.maximumResponseBytes(for: mode),
            executable: executable, timeout: timeout)
        guard let text = try? ClipboardHelperFrame.text(fromResponse: output) else {
            throw Failure.recognition
        }
        return text
    }

    private static func exchange(
        _ request: Data, maximum: Int, executable: URL, timeout: Duration
    ) async throws -> Data {
        let process = Process()
        let pipes = HelperExchange.prepare(process, executable: executable)
        process.qualityOfService = .background
        guard let exit = try? process.runObservingExit() else { throw Failure.recognition }
        // Cancellation can land between the caller's check and the launch, which nothing else catches.
        if Task.isCancelled { HelperExchange.terminate(process) }
        let deadline = Task.detached(priority: .background) {
            do { try await Task.sleep(for: timeout) } catch { return }
            HelperExchange.terminate(process)
        }
        let result = await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                queue.async {
                    continuation.resume(
                        returning: HelperExchange.exchange(
                            process, awaiting: exit, through: pipes, sending: request, maximum: maximum))
                }
            }
        } onCancel: {
            HelperExchange.terminate(process)
        }
        deadline.cancel()
        try Task.checkCancellation()
        switch result {
        case .success(let output): return output
        case .failure(.outputLimit): throw Failure.outputLimit
        case .failure: throw Failure.recognition
        }
    }

    private static func blocking<Value: Sendable>(
        _ work: @escaping @Sendable () throws -> Value
    ) async throws -> Value {
        try await withCheckedThrowingContinuation { continuation in
            queue.async { continuation.resume(with: Result(catching: work)) }
        }
    }
}
