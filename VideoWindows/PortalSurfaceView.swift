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
    /// Called with this view's area on screen (AppKit global coordinates) whenever it changes.
    var OnAreaChange: ((CGRect) -> Void)?

    /// The picture: an image, movie or camera layer, or `nil` before anything is chosen.
    private var PictureLayer: CALayer?
    /// The notification observers watching this view's window and the screens.
    private var Observers: [NSObjectProtocol] = []
    /// The last area reported to `OnAreaChange`.
    private var LastArea: CGRect?
    /// The area the picture was last positioned for.
    private var PositionedArea: CGRect?
    /// Checks the window's position on every screen refresh. During a drag the window server moves the window every frame, but
    /// AppKit's move notifications arrive only a few times a second, so the picture would otherwise ride along with the window
    /// and then jump back.
    private var FrameTicker: CADisplayLink?
    /// True if a mouse button was down at the last screen refresh.
    private var WasPressed = false
    /// Watches this app's mouse events for drags of the window's title bar.
    private var DragMonitor: Any?
    /// The title bar drag under way, if any.
    private var Drag: TitleBarDrag?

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
        PositionedArea = nil
        // The display link holds on to this view, so it is stopped whenever the view leaves its window.
        FrameTicker?.invalidate()
        FrameTicker = nil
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
        let Ticker = displayLink(target: self, selector: #selector(RefreshTick))
        Ticker.add(to: .main, forMode: .common)
        FrameTicker = Ticker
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

    /// Runs on every screen refresh: moves the picture if the window has moved since the last one.
    ///
    /// Asking the window server where the window is costs about 0.15 ms, so it's only done while a mouse button is down (a
    /// window can only be dragged or resized then) and once more after it's released. Other moves, made by the app or another
    /// app, arrive as move notifications.
    @objc private func RefreshTick(_ Link: CADisplayLink)
    {
        let Pressed = NSEvent.pressedMouseButtons != 0
        if Pressed || WasPressed
        {
            Reposition(OnlyIfMoved: true)
        }
        WasPressed = Pressed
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
            case .Camera(let Session):
                let Camera = AVCaptureVideoPreviewLayer(session: Session)
                Camera.videoGravity = .resize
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
    /// While a window is being dragged, the window server moves it every frame but AppKit's own idea of where the window is
    /// (`window.frame`) only catches up a few times a second. So the window's position comes from the window server; only the
    /// view's place inside the window, which a drag doesn't change, comes from AppKit.
    private func ScreenArea(In Window: NSWindow) -> CGRect
    {
        let InWindow = convert(bounds, to: nil)
        // While the app is moving or resizing the window itself, AppKit's frame is the newest one.
        if Drag != nil || inLiveResize
        {
            return Window.convertToScreen(InWindow)
        }
        guard let Info = CGWindowListCopyWindowInfo([.optionIncludingWindow], CGWindowID(Window.windowNumber)) as? [[CFString: Any]],
              let BoundsInfo = Info.first?[kCGWindowBounds],
              let ServerBounds = CGRect(dictionaryRepresentation: BoundsInfo as! CFDictionary),
              let MainScreenHeight = NSScreen.screens.first?.frame.height else
        {
            return Window.convertToScreen(InWindow)
        }
        // The window server measures from the top left of the main screen, y down; AppKit from the bottom left, y up.
        let Frame = ScreenCoordinates.Flipped(ServerBounds, MainScreenHeight: MainScreenHeight)
        return InWindow.offsetBy(dx: Frame.minX, dy: Frame.minY)
    }

    /// Moves the picture so the part under this view lines up with the screen.
    /// - Parameter OnlyIfMoved: `true` to do nothing if the view is where it was last time (for the per-refresh check).
    private func Reposition(OnlyIfMoved: Bool = false)
    {
        guard let window else
        {
            return
        }
        let Area = ScreenArea(In: window)
        if OnlyIfMoved, Area == PositionedArea
        {
            return
        }
        PositionedArea = Area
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
        let Picture = PortalLayout.MediaRect(ContentSize: ContentSize, Canvas: Canvas, Sizing: Sizing, Scale: Scale)
        // No implicit animation: the picture must jump straight to its new place, not slide there.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        PictureLayer.frame = PortalLayout.FrameInLayer(Media: Picture, Area: Area)
        CATransaction.commit()
    }
}
