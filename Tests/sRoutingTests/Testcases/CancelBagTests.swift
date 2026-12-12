//
//  CancelBagTests.swift
//  sRouting
//

@testable import sRouting
import Foundation
import Testing

@Suite("CancelBag Tests")
struct CancelBagTests {

    private func longTask() -> Task<Void, Error> {
        Task { try await Task.sleep(for: .seconds(10)) }
    }

    @Test
    func storedTaskIsRemovedWhenFinished() async throws {
        let bag = CancelBag(duplicate: .cancelExisting)
        Task { try await Task.sleep(for: .milliseconds(20)) }.store(in: bag)

        try await waitUntil { await bag.count == 1 }
        try await waitUntil { await bag.isEmpty }
    }

    @Test
    func cancelForIdentifierCancelsOnlyThatTask() async throws {
        let bag = CancelBag(duplicate: .cancelExisting)
        let first = longTask()
        let second = longTask()
        first.store(in: bag, withIdentifier: "first")
        second.store(in: bag, withIdentifier: "second")
        try await waitUntil { await bag.count == 2 }

        await bag.cancel(forIdentifier: "first")

        #expect(first.isCancelled)
        #expect(!second.isCancelled)
        #expect(await bag.count == 1)
        second.cancel()
    }

    @Test
    func cancelAllCancelsEveryTask() async throws {
        let bag = CancelBag(duplicate: .cancelExisting)
        let tasks = (0..<3).map { _ in longTask() }
        tasks.forEach { $0.store(in: bag) }
        try await waitUntil { await bag.count == 3 }

        await bag.cancelAll()

        #expect(tasks.allSatisfy { $0.isCancelled })
        #expect(await bag.isEmpty)
    }

    @Test
    func cancelExistingPolicyReplacesRunningTask() async throws {
        let bag = CancelBag(duplicate: .cancelExisting)
        let old = longTask()
        let new = longTask()
        old.store(in: bag, withIdentifier: "id")
        try await waitUntil { await bag.count == 1 }

        new.store(in: bag, withIdentifier: "id")

        try await waitUntil { old.isCancelled }
        #expect(!new.isCancelled)
        #expect(await bag.count == 1)
        await bag.cancelAll()
        #expect(new.isCancelled)
    }

    @Test
    func cancelNewPolicyKeepsRunningTask() async throws {
        let bag = CancelBag(duplicate: .cancelNew)
        let old = longTask()
        let new = longTask()
        old.store(in: bag, withIdentifier: "id")
        try await waitUntil { await bag.count == 1 }

        new.store(in: bag, withIdentifier: "id")

        try await waitUntil { new.isCancelled }
        #expect(!old.isCancelled)
        #expect(await bag.count == 1)
        await bag.cancelAll()
        #expect(old.isCancelled)
    }

    @Test
    func deallocatingBagCancelsStoredTasks() async throws {
        var bag: CancelBag? = CancelBag(duplicate: .cancelExisting)
        let task = longTask()
        task.store(in: bag)
        try await waitUntil { [bag] in await bag?.count == 1 }

        bag = nil

        try await waitUntil { task.isCancelled }
    }

    @Test
    func storeInNilBagReturnsTaskWithIdentifier() {
        let task = longTask()
        let anyTask = task.store(in: nil, withIdentifier: "id")
        #expect(anyTask.id as? String == "id")
        anyTask.cancel()
        #expect(task.isCancelled)
    }
}
