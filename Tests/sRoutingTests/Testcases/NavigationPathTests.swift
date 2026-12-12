//
//  NavigationPathTests.swift
//
//
//  Created by Thang Kieu on 20/8/24.
//

import Foundation
import Testing
@testable import sRouting

@Suite("Testing SRNavigationPath")
@MainActor
struct NavigationPathTests {
    
    let path = SRNavigationPath()
    
    @Test
    func testMatchingStack() throws {
        path.push(to: TestRoute.home)
        path.push(to: TestRoute.emptyScreen)
        let stack = path.stack
        #expect(stack.count == 2)
        let firstPath = try #require(stack.first)
        #expect(firstPath.contains(TestRoute.Paths.home.rawValue))
        let lastPath = try #require(stack.last)
        #expect(lastPath.contains(TestRoute.Paths.emptyScreen.rawValue))
    }
    
    @Test
    func testPopToTarget() throws {
        path.push(to: TestRoute.emptyScreen)
        path.push(to: TestRoute.home)
        path.push(to: TestRoute.emptyScreen)
        path.push(to: TestRoute.emptyScreen)
        path.push(to: TestRoute.emptyScreen)
        
        path.pop(to: TestRoute.Paths.home)
        
        let stack = path.stack
        #expect(stack.count == 2)
        let lastPath = try #require(stack.last)
        #expect(lastPath.contains(TestRoute.Paths.home.rawValue))
    }
    
    @Test
    func testPopToTargetIgnoresPathPrefixedByTarget() throws {
        path.push(to: PrefixRoute.product)
        path.push(to: PrefixRoute.productReviews)
        path.push(to: PrefixRoute.cart)

        path.pop(to: PrefixRoute.Paths.product)

        #expect(path.stack.count == 1)
        let lastPath = try #require(path.stack.last)
        #expect(lastPath.hasSuffix(PrefixRoute.Paths.product.rawValue))
    }

    @Test
    func testPopToRoot() {
        path.push(to: TestRoute.emptyScreen)
        path.push(to: TestRoute.home)
        path.push(to: TestRoute.emptyScreen)
        path.push(to: TestRoute.emptyScreen)
        path.push(to: TestRoute.emptyScreen)

        path.popToRoot()
        #expect(path.stack.isEmpty)
    }
    
    @Test
    func testPop() throws {
        path.push(to: TestRoute.home)
        path.push(to: TestRoute.emptyScreen)

        path.pop()
        let stack = path.stack
        let firstPath = try #require(stack.first)
        #expect(firstPath.contains(TestRoute.Paths.home.stringValue))
        #expect(stack.count == 1)
    }

    @Test
    func testStackKeepsPushOrder() {
        path.push(to: TestRoute.home)
        path.push(to: TestRoute.emptyScreen)
        path.push(to: TestRoute.setting)

        #expect(path.stack.count == 3)
        #expect(path.stack[0].hasSuffix("." + TestRoute.Paths.home.rawValue))
        #expect(path.stack[1].hasSuffix("." + TestRoute.Paths.emptyScreen.rawValue))
        #expect(path.stack[2].hasSuffix("." + TestRoute.Paths.setting.rawValue))
    }

    @Test
    func testPathsCountTracksPushAndPop() {
        #expect(path.pathsCount == 0)
        path.push(to: TestRoute.home)
        path.push(to: TestRoute.emptyScreen)
        #expect(path.pathsCount == 2)
        path.pop()
        #expect(path.pathsCount == 1)
        path.popToRoot()
        #expect(path.pathsCount == 0)
    }

    @Test
    func testPopAndPopToRootOnEmptyPathAreNoOps() {
        path.pop()
        path.popToRoot()
        #expect(path.pathsCount == 0)
        #expect(path.stack.isEmpty)
    }

    @Test
    func testPopToTargetPicksMostRecentDuplicate() throws {
        path.push(to: TestRoute.home)
        path.push(to: TestRoute.emptyScreen)
        path.push(to: TestRoute.home)
        path.push(to: TestRoute.emptyScreen)
        path.push(to: TestRoute.setting)

        path.pop(to: TestRoute.Paths.home)

        #expect(path.pathsCount == 3)
        #expect(path.stack.count == 3)
        let lastPath = try #require(path.stack.last)
        #expect(lastPath.hasSuffix("." + TestRoute.Paths.home.rawValue))
    }

    @Test
    func testPopToMissingTargetIsNoOp() {
        path.push(to: TestRoute.home)
        path.push(to: TestRoute.emptyScreen)

        path.pop(to: TestRoute.Paths.setting)

        #expect(path.pathsCount == 2)
        #expect(path.stack.count == 2)
    }

    @Test
    func testPopToTargetAlreadyOnTopIsNoOp() {
        path.push(to: TestRoute.home)
        path.push(to: TestRoute.emptyScreen)

        path.pop(to: TestRoute.Paths.emptyScreen)

        #expect(path.pathsCount == 2)
    }

    @Test
    func testPopToTargetWithSingleEntryIsNoOp() {
        path.push(to: TestRoute.home)

        path.pop(to: TestRoute.Paths.home)

        #expect(path.pathsCount == 1)
        #expect(path.stack.count == 1)
    }
}


