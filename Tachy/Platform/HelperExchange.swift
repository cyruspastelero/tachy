import Foundation

/// One request down a bundled helper's stdin and one bounded answer up its stdout.
nonisolated enum HelperExchange {
    enum Failure: Error { case io, outputLimit, exitStatus }

    struct Pipes: Sendable {
        let input = Pipe()
        let output = Pipe()
    }

    private static let readSize = 64 * 1024

    /// Pipes are the helper's only way in or out: no environment, and stderr goes nowhere.
    static func prepare(_ process: Process, executable: URL) -> Pipes {
        let pipes = Pipes()
        process.executableURL = executable
        process.arguments = []
        process.environment = [:]
        process.standardInput = pipes.input
        process.standardOutput = pipes.output
        process.standardError = FileHandle.nullDevice
        return pipes
    }

    /// Blocking throughout, and every exit reaps the helper; `maximum` bounds what is buffered.
    static func exchange(
        _ process: Process, awaiting exit: ProcessExit, through pipes: Pipes, sending request: Data,
        maximum: Int
    ) -> Result<Data, Failure> {
        let writer = pipes.input.fileHandleForWriting
        let reader = pipes.output.fileHandleForReading
        var writerOpen = true
        defer {
            terminate(process)
            exit.wait()
            if writerOpen { try? writer.close() }
            try? reader.close()
        }
        // A helper that dies mid-request must cost an error here, not a SIGPIPE to the app.
        guard fcntl(writer.fileDescriptor, F_SETNOSIGPIPE, 1) == 0 else { return .failure(.io) }
        var data = Data()
        do {
            try writer.write(contentsOf: request)
            writerOpen = false
            try writer.close()
            while let chunk = try reader.read(upToCount: readSize), !chunk.isEmpty {
                data.append(chunk)
                if data.count > maximum { return .failure(.outputLimit) }
            }
        } catch {
            return .failure(.io)
        }
        exit.wait()
        guard process.terminationStatus == 0 else { return .failure(.exitStatus) }
        return .success(data)
    }

    /// The file's bytes up to `maximum`; nil when it is gone, not a regular file, empty or too big.
    static func contents(of url: URL, maximum: Int) throws -> Data? {
        let descriptor = open(url.path, O_RDONLY | O_NONBLOCK | O_CLOEXEC)
        guard descriptor >= 0 else {
            if errno == ENOENT || errno == ENOTDIR { return nil }
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        var status = stat()
        guard fstat(descriptor, &status) == 0 else { throw POSIXError(.EIO) }
        guard status.st_mode & S_IFMT == S_IFREG, (1...Int64(maximum)).contains(status.st_size) else {
            return nil
        }
        // A file still growing past the cap is refused by its bytes, not just its earlier size.
        let data = try handle.read(upToCount: maximum + 1) ?? Data()
        return data.count <= maximum ? data : nil
    }

    /// `terminate()` traps on a process that never launched, so the state has to be asked first.
    static func terminate(_ process: Process) {
        if process.isRunning { process.terminate() }
    }
}
