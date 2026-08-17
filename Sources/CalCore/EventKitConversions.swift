import CoreGraphics
import EventKit
import Foundation

/// Translation between EventKit's object graph and CalCore's value types.
enum EventKitConversions {

  // MARK: - Calendars

  static func calendarInfo(from calendar: EKCalendar) -> CalendarInfo {
    CalendarInfo(
      id: calendar.calendarIdentifier,
      title: calendar.title,
      color: hexString(from: calendar.cgColor),
      source: calendar.source?.title,
      type: typeName(calendar.type),
      allowsModifications: calendar.allowsContentModifications,
      isSubscribed: calendar.isSubscribed,
      isImmutable: calendar.isImmutable
    )
  }

  static func typeName(_ type: EKCalendarType) -> String {
    switch type {
    case .local: return "local"
    case .calDAV: return "caldav"
    case .exchange: return "exchange"
    case .subscription: return "subscription"
    case .birthday: return "birthday"
    @unknown default: return "unknown"
    }
  }

  static func sourceTypeName(_ type: EKSourceType) -> String {
    switch type {
    case .local: return "local"
    case .exchange: return "exchange"
    case .calDAV: return "caldav"
    case .mobileMe: return "mobileme"
    case .subscribed: return "subscribed"
    case .birthdays: return "birthdays"
    @unknown default: return "unknown"
    }
  }

  static func hexString(from color: CGColor?) -> String? {
    guard let color else { return nil }
    let rgb = color.converted(to: CGColorSpaceCreateDeviceRGB(), intent: .defaultIntent, options: nil) ?? color
    guard let components = rgb.components, components.count >= 3 else { return nil }
    let channels = components.prefix(3).map { component -> Int in
      let scaled = Int((component * 255).rounded())
      return min(255, max(0, scaled))
    }
    return String(format: "#%02X%02X%02X", channels[0], channels[1], channels[2])
  }

  // MARK: - Events

  static func eventItem(from event: EKEvent) -> EventItem {
    EventItem(
      id: event.eventIdentifier ?? event.calendarItemIdentifier,
      title: event.title ?? "",
      notes: event.notes,
      url: event.url,
      location: event.location,
      startDate: event.startDate ?? Date(),
      endDate: event.endDate ?? event.startDate ?? Date(),
      isAllDay: event.isAllDay,
      timeZone: event.timeZone?.identifier,
      availability: availability(from: event.availability),
      status: status(from: event.status),
      isRecurring: event.hasRecurrenceRules,
      isDetached: event.isDetached,
      recurrenceRule: event.recurrenceRules?.first.flatMap(recurrenceRule(from:)),
      alarms: (event.alarms ?? []).map(alarm(from:)),
      organizer: event.organizer.map(attendee(from:)),
      attendees: (event.attendees ?? []).map(attendee(from:)),
      creationDate: event.creationDate,
      lastModifiedDate: event.lastModifiedDate,
      calendarID: event.calendar?.calendarIdentifier ?? "",
      calendarName: event.calendar?.title ?? "",
      isEditable: event.calendar?.allowsContentModifications ?? false
    )
  }

  static func availability(from value: EKEventAvailability) -> EventAvailability {
    switch value {
    case .free: return .free
    case .tentative: return .tentative
    case .unavailable: return .unavailable
    case .busy, .notSupported: return .busy
    @unknown default: return .busy
    }
  }

  static func eventKitAvailability(_ value: EventAvailability) -> EKEventAvailability {
    switch value {
    case .busy: return .busy
    case .free: return .free
    case .tentative: return .tentative
    case .unavailable: return .unavailable
    }
  }

  static func status(from value: EKEventStatus) -> EventStatus {
    switch value {
    case .confirmed: return .confirmed
    case .tentative: return .tentative
    case .canceled: return .canceled
    case .none: return .none
    @unknown default: return .none
    }
  }

  // MARK: - Participants

  static func attendee(from participant: EKParticipant) -> EventAttendee {
    EventAttendee(
      name: participant.name,
      email: email(from: participant.url),
      role: role(from: participant.participantRole),
      status: participantStatus(from: participant.participantStatus),
      isCurrentUser: participant.isCurrentUser
    )
  }

  static func email(from url: URL) -> String? {
    guard url.scheme?.lowercased() == "mailto" else { return nil }
    let value = url.absoluteString.dropFirst("mailto:".count)
    return value.isEmpty ? nil : String(value).removingPercentEncoding ?? String(value)
  }

  static func role(from value: EKParticipantRole) -> ParticipantRole {
    switch value {
    case .required: return .required
    case .optional: return .optional
    case .chair: return .chair
    case .nonParticipant: return .nonParticipant
    case .unknown: return .unknown
    @unknown default: return .unknown
    }
  }

  static func participantStatus(from value: EKParticipantStatus) -> ParticipantStatus {
    switch value {
    case .pending: return .pending
    case .accepted: return .accepted
    case .declined: return .declined
    case .tentative: return .tentative
    case .delegated: return .delegated
    case .completed: return .completed
    case .inProcess: return .inProcess
    case .unknown: return .unknown
    @unknown default: return .unknown
    }
  }

  // MARK: - Alarms

  static func alarm(from alarm: EKAlarm) -> EventAlarm {
    if let absolute = alarm.absoluteDate {
      return .absolute(absolute)
    }
    return .relative(alarm.relativeOffset)
  }

  static func eventKitAlarm(_ alarm: EventAlarm) -> EKAlarm {
    switch alarm {
    case .absolute(let date):
      return EKAlarm(absoluteDate: date)
    case .relative(let offset):
      return EKAlarm(relativeOffset: offset)
    }
  }

  // MARK: - Recurrence

  static func recurrenceRule(from rule: EKRecurrenceRule) -> RecurrenceRule? {
    guard let frequency = frequency(from: rule.frequency) else { return nil }
    let days = (rule.daysOfTheWeek ?? []).compactMap { Weekday(index: $0.dayOfTheWeek.rawValue) }
    return RecurrenceRule(
      frequency: frequency,
      interval: max(1, rule.interval),
      daysOfWeek: days,
      end: recurrenceEnd(from: rule.recurrenceEnd)
    )
  }

  static func eventKitRecurrenceRule(_ rule: RecurrenceRule) -> EKRecurrenceRule {
    let days: [EKRecurrenceDayOfWeek]? =
      rule.daysOfWeek.isEmpty
      ? nil
      : rule.daysOfWeek.compactMap { day in
        EKWeekday(rawValue: day.index).map { EKRecurrenceDayOfWeek($0) }
      }
    return EKRecurrenceRule(
      recurrenceWith: eventKitFrequency(rule.frequency),
      interval: max(1, rule.interval),
      daysOfTheWeek: days,
      daysOfTheMonth: nil,
      monthsOfTheYear: nil,
      weeksOfTheYear: nil,
      daysOfTheYear: nil,
      setPositions: nil,
      end: eventKitRecurrenceEnd(rule.end)
    )
  }

  static func frequency(from value: EKRecurrenceFrequency) -> RecurrenceFrequency? {
    switch value {
    case .daily: return .daily
    case .weekly: return .weekly
    case .monthly: return .monthly
    case .yearly: return .yearly
    @unknown default: return nil
    }
  }

  static func eventKitFrequency(_ value: RecurrenceFrequency) -> EKRecurrenceFrequency {
    switch value {
    case .daily: return .daily
    case .weekly: return .weekly
    case .monthly: return .monthly
    case .yearly: return .yearly
    }
  }

  static func recurrenceEnd(from end: EKRecurrenceEnd?) -> RecurrenceEnd? {
    guard let end else { return nil }
    if let date = end.endDate {
      return .endDate(date)
    }
    return end.occurrenceCount > 0 ? .occurrenceCount(end.occurrenceCount) : nil
  }

  static func eventKitRecurrenceEnd(_ end: RecurrenceEnd?) -> EKRecurrenceEnd? {
    switch end {
    case .none:
      return nil
    case .occurrenceCount(let count):
      return EKRecurrenceEnd(occurrenceCount: count)
    case .endDate(let date):
      return EKRecurrenceEnd(end: date)
    }
  }

  static func span(_ value: EventSpan) -> EKSpan {
    value == .thisEvent ? .thisEvent : .futureEvents
  }
}
