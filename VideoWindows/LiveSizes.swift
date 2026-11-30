//
//  LiveSizes.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import CoreGraphics

/// How much to enlarge video (from the camera or a movie), on top of Image Sizing: 1x is the size Image Sizing gives (actual
/// size for Top Left and Center, filling the screen for Fit), 2x twice that, and so on.
nonisolated enum LiveSizes: Int, CaseIterable
{
    case x1 = 1
    case x2 = 2
    case x4 = 4
    case x8 = 8

    /// What the size is called in the menu: "1x", "2x" and so on.
    var Title: String
    {
        "\(rawValue)x"
    }

    /// How many times larger the picture is drawn.
    var Factor: CGFloat
    {
        CGFloat(rawValue)
    }
}
