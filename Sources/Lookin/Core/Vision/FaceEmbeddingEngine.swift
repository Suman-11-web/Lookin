import Foundation
import Vision
import CoreML
import CoreImage
import Accelerate

public struct DetectedFaceAnalysis: Sendable {
    public let boundingBox: CGRect
    public let yawRadians: Double
    public let pitchRadians: Double
    public let rollRadians: Double
    public let captureQuality: Float
    public let embedding: [Float]
    public let leftEyePoints: [CGPoint]
    public let rightEyePoints: [CGPoint]
    public let noseCenter: CGPoint?
    public let providerName: String
}

/// On-device face detection, alignment, and embedding extraction.
/// Automatically uses an ArcFace Core ML model if bundled in Resources/Models/ArcFace.mlmodelc,
/// and seamlessly falls back to Apple's native Vision FeaturePrint + 3D Geometric Descriptor.
public final class FaceEmbeddingEngine: @unchecked Sendable {
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])
    private var coreMLModel: VNCoreMLModel?
    public private(set) var providerName: String = "Apple Vision Neural + Geometry"

    public init() {
        loadOptionalArcFaceModel()
    }

    private func loadOptionalArcFaceModel() {
        let candidatePaths: [URL] = [
            Bundle.main.resourceURL?.appendingPathComponent("Models/ArcFace.mlmodelc"),
            Bundle.main.resourceURL?.appendingPathComponent("ArcFace.mlmodelc"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                .appendingPathComponent("Resources/Models/ArcFace.mlmodelc")
        ].compactMap { $0 }

        for url in candidatePaths where FileManager.default.fileExists(atPath: url.path) {
            let config = MLModelConfiguration()
            config.computeUnits = .all
            if let mlModel = try? MLModel(contentsOf: url, configuration: config),
               let vnModel = try? VNCoreMLModel(for: mlModel) {
                self.coreMLModel = vnModel
                self.providerName = "Core ML ArcFace (512-d)"
                return
            }
        }
    }

    public func analyze(pixelBuffer: CVPixelBuffer) -> DetectedFaceAnalysis? {
        let landmarksRequest = VNDetectFaceLandmarksRequest()
        let qualityRequest = VNDetectFaceCaptureQualityRequest()

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        do {
            try handler.perform([landmarksRequest, qualityRequest])
        } catch {
            return nil
        }

        guard let face = landmarksRequest.results?.max(by: {
            ($0.boundingBox.width * $0.boundingBox.height) < ($1.boundingBox.width * $1.boundingBox.height)
        }) else {
            return nil
        }

        let quality = qualityRequest.results?.first?.faceCaptureQuality ?? 0.65
        let yaw = face.yaw?.doubleValue ?? 0.0
        let pitch = face.pitch?.doubleValue ?? 0.0
        let roll = face.roll?.doubleValue ?? 0.0

        let leftEye = face.landmarks?.leftEye?.normalizedPoints ?? []
        let rightEye = face.landmarks?.rightEye?.normalizedPoints ?? []
        let nosePts = face.landmarks?.nose?.normalizedPoints ?? []
        let noseCenter: CGPoint? = nosePts.isEmpty ? nil : CGPoint(
            x: nosePts.reduce(0) { $0 + $1.x } / CGFloat(nosePts.count),
            y: nosePts.reduce(0) { $0 + $1.y } / CGFloat(nosePts.count)
        )

        guard let croppedFace = cropAndAlignFace(pixelBuffer: pixelBuffer, boundingBox: face.boundingBox, roll: roll) else {
            return nil
        }

        let embedding: [Float]
        if let mlModel = coreMLModel,
           let arcFaceVec = extractArcFaceEmbedding(from: croppedFace, model: mlModel) {
            embedding = arcFaceVec
        } else if let visionVec = extractVisionHybridEmbedding(from: croppedFace, face: face) {
            embedding = visionVec
        } else {
            return nil
        }

        return DetectedFaceAnalysis(
            boundingBox: face.boundingBox,
            yawRadians: yaw,
            pitchRadians: pitch,
            rollRadians: roll,
            captureQuality: quality,
            embedding: embedding,
            leftEyePoints: leftEye,
            rightEyePoints: rightEye,
            noseCenter: noseCenter,
            providerName: providerName
        )
    }

    /// Matches a live embedding against all enabled enrolled identities.
    public func match(
        embedding: [Float],
        against identities: [FaceIdentity]
    ) -> (identity: FaceIdentity?, score: Float) {
        var bestIdentity: FaceIdentity?
        var bestScore: Float = 0

        for identity in identities where identity.isEnabled {
            // Compare against both the centroid and the closest pose sample (robust across angles/glasses)
            let centroidScore = VectorMath.cosineSimilarity(embedding, identity.centroid)
            let bestSampleScore = identity.samples
                .map { VectorMath.cosineSimilarity(embedding, $0.vector) }
                .max() ?? 0
            let blended = 0.55 * centroidScore + 0.45 * bestSampleScore

            if blended > bestScore {
                bestScore = blended
                bestIdentity = identity
            }
        }
        return (bestIdentity, bestScore)
    }

    // MARK: - Face Crop & Alignment

    private func cropAndAlignFace(
        pixelBuffer: CVPixelBuffer,
        boundingBox: CGRect,
        roll: Double
    ) -> CGImage? {
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let imgW = ciImage.extent.width
        let imgH = ciImage.extent.height

        // Expand slightly around the face box for full forehead/chin context
        let padX = boundingBox.width * 0.12
        let padY = boundingBox.height * 0.14
        let cropRect = CGRect(
            x: max(0, (boundingBox.origin.x - padX) * imgW),
            y: max(0, (boundingBox.origin.y - padY) * imgH),
            width: min(imgW, (boundingBox.width + 2 * padX) * imgW),
            height: min(imgH, (boundingBox.height + 2 * padY) * imgH)
        ).intersection(ciImage.extent)

        guard cropRect.width >= 32, cropRect.height >= 32 else { return nil }

        var cropped = ciImage.cropped(to: cropRect)
        if abs(roll) > 0.03 {
            let cx = cropped.extent.midX
            let cy = cropped.extent.midY
            let transform = CGAffineTransform(translationX: cx, y: cy)
                .rotated(by: CGFloat(-roll))
                .translatedBy(x: -cx, y: -cy)
            cropped = cropped.transformed(by: transform)
        }

        // Normalize to 224x224 for consistent feature extraction
        let scaleX = 224.0 / max(1, cropped.extent.width)
        let scaleY = 224.0 / max(1, cropped.extent.height)
        let resized = cropped
            .transformed(by: CGAffineTransform(translationX: -cropped.extent.origin.x, y: -cropped.extent.origin.y))
            .transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))

        return ciContext.createCGImage(resized, from: CGRect(x: 0, y: 0, width: 224, height: 224))
    }

    // MARK: - Core ML ArcFace Provider

    private func extractArcFaceEmbedding(from image: CGImage, model: VNCoreMLModel) -> [Float]? {
        let request = VNCoreMLRequest(model: model)
        request.imageCropAndScaleOption = .scaleFill
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do {
            try handler.perform([request])
            guard let observation = request.results?.first as? VNCoreMLFeatureValueObservation,
                  let multiArray = observation.featureValue.multiArrayValue else {
                return nil
            }
            let count = multiArray.count
            var vector = [Float](repeating: 0, count: count)
            for i in 0..<count {
                vector[i] = multiArray[i].floatValue
            }
            return VectorMath.l2Normalize(vector)
        } catch {
            return nil
        }
    }

    // MARK: - Native Apple Vision FeaturePrint + Geometric Landmark Fusion

    private func extractVisionHybridEmbedding(from image: CGImage, face: VNFaceObservation) -> [Float]? {
        let fpRequest = VNGenerateImageFeaturePrintRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do {
            try handler.perform([fpRequest])
            guard let observation = fpRequest.results?.first as? VNFeaturePrintObservation else {
                return nil
            }
            let count = observation.elementCount
            var featurePrint = [Float](repeating: 0, count: count)
            observation.data.withUnsafeBytes { rawBuf in
                if observation.elementType == .float {
                    let typed = rawBuf.bindMemory(to: Float.self)
                    for i in 0..<min(count, typed.count) {
                        featurePrint[i] = typed[i]
                    }
                }
            }
            let normFP = VectorMath.l2Normalize(featurePrint)
            let geo = VectorMath.l2Normalize(extractGeometricRatios(from: face))

            // Fuse 85% neural feature print + 15% pose-invariant facial geometry
            var fused = normFP.map { $0 * 0.85 }
            fused.append(contentsOf: geo.map { $0 * 0.15 })
            return VectorMath.l2Normalize(fused)
        } catch {
            return nil
        }
    }

    private func extractGeometricRatios(from face: VNFaceObservation) -> [Float] {
        guard let lm = face.landmarks else { return [Float](repeating: 0, count: 16) }

        func centroid(_ region: VNFaceLandmarkRegion2D?) -> CGPoint {
            guard let pts = region?.normalizedPoints, !pts.isEmpty else { return .zero }
            let sx = pts.reduce(0) { $0 + $1.x } / CGFloat(pts.count)
            let sy = pts.reduce(0) { $0 + $1.y } / CGFloat(pts.count)
            return CGPoint(x: sx, y: sy)
        }

        func dist(_ a: CGPoint, _ b: CGPoint) -> Float {
            Float(hypot(a.x - b.x, a.y - b.y))
        }

        let le = centroid(lm.leftEye)
        let re = centroid(lm.rightEye)
        let nose = centroid(lm.nose)
        let lips = centroid(lm.outerLips)
        let lBrow = centroid(lm.leftEyebrow)
        let rBrow = centroid(lm.rightEyebrow)
        let contour = lm.faceContour?.normalizedPoints ?? []
        let chin = contour.isEmpty ? CGPoint(x: 0.5, y: 0.0) : contour[contour.count / 2]
        let leftCheek = contour.first ?? CGPoint(x: 0.0, y: 0.5)
        let rightCheek = contour.last ?? CGPoint(x: 1.0, y: 0.5)

        let iod = max(0.001, dist(le, re)) // Inter-ocular distance as scale normalizer

        return [
            dist(le, nose) / iod,
            dist(re, nose) / iod,
            dist(nose, lips) / iod,
            dist(le, lips) / iod,
            dist(re, lips) / iod,
            dist(le, lBrow) / iod,
            dist(re, rBrow) / iod,
            dist(nose, chin) / iod,
            dist(lips, chin) / iod,
            dist(leftCheek, rightCheek) / iod,
            dist(leftCheek, nose) / iod,
            dist(rightCheek, nose) / iod,
            Float(le.y - nose.y) / iod,
            Float(re.y - nose.y) / iod,
            Float(nose.y - lips.y) / iod,
            Float(lips.y - chin.y) / iod
        ]
    }
}
