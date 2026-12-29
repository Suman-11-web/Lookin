import Foundation
import AppKit
import Darwin

/// Dynamically bridges Apple's SkyLight framework to place floating HUD windows
/// (like the Lookin Notch Face ID animation and Edge Light) in a dedicated
/// high-level Space above the macOS Lock Screen.
@MainActor
public final class SkyLightBridge {
    public static let shared = SkyLightBridge()

    private typealias SLSMainConnectionIDFn = @convention(c) () -> Int32
    private typealias SLSSpaceCreateFn = @convention(c) (Int32, Int32, Int32) -> UInt64
    private typealias SLSSpaceSetAbsoluteLevelFn = @convention(c) (Int32, UInt64, Int32) -> Int32
    private typealias SLSShowSpacesFn = @convention(c) (Int32, CFArray) -> Int32
    private typealias SLSAddWindowsToSpacesFn = @convention(c) (Int32, CFArray, CFArray) -> Int32

    private var handle: UnsafeMutableRawPointer?
    private var mainConnectionID: SLSMainConnectionIDFn?
    private var spaceCreate: SLSSpaceCreateFn?
    private var spaceSetAbsoluteLevel: SLSSpaceSetAbsoluteLevelFn?
    private var showSpaces: SLSShowSpacesFn?
    private var addWindowsToSpaces: SLSAddWindowsToSpacesFn?

    private var lockScreenSpaceID: UInt64 = 0
    private var attachedWindowNumbers: Set<Int> = []

    private init() {
        loadSymbols()
    }

    private func loadSymbols() {
        let path = "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight"
        guard let h = dlopen(path, RTLD_LAZY) else { return }
        self.handle = h

        if let sym = dlsym(h, "SLSMainConnectionID") {
            mainConnectionID = unsafeBitCast(sym, to: SLSMainConnectionIDFn.self)
        }
        if let sym = dlsym(h, "SLSSpaceCreate") {
            spaceCreate = unsafeBitCast(sym, to: SLSSpaceCreateFn.self)
        }
        if let sym = dlsym(h, "SLSSpaceSetAbsoluteLevel") {
            spaceSetAbsoluteLevel = unsafeBitCast(sym, to: SLSSpaceSetAbsoluteLevelFn.self)
        }
        if let sym = dlsym(h, "SLSShowSpaces") {
            showSpaces = unsafeBitCast(sym, to: SLSShowSpacesFn.self)
        }
        if let sym = dlsym(h, "SLSAddWindowsToSpaces") {
            addWindowsToSpaces = unsafeBitCast(sym, to: SLSAddWindowsToSpacesFn.self)
        }
    }

    /// Places the given NSPanel/NSWindow into a high-priority SkyLight Space (level 400)
    /// so it remains visible on top of the macOS Lock Screen.
    public func attachToLockScreen(_ window: NSWindow) {
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.maximumWindow)))

        guard let getCID = mainConnectionID,
              let createSpace = spaceCreate,
              let setLevel = spaceSetAbsoluteLevel,
              let show = showSpaces,
              let addWins = addWindowsToSpaces else {
            return
        }

        let cid = getCID()
        if lockScreenSpaceID == 0 {
            let sid = createSpace(cid, 1, 0)
            guard sid != 0 else { return }
            _ = setLevel(cid, sid, 400)
            let spaceArr = [NSNumber(value: sid)] as CFArray
            _ = show(cid, spaceArr)
            lockScreenSpaceID = sid
        }

        let winNum = window.windowNumber
        guard winNum > 0, !attachedWindowNumbers.contains(winNum) else { return }
        let winArr = [NSNumber(value: winNum)] as CFArray
        let spaceArr = [NSNumber(value: lockScreenSpaceID)] as CFArray
        _ = addWins(cid, winArr, spaceArr)
        attachedWindowNumbers.insert(winNum)
    }
}
