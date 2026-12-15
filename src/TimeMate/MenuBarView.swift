//  Created by homielab.com

import AppKit
import SwiftUI

/// Layout and appearance decisions for the menu bar item.
enum MenuBarLayout {
  /// Without the icon the item shrinks to the time alone.
  static func width(style: MenuBarTimeStyle, showsIcon: Bool = true) -> CGFloat {
    switch style {
    case .minutesSeconds: return showsIcon ? 90 : 66
    case .minutesOnly: return showsIcon ? 64 : 48
    case .iconOnly: return 24
    }
  }

  static func iconName(state: PomodoroState, sessionType: SessionType) -> String {
    switch state {
    case .paused:
      return "pause.circle.fill"
    case .idle:
      return "timer"
    case .active:
      return sessionType == .focus
        ? "play.circle.fill" : sessionType.style.iconName
    }
  }

  static func accentColor(state: PomodoroState, sessionType: SessionType) -> Color {
    if state == .paused {
      return .orange
    }
    let activeColor = sessionType.style.color

    if sessionType == .shortBreak || sessionType == .longBreak {
      return activeColor.opacity(0.8)
    }
    return activeColor
  }

  /// The fill behind the icon: the session colour while running, none otherwise.
  /// With Increase Contrast there is no fill: the icon is drawn in one colour,
  /// like a template image, because white on a coloured pill loses contrast.
  /// A monochrome icon (`colored` false) never has a pill.
  static func pillFill(
    state: PomodoroState, sessionType: SessionType, increaseContrast: Bool, colored: Bool = true
  ) -> Color? {
    guard state == .active, !increaseContrast, colored else { return nil }
    return accentColor(state: state, sessionType: sessionType)
  }

  /// With Increase Contrast a running session keeps its pill as an outline in
  /// the menu bar's text colour, so running still looks different from paused.
  static func pillOutline(
    state: PomodoroState, increaseContrast: Bool, colored: Bool = true
  ) -> Color? {
    state == .active && increaseContrast && colored ? Color(nsColor: .headerTextColor) : nil
  }

  static func iconColor(
    state: PomodoroState, increaseContrast: Bool, colored: Bool = true
  ) -> Color {
    state == .active && !increaseContrast && colored ? .white : Color(nsColor: .headerTextColor)
  }

  /// The time text sits outside the accent pill (which only backs the icon), so it
  /// follows the menu bar's own text colour in every state.
  static func foregroundColor(state: PomodoroState) -> Color {
    Color(nsColor: .headerTextColor)
  }
}

// MARK: - Pass-through hosting view for menu bar (allows clicks to reach NSStatusBarButton)
// NOTE: Using AnyView instead of a generic parameter to work around a Swift 6.2 compiler crash
// in the SIL optimizer (EarlyPerfInliner) when processing the deinit of generic NSHostingView subclasses.
class PassThroughHostingView: NSHostingView<AnyView> {
  override func hitTest(_ point: NSPoint) -> NSView? {
    // Return nil so that clicks pass through to the underlying NSStatusBarButton
    return nil
  }
}

struct MenuBarView: View {
  /// Not the timer itself: that would redraw the menu bar twice every tick.
  @ObservedObject var model: MenuBarModel
  let style: MenuBarTimeStyle
  var iconStyle = MenuBarIconStyle.colored

  static func width(style: MenuBarTimeStyle) -> CGFloat {
    MenuBarLayout.width(style: style)
  }

  @Environment(\.colorSchemeContrast) private var contrast

  private var foregroundColor: Color {
    MenuBarLayout.foregroundColor(state: model.state)
  }

  /// The environment follows the system setting live; the workspace flag covers a
  /// menu bar appearance that doesn't carry it.
  private var increaseContrast: Bool {
    contrast == .increased || NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
  }

  var body: some View {
    // The status item button carries the VoiceOver label (time included), so
    // its drawing stays out of the accessibility tree.
    let showsIcon = iconStyle.showsIcon(state: model.state, timeStyle: style)
    HStack(spacing: 4) {
      if showsIcon {
        MenuBarIcon(
          state: model.state, sessionType: model.currentSessionType,
          increaseContrast: increaseContrast, colored: iconStyle.isColored)
      }

      if style.showsTime {
        Text(style.text(seconds: model.timeRemaining))
          .font(.system(size: NSFont.systemFontSize + 1, design: .monospaced).weight(.bold))
          .foregroundColor(foregroundColor)
      }
    }
    .frame(
      width: MenuBarLayout.width(style: style, showsIcon: showsIcon),
      height: NSStatusBar.system.thickness,
      alignment: .center
    )
    .accessibilityHidden(true)
  }
}

/// The state icon of the menu bar item, with its pill while a session runs.
struct MenuBarIcon: View {
  let state: PomodoroState
  let sessionType: SessionType
  let increaseContrast: Bool
  var colored = true

  var body: some View {
    Image(systemName: MenuBarLayout.iconName(state: state, sessionType: sessionType))
      .font(.system(size: NSFont.systemFontSize + 2))
      .padding(.horizontal, 4)
      .background(
        RoundedRectangle(cornerRadius: 4)
          .fill(
            MenuBarLayout.pillFill(
              state: state, sessionType: sessionType, increaseContrast: increaseContrast,
              colored: colored)
              ?? .clear)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 4)
          .strokeBorder(
            MenuBarLayout.pillOutline(
              state: state, increaseContrast: increaseContrast, colored: colored)
              ?? .clear, lineWidth: 1)
      )
      .foregroundColor(
        MenuBarLayout.iconColor(
          state: state, increaseContrast: increaseContrast, colored: colored))
  }
}
