//
//  InputMediaError.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import Foundation

/// Why an input couldn't be used. The descriptions are shown to the user in an alert.
enum InputMediaError: LocalizedError
{
    /// The chosen file isn't an image this Mac can read.
    case ImageUnreadable(String)
    /// The user hasn't allowed VideoWindows to use the camera.
    case CameraNotAllowed
    /// There is no camera.
    case NoCamera
    /// The camera is there but couldn't be used (in use by another app, for example).
    case CameraUnusable

    var errorDescription: String?
    {
        switch self
        {
            case .ImageUnreadable(let Name):
                return "“\(Name)” couldn’t be opened as an image."
            case .CameraNotAllowed:
                return "VideoWindows isn’t allowed to use the camera."
            case .NoCamera:
                return "No camera was found."
            case .CameraUnusable:
                return "The camera couldn’t be started."
        }
    }

    var recoverySuggestion: String?
    {
        switch self
        {
            case .ImageUnreadable:
                return "Choose a different image file."
            case .CameraNotAllowed:
                return "Turn on VideoWindows in System Settings > Privacy & Security > Camera."
            case .NoCamera:
                return "Connect a camera and try again."
            case .CameraUnusable:
                return "Quit any other app that is using the camera and try again."
        }
    }
}
