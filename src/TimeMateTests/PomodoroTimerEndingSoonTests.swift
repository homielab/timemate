//  Created by homielab.com

import XCTest

@testable import TimeMate

/// "Heads-up before focus ends" on `PomodoroTimer`, with the heads-ups
/// collected by `TimerTestCase`. Debug builds count minutes as seconds.
final class PomodoroTimerEndingSoonTests: TimerTestCase {
  private let lead = 2

  /// A focus timer of `focus` seconds with the heads-up `lead` seconds before the end.
  private func makeRunningTimer(focus: Int = 20, minutes: Int? = nil, notify: Bool = true) {
    defaults.set(minutes ?? lead, forKey: SettingsKey.endingSoonMinutes)
    timer = makeTimer(focus: focus)
    defaults.set(notify, forKey: SettingsKey.notificationsEnabled)
    timer.startTimer()
  }

  /// The heads-up sounds and notifications, apart from the end-of-session alarm.
  private var headsUpSounds: [String] { playedSounds.filter { $0 == EndingSoonPolicy.soundName } }
  private var headsUpRequests: [String] {
    postedRequests.map(\.identifier).filter { $0 == EndingSoonPolicy.notificationIdentifier }
  }

  func testOffByDefaultSchedulesNothing() {
    SettingsKey.registerDefaults(in: defaults)
    timer = makeTimer(focus: 20)
    XCTAssertEqual(timer.endingSoonMinutes, EndingSoonPolicy.off)
    timer.startTimer()
    XCTAssertTrue(endingSoonChecks.isEmpty)
    runTicks(timer, 19)
    XCTAssertTrue(headsUpSounds.isEmpty)
  }

  func testFiresOnceWhenTheLeadIsReached() {
    makeRunningTimer()
    XCTAssertEqual(endingSoonChecks.count, 1)
    XCTAssertEqual(endingSoonChecks.first?.delay, 18)
    runEndingSoonCheck()
    XCTAssertEqual(timer.secondsRemaining, lead)
    XCTAssertEqual(headsUpSounds, [EndingSoonPolicy.soundName])
    XCTAssertEqual(headsUpRequests, [EndingSoonPolicy.notificationIdentifier])
    // Later changes of the session don't send it again.
    runTicks(timer, 1)
    timer.handleDefaultsChange()
    XCTAssertTrue(endingSoonChecks.isEmpty)
    XCTAssertEqual(headsUpSounds.count, 1)
  }

  func testNotificationNeedsNotificationsEnabled() {
    makeRunningTimer(notify: false)
    runEndingSoonCheck()
    XCTAssertEqual(headsUpSounds.count, 1)
    XCTAssertTrue(headsUpRequests.isEmpty)
  }

  func testNoSoundWhenTheAlarmSoundIsNone() {
    makeRunningTimer()
    defaults.set(AlarmSound.none, forKey: SettingsKey.alarmSound)
    runEndingSoonCheck()
    XCTAssertTrue(headsUpSounds.isEmpty)
    XCTAssertEqual(headsUpRequests.count, 1)
  }

  func testNotForASessionNoLongerThanTheLead() {
    makeRunningTimer(focus: lead)
    XCTAssertTrue(endingSoonChecks.isEmpty)
    runTicks(timer, lead)
    XCTAssertTrue(headsUpSounds.isEmpty)
    XCTAssertTrue(headsUpRequests.isEmpty)
  }

  func testPauseCancelsAndResumeSchedulesAgain() {
    makeRunningTimer()
    runTicks(timer, 5)
    timer.pauseTimer()
    XCTAssertTrue(endingSoonChecks.isEmpty)
    timer.startTimer()
    XCTAssertEqual(endingSoonChecks.count, 1)
    XCTAssertEqual(endingSoonChecks.first?.delay, 13)
    runEndingSoonCheck()
    XCTAssertEqual(timer.secondsRemaining, lead)
    XCTAssertEqual(headsUpSounds.count, 1)
  }

  func testResumeAfterItFiredDoesNotFireAgain() {
    makeRunningTimer()
    runEndingSoonCheck()
    timer.pauseTimer()
    timer.startTimer()
    XCTAssertTrue(endingSoonChecks.isEmpty)
    XCTAssertEqual(headsUpSounds.count, 1)
  }

  func testResumeInsideTheLeadNeverFires() {
    makeRunningTimer()
    runTicks(timer, 19)
    timer.pauseTimer()
    timer.startTimer()
    XCTAssertTrue(endingSoonChecks.isEmpty)
    runTicks(timer, 1)
    XCTAssertTrue(headsUpSounds.isEmpty)
  }

  func testSkipAndResetCancel() {
    makeRunningTimer()
    timer.skipSession()
    XCTAssertTrue(endingSoonChecks.isEmpty)
    makeRunningTimer()
    _ = timer.stopTimer()
    XCTAssertTrue(endingSoonChecks.isEmpty)
    XCTAssertTrue(headsUpSounds.isEmpty)
  }

  func testNotDuringBreaks() {
    makeRunningTimer(focus: 3)
    timer.skipSession()
    XCTAssertTrue(timer.isBreak)
    timer.startTimer()
    XCTAssertTrue(endingSoonChecks.isEmpty)
    defaults.set(5, forKey: SettingsKey.shortBreakDuration)
    defaults.set(1, forKey: SettingsKey.endingSoonMinutes)
    timer.handleDefaultsChange()
    XCTAssertTrue(endingSoonChecks.isEmpty)
  }

  func testNextSessionGetsItsOwnHeadsUp() {
    makeRunningTimer(focus: 6)
    runEndingSoonCheck()
    finishSession(timer)
    timer.skipSession()
    XCTAssertTrue(timer.isBreak)
    timer.skipSession()
    timer.startTimer()
    XCTAssertEqual(endingSoonChecks.count, 1)
    runEndingSoonCheck()
    XCTAssertEqual(headsUpSounds.count, 2)
  }

  func testExtendingMovesTheHeadsUp() {
    makeRunningTimer()
    XCTAssertTrue(timer.extend(by: 1))
    XCTAssertEqual(endingSoonChecks.count, 1)
    XCTAssertEqual(endingSoonChecks.first?.delay, 19)
  }

  func testChangingTheSettingReplacesTheHeadUp() {
    makeRunningTimer()
    defaults.set(EndingSoonPolicy.off, forKey: SettingsKey.endingSoonMinutes)
    timer.handleDefaultsChange()
    XCTAssertTrue(endingSoonChecks.isEmpty)
    defaults.set(5, forKey: SettingsKey.endingSoonMinutes)
    timer.handleDefaultsChange()
    XCTAssertEqual(endingSoonChecks.first?.delay, 15)
  }

  func testRaisingTheSettingInsideTheNewLeadDoesNotFire() {
    makeRunningTimer(minutes: 1)
    runTicks(timer, 17)
    defaults.set(5, forKey: SettingsKey.endingSoonMinutes)
    timer.handleDefaultsChange()
    XCTAssertTrue(endingSoonChecks.isEmpty)
    runTicks(timer, 3)
    XCTAssertTrue(headsUpSounds.isEmpty)
  }

  func testRelaunchInsideTheLeadStaysQuiet() {
    makeRunningTimer()
    runTicks(timer, 5)
    timer.handleWillTerminate()
    timer = relaunch(after: 14, focus: 20)
    XCTAssertTrue(endingSoonChecks.isEmpty)
  }

  func testSanitizedAndChoices() {
    XCTAssertEqual(EndingSoonPolicy.sanitized(nil), EndingSoonPolicy.off)
    XCTAssertEqual(EndingSoonPolicy.sanitized(-3), EndingSoonPolicy.off)
    XCTAssertEqual(EndingSoonPolicy.sanitized(500), 60)
    XCTAssertEqual(EndingSoonPolicy.choices, [0, 1, 2, 5])
  }
}
