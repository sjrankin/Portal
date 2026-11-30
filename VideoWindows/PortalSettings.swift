//
//  PortalSettings.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import Observation

/// The portal settings shared by the Portals menu, the main window and the settings window.
@MainActor @Observable final class PortalSettings
{
    /// The numbers of portal windows to choose from.
    static let CountRange = 1...12
    /// How many portal windows there are.
    var WindowCount: Int = 3
    /// True when roaming is on.
    var Roam: Bool = false
    /// Where the picture comes from, chosen in the Input menu or the main window's Input Source picker.
    var InputSource: InputSources = .Image
    /// How to size/fit the image to the screen.
    var ImageSizing: ImageSizings = .TopLeft
    /// Which screens the portals use (Portals > Behavior).
    var Behavior: PortalBehaviors = .CurrentScreen
    /// The numbers of the portal windows open now. Each portal window adds itself when it appears and removes itself when it closes.
    var OpenPortals: Set<Int> = []

    /// What a portal window does when the count changes: portals above the new count close, and the highest-numbered open portal
    /// opens any new ones above it, so windows are only ever added or removed at the high end.
    /// - Parameters:
    ///   - Number: The portal's number.
    ///   - NewCount: The new portal count.
    /// - Returns: Whether that portal should close, and which portals it should open.
    func CountChanged(ForPortal Number: Int, To NewCount: Int) -> (Close: Bool, Open: [Int])
    {
        if Number > NewCount
        {
            return (true, [])
        }
        guard Number == OpenPortals.max(), Number < NewCount else
        {
            return (false, [])
        }
        return (false, Array((Number + 1)...NewCount))
    }
}

