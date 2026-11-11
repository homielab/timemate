//  Created by homielab.com

import Foundation

/// The part of the goal streak that lies in days the history no longer keeps.
/// When old sessions are dropped (see `SessionHistory.retentionDays`), the days
/// in a row that met each possible goal up to `throughDay` are saved here, so a
/// streak longer than the kept history still counts every day. Pure value logic.
///
/// The day is saved as a calendar date, not a moment: after a time-zone change the
/// same day still compares equal to the local "today" it was counted as.
struct GoalStreakCarry: Codable, Equatable {
  /// The last day the counts cover (the newest day touched by trimming).
  let throughDay: CalendarDay
  /// `streaks[goal - 1]`: the days in a row, ending on `throughDay`, with at least
  /// `goal` pomodoros, for every goal in `DailyGoal.range`. The goal isn't saved per
  /// day, so the carry knows the answer for any goal set later.
  let streaks: [Int]

  /// The carried days for `goal`; 0 with no goal or one the carry doesn't cover.
  func streak(goal: Int) -> Int {
    guard DailyGoal.range.contains(goal), goal - 1 < streaks.count else { return 0 }
    return max(0, streaks[goal - 1])
  }

  /// The carry through `day` from `records` (which must still hold every session
  /// after `previous.throughDay` up to the end of `day`), continuing `previous`
  /// when the run of reached days goes back to it. Without `previous` the run is
  /// counted from the oldest session in `records`.
  static func advanced(
    _ previous: GoalStreakCarry?, through day: Date,
    records: [SessionHistory.Record], calendar: Calendar
  ) -> GoalStreakCarry {
    let through = CalendarDay(day, in: calendar)
    var count = 0
    if let previous {
      count = previous.throughDay.days(to: through)
    } else if let oldest = records.filter({ $0.kind == .focus && $0.completed }).map(\.end).min() {
      let first = CalendarDay(oldest, in: calendar)
      if first <= through {
        count = first.days(to: through) + 1
      }
    }
    let days =
      count > 0
      ? SessionStatistics.days(
        from: records, endingOn: through.start(in: calendar), count: count, calendar: calendar)
      : []
    let streaks = DailyGoal.range.map { goal -> Int in
      let run = days.reversed()
        .prefix { DailyGoal.isReached(completed: $0.pomodoros, goal: goal) }.count
      return run == days.count ? run + (previous?.streak(goal: goal) ?? 0) : run
    }
    return GoalStreakCarry(throughDay: through, streaks: streaks)
  }

  // MARK: - Coding

  /// The calendar that turns a `throughDay` saved as a moment (older versions)
  /// into a day; `Calendar.current` when the decoder's `userInfo` has none.
  static let calendarUserInfoKey = CodingUserInfoKey(rawValue: "GoalStreakCarry.calendar")!

  private enum CodingKeys: String, CodingKey {
    case throughDay, streaks
  }

  init(throughDay: CalendarDay, streaks: [Int]) {
    self.throughDay = throughDay
    self.streaks = streaks
  }

  /// Reads `"throughDay": "2026-03-10"`, and the start-of-day moment
  /// (`"2026-03-09T17:00:00Z"`) older versions wrote. That moment is read as the
  /// day around its noon, so a carry saved before a time-zone change of up to
  /// 12 hours still names the same day.
  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    streaks = try container.decode([Int].self, forKey: .streaks)
    if let day = try? container.decode(CalendarDay.self, forKey: .throughDay) {
      throughDay = day
    } else {
      let start = try container.decode(Date.self, forKey: .throughDay)
      let calendar = decoder.userInfo[Self.calendarUserInfoKey] as? Calendar ?? .current
      throughDay = CalendarDay(start.addingTimeInterval(12 * 3600), in: calendar)
    }
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(throughDay, forKey: .throughDay)
    try container.encode(streaks, forKey: .streaks)
  }
}

/// A day on the calendar (Gregorian year, month, day), the same wherever the
/// user is. Saved as `"yyyy-MM-dd"`.
struct CalendarDay: Codable, Comparable, Hashable, CustomStringConvertible {
  let year: Int
  let month: Int
  let day: Int

  init(year: Int, month: Int, day: Int) {
    self.year = year
    self.month = month
    self.day = day
  }

  /// The day containing `date` in `calendar`'s time zone.
  init(_ date: Date, in calendar: Calendar) {
    let parts = Self.gregorian(calendar.timeZone).dateComponents(
      [.year, .month, .day], from: date)
    self.init(year: parts.year ?? 0, month: parts.month ?? 1, day: parts.day ?? 1)
  }

  /// The first moment of this day in `calendar`'s time zone.
  func start(in calendar: Calendar) -> Date {
    let gregorian = Self.gregorian(calendar.timeZone)
    let noon =
      gregorian.date(
        from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? Date()
    return gregorian.startOfDay(for: noon)
  }

  /// Whole days from this day to `other` (negative when `other` is earlier).
  func days(to other: CalendarDay) -> Int {
    let utc = Self.gregorian(TimeZone(identifier: "UTC")!)
    return utc.dateComponents([.day], from: start(in: utc), to: other.start(in: utc)).day ?? 0
  }

  static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
    (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
  }

  var description: String { String(format: "%04d-%02d-%02d", year, month, day) }

  init(from decoder: Decoder) throws {
    let text = try decoder.singleValueContainer().decode(String.self)
    let parts = text.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else {
      throw DecodingError.dataCorrupted(
        .init(codingPath: decoder.codingPath, debugDescription: "Not a yyyy-MM-dd day: \(text)"))
    }
    self.init(year: parts[0], month: parts[1], day: parts[2])
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(description)
  }

  private static func gregorian(_ timeZone: TimeZone) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    return calendar
  }
}
