//
//  PortalLayoutTests.swift
//  VideoWindowsTests
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import CoreGraphics
import Testing
@testable import VideoWindows

/// Where the picture lies on the screens, and which part of it each portal shows. Rectangles are in AppKit's global coordinates:
/// origin at the bottom left of the main screen, y up.
struct PortalLayoutTests
{
    /// A main screen, and a second screen to its right.
    let Main = CGRect(x: 0, y: 0, width: 2000, height: 1000)
    let Right = CGRect(x: 2000, y: 0, width: 1000, height: 800)
    var Screens: [CGRect] { [Main, Right] }

    @Test func CurrentScreenIsTheScreenMostOfThePortalIsOn()
    {
        let MostlyOnRight = CGRect(x: 1900, y: 100, width: 400, height: 300)
        #expect(PortalLayout.Canvas(For: .CurrentScreen, ClientArea: MostlyOnRight, Screens: Screens) == Right)
    }

    @Test func APortalOffEveryScreenUsesTheMainScreen()
    {
        let OffScreen = CGRect(x: -5000, y: -5000, width: 100, height: 100)
        #expect(PortalLayout.Canvas(For: .CurrentScreen, ClientArea: OffScreen, Screens: Screens) == Main)
    }

    @Test func AllScreensSpansEveryScreen()
    {
        let Portal = CGRect(x: 100, y: 100, width: 400, height: 300)
        #expect(PortalLayout.Canvas(For: .AllScreens, ClientArea: Portal, Screens: Screens) == CGRect(x: 0, y: 0, width: 3000,
                                                                                                         height: 1000))
    }

    @Test func FitScalesThePictureToTheCanvasAndCentersIt()
    {
        // A 4000 × 1000 picture on a 2000 × 1000 canvas is halved to 2000 × 500, with 250 points above and below.
        let Picture = PortalLayout.MediaRect(ContentSize: CGSize(width: 4000, height: 1000), Canvas: Main, Sizing: .Fit, Scale: 2)
        #expect(Picture == CGRect(x: 0, y: 250, width: 2000, height: 500))
    }

    @Test func TopLeftIsActualSizeInTheTopLeftCorner()
    {
        // 800 × 400 pixels on a 2× screen is 400 × 200 points; the top of the canvas is y = 1000.
        let Picture = PortalLayout.MediaRect(ContentSize: CGSize(width: 800, height: 400), Canvas: Main, Sizing: .TopLeft, Scale: 2)
        #expect(Picture == CGRect(x: 0, y: 800, width: 400, height: 200))
    }

    @Test func CenterIsActualSizeInTheMiddle()
    {
        let Picture = PortalLayout.MediaRect(ContentSize: CGSize(width: 800, height: 400), Canvas: Main, Sizing: .Center, Scale: 2)
        #expect(Picture == CGRect(x: 800, y: 400, width: 400, height: 200))
    }

    @Test func LiveSizeEnlargesTopLeftFromTheTopLeftCorner()
    {
        // 800 × 400 pixels on a 2× screen is 400 × 200 points; at 4x, 1600 × 800, still hanging from the top left (y = 1000).
        let Picture = PortalLayout.MediaRect(ContentSize: CGSize(width: 800, height: 400), Canvas: Main, Sizing: .TopLeft, Scale: 2,
                                             Magnification: 4)
        #expect(Picture == CGRect(x: 0, y: 200, width: 1600, height: 800))
    }

    @Test func LiveSizeEnlargesCenterFromTheMiddle()
    {
        let Picture = PortalLayout.MediaRect(ContentSize: CGSize(width: 800, height: 400), Canvas: Main, Sizing: .Center, Scale: 2,
                                             Magnification: 2)
        #expect(Picture == CGRect(x: 600, y: 300, width: 800, height: 400))
    }

    @Test func LiveSizeEnlargesFitBeyondTheCanvas()
    {
        // Fit makes 4000 × 1000 into 2000 × 500; 8x makes that 16000 × 4000, centered on the canvas's middle (1000, 500).
        let Picture = PortalLayout.MediaRect(ContentSize: CGSize(width: 4000, height: 1000), Canvas: Main, Sizing: .Fit, Scale: 2,
                                             Magnification: 8)
        #expect(Picture == CGRect(x: -7000, y: -1500, width: 16000, height: 4000))
    }

    @Test func LiveSizesAreOneTwoFourAndEightTimes()
    {
        #expect(LiveSizes.allCases.map(\.Factor) == [1, 2, 4, 8])
        #expect(LiveSizes.allCases.map(\.Title) == ["1x", "2x", "4x", "8x"])
    }

    @Test func AnUnknownPictureSizeCoversTheCanvas()
    {
        #expect(PortalLayout.MediaRect(ContentSize: .zero, Canvas: Main, Sizing: .Fit, Scale: 2) == Main)
    }

    @Test func APortalDrawsThePictureShiftedByItsOwnPosition()
    {
        // The picture covers the main screen. A portal whose bottom left corner is at (300, 200) shows the picture from there,
        // so the picture's layer sits 300 left of and 200 below the portal's corner.
        let Portal = CGRect(x: 300, y: 200, width: 400, height: 300)
        #expect(PortalLayout.FrameInLayer(Media: Main, Area: Portal) == CGRect(x: -300, y: -200, width: 2000, height: 1000))
    }

    @Test func MovingAPortalMovesThePictureTheOtherWay()
    {
        let Before = PortalLayout.FrameInLayer(Media: Main, Area: CGRect(x: 300, y: 200, width: 400, height: 300))
        // 50 points right and 20 points up.
        let After = PortalLayout.FrameInLayer(Media: Main, Area: CGRect(x: 350, y: 220, width: 400, height: 300))
        #expect(After.minX == Before.minX - 50)
        #expect(After.minY == Before.minY - 20)
    }

    @Test func ResizingAPortalLeavesThePictureWhereItIsOnScreen()
    {
        // Growing the window to the right and upward keeps its bottom left corner, so the picture doesn't move.
        let Before = PortalLayout.FrameInLayer(Media: Main, Area: CGRect(x: 300, y: 200, width: 400, height: 300))
        let After = PortalLayout.FrameInLayer(Media: Main, Area: CGRect(x: 300, y: 200, width: 700, height: 500))
        #expect(After == Before)
    }
}
