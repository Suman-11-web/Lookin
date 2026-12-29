import Foundation
import AppKit
import CoreGraphics

/// Monitors macOS lock screen state and wake/lock triggers.
@MainActor
public final class LockScreenMonitor: ObservableObject {
    @Published public private(set) var isScreenLocked: Bool = false

    public var onScreenLocked: (() -> Void)?
    public var onScreenUnlocked: (() -> Void)?
    public var onWakeWhileLocked: (() -> Void)?

    private var distributedObservers: [NSObjectProtocol] = []
    private var workspaceObservers: [NSObjectProtocol] = []
    private var pollTimer: Timer?

    public init() {
        isScreenLocked = Self.querySystemLockState()
    }

    public func start() {
        stop()
        let dnc = DistributedNotificationCenter.default()
        let lockObs = dnc.addObserver(
            forName: NSNotification.Name("com.apple.screenIsLocked"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleLocked()
            }
        }
        let unlockObs = dnc.addObserver(
            forName: NSNotification.Name("com.apple.screenIsUnlocked"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleUnlocked()
            }
        }
        distributedObservers = [lockObs, unlockObs]

        let ws = NSWorkspace.shared.notificationCenter
        let wakeObs = ws.addObserver(
            forName: NSWorkspace.screensDidWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleDisplayWake()
            }
        }
        let sysWakeObs = ws.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handleDisplayWake()
            }
        }
        workspaceObservers = [wakeObs, sysWakeObs]

        // Lightweight safety poll to stay synced if notifications were coalesced
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let locked = Self.querySystemLockState()
                if locked != self.isScreenLocked {
                    if locked {
                        self.handleLocked()
                    } else {
                        self.handleUnlocked()
                    }
                }
            }
        }
    }

    public func stop() {
        let dnc = DistributedNotificationCenter.default()
        for obs in distributedObservers { dnc.removeObserver(obs) }
        distributedObservers.removeAll()

        let ws = NSWorkspace.shared.notificationCenter
        for obs in workspaceObservers { ws.removeObserver(obs) }
        workspaceObservers.removeAll()

        pollTimer?.invalidate()
        pollTimer = nil
    }

    public static func querySystemLockState() -> Bool {
        guard let dict = CGSessionCopyCurrentDictionary() as? [String: Any] else {
            return false
        }
        if let locked = dict["CGSSessionScreenIsLocked"] as? Bool {
            return locked
        }
        if let num = dict["CGSSessionScreenIsLocked"] as? NSNumber {
            return num.boolValue
        }
        return false
    }

    private func handleLocked() {
        guard !isScreenLocked else { return }
        isScreenLocked = true
        onScreenLocked?()
    }

    private func handleUnlocked() {
        guard isScreenLocked else { return }
        isScreenLocked = false
        onScreenUnlocked?()
    }

    private func handleDisplayWake() {
        let locked = Self.querySystemLockState()
        isScreenLocked = locked
        if locked {
            onWakeWhileLocked?()
        }
    }
}
