import SwiftUI
import AVFoundation

@MainActor
final class EnrollmentViewModel: ObservableObject {
    @Published var identityName: String = "My Face"
    @Published var capturedSamples: [EnrollmentPose: FaceEmbeddingSample] = [:]
    @Published var activePoseIndex: Int = 0
    @Published var liveQuality: Float = 0
    @Published var statusHint: String = "Position your face inside the ring"
    @Published var errorMessage: String? = nil

    let poses = EnrollmentPose.allCases
    let camera = CameraManager()
    private let engine = FaceEmbeddingEngine()
    private var lastCaptureTime: Date = .distantPast

    var currentPose: EnrollmentPose {
        poses[min(activePoseIndex, poses.count - 1)]
    }

    var isComplete: Bool {
        capturedSamples.count == poses.count
    }

    func startCamera() {
        Task {
            let granted = await CameraManager.requestPermission()
            guard granted else {
                errorMessage = "Camera permission is required to enroll your face."
                return
            }
            let preferredCam = SettingsStore.shared.settings.preferredCameraID
            camera.start(preferredDeviceID: preferredCam) { [weak self] pixelBuffer in
                guard let self else { return }
                let analysis = self.engine.analyze(pixelBuffer: pixelBuffer)
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let analysis {
                        self.handleFrame(analysis)
                    } else {
                        self.statusHint = "No face detected — move closer to the camera"
                        self.liveQuality = 0
                    }
                }
            }
        }
    }

    func stopCamera() {
        camera.stop()
    }

    func forceNextCapture() {
        lastCaptureTime = .distantPast
    }

    private func handleFrame(_ analysis: DetectedFaceAnalysis) {
        guard !isComplete else { return }
        liveQuality = analysis.captureQuality

        let pose = currentPose
        let yawDiff = abs(analysis.yawRadians - pose.targetYaw)
        let pitchDiff = abs(analysis.pitchRadians - pose.targetPitch)

        let poseMatches = yawDiff < 0.28 && pitchDiff < 0.26
        let cooldownPassed = Date().timeIntervalSince(lastCaptureTime) > 0.65

        if analysis.captureQuality < 0.25 {
            statusHint = "Improve lighting or hold steady"
            return
        }

        if poseMatches && cooldownPassed {
            let sample = FaceEmbeddingSample(
                pose: pose,
                vector: analysis.embedding,
                captureQuality: analysis.captureQuality
            )
            capturedSamples[pose] = sample
            lastCaptureTime = Date()
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)

            if activePoseIndex + 1 < poses.count {
                activePoseIndex += 1
                statusHint = "Captured! Next: \(currentPose.rawValue)"
            } else {
                statusHint = "Ready to encrypt and save to Lookin Vault."
                camera.stop()
            }
        } else if !poseMatches {
            statusHint = "Adjust gently: \(pose.rawValue)"
        }
    }

    func saveIdentity() -> Bool {
        let trimmed = identityName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let orderedSamples = poses.compactMap { capturedSamples[$0] }
        let identity = FaceIdentity(name: trimmed, isEnabled: true, samples: orderedSamples)
        do {
            try VaultManager.shared.addIdentity(identity)
            LookinCoordinator.shared.updateStatusBanner()
            camera.stop()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

/// Guided 9-pose Face ID enrollment sheet.
/// Never stores photos — converts each pose into an encrypted embedding vector and discards the frame.
public struct EnrollmentView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm = EnrollmentViewModel()

    public init() {}

    public var body: some View {
        VStack(spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Enroll Face Identity")
                        .font(.title2.bold())
                    Text("Turn your head gently through 9 angles. Images are never saved to disk.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Cancel") {
                    vm.stopCamera()
                    dismiss()
                }
            }

            TextField("Identity Name (e.g. Suman, With Glasses)", text: $vm.identityName)
                .textFieldStyle(.roundedBorder)

            ZStack {
                CameraPreviewView(session: vm.camera.session)
                    .frame(width: 240, height: 240)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white.opacity(0.18), lineWidth: 2)
                    )

                ForEach(0..<vm.poses.count, id: \.self) { idx in
                    let pose = vm.poses[idx]
                    let done = vm.capturedSamples[pose] != nil
                    let active = idx == vm.activePoseIndex && !vm.isComplete
                    Circle()
                        .trim(
                            from: CGFloat(idx) / CGFloat(vm.poses.count) + 0.012,
                            to: CGFloat(idx + 1) / CGFloat(vm.poses.count) - 0.012
                        )
                        .stroke(
                            done ? Color.green : (active ? Color.cyan : Color.gray.opacity(0.35)),
                            style: StrokeStyle(lineWidth: active ? 7 : 5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: 266, height: 266)
                        .animation(.easeInOut(duration: 0.25), value: done)
                }
            }
            .padding(.vertical, 6)

            VStack(spacing: 6) {
                Text(vm.isComplete ? "All 9 Poses Captured!" : vm.currentPose.rawValue)
                    .font(.headline)
                    .foregroundStyle(vm.isComplete ? .green : .primary)

                Text(vm.statusHint)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Text("Capture Quality")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    ProgressView(value: Double(vm.liveQuality))
                        .frame(width: 140)
                        .tint(vm.liveQuality > 0.45 ? .green : .orange)
                    Text("\(Int(vm.liveQuality * 100))%")
                        .font(.caption2.monospacedDigit())
                }
            }

            if let errorMessage = vm.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Button("Ready Next Pose") {
                    vm.forceNextCapture()
                }
                .disabled(vm.isComplete)

                Spacer()

                Button("Save Encrypted Identity") {
                    if vm.saveIdentity() {
                        dismiss()
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!vm.isComplete || vm.identityName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 480)
        .onAppear {
            vm.startCamera()
        }
        .onDisappear {
            vm.stopCamera()
        }
    }
}
