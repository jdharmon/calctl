import CalCore
import Foundation

extension OutputRenderer {

  static func printEvents(_ events: [EventItem], interval: DateInterval, format: OutputFormat) {
    switch format {
    case .standard:
      printEventsGrouped(events, interval: interval)
    case .table:
      printEventsTable(events)
    case .plain:
      printEventsPlain(events)
    case .json:
      printJSON(EventFiltering.sort(events))
    case .quiet:
      Swift.print(events.count)
    }
  }

  static func printSearchResults(_ events: [EventItem], format: OutputFormat) {
    switch format {
    case .standard:
      printSearchResultsStandard(events)
    case .table:
      printEventsTable(events)
    case .plain:
      printEventsPlain(events)
    case .json:
      printJSON(EventFiltering.sort(events))
    case .quiet:
      Swift.print(events.count)
    }
  }

  static func printEvent(_ event: EventItem, format: OutputFormat) {
    switch format {
    case .standard:
      Swift.print(summaryLine(for: event))
    case .table:
      printEventsTable([event])
    case .plain:
      Swift.print(plainLine(for: event))
    case .json:
      printJSON(event)
    case .quiet:
      Swift.print(event.id)
    }
  }

  static func printEventDetail(_ event: EventItem, format: OutputFormat) {
    switch format {
    case .standard, .table:
      printEventDetailStandard(event)
    case .plain:
      Swift.print(plainLine(for: event))
    case .json:
      printJSON(event)
    case .quiet:
      Swift.print(event.id)
    }
  }

  // MARK: - Standard

  private static func printEventsGrouped(_ events: [EventItem], interval: DateInterval) {
    let sorted = EventFiltering.sort(events)
    guard !sorted.isEmpty else {
      Swift.print("No events found")
      return
    }

    var indexes: [String: Int] = [:]
    for (offset, event) in sorted.enumerated() {
      indexes[occurrenceKey(event)] = offset + 1
    }

    let days = EventFiltering.groupByDay(sorted, interval: interval)
    for (offset, day) in days.enumerated() {
      if offset > 0 { Swift.print("") }
      Swift.print(DateParsing.formatDayHeading(day.date))
      for event in day.events {
        let index = indexes[occurrenceKey(event)] ?? 0
        let time = pad(timeRange(for: event), to: timeColumnWidth)
        Swift.print("  [\(index)] \(time) \(event.title) [\(event.calendarName)]\(attributes(for: event))")
      }
    }
  }

  private static func printSearchResultsStandard(_ events: [EventItem]) {
    let sorted = EventFiltering.sort(events)
    guard !sorted.isEmpty else {
      Swift.print("No events found")
      return
    }
    for event in sorted {
      Swift.print("\(summaryLine(for: event)) id=\(event.id)")
    }
  }

  private static func printEventDetailStandard(_ event: EventItem) {
    Swift.print("ID: \(event.id)")
    Swift.print("Title: \(event.title)")
    Swift.print("Calendar: \(event.calendarName)")
    Swift.print("When: \(whenDescription(for: event))")
    if let timeZone = event.timeZone {
      Swift.print("Time zone: \(timeZone)")
    }
    if let location = event.location, !location.isEmpty {
      Swift.print("Location: \(location)")
    }
    Swift.print("Availability: \(event.availability.rawValue)")
    if event.status != .none {
      Swift.print("Status: \(event.status.rawValue)")
    }
    if let rule = event.recurrenceRule {
      Swift.print("Repeat: \(rule.displayString)\(event.isDetached ? " (detached occurrence)" : "")")
    }
    if !event.alarms.isEmpty {
      Swift.print("Alarms: \(event.alarms.map(\.displayString).joined(separator: ", "))")
    }
    if let url = event.url {
      Swift.print("URL: \(url.absoluteString)")
    }
    if let organizer = event.organizer {
      Swift.print("Organizer: \(describe(organizer))")
    }
    if !event.attendees.isEmpty {
      Swift.print("Attendees:")
      for attendee in event.attendees {
        Swift.print("  - \(describe(attendee))")
      }
    }
    Swift.print("Editable: \(event.isEditable ? "yes" : "no")")
    if let creationDate = event.creationDate {
      Swift.print("Created: \(DateParsing.formatDisplay(creationDate))")
    }
    if let lastModifiedDate = event.lastModifiedDate {
      Swift.print("Modified: \(DateParsing.formatDisplay(lastModifiedDate))")
    }
    if let notes = event.notes, !notes.isEmpty {
      Swift.print("Notes:")
      Swift.print(notes)
    }
  }

  static func summaryLine(for event: EventItem) -> String {
    "\(whenDescription(for: event))  \(event.title) [\(event.calendarName)]\(attributes(for: event))"
  }

  static func whenDescription(for event: EventItem, calendar: Calendar = .current) -> String {
    if event.isAllDay {
      let start = DateParsing.formatDisplay(event.startDate, isDateOnly: true, calendar: calendar)
      guard !calendar.isDate(event.startDate, inSameDayAs: event.endDate) else {
        return "\(start) (all-day)"
      }
      let end = DateParsing.formatDisplay(event.endDate, isDateOnly: true, calendar: calendar)
      return "\(start) - \(end) (all-day)"
    }

    let start = DateParsing.formatDisplay(event.startDate, calendar: calendar)
    let duration = DurationFormatting.compact(event.duration)
    guard calendar.isDate(event.startDate, inSameDayAs: event.endDate) else {
      return "\(start) - \(DateParsing.formatDisplay(event.endDate, calendar: calendar)) (\(duration))"
    }
    return "\(start) - \(DateParsing.formatTime(event.endDate, calendar: calendar)) (\(duration))"
  }

  static func describe(_ attendee: EventAttendee) -> String {
    var text = attendee.displayName
    if let email = attendee.email, email != attendee.name {
      text += " <\(email)>"
    }
    var traits: [String] = []
    if attendee.role != .unknown { traits.append(attendee.role.rawValue) }
    if attendee.status != .unknown { traits.append(attendee.status.rawValue) }
    if attendee.isCurrentUser { traits.append("you") }
    return traits.isEmpty ? text : "\(text) (\(traits.joined(separator: ", ")))"
  }

  // MARK: - Machine-readable

  private static func printEventsTable(_ events: [EventItem]) {
    let sorted = EventFiltering.sort(events)
    guard !sorted.isEmpty else {
      Swift.print("No events found")
      return
    }
    Swift.print(["ID", "Start", "End", "AllDay", "Calendar", "Title"].joined(separator: "\t"))
    for event in sorted {
      Swift.print(
        [
          shortID(event.id),
          DateParsing.isoString(event.startDate),
          DateParsing.isoString(event.endDate),
          event.isAllDay ? "1" : "0",
          event.calendarName,
          event.title,
        ].joined(separator: "\t"))
    }
  }

  private static func printEventsPlain(_ events: [EventItem]) {
    for event in EventFiltering.sort(events) {
      Swift.print(plainLine(for: event))
    }
  }

  static func plainLine(for event: EventItem) -> String {
    [
      event.id,
      DateParsing.isoString(event.startDate),
      DateParsing.isoString(event.endDate),
      event.isAllDay ? "1" : "0",
      event.calendarName,
      event.title,
    ].joined(separator: "\t")
  }

  private static func occurrenceKey(_ event: EventItem) -> String {
    "\(event.id)|\(event.startDate.timeIntervalSinceReferenceDate)"
  }
}
