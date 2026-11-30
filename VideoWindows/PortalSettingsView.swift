//
//  PortalSettingsView.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import SwiftUI

/// The portal settings window, opened from Portals > Settings…. Its contents are still to be decided.
struct PortalSettingsView: View
{
    /// The ID of the window scene that shows this view.
    static let WindowID = "PortalSettings"

    @Environment(PortalSettings.self) private var Portal

    var body: some View
    {
        ContentUnavailableView("Portal Settings", systemImage: "gearshape",
                               description: Text("Settings for the portal windows will go here."))
            .frame(minWidth: 400, minHeight: 300)
    }
}

#Preview
{
    PortalSettingsView()
        .environment(PortalSettings())
}
