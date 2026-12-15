//  Created by homielab.com

import AppKit
import SwiftUI
import XCTest

@testable import TimeMate

final class MenuBarLayoutTests: XCTestCase {
  func testWidthForEachStyle() {
    XCTAssertEqual(MenuBarLayout.width(style: .iconOnly), 24)
    XCTAssertEqual(MenuBarLayout.width(style: .minutesSeconds), 90)
    XCTAssertEqual(MenuBarLayout.width(style: .minutesOnly), 64)
    XCTAssertEqual(MenuBarView.width(style: .iconOnly), 24)
    XCTAssertEqual(MenuBarView.width(style: .minutesSeconds), 90)
    XCTAssertGreaterThan(MenuBarLayout.width(style: .minutesOnly), 24)
    XCTAssertLessThan(MenuBarLayout.width(style: .minutesOnly), 90)
  }

  func testWidthWithoutTheIconIsNarrowerButIconOnlyKeepsIt() {
    XCTAssertLessThan(
      MenuBarLayout.width(style: .minutesSeconds, showsIcon: false),
      MenuBarLayout.width(style: .minutesSeconds))
    XCTAssertLessThan(
      MenuBarLayout.width(style: .minutesOnly, showsIcon: false),
      MenuBarLayout.width(style: .minutesOnly))
    XCTAssertEqual(MenuBarLayout.width(style: .iconOnly, showsIcon: false), 24)
  }

  func testIconIsHiddenOnlyWhileRunningWithTheTimeShown() {
    for state in [PomodoroState.idle, .paused, .active] {
      for time in MenuBarTimeStyle.allCases {
        XCTAssertTrue(MenuBarIconStyle.colored.showsIcon(state: state, timeStyle: time))
        XCTAssertTrue(MenuBarIconStyle.monochrome.showsIcon(state: state, timeStyle: time))
        XCTAssertEqual(
          MenuBarIconStyle.hiddenWhileRunning.showsIcon(state: state, timeStyle: time),
          !(state == .active && time.showsTime))
      }
    }
  }

  func testIconStyleDefaultsToColored() {
    XCTAssertEqual(MenuBarIconStyle.resolved(stored: nil), .colored)
    XCTAssertEqual(MenuBarIconStyle.resolved(stored: "bogus"), .colored)
    XCTAssertEqual(MenuBarIconStyle.resolved(stored: "monochrome"), .monochrome)
    XCTAssertEqual(
      MenuBarIconStyle.resolved(stored: "hiddenWhileRunning"), .hiddenWhileRunning)
  }

  func testMonochromeIconHasNoPillAndUsesTheMenuBarTextColour() {
    let text = Color(nsColor: .headerTextColor)
    for state in [PomodoroState.active, .idle, .paused] {
      for contrast in [false, true] {
        XCTAssertNil(
          MenuBarLayout.pillFill(
            state: state, sessionType: .focus, increaseContrast: contrast, colored: false))
        XCTAssertNil(
          MenuBarLayout.pillOutline(state: state, increaseContrast: contrast, colored: false))
        XCTAssertEqual(
          MenuBarLayout.iconColor(state: state, increaseContrast: contrast, colored: false), text)
      }
    }
  }

  func testIconNameForStates() {
    XCTAssertEqual(
      MenuBarLayout.iconName(state: .paused, sessionType: .focus), "pause.circle.fill")
    XCTAssertEqual(
      MenuBarLayout.iconName(state: .paused, sessionType: .shortBreak), "pause.circle.fill")
    XCTAssertEqual(MenuBarLayout.iconName(state: .idle, sessionType: .focus), "timer")
    XCTAssertEqual(MenuBarLayout.iconName(state: .idle, sessionType: .shortBreak), "timer")
    XCTAssertEqual(
      MenuBarLayout.iconName(state: .active, sessionType: .focus), "play.circle.fill")
    XCTAssertEqual(
      MenuBarLayout.iconName(state: .active, sessionType: .shortBreak),
      SessionType.shortBreak.style.iconName)
    XCTAssertEqual(
      MenuBarLayout.iconName(state: .active, sessionType: .longBreak),
      SessionType.longBreak.style.iconName)
  }

  func testColorsForStates() {
    XCTAssertEqual(MenuBarLayout.accentColor(state: .paused, sessionType: .focus), .orange)
    XCTAssertEqual(
      MenuBarLayout.accentColor(state: .active, sessionType: .focus), SessionType.focus.style.color)
    XCTAssertEqual(
      MenuBarLayout.accentColor(state: .active, sessionType: .shortBreak),
      SessionType.shortBreak.style.color.opacity(0.8))
    XCTAssertEqual(
      MenuBarLayout.accentColor(state: .active, sessionType: .longBreak),
      SessionType.longBreak.style.color.opacity(0.8))

    for state in [PomodoroState.active, .idle, .paused] {
      XCTAssertEqual(
        MenuBarLayout.foregroundColor(state: state), Color(nsColor: .headerTextColor))
      XCTAssertNotEqual(MenuBarLayout.foregroundColor(state: state), .white)
    }
  }

  // MARK: - Increase Contrast

  func testRunningPillIsColouredOnlyWithoutIncreaseContrast() {
    for type in [SessionType.focus, .shortBreak, .longBreak] {
      XCTAssertEqual(
        MenuBarLayout.pillFill(state: .active, sessionType: type, increaseContrast: false),
        MenuBarLayout.accentColor(state: .active, sessionType: type))
      XCTAssertNil(
        MenuBarLayout.pillFill(state: .active, sessionType: type, increaseContrast: true))
      for state in [PomodoroState.idle, .paused] {
        for contrast in [false, true] {
          XCTAssertNil(
            MenuBarLayout.pillFill(state: state, sessionType: type, increaseContrast: contrast))
        }
      }
    }
  }

  func testIncreaseContrastDrawsTheIconInTheMenuBarTextColour() {
    let text = Color(nsColor: .headerTextColor)
    XCTAssertEqual(MenuBarLayout.iconColor(state: .active, increaseContrast: false), .white)
    XCTAssertEqual(MenuBarLayout.iconColor(state: .active, increaseContrast: true), text)
    XCTAssertEqual(MenuBarLayout.pillOutline(state: .active, increaseContrast: true), text)
    XCTAssertNil(MenuBarLayout.pillOutline(state: .active, increaseContrast: false))
    for state in [PomodoroState.idle, .paused] {
      for contrast in [false, true] {
        XCTAssertEqual(MenuBarLayout.iconColor(state: state, increaseContrast: contrast), text)
        XCTAssertNil(MenuBarLayout.pillOutline(state: state, increaseContrast: contrast))
      }
    }
  }

  /// Renders the running icon: coloured pixels without Increase Contrast, none with it.
  /// (Focus uses the system accent colour, which may be graphite, so only the
  /// breaks are checked for colour.)
  @MainActor
  func testRenderedRunningIconIsMonochromeWithIncreaseContrast() throws {
    for type in [SessionType.shortBreak, .longBreak] {
      XCTAssertGreaterThan(
        try colouredPixels(MenuBarIcon(state: .active, sessionType: type, increaseContrast: false)),
        20)
    }
    for type in [SessionType.focus, .shortBreak, .longBreak] {
      XCTAssertEqual(
        try colouredPixels(MenuBarIcon(state: .active, sessionType: type, increaseContrast: true)),
        0)
      XCTAssertEqual(
        try colouredPixels(
          MenuBarIcon(state: .active, sessionType: type, increaseContrast: false, colored: false)),
        0)
    }
  }

  /// Visible pixels whose channels differ enough to read as a colour, not grey.
  @MainActor
  private func colouredPixels(_ icon: MenuBarIcon) throws -> Int {
    let renderer = ImageRenderer(content: icon.frame(width: 30, height: 22))
    renderer.scale = 2
    let image = try XCTUnwrap(renderer.cgImage)
    let bitmap = NSBitmapImageRep(cgImage: image)
    var count = 0
    for x in 0..<bitmap.pixelsWide {
      for y in 0..<bitmap.pixelsHigh {
        guard let colour = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB),
          colour.alphaComponent > 0.5
        else { continue }
        let channels = [colour.redComponent, colour.greenComponent, colour.blueComponent]
        if channels.max()! - channels.min()! > 0.25 { count += 1 }
      }
    }
    return count
  }
}
