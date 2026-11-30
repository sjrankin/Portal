//
//  InputMedia.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import AppKit
import AVFoundation
import CoreMedia
import ImageIO
import Observation

/// The picture the portals show: a still image, a movie (played once or over and over), or live video from the camera. Only one at a time; starting one
/// stops the last.
@MainActor
@Observable
final class InputMedia
{
    /// What the portals are showing now.
    private(set) var Content: InputContent = .None
    /// The picture's size in pixels, used to lay it out over the screens. Zero until it is known (a movie's size takes a moment
    /// to read).
    private(set) var ContentSize: CGSize = .zero
    /// True to play movies over and over (Input > Repeat Movie); false to play them once and stop on the last frame. Can be
    /// changed while a movie plays: turning it on after a movie has finished starts it again.
    var RepeatsMovie = true
    {
        didSet
        {
            if RepeatsMovie, MovieFinished
            {
                RestartMovie()
            }
        }
    }
    /// True once a movie that doesn't repeat has played to its end.
    private(set) var MovieFinished = false
    /// Watches for the movie reaching its end.
    @ObservationIgnored private var MovieEndObserver: NSObjectProtocol?

    /// The test image built into the app, shown at launch until another input is chosen.
    static let TestImage = Bundle.main.url(forResource: "PortalTestImageCompressed", withExtension: "jpg")

    /// The model the app starts with: showing the built-in test image.
    static func WithTestImage() -> InputMedia
    {
        let Media = InputMedia()
        if let TestImage
        {
            // The image is part of the app, so it can only fail to load if the app is damaged; the portals then start blank.
            try? Media.ShowImage(TestImage)
        }
        return Media
    }

    /// Shows a still image.
    /// - Parameter File: The image file.
    /// - Throws: `InputMediaError.ImageUnreadable` if it isn't an image this Mac can read.
    func ShowImage(_ File: URL) throws
    {
        guard let Picture = InputMedia.DecodedImage(File) else
        {
            throw InputMediaError.ImageUnreadable(File.lastPathComponent)
        }
        Stop()
        Content = .Still(Picture)
        ContentSize = CGSize(width: Picture.width, height: Picture.height)
    }

    /// Reads an image file at full size, upright (following the photo's orientation), and decodes it now. Decoding once here
    /// means the portals never stall decoding it while a window is being moved.
    /// - Returns: The image, or `nil` if the file isn't an image this Mac can read.
    static func DecodedImage(_ File: URL) -> CGImage?
    {
        guard let Source = CGImageSourceCreateWithURL(File as CFURL, nil),
              let Properties = CGImageSourceCopyPropertiesAtIndex(Source, 0, nil) as? [CFString: Any],
              let Width = Properties[kCGImagePropertyPixelWidth] as? Int,
              let Height = Properties[kCGImagePropertyPixelHeight] as? Int else
        {
            return nil
        }
        let Options: [CFString: Any] =
        [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(Width, Height),
            kCGImageSourceShouldCacheImmediately: true,
        ]
        return CGImageSourceCreateThumbnailAtIndex(Source, 0, Options as CFDictionary)
    }

    /// Plays a movie, over and over if `RepeatsMovie` is on, otherwise once.
    /// - Parameter File: The movie file (.mp4, .mov, .m4v, or any other format AVFoundation plays).
    func PlayMovie(_ File: URL)
    {
        Stop()
        let Item = AVPlayerItem(url: File)
        let Player = AVPlayer(playerItem: Item)
        // At the end the player stops on the last frame; MovieEnded then starts it again if the movie repeats.
        Player.actionAtItemEnd = .pause
        MovieEndObserver = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: Item,
                                                                  queue: .main)
        {
            [weak self] _ in
            MainActor.assumeIsolated
            {
                self?.MovieEnded()
            }
        }
        Player.play()
        Content = .Movie(Player)
        Task
        {
            let Size = await InputMedia.VideoSize(of: File)
            // Only if this movie is still the one showing.
            if case .Movie(let Showing) = Content, Showing === Player
            {
                ContentSize = Size
            }
        }
    }

    /// Called when the movie reaches its end: starts it again if it repeats, otherwise leaves it stopped on its last frame.
    func MovieEnded()
    {
        if RepeatsMovie
        {
            RestartMovie()
        }
        else
        {
            MovieFinished = true
        }
    }

    /// Plays the movie again from the start.
    private func RestartMovie()
    {
        guard case .Movie(let Player) = Content else
        {
            return
        }
        MovieFinished = false
        Player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
        Player.play()
    }

    /// A movie's picture size in pixels, as shown (allowing for rotation), or zero if it can't be read.
    nonisolated static func VideoSize(of File: URL) async -> CGSize
    {
        let Asset = AVURLAsset(url: File)
        guard let Track = try? await Asset.loadTracks(withMediaType: .video).first,
              let (Natural, Transform) = try? await Track.load(.naturalSize, .preferredTransform) else
        {
            return .zero
        }
        let Shown = CGRect(origin: .zero, size: Natural).applying(Transform)
        return CGSize(width: abs(Shown.width), height: abs(Shown.height))
    }

    /// Shows live video from the Mac's camera, asking the user for permission the first time.
    /// - Throws: `InputMediaError` if the user doesn't allow it, or there is no camera or it can't be used.
    func StartCamera() async throws
    {
        switch AVCaptureDevice.authorizationStatus(for: .video)
        {
            case .authorized:
                break
            case .notDetermined:
                guard await AVCaptureDevice.requestAccess(for: .video) else
                {
                    throw InputMediaError.CameraNotAllowed
                }
            default:
                throw InputMediaError.CameraNotAllowed
        }
        guard let Camera = AVCaptureDevice.default(for: .video) else
        {
            throw InputMediaError.NoCamera
        }
        let Feed = try CameraFeed(Camera: Camera)
        Stop()
        await Feed.Start()
        Content = .Camera(Feed)
        ContentSize = Feed.FrameSize
    }

    /// Stops whatever is showing; the portals go blank.
    func Stop()
    {
        switch Content
        {
            case .Movie(let Player):
                Player.pause()
                if let MovieEndObserver
                {
                    NotificationCenter.default.removeObserver(MovieEndObserver)
                }
                MovieEndObserver = nil
                MovieFinished = false
            case .Camera(let Feed):
                Task
                {
                    await Feed.Stop()
                }
            case .Still, .None:
                break
        }
        Content = .None
        ContentSize = .zero
    }
}
