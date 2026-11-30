//
//  FileChooser.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import AppKit
import UniformTypeIdentifiers

/// The standard Open dialog, for choosing one file. Menu commands can't use SwiftUI's `fileImporter` (it attaches to a view), so
/// this uses AppKit's open panel.
enum FileChooser
{
    /// Asks the user for a file.
    /// - Parameters:
    ///   - Title: The dialog's title.
    ///   - Types: The kinds of file that can be chosen.
    /// - Returns: The chosen file, or `nil` if the user cancelled.
    static func Choose(Title: String, Types: [UTType]) -> URL?
    {
        let Panel = NSOpenPanel()
        Panel.title = Title
        Panel.prompt = "Open"
        Panel.allowedContentTypes = Types
        Panel.allowsMultipleSelection = false
        Panel.canChooseDirectories = false
        return Panel.runModal() == .OK ? Panel.url : nil
    }
}
