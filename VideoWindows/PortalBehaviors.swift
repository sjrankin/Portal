//
//  PortalBehaviors.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import Foundation

/// Which screens the portals use, chosen in Portals > Behavior. Only one applies at a time.
enum PortalBehaviors: String, CaseIterable
{
    /// The portals stay on the screen the app is on.
    case CurrentScreen = "Current Screen"
    /// The portals use every screen.
    case AllScreens = "All Screens"
}
