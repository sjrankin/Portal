//
//  CameraFeed.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import AVFoundation
import CoreMedia

/// Live video from a camera, captured frame by frame inside the app and handed to every portal that's watching. Nothing else
/// shows the camera's picture.
@MainActor
final class CameraFeed
{
    /// A portal watching the feed, and what to do with each frame.
    private struct Viewer
    {
        weak var Owner: AnyObject?
        let OnFrame: (CMSampleBuffer) -> Void
    }

    /// The camera's frame size in pixels.
    let FrameSize: CGSize
    private let Session: AVCaptureSession
    /// Kept here because the capture output doesn't keep its delegate.
    private var Receiver: CameraFrameReceiver?
    private var Viewers: [ObjectIdentifier: Viewer] = [:]

    /// Sets up capture from a camera. Call `Start()` to begin.
    /// - Throws: `InputMediaError.CameraUnusable` if the camera can't be used.
    init(Camera: AVCaptureDevice) throws
    {
        guard let CameraInput = try? AVCaptureDeviceInput(device: Camera) else
        {
            throw InputMediaError.CameraUnusable
        }
        let Output = AVCaptureVideoDataOutput()
        // BGRA frames can be drawn as they are; late frames are dropped rather than queued.
        Output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        Output.alwaysDiscardsLateVideoFrames = true
        let Session = AVCaptureSession()
        Session.beginConfiguration()
        defer
        {
            Session.commitConfiguration()
        }
        guard Session.canAddInput(CameraInput), Session.canAddOutput(Output) else
        {
            throw InputMediaError.CameraUnusable
        }
        Session.addInput(CameraInput)
        Session.addOutput(Output)
        // Mirrored, like a camera preview: moving to your left moves you to the left in the picture.
        if let Connection = Output.connection(with: .video), Connection.isVideoMirroringSupported
        {
            Connection.automaticallyAdjustsVideoMirroring = false
            Connection.isVideoMirrored = true
        }
        let Dimensions = CMVideoFormatDescriptionGetDimensions(Camera.activeFormat.formatDescription)
        FrameSize = CGSize(width: Int(Dimensions.width), height: Int(Dimensions.height))
        self.Session = Session
        let Receiver = CameraFrameReceiver
        {
            [weak self] Frame in
            self?.Deliver(Frame)
        }
        Output.setSampleBufferDelegate(Receiver, queue: Receiver.Queue)
        self.Receiver = Receiver
    }

    /// Starts capturing; returns once the camera is running.
    func Start() async
    {
        await CameraFeed.Run(Session, true)
    }

    /// Stops capturing; returns once the camera has stopped.
    func Stop() async
    {
        await CameraFeed.Run(Session, false)
    }

    /// Starts handing frames to `Owner` until it stops watching or goes away. Watching again replaces the earlier handler.
    func Watch(_ Owner: AnyObject, OnFrame: @escaping (CMSampleBuffer) -> Void)
    {
        Viewers[ObjectIdentifier(Owner)] = Viewer(Owner: Owner, OnFrame: OnFrame)
    }

    /// Stops handing frames to `Owner`.
    func Unwatch(_ Owner: AnyObject)
    {
        Viewers[ObjectIdentifier(Owner)] = nil
    }

    /// Hands a frame to every portal watching, dropping any that have gone away.
    private func Deliver(_ Frame: CMSampleBuffer)
    {
        // Live video: show each frame as soon as it arrives instead of at its capture time.
        if let Attachments = CMSampleBufferGetSampleAttachmentsArray(Frame, createIfNecessary: true) as? [NSMutableDictionary],
           let First = Attachments.first
        {
            First[kCMSampleAttachmentKey_DisplayImmediately] = true
        }
        Viewers = Viewers.filter { $0.value.Owner != nil }
        for Viewer in Viewers.values
        {
            Viewer.OnFrame(Frame)
        }
    }

    /// Starts or stops a capture session away from the main thread: both calls block until the camera has started or stopped.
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
