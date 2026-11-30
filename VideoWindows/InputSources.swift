//
//  InputSources.swift
//  VideoWindows
//
//  Created by Stuart Rankin on 11/30/26.
//

import Foundation

/// Where the picture comes from.
enum InputSources: String, CaseIterable
{
    case Image = "Image"
    case LiveVideo = "Live"
    case Movie = "Movie"
}

enum ImageSizings: String, CaseIterable
{
    case TopLeft = "Top Left"
    case Center = "Center"
    case Fit = "Fit"
}
