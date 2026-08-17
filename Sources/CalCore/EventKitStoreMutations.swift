import EventKit
import Foundation

extension CalendarStore {

  // MARK: - Events

  public func createEvent(_ draft: EventDraft, target: CalendarTarget) async throws -> EventItem {
    let calendar = try writableCalendar(matching: target)
    let event = makeEvent()
    event.calendar = calendar
    event.title = draft.title
    event.notes = draft.notes
    event.url = draft.url
    event.location = draft.location
    event.availability = EventKitConversions.eventKitAvailability(draft.availability)
    apply(draft.timing, to: event)

    if !draft.alarms.isEmpty {
      event.alarms = draft.alarms.map(EventKitConversions.eventKitAlarm)
    }
    if let rule = draft.recurrenceRule {
      event.recurrenceRules = [EventKitConversions.eventKitRecurrenceRule(rule)]
    }

    try save(event, span: .futureEvents)
    return EventKitConversions.eventItem(from: event)
  }

  public func updateEvent(_ ref: EventRef, update: EventUpdate, span: EventSpan) async throws -> EventItem {
    let event = try ekEvent(for: ref)
    guard event.calendar?.allowsContentModifications ?? false else {
      throw CalCoreError.calendarNotWritable(event.calendar?.title ?? "unknown")
    }

    if let title = update.title {
      event.title = title
    }
    if let notes = update.notes {
      event.notes = notes
    }
    if let url = update.url {
      event.url = url
    }
    if let location = update.location {
      event.location = location
    }
    if let availability = update.availability {
      event.availability = EventKitConversions.eventKitAvailability(availability)
    }
    if let timing = update.timing {
      apply(timing, to: event)
    }
    if let alarms = update.alarms {
      event.alarms = (alarms ?? []).map(EventKitConversions.eventKitAlarm)
    }
    if let rule = update.recurrenceRule {
      event.recurrenceRules = rule.map { [EventKitConversions.eventKitRecurrenceRule($0)] } ?? []
    }
    if let calendarTarget = update.calendarTarget {
      event.calendar = try writableCalendar(matching: calendarTarget)
    }

    try save(event, span: span)
    return EventKitConversions.eventItem(from: event)
  }

  public func deleteEvents(_ refs: [EventRef], span: EventSpan) async throws -> Int {
    var deleted = 0
    for ref in refs {
      let event = try ekEvent(for: ref)
      guard event.calendar?.allowsContentModifications ?? false else {
        throw CalCoreError.calendarNotWritable(event.calendar?.title ?? "unknown")
      }
      try remove(event, span: span)
      deleted += 1
    }
    return deleted
  }

  private func apply(_ timing: EventTiming, to event: EKEvent) {
    event.isAllDay = timing.isAllDay
    event.startDate = timing.start
    event.endDate = timing.end
  }

  // MARK: - Calendars

  public func createCalendar(name: String) async throws -> CalendarInfo {
    let calendar = makeCalendar()
    calendar.title = name
    guard let source = defaultSource() else {
      throw CalCoreError.operationFailed("Unable to determine a calendar source for the new calendar")
    }
    calendar.source = source
    try saveCalendar(calendar)
    return EventKitConversions.calendarInfo(from: calendar)
  }

  public func renameCalendar(target: CalendarTarget, newName: String) async throws {
    let calendar = try writableCalendar(matching: target)
    calendar.title = newName
    try saveCalendar(calendar)
  }

  public func deleteCalendar(target: CalendarTarget) async throws {
    let calendar = try writableCalendar(matching: target)
    try removeCalendar(calendar)
  }
}
