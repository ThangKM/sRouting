//
//  TimeIdentifier.swift
//
//
//  Created by Thang Kieu on 29/03/2024.
//

import Foundation

public struct TimeIdentifier: Sendable, Hashable, CustomStringConvertible, Identifiable {

    public let id: String
    
    public var description: String {
        id
    }
    
    public static var now: TimeIdentifier {
        .init()
    }
    
    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd, HH:mm:ss.S"
        return formatter
    }()
    
    public init() {
        self.id = Self.formatter.string(from: .now)
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    public static func == (lhs: TimeIdentifier, rhs: TimeIdentifier) -> Bool {
        lhs.id == rhs.id
    }
}
