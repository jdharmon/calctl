import Foundation
import Testing

@testable import CalCore

@MainActor
struct DateIntervalChunkingTests {
  private let start = Fixture.date("2026-01-05T00:00:00Z")

  @Test("Short ranges are returned untouched")
  func shortRange() {
    let interval = DateInterval(start: start, end: start.addingTimeInterval(86_400))
    #expect(DateIntervalChunking.chunks(of: interval) == [interval])
  }

  @Test("Long ranges split into contiguous chunks that cover the whole span")
  func longRange() {
    let interval = DateInterval(start: start, end: start.addingTimeInterval(10 * 365 * 86_400))
    let chunks = DateIntervalChunking.chunks(of: interval)
    #expect(chunks.count > 1)
    #expect(chunks.first?.start == interval.start)
    #expect(chunks.last?.end == interval.end)
    for (previous, next) in zip(chunks, chunks.dropFirst()) {
      #expect(previous.end == next.start)
    }
    #expect(chunks.allSatisfy { $0.duration <= DateIntervalChunking.maxSpan })
  }

  @Test("Degenerate inputs are passed through")
  func degenerate() {
    let empty = DateInterval(start: start, end: start)
    #expect(DateIntervalChunking.chunks(of: empty) == [empty])

    let interval = DateInterval(start: start, end: start.addingTimeInterval(86_400))
    #expect(DateIntervalChunking.chunks(of: interval, maxSpan: 0) == [interval])
  }

  @Test("A custom max span is honored")
  func customSpan() {
    let interval = DateInterval(start: start, end: start.addingTimeInterval(300))
    let chunks = DateIntervalChunking.chunks(of: interval, maxSpan: 100)
    #expect(chunks.count == 3)
    #expect(chunks[1].start == start.addingTimeInterval(100))
  }
}
