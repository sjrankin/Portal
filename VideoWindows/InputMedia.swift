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

/// The picture the portals show: a still image, a looping movie, or live video from the camera. Only one at a time; starting one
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
    /// Keeps the movie looping; the player stops looping if this is released.
    @ObservationIgnored private var Looper: AVPlayerLooper?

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

    /// Plays a movie over and over.
    /// - Parameter File: The movie file (.mp4, .mov, .m4v, or any other format AVFoundation plays).
    func PlayMovie(_ File: URL)
    {
        Stop()
        let Player = AVQueuePlayer()
        Looper = AVPlayerLooper(player: Player, templateItem: AVPlayerItem(url: File))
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
        guard let CameraInput = try? AVCaptureDeviceInput(device: Camera) else
        {
            throw InputMediaError.CameraUnusable
        }
        let Session = AVCaptureSession()
        Session.beginConfiguration()
        guard Session.canAddInput(CameraInput) else
        {
            Session.commitConfiguration()
            throw InputMediaError.CameraUnusable
        }
        Session.addInput(CameraInput)
        Session.commitConfiguration()
        Stop()
        await InputMedia.Run(Session, true)
        Content = .Camera(Session)
        let Dimensions = CMVideoFormatDescriptionGetDimensions(Camera.activeFormat.formatDescription)
        ContentSize = CGSize(width: Int(Dimensions.width), height: Int(Dimensions.height))
    }

    /// Stops whatever is showing; the portals go blank.
    func Stop()
    {
        switch Content
        {
            case .Movie(let Player):
                Player.pause()
                Looper?.disableLooping()
                Looper = nil
            case .Camera(let Session):
                Task
                {
                    await InputMedia.Run(Session, false)
                }
            case .Still, .None:
                break
        }
        Content = .None
        ContentSize = .zero
    }

    /// Starts or stops a capture session away from the main thread: both calls block until the camera has started or stopped.
    /// - Parameters:
    ///   - Session: The session.
    ///   - Running: `true` to start it, `false` to stop it.
    nonisolated private static func Run(_ Session: AVCaptureSession, _ Running: Bool) async
    {
        // AVCaptureSession may be started and stopped from any thread; it just isn't marked Sendable.
        nonisolated(unsafe) let Session = Session
        await Task.detached
        {
            if Running
            {
                Session.startRunning()
            }
            else
            {
                Session.stopRunning()
            }
        }.value
    }
}
