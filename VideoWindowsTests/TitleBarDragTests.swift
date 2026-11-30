//
//  TitleBarDragTests.swift
//  VideoWindowsTests
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import CoreGraphics
import Testing
@testable import VideoWindows

/// Where a portal window goes as its title bar is dragged.
struct TitleBarDragTests
{
    let Drag = TitleBarDrag(StartMouse: CGPoint(x: 500, y: 700), StartOrigin: CGPoint(x: 300, y: 400))

    @Test func TheWindowStaysPutUntilTheMouseMoves()
    {
        #expect(Drag.Origin(ForMouse: CGPoint(x: 500, y: 700)) == CGPoint(x: 300, y: 400))
    }

    @Test func TheWindowMovesExactlyAsFarAsTheMouse()
    {
        // 120 points right and 45 points down.
        #expect(Drag.Origin(ForMouse: CGPoint(x: 620, y: 655)) == CGPoint(x: 420, y: 355))
    }

    @Test func TheWindowCanMoveOntoAScreenToTheLeft()
    {
        #expect(Drag.Origin(ForMouse: CGPoint(x: -100, y: 700)) == CGPoint(x: -300, y: 400))
    }
}
