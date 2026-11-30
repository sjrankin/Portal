//
//  PortalView.swift
//  VideoWindows
//
//  Created by Stuart Rankin on 11/30/26.
//

import AppKit
import SwiftUI

/// One portal, shown in a window of its own. Portals > Open Portals opens one window for each portal; while portals are open,
/// changing Portals > Count adds or closes windows at the high end.
struct PortalView: View {
    /// The ID of the window scene that shows portals; each window is opened with its portal's number.
    static let WindowID = "PortalWindow"

    /// Which portal this is, from 1 up to the portal count.
    let Number: Int

    @Environment(PortalSettings.self) private var Portal
    @Environment(InputMedia.self) private var Media
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // The picture is laid out over the screen (or all screens, per Behavior) at the size Image Sizing picks, as if it were
        // behind every window; this portal shows only the part under it. The surface does the positioning itself, in AppKit, so
        // the picture keeps up as the window moves.
        PortalSurface(Content: Media.Content, ContentSize: Media.ContentSize, Behavior: Portal.Behavior,
                      Sizing: Portal.ImageSizing, Magnification: LiveMagnification)
            // The portal's number shows until something is chosen.
            .overlay {
                if Media.Content.Source == nil {
                    Text("Portal \(Number)")
                }
            }
            .navigationTitle("Portal \(Number)")
            .onAppear {
                Portal.OpenPortals.insert(Number)
            }
            .onDisappear {
                Portal.OpenPortals.remove(Number)
            }
            .onChange(of: Portal.WindowCount) {
                _, NewCount in
                let Change = Portal.CountChanged(ForPortal: Number, To: NewCount)
                for Next in Change.Open {
                    openWindow(id: PortalView.WindowID, value: Next)
                }
                if Change.Close {
                    dismiss()
                }
            }
    }

    /// Live Size enlarges video (the camera or a movie), not still images.
    private var LiveMagnification: CGFloat {
        Portal.Magnification(For: Media.Content.Source)
    }
}

#Preview {
    PortalView(Number: 1)
        .environment(PortalSettings())
        .environment(InputMedia())
}
