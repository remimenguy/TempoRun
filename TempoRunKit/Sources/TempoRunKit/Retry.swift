/// Runs a request again after a short wait when it fails.
///
/// Apple Music sometimes answers a burst of requests with plain text instead of data.
/// The same request works a moment later.
/// - Parameter delays: The wait before each new attempt.
public func withRetry<Value: Sendable>(
    delays: [Duration] = [.seconds(1), .seconds(3)],
    _ request: @Sendable () async throws -> Value
) async throws -> Value {
    for delay in delays {
        do {
            return try await request()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            try await Task.sleep(for: delay)
        }
    }
    return try await request()
}
