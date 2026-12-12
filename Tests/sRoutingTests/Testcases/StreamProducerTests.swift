//
//  StreamProducerTests.swift
//  sRouting
//

@testable import sRouting
import Foundation
import Testing

@Suite("StreamProducer Tests")
struct StreamProducerTests {

    @Test
    func subscriberReceivesEmittedElements() async {
        let producer = StreamProducer<Int>(withLatest: false)
        var iterator = await producer.stream.makeAsyncIterator()

        await producer.emit(element: 1)
        await producer.emit(element: 2)

        #expect(await iterator.next() == 1)
        #expect(await iterator.next() == 2)
    }

    @Test
    func withLatestReplaysLastElementToNewSubscriber() async {
        let producer = StreamProducer<Int>(element: 0, withLatest: true)
        await producer.emit(element: 5)

        var iterator = await producer.stream.makeAsyncIterator()
        #expect(await iterator.next() == 5)
    }

    @Test
    func withLatestReplaysInitialElement() async {
        let producer = StreamProducer<Int>(element: 7, withLatest: true)
        var iterator = await producer.stream.makeAsyncIterator()
        #expect(await iterator.next() == 7)
    }

    @Test
    func withoutLatestDoesNotReplay() async {
        let producer = StreamProducer<Int>(element: 7, withLatest: false)
        var iterator = await producer.stream.makeAsyncIterator()
        await producer.emit(element: 8)
        #expect(await iterator.next() == 8)
    }

    @Test
    func everySubscriberReceivesElement() async {
        let producer = StreamProducer<String>(withLatest: false)
        var first = await producer.stream.makeAsyncIterator()
        var second = await producer.stream.makeAsyncIterator()
        #expect(await producer.subscriberCount == 2)

        await producer.emit(element: "event")

        #expect(await first.next() == "event")
        #expect(await second.next() == "event")
    }

    @Test
    func finishEndsStreamsAndClearsSubscribers() async {
        let producer = StreamProducer<Int>(withLatest: false)
        var iterator = await producer.stream.makeAsyncIterator()

        await producer.finish()

        #expect(await iterator.next() == nil)
        #expect(await producer.subscriberCount == 0)
    }

    @Test
    func cancelledSubscriberIsRemoved() async throws {
        let producer = StreamProducer<Int>(withLatest: false)
        let stream = await producer.stream
        let consumer = Task { for await _ in stream { } }
        #expect(await producer.subscriberCount == 1)

        consumer.cancel()

        try await waitUntil { await producer.subscriberCount == 0 }
    }

    @Test
    func nonIsolatedEmitDeliversElement() async {
        let producer = StreamProducer<Int>(withLatest: false)
        var iterator = await producer.stream.makeAsyncIterator()

        producer.nonIsolatedEmit(3)

        #expect(await iterator.next() == 3)
    }
}
