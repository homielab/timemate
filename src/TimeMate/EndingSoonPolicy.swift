//  Created by homielab.com

import Foundation
import UserNotifications

/// "Heads-up before focus ends": once, a set number of minutes before a focus
/// session ends, a soft sound and a notification let the user reach a good
/// stopping point. Never during a break, and not for a session no longer than
/// the heads-up itself.
enum EndingSoonPolicy {
  /// The setting when off (the default).
  static let off = 0
  /// Minutes Settings offers; `off` first.
  static let choices = [off, 1, 2, 5]
  /// Stored values outside `choices` are clamped into this range.
  static let validRange = 1...60
  /// The system sound of the heads-up: the shortest and softest of the sounds
  /// the app offers. Silent when the alarm sound is "None".
  static let soundName = "Tink"
  /// Identifier of the heads-up notification; a new one replaces the old.
  static let notificationIdentifier = "com.homielab.timemate.endingSoon"

  /// The stored minutes; `off` when unset, zero or negative.
  static func sanitized(_ stored: Int?) -> Int {
    guard let stored, stored > off else { return off }
    return min(max(stored, validRange.lowerBound), validRange.upperBound)
  }

  /// Seconds before the end of a focus session at which the heads-up comes;
  /// `nil` when off. Debug builds count minutes as seconds, like the session lengths.
  static func lead(minutes: Int) -> TimeInterval? {
    let minutes = sanitized(minutes)
    guard minutes != off else { return nil }
    return TimeInterval(PomodoroTimer.seconds(forMinutes: minutes))
  }

  /// Seconds from now until the heads-up is due, for a session of `total`
  /// seconds with `remaining` left; `nil` when none is due: the session is no
  /// longer than the lead, or is already inside it.
  static func delay(remaining: TimeInterval, total: TimeInterval, lead: TimeInterval)
    -> TimeInterval?
  {
    guard total > lead, remaining > lead else { return nil }
    return remaining - lead
  }

  /// The notification: "Focus ends in 2 min". Not time-sensitive, no buttons, no
  /// sound of its own (the soft sound plays separately).
  static func notificationContent(minutes: Int) -> UNMutableNotificationContent {
    let content = UNMutableNotificationContent()
    content.title = "TimeMate"
    let length = String(format: NSLocalizedString("%lld min", comment: "Minutes"), minutes)
    content.subtitle = String(
      format: NSLocalizedString("Focus ends in %@", comment: "Heads-up notification"), length)
    content.body = NSLocalizedString(
      "Time to reach a good stopping point.", comment: "Heads-up notification body")
    content.sound = nil
    content.threadIdentifier = SessionNotification.threadIdentifier
    content.interruptionLevel = .active
    return content
  }

  static func notificationRequest(minutes: Int) -> UNNotificationRequest {
    UNNotificationRequest(
      identifier: notificationIdentifier, content: notificationContent(minutes: minutes),
      trigger: nil)
  }
}
