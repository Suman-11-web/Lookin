import Foundation

// MARK: - Enrollment & Identity Models

public enum EnrollmentPose: String, CaseIterable, Codable, Identifiable, Sendable {
    case center = "Look Straight"
    case left = "Turn Slightly Left"
    case right = "Turn Slightly Right"
    case up = "Tilt Slightly Up"
    case down = "Tilt Slightly Down"
    case upLeft = "Look Up-Left"
    case upRight = "Look Up-Right"
    case downLeft = "Look Down-Left"
    case downRight = "Look Down-Right"

    public var id: String { rawValue }

    /// Expected yaw (radians, +right / -left) and pitch (radians, +up / -down) targets.
    public var targetYaw: Double {
        switch self {
        case .center, .up, .down: return 0.0
        case .left, .upLeft, .downLeft: return -0.22
        case .right, .upRight, .downRight: return 0.22
        }
    }

    public var targetPitch: Double {
        switch self {
        case .center, .left, .right: return 0.0
        case .up, .upLeft, .upRight: return 0.14
        case .down, .downLeft, .downRight: return -0.14
        }
    }

    public var ringIndex: Int {
        switch self {
        case .center: return 0
        case .up: return 1
        case .upRight: return 2
        case .right: return 3
        case .downRight: return 4
        case .down: return 5
        case .downLeft: return 6
        case .left: return 7
        case .upLeft: return 8
        }
    }
}

public struct FaceEmbeddingSample: Codable, Sendable, Identifiable {
    public let id: UUID
    public let pose: EnrollmentPose
    public let vector: [Float]
    public let captureQuality: Float
    public let capturedAt: Date

    public init(
        id: UUID = UUID(),
        pose: EnrollmentPose,
        vector: [Float],
        captureQuality: Float,
        capturedAt: Date = Date()
    ) {
        self.id = id
        self.pose = pose
        self.vector = vector
        self.captureQuality = captureQuality
        self.capturedAt = capturedAt
    }
}

public struct FaceIdentity: Codable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var isEnabled: Bool
    public var samples: [FaceEmbeddingSample]
    public let createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        name: String,
        isEnabled: Bool = true,
        samples: [FaceEmbeddingSample],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.isEnabled = isEnabled
        self.samples = samples
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// Mean L2-normalized centroid embedding across all captured poses.
    public var centroid: [Float] {
        guard let first = samples.first else { return [] }
        let dim = first.vector.count
        var sum = [Float](repeating: 0, count: dim)
        var validCount: Float = 0
        for sample in samples where sample.vector.count == dim {
            for i in 0..<dim {
                sum[i] += sample.vector[i]
            }
            validCount += 1
        }
        guard validCount > 0 else { return [] }
        return VectorMath.l2Normalize(sum)
    }
}

// MARK: - Settings & Configuration

public enum LivenessStrictness: String, CaseIterable, Codable, Identifiable, Sendable {
    case off = "Off"
    case light = "Light (Anti-Spoof Only)"
    case heavy = "Heavy (Anti-Spoof + 3D/Blink)"

    public var id: String { rawValue }
}

public enum AutoLockTimeout: Int, CaseIterable, Codable, Identifiable, Sendable {
    case fifteenMinutes = 900
    case oneHour = 3600
    case fourHours = 14400
    case eightHours = 28800
    case never = 0

    public var id: Int { rawValue }

    public var label: String {
        switch self {
        case .fifteenMinutes: return "15 minutes"
        case .oneHour: return "1 hour"
        case .fourHours: return "4 hours"
        case .eightHours: return "8 hours"
        case .never: return "Never"
        }
    }
}

public struct TrustedWiFi: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public var ssid: String
    public var isEnabled: Bool

    public init(id: UUID = UUID(), ssid: String, isEnabled: Bool = true) {
        self.id = id
        self.ssid = ssid
        self.isEnabled = isEnabled
    }
}

public enum AppAppearanceMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case light = "Light"
    case dark = "Dark"

    public var id: String { rawValue }
}

public struct LookinSettings: Codable, Sendable {
    public var isEnabled: Bool = true
    public var appearanceMode: AppAppearanceMode = .light
    public var triggerOnWake: Bool = true
    public var triggerOnLock: Bool = true
    public var triggerOnSpacebar: Bool = true
    public var similarityThreshold: Float = 0.72
    public var livenessStrictness: LivenessStrictness = .heavy
    public var showNotchAnimations: Bool = true
    public var enableEdgeLight: Bool = true
    public var edgeLightLuminanceThreshold: Float = 0.24
    public var enableTrackpadHaptics: Bool = true
    public var autoLockTimeout: AutoLockTimeout = .fourHours
    public var requireTrustedPlaces: Bool = false
    public var trustedWiFiNetworks: [TrustedWiFi] = []
    public var preferredCameraID: String? = nil
    public var scanTimeoutSeconds: Double = 8.0

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try c.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
        appearanceMode = try c.decodeIfPresent(AppAppearanceMode.self, forKey: .appearanceMode) ?? .light
        triggerOnWake = try c.decodeIfPresent(Bool.self, forKey: .triggerOnWake) ?? true
        triggerOnLock = try c.decodeIfPresent(Bool.self, forKey: .triggerOnLock) ?? true
        triggerOnSpacebar = try c.decodeIfPresent(Bool.self, forKey: .triggerOnSpacebar) ?? true
        similarityThreshold = try c.decodeIfPresent(Float.self, forKey: .similarityThreshold) ?? 0.72
        livenessStrictness = try c.decodeIfPresent(LivenessStrictness.self, forKey: .livenessStrictness) ?? .heavy
        showNotchAnimations = try c.decodeIfPresent(Bool.self, forKey: .showNotchAnimations) ?? true
        enableEdgeLight = try c.decodeIfPresent(Bool.self, forKey: .enableEdgeLight) ?? true
        edgeLightLuminanceThreshold = try c.decodeIfPresent(Float.self, forKey: .edgeLightLuminanceThreshold) ?? 0.24
        enableTrackpadHaptics = try c.decodeIfPresent(Bool.self, forKey: .enableTrackpadHaptics) ?? true
        autoLockTimeout = try c.decodeIfPresent(AutoLockTimeout.self, forKey: .autoLockTimeout) ?? .fourHours
        requireTrustedPlaces = try c.decodeIfPresent(Bool.self, forKey: .requireTrustedPlaces) ?? false
        trustedWiFiNetworks = try c.decodeIfPresent([TrustedWiFi].self, forKey: .trustedWiFiNetworks) ?? []
        preferredCameraID = try c.decodeIfPresent(String.self, forKey: .preferredCameraID)
        scanTimeoutSeconds = try c.decodeIfPresent(Double.self, forKey: .scanTimeoutSeconds) ?? 8.0
    }
}

// MARK: - Runtime Scan & Telemetry State

public enum NotchScanState: Equatable, Sendable {
    case hidden
    case idle
    case scanning(progress: Double)
    case verified(identityName: String)
    case spoofDetected(reason: String)
    case failed(reason: String)
    case pausedUntrusted(network: String)
}

public struct LivenessTelemetry: Sendable {
    public var isLive: Bool = false
    public var spoofReason: String? = nil
    public var confirmCue: String? = nil
    public var glareRatio: Float = 0
    public var hasDeviceFrame: Bool = false
    public var eyeAspectRatio: Float = 0
    public var blinkDetected: Bool = false
    public var headMotionDelta: Float = 0
    public var ambientLuminance: Float = 1.0
    public var framesEvaluated: Int = 0
}

public struct FaceLabMetrics: Sendable {
    public var faceDetected: Bool = false
    public var bestMatchName: String = "—"
    public var similarityScore: Float = 0
    public var captureQuality: Float = 0
    public var yawDegrees: Double = 0
    public var pitchDegrees: Double = 0
    public var embeddingProvider: String = "Vision + Geometry"
    public var liveness: LivenessTelemetry = LivenessTelemetry()
    public var fps: Double = 0
}

// MARK: - Vector Math Helpers

public enum VectorMath {
    public static func l2Normalize(_ vector: [Float]) -> [Float] {
        let normSq = vector.reduce(Float(0)) { $0 + $1 * $1 }
        let norm = sqrt(normSq)
        guard norm > 1e-8 else { return vector }
        return vector.map { $0 / norm }
    }

    public static func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        var dot: Float = 0
        var normA: Float = 0
        var normB: Float = 0
        for i in 0..<a.count {
            dot += a[i] * b[i]
            normA += a[i] * a[i]
            normB += b[i] * b[i]
        }
        let denom = sqrt(normA) * sqrt(normB)
        guard denom > 1e-8 else { return 0 }
        return max(-1, min(1, dot / denom))
    }
}
