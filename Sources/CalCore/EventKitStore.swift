import EventKit
import Foundation

public actor CalendarStore {
  private let eventStore = EKEventStore()
  let calendar: Calendar

  public init(calendar: Calendar = .current) {
    self.calendar = calendar
  }

  // MARK: - Authorization

  public static func authorizationStatus() -> CalendarAuthorizationStatus {
    CalendarAuthorizationStatus(eventKitStatus: EKEventStore.authorizationStatus(for: .event))
  }

  public func requestAccess() async throws {
    switch Self.authorizationStatus() {
    case .notDetermined:
      let updated = try await requestAuthorization()
      if updated != .fullAccess {
        throw CalCoreError.accessDenied
      }
    case .denied, .restricted:
      throw CalCoreError.accessDenied
    case .writeOnly:
      throw CalCoreError.writeOnlyAccess
    case .fullAccess:
      break
    }
  }

  public func requestAuthorization() async throws -> CalendarAuthorizationStatus {
    let status = Self.authorizationStatus()
    guard status == .notDetermined else { return status }
    let granted = try await requestFullAccess()
    return granted ? .fullAccess : .denied
  }

  private func requestFullAccess() async throws -> Bool {
    try await withCheckedThrowingContinuation { continuation in
      eventStore.requestFullAccessToEvents { granted, error in
        if let error {
          continuation.resume(throwing: error)
          return
        }
        continuation.resume(returning: granted)
      }
    }
  }

  // MARK: - Calendars

  public func calendars() async -> [CalendarInfo] {
    eventStore.calendars(for: .event).map(EventKitConversions.calendarInfo(from:))
  }

  public func defaultCalendar() -> CalendarInfo? {
    eventStore.defaultCalendarForNewEvents.map(EventKitConversions.calendarInfo(from:))
  }

  public func resolveCalendar(_ target: CalendarTarget) async throws -> CalendarInfo {
    try CalendarResolver.resolve(target, in: await calendars())
  }

  // MARK: - Reads

  public func events(in interval: DateInterval, matching target: CalendarTarget?) async throws -> [EventItem] {
    let scoped = try ekCalendars(matching: target)
    var seen = Set<String>()
    var items: [EventItem] = []

    for chunk in DateIntervalChunking.chunks(of: interval) {
      let predicate = eventStore.predicateForEvents(
        withStart: chunk.start,
        end: chunk.end,
        calendars: scoped
      )
      for event in eventStore.events(matching: predicate) {
        let item = EventKitConversions.eventItem(from: event)
        guard seen.insert(occurrenceKey(item)).inserted else { continue }
        items.append(item)
      }
    }

    return EventFiltering.sort(items)
  }

  public func event(_ ref: EventRef) async throws -> EventItem {
    EventKitConversions.eventItem(from: try ekEvent(for: ref))
  }

  /// Direct identifier lookup that skips the range scan. Returns the first
  /// occurrence for recurring events.
  public func findEvent(identifier: String) async -> EventItem? {
    eventStore.event(withIdentifier: identifier).map(EventKitConversions.eventItem(from:))
  }

  public func sourceNames() async -> [String] {
    eventStore.sources.map { "\($0.title) (\(EventKitConversions.sourceTypeName($0.sourceType)))" }
  }

  private func occurrenceKey(_ item: EventItem) -> String {
    "\(item.id)|\(item.startDate.timeIntervalSinceReferenceDate)"
  }

  // MARK: - EventKit lookups

  func ekCalendars(matching target: CalendarTarget?) throws -> [EKCalendar]? {
    let all = eventStore.calendars(for: .event)
    guard let target else { return nil }

    let infos = all.map(EventKitConversions.calendarInfo(from:))
    let ids: Set<String>
    switch target {
    case .name(let name):
      ids = Set(try CalendarResolver.resolveForRead(name, in: infos).map(\.id))
    case .id:
      ids = [try CalendarResolver.resolve(target, in: infos).id]
    }
    return all.filter { ids.contains($0.calendarIdentifier) }
  }

  func ekCalendar(matching target: CalendarTarget) throws -> EKCalendar {
    let all = eventStore.calendars(for: .event)
    let resolved = try CalendarResolver.resolve(target, in: all.map(EventKitConversions.calendarInfo(from:)))
    guard let match = all.first(where: { $0.calendarIdentifier == resolved.id }) else {
      throw CalCoreError.calendarNotFound(resolved.id)
    }
    return match
  }

  func writableCalendar(matching target: CalendarTarget) throws -> EKCalendar {
    let calendar = try ekCalendar(matching: target)
    guard calendar.allowsContentModifications else {
      throw CalCoreError.calendarNotWritable(calendar.title)
    }
    return calendar
  }

  /// Resolves a reference to a concrete `EKEvent`. Recurring events share one
  /// identifier, so the occurrence date selects the right instance.
  func ekEvent(for ref: EventRef) throws -> EKEvent {
    guard let base = eventStore.event(withIdentifier: ref.id) else {
      throw CalCoreError.eventNotFound(ref.id)
    }
    guard let occurrence = ref.occurrenceDate, base.hasRecurrenceRules else { return base }
    if let start = base.startDate, abs(start.timeIntervalSince(occurrence)) < 1 { return base }

    let predicate = eventStore.predicateForEvents(
      withStart: occurrence.addingTimeInterval(-86_400),
      end: occurrence.addingTimeInterval(86_400),
      calendars: base.calendar.map { [$0] }
    )
    let match = eventStore.events(matching: predicate).first { candidate in
      guard candidate.eventIdentifier == ref.id, let start = candidate.startDate else { return false }
      return abs(start.timeIntervalSince(occurrence)) < 1
    }
    return match ?? base
  }

  func save(_ event: EKEvent, span: EventSpan) throws {
    try eventStore.save(event, span: EventKitConversions.span(span), commit: true)
  }

  func remove(_ event: EKEvent, span: EventSpan) throws {
    try eventStore.remove(event, span: EventKitConversions.span(span), commit: true)
  }

  func makeEvent() -> EKEvent {
    EKEvent(eventStore: eventStore)
  }

  func makeCalendar() -> EKCalendar {
    EKCalendar(for: .event, eventStore: eventStore)
  }

  func saveCalendar(_ calendar: EKCalendar) throws {
    try eventStore.saveCalendar(calendar, commit: true)
  }

  func removeCalendar(_ calendar: EKCalendar) throws {
    try eventStore.removeCalendar(calendar, commit: true)
  }

  func defaultSource() -> EKSource? {
    eventStore.defaultCalendarForNewEvents?.source ?? eventStore.sources.first { $0.sourceType == .local }
  }
}
