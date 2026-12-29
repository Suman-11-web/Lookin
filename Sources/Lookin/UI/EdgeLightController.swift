import AppKit
import SwiftUI

/// Renders a soft luminous white border around the screen edges in dark rooms
/// so the webcam can clearly illuminate the user's face during unlock.
@MainActor
public final class EdgeLightController {
    private var panel: NSPanel?

    public init() {}

    public func show() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        if panel == nil {
            let hosting = NSHostingView(rootView: EdgeLightView())
            hosting.frame = screen.frame

            let p = NSPanel(
                contentRect: screen.frame,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            p.isOpaque = false
            p.backgroundColor = .clear
            p.hasShadow = false
            p.ignoresMouseEvents = true
            p.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.maximumWindow)) - 1)
            p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            p.contentView = hosting
            self.panel = p
            p.orderFrontRegardless()
            SkyLightBridge.shared.attachToLockScreen(p)
        }
        panel?.setFrame(screen.frame, display: true)
        panel?.orderFrontRegardless()
    }

    public func hide() {
        panel?.orderOut(nil)
    }
}

private struct EdgeLightView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 24)
            .strokeBorder(
                Color.white.opacity(0.88),
                lineWidth: 26
            )
            .blur(radius: 18)
            .ignoresSafeArea()
    }
}
