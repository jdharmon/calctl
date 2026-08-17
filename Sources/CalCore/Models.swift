import Foundation

// MARK: - Calendars

public struct CalendarInfo: Identifiable, Codable, Sendable, Equatable {
  public let id: String
  public let title: String
  public let color: String?
  public let source: String?
  public let type: String
  public let allowsModifications: Bool
  public let isSubscribed: Bool
  public let isImmutable: Bool

  public init(
    id: String,
    title: String,
    color: String? = nil,
    source: String? = nil,
    type: String = "unknown",
    allowsModifications: Bool = true,
    isSubscribed: Bool = false,
    isImmutable: Bool = false
  ) {
    self.id = id
    self.title = title
    self.color = color
    self.source = source
    self.type = type
    self.allowsModifications = allowsModifications
    self.isSubscribed = isSubscribed
    self.isImmutable = isImmutable
  }
}

public enum CalendarTarget: Sendable, Equatable {
  case name(String)
  case id(String)
}

// MARK: - Event field types

public enum EventAvailability: String, Codable, CaseIterable, Sendable {
  case busy
  case free
  case tentative
  case unavailable
}

public enum EventStatus: String, Codable, CaseIterable, Sendable {
  case none
  case confirmed
  case tentative
  case canceled
}

public enum ParticipantRole: String, Codable, CaseIterable, Sendable {
  case unknown
  case required
  case optional
  case chair
  case nonParticipant = "non-participant"
}

public enum ParticipantStatus: String, Codable, CaseIterable, Sendable {
  case unknown
  case pending
  case accepted
  case declined
  case tentative
  case delegated
  case completed
  case inProcess = "in-process"
}

public struct EventAttendee: Codable, Sendable, Equatable {
  public let name: String?
  public let email: String?
  public let role: ParticipantRole
  public let status: ParticipantStatus
  public let isCurrentUser: Bool

  public init(
    name: String?,
    email: String?,
    role: ParticipantRole = .unknown,
    status: ParticipantStatus = .unknown,
    isCurrentUser: Bool = false
  ) {
    self.name = name
    self.email = email
    self.role = role
    self.status = status
    self.isCurrentUser = isCurrentUser
  }

  public var displayName: String {
    if let name, !name.isEmpty { return name }
    if let email, !email.isEmpty { return email }
    return "(unknown)"
  }
}

// MARK: - Events

/// Identifies a specific occurrence of an event. Recurring events share one
/// identifier across every occurrence, so the start date disambiguates them.
public struct EventRef: Sendable, Equatable, Hashable {
  public let id: String
  public let occurrenceDate: Date?

  public init(id: String, occurrenceDate: Date? = nil) {
    self.id = id
    self.occurrenceDate = occurrenceDate
  }
}

public enum EventSpan: String, Codable, CaseIterable, Sendable {
  case thisEvent = "this"
  case futureEvents = "future"
}

public struct EventItem: Identifiable, Codable, Sendable, Equatable {
  public let id: String
  public let title: String
  public let notes: String?
  public let url: URL?
  public let location: String?
  public let startDate: Date
  public let endDate: Date
  public let isAllDay: Bool
  public let timeZone: String?
  public let availability: EventAvailability
  public let status: EventStatus
  public let isRecurring: Bool
  public let isDetached: Bool
  public let recurrenceRule: RecurrenceRule?
  public let alarms: [EventAlarm]
  public let organizer: EventAttendee?
  public let attendees: [EventAttendee]
  public let creationDate: Date?
  public let lastModifiedDate: Date?
  public let calendarID: String
  public let calendarName: String
  public let isEditable: Bool

  public init(
    id: String,
    title: String,
    notes: String? = nil,
    url: URL? = nil,
    location: String? = nil,
    startDate: Date,
    endDate: Date,
    isAllDay: Bool = false,
    timeZone: String? = nil,
    availability: EventAvailability = .busy,
    status: EventStatus = .none,
    isRecurring: Bool = false,
    isDetached: Bool = false,
    recurrenceRule: RecurrenceRule? = nil,
    alarms: [EventAlarm] = [],
    organizer: EventAttendee? = nil,
    attendees: [EventAttendee] = [],
    creationDate: Date? = nil,
    lastModifiedDate: Date? = nil,
    calendarID: String,
    calendarName: String,
    isEditable: Bool = true
  ) {
    self.id = id
    self.title = title
    self.notes = notes
    self.url = url
    self.location = location
    self.startDate = startDate
    self.endDate = endDate
    self.isAllDay = isAllDay
    self.timeZone = timeZone
    self.availability = availability
    self.status = status
    self.isRecurring = isRecurring
    self.isDetached = isDetached
    self.recurrenceRule = recurrenceRule
    self.alarms = alarms
    self.organizer = organizer
    self.attendees = attendees
    self.creationDate = creationDate
    self.lastModifiedDate = lastModifiedDate
    self.calendarID = calendarID
    self.calendarName = calendarName
    self.isEditable = isEditable
  }

  public var duration: TimeInterval {
    max(0, endDate.timeIntervalSince(startDate))
  }

  public var ref: EventRef {
    EventRef(id: id, occurrenceDate: startDate)
  }

  /// True when the event covers `date` at any point, not just when it starts on it.
  public func spans(_ date: Date, calendar: Calendar = .current) -> Bool {
    let dayStart = calendar.startOfDay(for: date)
    let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart
    return startDate < dayEnd && endDate > dayStart
  }
}

public struct EventDraft: Sendable {
  public let title: String
  public let notes: String?
  public let url: URL?
  public let location: String?
  public let timing: EventTiming
  public let availability: EventAvailability
  public let alarms: [EventAlarm]
  public let recurrenceRule: RecurrenceRule?

  public init(
    title: String,
    notes: String? = nil,
    url: URL? = nil,
    location: String? = nil,
    timing: EventTiming,
    availability: EventAvailability = .busy,
    alarms: [EventAlarm] = [],
    recurrenceRule: RecurrenceRule? = nil
  ) {
    self.title = title
    self.notes = notes
    self.url = url
    self.location = location
    self.timing = timing
    self.availability = availability
    self.alarms = alarms
    self.recurrenceRule = recurrenceRule
  }
}

public struct EventUpdate: Sendable {
  public let title: String?
  // Double optional: nil = leave unchanged, .some(nil) = clear, .some(value) = set.
  public let notes: String??
  public let url: URL??
  public let location: String??
  public let timing: EventTiming?
  public let availability: EventAvailability?
  public let alarms: [EventAlarm]??
  public let recurrenceRule: RecurrenceRule??
  public let calendarTarget: CalendarTarget?

  public init(
    title: String? = nil,
    notes: String?? = nil,
    url: URL?? = nil,
    location: String?? = nil,
    timing: EventTiming? = nil,
    availability: EventAvailability? = nil,
    alarms: [EventAlarm]?? = nil,
    recurrenceRule: RecurrenceRule?? = nil,
    calendarTarget: CalendarTarget? = nil
  ) {
    self.title = title
    self.notes = notes
    self.url = url
    self.location = location
    self.timing = timing
    self.availability = availability
    self.alarms = alarms
    self.recurrenceRule = recurrenceRule
    self.calendarTarget = calendarTarget
  }

  public var hasChanges: Bool {
    title != nil || notes != nil || url != nil || location != nil || timing != nil
      || availability != nil || alarms != nil || recurrenceRule != nil || calendarTarget != nil
  }
}
