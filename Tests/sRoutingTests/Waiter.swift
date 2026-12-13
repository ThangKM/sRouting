//
//  Waiter.swift
//  sRouting
//
//  Created by Thang Kieu on 21/1/25.
//

import Foundation

struct TimeoutError: CustomNSError, CustomStringConvertible {
    
    static let errorDomain: String = "com.unittesting"
    let errorCode: Int = -408
    let description: String = "Timeout!"
    
    var errorUserInfo: [String : Any] {
        [NSLocalizedDescriptionKey: description]
    }
}

actor Waiter {
    
    private var continuation: AsyncThrowingStream<Void,Error>.Continuation?
    
    private lazy var stream: AsyncThrowingStream<Void,Error> = .init {[weak self] continuation in
        self?.continuation = continuation
    }
    
    private var isFinished: Bool = false
    
    var task: Task<Void,Error>?
    
    /// The timeout runs off the main actor, so it must outlast a stalled main actor (a cold CI simulator
    /// can block it for ~30 s). A passing test still returns as soon as `fulfill()` is called.
    func waiting(timeout: Duration = .seconds(60)) async throws {
        
        guard !isFinished else { return }
        
        task = Task {[weak self] in
            try await Task.sleep(for: timeout)
            try Task.checkCancellation()
            await self?.timeout()
        }
        
        for try await _ in stream { }
    }
    
    nonisolated func fulfill() {
        Task(priority: .high) {
            await finish()
        }
    }
    
    private func timeout() {
        continuation?.finish(throwing: TimeoutError())
        continuation = nil
        isFinished = true
        task = nil
    }
    
    private func finish() {
        continuation?.finish()
        task?.cancel()
        isFinished = true
        continuation = nil
        task = nil
    }
}

/// Polls `condition` until it holds or `timeout` elapses.
func waitUntil(timeout: Duration = .seconds(1),
               _ condition: @Sendable () async -> Bool) async throws {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: timeout)
    while !(await condition()) {
        guard clock.now < deadline else { throw TimeoutError() }
        try await Task.sleep(for: .milliseconds(5))
    }
}
