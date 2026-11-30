//
//  TitleBarDrag.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import CoreGraphics

/// One drag of a portal window by its title bar: where the window goes as the mouse moves.
///
/// Positions are in AppKit's global coordinates (origin at the bottom left of the main screen, y up), so the window moves by
/// exactly as much as the mouse does.
nonisolated struct TitleBarDrag: Equatable
{
    /// The mouse's position when the drag started.
    let StartMouse: CGPoint
    /// The window's origin when the drag started.
    let StartOrigin: CGPoint

    /// The window's origin for the mouse at `Mouse`.
    func Origin(ForMouse Mouse: CGPoint) -> CGPoint
    {
        CGPoint(x: StartOrigin.x + Mouse.x - StartMouse.x, y: StartOrigin.y + Mouse.y - StartMouse.y)
    }
}
