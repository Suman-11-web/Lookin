import AppKit
import SwiftUI

/// Controls the floating Dynamic Island / MacBook Notch HUD window.
@MainActor
public final class NotchOverlayController {
    private var panel: NSPanel?
    private let viewModel = NotchViewModel()
    public var onHoverRetry: (() -> Void)?

    public init() {}

    public func show(state: NotchScanState) {
        viewModel.state = state
        viewModel.onHoverRetry = onHoverRetry

        if panel == nil {
            createPanel()
        }
        positionAtNotch()
        panel?.orderFrontRegardless()
    }

    public func hide() {
        viewModel.state = .hidden
        panel?.orderOut(nil)
    }

    private func createPanel() {
        let contentView = NotchPillView(viewModel: viewModel)
        let hosting = NSHostingView(rootView: contentView)
        hosting.frame = NSRect(x: 0, y: 0, width: 320, height: 84)

        let p = NSPanel(
            contentRect: hosting.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .screenSaver
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        p.ignoresMouseEvents = false
        p.contentView = hosting
        self.panel = p
    }

    private func positionAtNotch() {
        guard let panel, let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let frame = screen.frame
        let width: CGFloat = 320
        let height: CGFloat = 84
        let x = frame.midX - width / 2
        let y = frame.maxY - height - 4
        panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
    }
}

@MainActor
final class NotchViewModel: ObservableObject {
    @Published var state: NotchScanState = .hidden
    @Published var pulse: Bool = false
    var onHoverRetry: (() -> Void)?
}

struct NotchPillView: View {
    @ObservedObject var viewModel: NotchViewModel

    private var pillWidth: CGFloat {
        switch viewModel.state {
        case .hidden: return 140
        case .idle: return 180
        case .scanning: return 245
        case .verified: return 255
        case .spoofDetected, .failed, .pausedUntrusted: return 285
        }
    }

    private var accentColor: Color {
        switch viewModel.state {
        case .verified: return .green
        case .spoofDetected, .failed: return .red
        case .pausedUntrusted: return .orange
        default: return .cyan
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            if viewModel.state != .hidden {
                HStack(spacing: 10) {
                    statusIcon
                    statusText
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(width: pillWidth, height: 42)
                .background(
                    Capsule()
                        .fill(Color.black.opacity(0.94))
                        .overlay(
                            Capsule()
                                .strokeBorder(accentColor.opacity(0.45), lineWidth: 1.2)
                        )
                        .shadow(color: accentColor.opacity(0.28), radius: 14, y: 4)
                )
                .onHover { hovering in
                    if hovering, case .failed = viewModel.state {
                        viewModel.onHoverRetry?()
                    }
                }
                .animation(.spring(response: 0.36, dampingFraction: 0.78), value: viewModel.state)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                viewModel.pulse = true
            }
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch viewModel.state {
        case .scanning:
            Image(systemName: "faceid")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.cyan)
                .scaleEffect(viewModel.pulse ? 1.12 : 0.94)
        case .verified:
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.green)
        case .spoofDetected:
            Image(systemName: "exclamationmark.shield.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.red)
        case .failed:
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.red)
        case .pausedUntrusted:
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.orange)
        default:
            Image(systemName: "faceid")
                .font(.system(size: 16))
                .foregroundStyle(.white.opacity(0.75))
        }
    }

    @ViewBuilder
    private var statusText: some View {
        switch viewModel.state {
        case .scanning(let progress):
            VStack(alignment: .leading, spacing: 2) {
                Text("Lookin Scanning…")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                ProgressView(value: progress)
                    .tint(.cyan)
                    .frame(width: 145)
            }
        case .verified(let name):
            Text("Welcome, \(name)")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
        case .spoofDetected(let reason):
            Text("Spoof: \(reason)")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.red.opacity(0.95))
                .lineLimit(1)
        case .failed(let reason):
            Text("\(reason) · Hover to retry")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(1)
        case .pausedUntrusted(let network):
            Text("Paused · \(network)")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.orange)
                .lineLimit(1)
        default:
            Text("Lookin")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
        }
    }
}
