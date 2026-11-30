//
//  PortalSurfaceView.swift
//  VideoWindows
//
//  Created by Claude/Stuart Rankin on 11/30/26.
//

import AppKit
import AVFoundation
import QuartzCore

/// Draws the part of the picture that lies under a portal, and keeps it lined up with the screen as the window moves or is
/// resized.
///
/// The picture is a Core Animation layer (an image, movie or camera layer) that is far bigger than the window. When the window
/// moves, the layer is moved the opposite way right away, in the move notification itself, with animations off. Doing this in
/// SwiftUI (state change, then a new layout, then a redraw) took long enough that the window showed up in its new place with the
/// picture still in the old one, so the picture visibly trailed the window.
final class PortalSurfaceView: NSView
{
    /// What to show.
    var Content: InputContent = .None
    {
        didSet
        {
            if !Content.IsSame(as: oldValue)
            {
                ReplacePictureLayer()
            }
        }
    }
    /// The picture's size in pixels.
    var ContentSize: CGSize = .zero
    {
        didSet
        {
            if ContentSize != oldValue
            {
                Reposition()
            }
        }
    }
    /// Which screens the picture spans.
    var Behavior: PortalBehaviors = .CurrentScreen
    {
        didSet
        {
            if Behavior != oldValue
            {
                Reposition()
            }
        }
    }
    /// How the picture is sized on the screen.
    var Sizing: ImageSizings = .TopLeft
    {
        didSet
        {
            if Sizing != oldValue
            {
                Reposition()
            }
        }
    }
    /// How many times larger than `Sizing` alone to draw the picture (Live Size, for video).
    var Magnification: CGFloat = 1
    {
        didSet
        {
            if Magnification != oldValue
            {
                Reposition()
            }
        }
    }
    /// Called with this view's area on screen (AppKit global coordinates) whenever it changes.
    var OnAreaChange: ((CGRect) -> Void)?

    /// The picture: an image, movie or camera layer, or `nil` before anything is chosen.
    private var PictureLayer: CALayer?
    /// The notification observers watching this view's window and the screens.
    private var Observers: [NSObjectProtocol] = []
    /// The last area reported to `OnAreaChange`.
    private var LastArea: CGRect?
    /// Watches this app's mouse events for drags of the window's title bar.
    private var DragMonitor: Any?
    /// The title bar drag under way, if any.
    private var Drag: TitleBarDrag?
    /// The camera feed this portal is drawing frames from, if any.
    private var WatchedFeed: CameraFeed?

    override init(frame: NSRect)
    {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = true
    }

    required init?(coder: NSCoder)
    {
        nil
    }

    override func viewDidMoveToWindow()
    {
        super.viewDidMoveToWindow()
        Observers.forEach(NotificationCenter.default.removeObserver)
        Observers = []
        LastArea = nil
        if let DragMonitor
        {
            NSEvent.removeMonitor(DragMonitor)
        }
        DragMonitor = nil
        Drag = nil
        guard let window else
        {
            return
        }
        // The app moves the window itself when its title bar is dragged, in the same step as the picture. When macOS moves it
        // (the usual way), the window and the picture move separately and the picture slips a few points ahead or behind on most
        // frames, whatever the app does.
        window.isMovable = false
        DragMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp])
        {
            [weak self] Event in
            MainActor.assumeIsolated
            {
                self?.TrackTitleBarDrag(Event)
            }
            return Event
        }
        // Observers with no queue run right away, on the thread that posts (the main thread for these), so the picture moves in
        // the same pass as the window.
        let WindowNotifications: [Notification.Name] =
        [
            NSWindow.didMoveNotification,
            NSWindow.didResizeNotification,
            NSWindow.didChangeScreenNotification,
            NSWindow.didChangeBackingPropertiesNotification,
        ]
        for Name in WindowNotifications
        {
            Observers.append(NotificationCenter.default.addObserver(forName: Name, object: window, queue: nil)
            {
                [weak self] _ in
                MainActor.assumeIsolated
                {
                    self?.Reposition()
                }
            })
        }
        // Screens added, removed or rearranged.
        Observers.append(NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                                                object: nil, queue: nil)
        {
            [weak self] _ in
            MainActor.assumeIsolated
            {
                self?.Reposition()
            }
        })
        Reposition()
    }

    override func layout()
    {
        super.layout()
        Reposition()
    }

    /// Starts, follows or ends a drag of this view's window by its title bar.
    private func TrackTitleBarDrag(_ Event: NSEvent)
    {
        guard let window, Event.window === window else
        {
            return
        }
        switch Event.type
        {
            case .leftMouseDown:
                Drag = nil
                // Only a single click in the title bar, and not on the close, minimize or zoom buttons, starts a drag.
                let Point = Event.locationInWindow
                guard Event.clickCount == 1, Point.y >= window.contentLayoutRect.maxY,
                      !(window.contentView?.superview?.hitTest(Point) is NSButton) else
                {
                    return
                }
                Drag = TitleBarDrag(StartMouse: NSEvent.mouseLocation, StartOrigin: window.frame.origin)
            case .leftMouseDragged:
                guard let Drag else
                {
                    return
                }
                window.setFrameOrigin(Drag.Origin(ForMouse: NSEvent.mouseLocation))
                Reposition()
            case .leftMouseUp:
                Drag = nil
            default:
                break
        }
    }

    /// Swaps in a layer for the current content.
    private func ReplacePictureLayer()
    {
        PictureLayer?.removeFromSuperlayer()
        WatchedFeed?.Unwatch(self)
        WatchedFeed = nil
        switch Content
        {
            case .None:
                PictureLayer = nil
            case .Still(let Picture):
                let Still = CALayer()
                Still.contents = Picture
                Still.contentsGravity = .resize
                PictureLayer = Still
            case .Movie(let Player):
                let Movie = AVPlayerLayer(player: Player)
                Movie.videoGravity = .resize
                PictureLayer = Movie
            case .Camera(let Feed):
                // Each frame the app captures is drawn here as it arrives.
                let Camera = AVSampleBufferDisplayLayer()
                Camera.videoGravity = .resize
                Feed.Watch(self)
                {
                    [weak Camera] Frame in
                    guard let Renderer = Camera?.sampleBufferRenderer else
                    {
                        return
                    }
                    // A renderer that has failed (after the Mac sleeps, say) draws nothing more until it's flushed.
                    if Renderer.status == .failed
                    {
                        Renderer.flush()
                    }
                    Renderer.enqueue(Frame)
                }
                WatchedFeed = Feed
                PictureLayer = Camera
        }
        if let PictureLayer
        {
            layer?.addSublayer(PictureLayer)
        }
        // Where the picture doesn't reach (around a small picture, say), the portal is black.
        layer?.backgroundColor = PictureLayer == nil ? nil : NSColor.black.cgColor
        Reposition()
    }

    /// This view's area on screen, in AppKit's global coordinates.
    ///
    /// AppKit's window frame is always current here: the app moves the window itself when its title bar is dragged, resizes it
    /// itself, and hears about every other move (from another app, say) in a move notification after AppKit has updated the frame.
    /// The window server's own idea of the frame can lag behind it after such a move.
    private func ScreenArea(In Window: NSWindow) -> CGRect
    {
        Window.convertToScreen(convert(bounds, to: nil))
    }

    /// Moves the picture so the part under this view lines up with the screen.
    private func Reposition()
    {
        guard let window else
        {
            return
        }
        let Area = ScreenArea(In: window)
        if Area != LastArea
        {
            LastArea = Area
            OnAreaChange?(Area)
        }
        guard let PictureLayer else
        {
            return
        }
        let Screens = NSScreen.screens
        let Canvas = PortalLayout.Canvas(For: Behavior, ClientArea: Area, Screens: Screens.map(\.frame))
        // Actual size uses the canvas screen's pixel density; a canvas spanning several screens uses the main screen's.
        let Scale = (Screens.first { $0.frame == Canvas } ?? Screens.first)?.backingScaleFactor ?? 1
        let Picture = PortalLayout.MediaRect(ContentSize: ContentSize, Canvas: Canvas, Sizing: Sizing, Scale: Scale,
                                             Magnification: Magnification)
        // No implicit animation: the picture must jump straight to its new place, not slide there.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        PictureLayer.frame = PortalLayout.FrameInLayer(Media: Picture, Area: Area)
        CATransaction.commit()
    }
}
