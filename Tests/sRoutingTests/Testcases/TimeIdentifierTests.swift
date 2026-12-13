//
//  TimeIdentifierTests.swift
//  sRouting
//

@testable import sRouting
import Foundation
import Testing

@Suite("TimeIdentifier Tests")
struct TimeIdentifierTests {

    @Test
    func idUsesTenthOfSecondFormat() throws {
        let identifier = TimeIdentifier()
        let pattern = /^\d{4}-\d{2}-\d{2}, \d{2}:\d{2}:\d{2}\.\d$/
        #expect(identifier.id.wholeMatch(of: pattern) != nil)
        #expect(identifier.description == identifier.id)
    }

    @Test
    func copiesAreEqualAndHashEqually() {
        let identifier = TimeIdentifier.now
        let copy = identifier
        #expect(identifier == copy)
        #expect(Set([identifier, copy]).count == 1)
    }

    @Test
    func identifiersFromDifferentTenthsDiffer() async throws {
        let first = TimeIdentifier()
        try await Task.sleep(for: .milliseconds(150))
        let second = TimeIdentifier()
        #expect(first != second)
    }
}
