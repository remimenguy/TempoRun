import Foundation
import Synchronization
import Testing
@testable import TempoRunKit

@Suite("Retry")
struct RetryTests {
    private func run(failures: Int, error: any Error = URLError(.badServerResponse)) async throws -> Int {
        let calls = Mutex(0)
        return try await withRetry(delays: [.zero, .zero]) {
            let call = calls.withLock { $0 += 1; return $0 }
            if call <= failures { throw error }
            return call
        }
    }

    @Test("Recovers from brief failures")
    func recovers() async throws {
        #expect(try await run(failures: 0) == 1)
        #expect(try await run(failures: 2) == 3)
    }

    @Test("Reports the error when every attempt fails")
    func givesUp() async {
        await #expect(throws: URLError.self) { try await run(failures: 3) }
    }

    @Test("Never retries a cancelled request")
    func cancelled() async {
        let calls = Mutex(0)
        await #expect(throws: CancellationError.self) {
            try await withRetry(delays: [.zero, .zero]) {
                calls.withLock { $0 += 1 }
                throw CancellationError()
            }
        }
        #expect(calls.withLock { $0 } == 1)
    }
}
