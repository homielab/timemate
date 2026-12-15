//  Created by homielab.com

import Foundation

/// Keys of the user-defaults-backed settings, shared by the settings UI, the
/// app delegate and the timer, so they can never drift apart on the raw strings.
enum SettingsKey {
  static let focusDuration = "focusDuration"
  static let shortBreakDuration = "shortBreakDuration"
  static let longBreakDuration = "longBreakDuration"
  static let longBreakInterval = "longBreakInterval"
  /// The old single switch; now only what an unset `autoStartBreaks` / `autoStartFocus` inherits.
  static let autoStartNextSession = "autoStartNextSession"
  /// Start a break by itself when the session before it ends; unset = `autoStartNextSession`.
  static let autoStartBreaks = "autoStartBreaks"
  /// Start a focus session by itself when the break before it ends; unset = `autoStartNextSession`.
  static let autoStartFocus = "autoStartFocus"
  static let keepBreakScreenOpen = "keepBreakScreenOpen"
  /// Sound after a focus session (`AlarmSound`); "None" plays nothing.
  static let alarmSound = "alarmSound"
  /// Sound after a break; unset = the same as `alarmSound`.
  static let breakEndSound = "breakEndSound"
  static let alarmVolume = "alarmVolume"
  static let notificationsEnabled = "notificationsEnabled"
  /// Mark session notifications time-sensitive so they show during a Focus mode.
  static let breakThroughFocus = "breakThroughFocus"
  static let alwaysVisible = "alwaysVisible"
  static let overlaySkipDelay = "overlaySkipDelay"
  static let backgroundColorHex = "backgroundColorHex"
  static let showProgressCircle = "showProgressCircle"
  /// Old on/off switch; read once to migrate to `menuBarTimeStyle`, then left alone.
  static let hideMenuBarTime = "hideMenuBarTime"
  static let menuBarTimeStyle = "menuBarTimeStyle"
  /// How the menu bar icon is drawn (`MenuBarIconStyle`); unset = colored.
  static let menuBarIconStyle = "menuBarIconStyle"
  static let hideDockIcon = "hideDockIcon"
  static let keepAwake = "keepAwake"
  /// Pause a running focus session when the Mac sleeps or the screen locks (off by default).
  static let pauseOnSleep = "pauseOnSleep"
  /// Resume a session paused by sleep or the lock when the user is back (off by default).
  static let resumeOnReturn = "resumeOnReturn"
  /// Minutes without input that pause a running focus session; 0 = off (the default).
  static let idlePauseMinutes = "idlePauseMinutes"
  /// Minutes before a focus session ends that a soft sound and a notification
  /// say so (`EndingSoonPolicy`); 0 = off (the default).
  static let endingSoonMinutes = "endingSoonMinutes"
  static let overlayEnabled = "overlayEnabled"
  static let overlaySkipFullscreen = "overlaySkipFullscreen"
  /// The break screen waits while another app keeps the display awake (a call, screen
  /// sharing, a video); off by default, since a video alone also does it.
  static let overlayWaitDuringCalls = "overlayWaitDuringCalls"
  static let autoStartOnLaunch = "autoStartOnLaunch"
  /// Open the popover also when the app starts at login (off by default).
  static let showTimerAtLogin = "showTimerAtLogin"
  /// Set once the app has started; its absence marks the first launch.
  static let hasLaunchedBefore = "hasLaunchedBefore"
  static let hotKeyStartPauseKeyCode = "hotKeyStartPauseKeyCode"
  static let hotKeyStartPauseModifiers = "hotKeyStartPauseModifiers"
  static let hotKeyStartPauseEnabled = "hotKeyStartPauseEnabled"
  static let hotKeySkipKeyCode = "hotKeySkipKeyCode"
  static let hotKeySkipModifiers = "hotKeySkipModifiers"
  static let hotKeySkipEnabled = "hotKeySkipEnabled"
  static let hotKeyResetKeyCode = "hotKeyResetKeyCode"
  static let hotKeyResetModifiers = "hotKeyResetModifiers"
  /// The Reset shortcut is off until the user turns it on.
  static let hotKeyResetEnabled = "hotKeyResetEnabled"
  static let hotKeyExtendKeyCode = "hotKeyExtendKeyCode"
  static let hotKeyExtendModifiers = "hotKeyExtendModifiers"
  /// The Add 5 Minutes shortcut is off until the user turns it on.
  static let hotKeyExtendEnabled = "hotKeyExtendEnabled"
  /// Pomodoros to finish per day (`DailyGoal`); 0 = no goal.
  static let dailyGoal = "dailyGoal"
  /// When the "daily goal reached" notification last went out, so it shows once a day.
  static let dailyGoalNotifiedAt = "dailyGoalNotifiedAt"
  /// The goal that notification was for, so a raised goal reached the same day notifies again.
  static let dailyGoalNotifiedGoal = "dailyGoalNotifiedGoal"
  /// A Saturday or Sunday that missed the daily goal doesn't break the goal streak.
  static let streakSkipsWeekends = "streakSkipsWeekends"
  /// Days shown in Settings → Statistics: 7 or 30 (`SessionStatistics.periodLengths`).
  static let statisticsDays = "statisticsDays"
  /// The timer's saved session (`TimerSnapshot` as JSON), restored at launch.
  static let timerSnapshot = "timerSnapshot"
  /// What the user works on in focus sessions (`SessionLabel`), saved with each one.
  static let sessionLabel = "sessionLabel"

  /// Registers default settings before the first read of any setting.
  static func registerDefaults(in defaults: UserDefaults = .standard) {
    defaults.register(defaults: [
      SettingsKey.overlayEnabled: true,
      SettingsKey.overlaySkipFullscreen: true,
      SettingsKey.overlayWaitDuringCalls: false,
      SettingsKey.notificationsEnabled: true,
      SettingsKey.breakThroughFocus: true,
      SettingsKey.keepAwake: false,
      SettingsKey.hideDockIcon: true,
      SettingsKey.alwaysVisible: false,
      SettingsKey.hotKeyStartPauseEnabled: true,
      SettingsKey.hotKeySkipEnabled: true,
      SettingsKey.showProgressCircle: true,
      SettingsKey.autoStartNextSession: true,
      SettingsKey.autoStartOnLaunch: false,
      SettingsKey.showTimerAtLogin: false,
      SettingsKey.keepBreakScreenOpen: true,
      SettingsKey.idlePauseMinutes: IdlePausePolicy.off,
      SettingsKey.endingSoonMinutes: EndingSoonPolicy.off,
      SettingsKey.dailyGoal: DailyGoal.off,
      SettingsKey.streakSkipsWeekends: false,
      SettingsKey.statisticsDays: SessionStatistics.weekLength,
    ])
  }
}
