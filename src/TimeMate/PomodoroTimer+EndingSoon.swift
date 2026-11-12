//  Created by homielab.com

import Combine
import Foundation

/// "Heads-up before focus ends" (`EndingSoonPolicy`): one soft sound and one
/// notification when the running focus session has the chosen minutes left.
extension PomodoroTimer {
  /// The "Heads-up before focus ends" minutes; `EndingSoonPolicy.off` when off.
  var endingSoonMinutes: Int {
    EndingSoonPolicy.sanitized(defaults.object(forKey: SettingsKey.endingSoonMinutes) as? Int)
  }

  /// Schedules the heads-up for the current state, or none. Called after every
  /// change of the session and of the settings, so pause, skip, reset, a break,
  /// a longer session or a new setting all replace the pending one. A session
  /// that is already inside the lead (one restored late, a setting raised
  /// mid-session) gets no heads-up: it comes only as the time runs through the lead.
  func updateEndingSoonWatch() {
    endingSoonWatch = nil
    guard state == .active, !isBreak, !isBreakPostponed, let endDate,
      let lead = EndingSoonPolicy.lead(minutes: endingSoonMinutes), !endingSoonSent
    else { return }
    let remaining = endDate.timeIntervalSince(now())
    guard remaining > 0 else { return }
    guard
      let delay = EndingSoonPolicy.delay(
        remaining: remaining, total: TimeInterval(totalDuration), lead: lead)
    else {
      if remaining <= lead { endingSoonSent = true }
      return
    }
    endingSoonWatch = scheduleEndingSoonCheck(delay) { [weak self] in self?.sendEndingSoon() }
  }

  /// The heads-up is due: sound and notification, once per session.
  func sendEndingSoon() {
    endingSoonWatch = nil
    guard state == .active, !isBreak, !endingSoonSent, let endDate,
      endDate.timeIntervalSince(now()) > 0
    else { return }
    endingSoonSent = true
    let sound = AlarmSound.alarmSound(in: defaults)
    if sound != AlarmSound.none {
      playSound(EndingSoonPolicy.soundName, Float(alarmVolume))
    }
    if notificationsEnabled {
      postNotification(EndingSoonPolicy.notificationRequest(minutes: endingSoonMinutes))
    }
  }
}
