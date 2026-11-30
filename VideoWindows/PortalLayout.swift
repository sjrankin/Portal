//
//  PortalLayout.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import CoreGraphics

/// Where the picture lies on the screens, and which part of it each portal shows.
///
/// The picture is laid out over the screen (or all screens) as if it were the desktop background, but nobody sees it there: each
/// portal window shows only the part of it under the window's client area. All rectangles here are in AppKit's global screen
/// coordinates (origin at the bottom left of the main screen, y up), except `FrameInLayer`'s result, which is relative to the
/// portal.
nonisolated enum PortalLayout
{
    /// The area the picture is laid out over.
    /// - Parameters:
    ///   - Behavior: `.CurrentScreen` for the screen the portal is on, `.AllScreens` for the area spanned by every screen.
    ///   - ClientArea: The portal's client area.
    ///   - Screens: The frames of the screens, main screen first.
    /// - Returns: The area; the client area itself if there are no screens.
    static func Canvas(For Behavior: PortalBehaviors, ClientArea: CGRect, Screens: [CGRect]) -> CGRect
    {
        guard let First = Screens.first else
        {
            return ClientArea
        }
        switch Behavior
        {
            case .AllScreens:
                return Screens.dropFirst().reduce(First) { $0.union($1) }
            case .CurrentScreen:
                return ScreenUnder(ClientArea, Screens: Screens) ?? First
        }
    }

    /// The screen most of an area is on, or `nil` if it isn't on any.
    static func ScreenUnder(_ Area: CGRect, Screens: [CGRect]) -> CGRect?
    {
        let Overlaps = Screens.map { (Screen: $0, Overlap: Overlap(of: $0, With: Area)) }
        guard let Best = Overlaps.max(by: { $0.Overlap < $1.Overlap }), Best.Overlap > 0 else
        {
            return nil
        }
        return Best.Screen
    }

    /// Where the picture lies on the canvas.
    /// - Parameters:
    ///   - ContentSize: The picture's size in pixels.
    ///   - Canvas: The area it's laid out over.
    ///   - Sizing: `.TopLeft` and `.Center` show it at actual size (one picture pixel to one screen pixel) in the canvas's top left
    ///     corner or middle; `.Fit` scales it to fit the canvas, keeping its proportions, and centers it.
    ///   - Scale: Screen pixels per point (the screen's backing scale factor), used for actual size.
    ///   - Magnification: How many times larger to draw the picture than `Sizing` alone gives (Live Size, for video).
    ///     `.TopLeft` grows from the top left corner; `.Center` and `.Fit` grow from the middle.
    /// - Returns: The picture's rectangle; the whole canvas if the picture's size isn't known yet.
    static func MediaRect(ContentSize: CGSize, Canvas: CGRect, Sizing: ImageSizings, Scale: CGFloat,
                          Magnification: CGFloat = 1) -> CGRect
    {
        guard ContentSize.width > 0, ContentSize.height > 0, Scale > 0, Magnification > 0 else
        {
            return Canvas
        }
        // Points per picture pixel.
        let Factor: CGFloat
        switch Sizing
        {
            case .TopLeft, .Center:
                Factor = Magnification / Scale
            case .Fit:
                Factor = Magnification * min(Canvas.width / ContentSize.width, Canvas.height / ContentSize.height)
        }
        let Size = CGSize(width: ContentSize.width * Factor, height: ContentSize.height * Factor)
        switch Sizing
        {
            case .TopLeft:
                // AppKit's y goes up, so the top of the canvas is its maxY.
                return CGRect(x: Canvas.minX, y: Canvas.maxY - Size.height, width: Size.width, height: Size.height)
            case .Center, .Fit:
                return Centered(Size, In: Canvas)
        }
    }

    /// Where to put the picture's layer inside a portal so the portal shows what's under it.
    /// - Parameters:
    ///   - Media: The picture's rectangle on screen, from `MediaRect`.
    ///   - Area: The portal view's area on screen.
    /// - Returns: The picture's rectangle in the portal view's layer (origin at the view's bottom left, y up, like the screen),
    ///   mostly outside the view; the view clips it.
    static func FrameInLayer(Media: CGRect, Area: CGRect) -> CGRect
    {
        Media.offsetBy(dx: -Area.minX, dy: -Area.minY)
    }

    /// A size centered in a rectangle.
    private static func Centered(_ Size: CGSize, In Area: CGRect) -> CGRect
    {
        CGRect(x: Area.midX - Size.width / 2, y: Area.midY - Size.height / 2, width: Size.width, height: Size.height)
    }

    /// The area two rectangles share.
    private static func Overlap(of A: CGRect, With B: CGRect) -> CGFloat
    {
        let Shared = A.intersection(B)
        return Shared.isNull ? 0 : Shared.width * Shared.height
    }
}
