//
//  CameraFrameReceiver.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import AVFoundation
import CoreMedia
import Synchronization

/// Receives the camera's frames as they're captured and passes them to the main actor, newest first.
///
/// If the main actor is busy (a window being resized, say), frames that arrive meanwhile replace each other, so the portals skip
/// to the newest frame instead of falling behind.
nonisolated final class CameraFrameReceiver: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable
{
    /// Where AVFoundation delivers frames. Capture outputs only accept a dispatch queue for this.
    let Queue = DispatchQueue(label: "Portal.CameraFrames")
    /// The newest frame not yet passed on, if any.
    private let Waiting = Mutex<CMSampleBuffer?>(nil)
    /// Called on the main actor with each frame passed on.
    private let OnFrame: @MainActor (CMSampleBuffer) -> Void

    /// - Parameter OnFrame: Called on the main actor with each frame passed on.
    init(OnFrame: @escaping @MainActor (CMSampleBuffer) -> Void)
    {
        self.OnFrame = OnFrame
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection)
    {
        // Only one hop to the main actor at a time; later frames just replace the waiting one.
        let NothingWaiting = Waiting.withLock
        {
            Slot in
            let WasEmpty = Slot == nil
            Slot = sampleBuffer
            return WasEmpty
        }
        guard NothingWaiting else
        {
            return
        }
        Task
        {
            @MainActor in
            let Frame = Waiting.withLock
            {
                Slot in
                let Newest = Slot
                Slot = nil
                return Newest
            }
            if let Frame
            {
                OnFrame(Frame)
            }
        }
    }
}
