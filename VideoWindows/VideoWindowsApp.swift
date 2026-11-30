//
//  VideoWindowsApp.swift
//  VideoWindows
//
//  Created by Stuart Rankin on 11/30/26.
//

import SwiftUI

@main
struct VideoWindowsApp: App {
    /// The portal settings, shared by the menu bar and every window.
    @State private var Portal = PortalSettings()
    /// The picture the portals show, chosen in the Input menu. It starts as the built-in test image.
    @State private var Media = InputMedia.WithTestImage()

    var body: some Scene {
        // The title shows in the window's title bar and in the Window menu.
        WindowGroup("Portal") {
            ContentView()
                .environment(Portal)
        }
        .commands
        {
            PortalCommands(Portal: Portal, Media: Media)
        }

        // Portals > Settings… opens this window; there is only ever one.
        Window("Portal Settings", id: PortalSettingsView.WindowID)
        {
            PortalSettingsView()
                .environment(Portal)
        }
        .windowResizability(.contentSize)

        // Portals > Open Portals opens one of these for each portal, by number. Opening a number that is already open brings its
        // window to the front instead of opening another.
        WindowGroup("Portal Window", id: PortalView.WindowID, for: Int.self)
        {
            $Number in
            PortalView(Number: Number ?? 1)
                .environment(Portal)
                .environment(Media)
        }
        .defaultSize(width: 480, height: 360)
        // Only opened from the menu, never at launch.
        .defaultLaunchBehavior(.suppressed)
    }
}
