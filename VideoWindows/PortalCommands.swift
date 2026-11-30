//
//  PortalCommands.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The Portals menu in the menu bar (the number of portal windows, the portal settings window, and the Roam toggle), and the Input
/// menu (what the portals show).
struct PortalCommands: Commands
{
    @Bindable var Portal: PortalSettings
    /// The picture the portals show, chosen in the Input menu.
    @Bindable var Media: InputMedia
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some Commands
    {
        // "Portals", not "Portal": the app menu is already called Portal.
        CommandMenu("Portals")
        {
            Button("Open Portals")
            {
                OpenPortals()
            }
            Divider()
            // A picker in a menu is a submenu with a checkmark next to the current count.
            Picker("Count", selection: $Portal.WindowCount)
            {
                ForEach(PortalSettings.CountRange, id: \.self)
                {
                    Count in
                    Text(Count, format: .number)
                        .tag(Count)
                }
            }
            // How the portals behave. The inline picker puts its choices straight into the Behavior submenu, with a checkmark next
            // to the current one; choosing one unchecks the other.
            Menu("Behavior")
            {
                Picker("Screens", selection: $Portal.Behavior)
                {
                    ForEach(PortalBehaviors.allCases, id: \.self)
                    {
                        Behavior in
                        Text(Behavior.rawValue)
                            .tag(Behavior)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
            Button("Settings…")
            {
                openWindow(id: PortalSettingsView.WindowID)
            }
            Divider()
            // A toggle in a menu shows a checkmark while it's on.
            Toggle("Roam", isOn: $Portal.Roam)
        }
        CommandMenu("Input")
        {
            // Each item opens what it needs (a file dialog, or the camera), and is checked while its kind of input is showing.
            // Choosing an item that's already checked picks a new file.
            Toggle("Image…", isOn: Choosing(.Image, With: ChooseImage))
            Toggle("Live Video", isOn: Choosing(.LiveVideo, With: StartCamera))
            Toggle("Movie…", isOn: Choosing(.Movie, With: ChooseMovie))
            // Checked while movies play over and over; unchecked, a movie plays once and stops on its last frame.
            Toggle("Repeat Movie", isOn: $Media.RepeatsMovie)
            // How much to enlarge video (the camera or a movie), checked at the current size. Still images aren't enlarged.
            Menu("Live Size")
            {
                Picker("Live Size", selection: $Portal.LiveSize)
                {
                    ForEach(LiveSizes.allCases, id: \.self)
                    {
                        Size in
                        Text(Size.Title)
                            .tag(Size)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
            Divider()

            Picker("Image Sizing", selection: $Portal.ImageSizing)
            {
                Text("TopLeft")
                    .tag(ImageSizings.TopLeft)
                Text("Center")
                    .tag(ImageSizings.Center)
                Text("Fit")
                    .tag(ImageSizings.Fit)
            }
            .pickerStyle(.inline)
            .labelsHidden()

                Picker("Screens", selection: $Portal.Behavior)
                {
                    ForEach(PortalBehaviors.allCases, id: \.self)
                    {
                        Behavior in
                        Text(Behavior.rawValue)
                            .tag(Behavior)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()

        }
    }

    /// A menu item's checkmark: on while that kind of input is showing. Choosing the item runs `Action` instead of toggling it,
    /// so the checkmark only moves once the new input is actually showing.
    func Choosing(_ Source: InputSources, With Action: @escaping () -> Void) -> Binding<Bool>
    {
        Binding(get: { Media.Content.Source == Source }, set: { _ in Action() })
    }

    /// Asks for an image file and shows it.
    func ChooseImage()
    {
        guard let File = FileChooser.Choose(Title: "Choose an Image", Types: [.image]) else
        {
            return
        }
        do
        {
            try Media.ShowImage(File)
            Portal.InputSource = .Image
        }
        catch
        {
            NSAlert(error: error).runModal()
        }
    }

    /// Asks for a movie file and plays it, over and over if Repeat Movie is checked.
    func ChooseMovie()
    {
        guard let File = FileChooser.Choose(Title: "Choose a Movie", Types: [.movie]) else
        {
            return
        }
        Media.PlayMovie(File)
        Portal.InputSource = .Movie
    }

    /// Shows live video from the camera.
    func StartCamera()
    {
        Task
        {
            do
            {
                try await Media.StartCamera()
                Portal.InputSource = .LiveVideo
            }
            catch
            {
                NSAlert(error: error).runModal()
            }
        }
    }

    /// Opens a window for each portal up to the current count, and closes any beyond it (left from a higher count).
    func OpenPortals()
    {
        for Number in PortalSettings.CountRange
        {
            if Number <= Portal.WindowCount
            {
                openWindow(id: PortalView.WindowID, value: Number)
            }
            else
            {
                dismissWindow(id: PortalView.WindowID, value: Number)
            }
        }
    }
}
