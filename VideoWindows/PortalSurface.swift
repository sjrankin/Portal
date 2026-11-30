//
//  PortalSurface.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import SwiftUI

/// The part of the picture under a portal, kept lined up with the screen as the window moves or is resized. SwiftUI passes in
/// what to show and how; `PortalSurfaceView` does the positioning itself, in AppKit, so it keeps up with the window.
struct PortalSurface: NSViewRepresentable
{
    let Content: InputContent
    let ContentSize: CGSize
    let Behavior: PortalBehaviors
    let Sizing: ImageSizings
    /// How many times larger than `Sizing` alone to draw the picture.
    var Magnification: CGFloat = 1
    /// Called with the portal's area on screen (AppKit global coordinates) whenever it changes.
    var OnAreaChange: ((CGRect) -> Void)? = nil

    func makeNSView(context: Context) -> PortalSurfaceView
    {
        let Surface = PortalSurfaceView()
        updateNSView(Surface, context: context)
        return Surface
    }

    func updateNSView(_ nsView: PortalSurfaceView, context: Context)
    {
        nsView.OnAreaChange = OnAreaChange
        nsView.Behavior = Behavior
        nsView.Sizing = Sizing
        nsView.Magnification = Magnification
        nsView.ContentSize = ContentSize
        nsView.Content = Content
    }
}
