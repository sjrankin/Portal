//
//  ScreenCoordinates.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import CoreGraphics

/// Converts between the Mac's two global screen coordinate systems. Both span every screen and have their origin at a corner of
/// the main screen (the one with the menu bar), so other screens can have negative coordinates.
///
/// - AppKit (`NSWindow`, `NSScreen`): origin at the bottom left of the main screen, y up.
/// - Core Graphics and ScreenCaptureKit (`CGWindowList`, `SCScreenshotManager`): origin at the top left of the main screen, y down.
enum ScreenCoordinates
{
    /// Converts a rectangle from AppKit's global coordinates to Core Graphics' (or back: the conversion is its own inverse).
    /// - Parameters:
    ///   - Rect: The rectangle.
    ///   - MainScreenHeight: The height of the main screen, `NSScreen.screens.first?.frame.height`.
    /// - Returns: The same rectangle with y measured down from the top of the main screen.
    static func Flipped(_ Rect: CGRect, MainScreenHeight: CGFloat) -> CGRect
    {
        CGRect(x: Rect.minX, y: MainScreenHeight - Rect.maxY, width: Rect.width, height: Rect.height)
    }
}
