//
//  PortalSettingsTests.swift
//  VideoWindowsTests
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import CoreGraphics
import Testing
@testable import VideoWindows

/// Which pictures Live Size enlarges.
@MainActor
struct PortalSettingsTests
{
    @Test func LiveSizeEnlargesLiveVideo()
    {
        let Settings = PortalSettings()
        Settings.LiveSize = .x4
        #expect(Settings.Magnification(For: .LiveVideo) == 4)
    }

    @Test func LiveSizeEnlargesMovies()
    {
        let Settings = PortalSettings()
        Settings.LiveSize = .x2
        #expect(Settings.Magnification(For: .Movie) == 2)
    }

    @Test func LiveSizeLeavesStillImagesAndNothingAlone()
    {
        let Settings = PortalSettings()
        Settings.LiveSize = .x8
        #expect(Settings.Magnification(For: .Image) == 1)
        #expect(Settings.Magnification(For: nil) == 1)
    }

    @Test func LiveSizeStartsAtActualSize()
    {
        #expect(PortalSettings().LiveSize == .x1)
    }
}
