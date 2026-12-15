//  Created by homielab.com

import Foundation

/// How the menu bar item draws its state icon.
enum MenuBarIconStyle: String, CaseIterable {
  /// White glyph on a pill in the session colour while a session runs.
  case colored
  /// The glyph in the menu bar's text colour, like other menu bar icons.
  case monochrome
  /// Monochrome, and no icon at all while a session runs: just the time.
  case hiddenWhileRunning

  var isColored: Bool { self == .colored }

  /// Whether the icon is drawn. It is hidden only while running and only when
  /// the time is shown, so the item never ends up empty.
  func showsIcon(state: PomodoroState, timeStyle: MenuBarTimeStyle) -> Bool {
    !(self == .hiddenWhileRunning && state == .active && timeStyle.showsTime)
  }

  static func resolved(stored: String?) -> MenuBarIconStyle {
    stored.flatMap(MenuBarIconStyle.init(rawValue:)) ?? .colored
  }

  static func current(_ defaults: UserDefaults = .standard) -> MenuBarIconStyle {
    resolved(stored: defaults.string(forKey: SettingsKey.menuBarIconStyle))
  }
}
