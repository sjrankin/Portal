//
//  InputContent.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import AVFoundation
import CoreGraphics

/// What the portals are showing now.
enum InputContent
{
    /// Nothing has been chosen yet.
    case None
    /// A still image, already decoded. Every portal shows the same image.
    case Still(CGImage)
    /// A movie from a file, played once or over and over. Every portal shows the same player, so they stay in step.
    case Movie(AVPlayer)
    /// Live video from the Mac's camera, captured inside the app. Every portal shows the same frames.
    case Camera(CameraFeed)

    /// Which kind of input this is, or `nil` for none.
    var Source: InputSources?
    {
        switch self
        {
            case .None:
                return nil
            case .Still:
                return .Image
            case .Movie:
                return .Movie
            case .Camera:
                return .LiveVideo
        }
    }

    /// True if this is the very same input as another (the same image, player or camera feed), not just the same kind.
    func IsSame(as Other: InputContent) -> Bool
    {
        switch (self, Other)
        {
            case (.None, .None):
                return true
            case (.Still(let A), .Still(let B)):
                return A === B
            case (.Movie(let A), .Movie(let B)):
                return A === B
            case (.Camera(let A), .Camera(let B)):
                return A === B
            default:
                return false
        }
    }
}
