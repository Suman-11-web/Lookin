import SwiftUI
import AVFoundation

/// NSViewRepresentable hosting a mirrored live AVCaptureVideoPreviewLayer.
public struct CameraPreviewView: NSViewRepresentable {
    public let session: AVCaptureSession

    public init(session: AVCaptureSession) {
        self.session = session
    }

    public func makeNSView(context: Context) -> PreviewHostView {
        let view = PreviewHostView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    public func updateNSView(_ nsView: PreviewHostView, context: Context) {
        if nsView.previewLayer.session !== session {
            nsView.previewLayer.session = session
        }
    }

    public final class PreviewHostView: NSView {
        public let previewLayer = AVCaptureVideoPreviewLayer()

        public override init(frame frameRect: NSRect) {
            super.init(frame: frameRect)
            wantsLayer = true
            layer?.addSublayer(previewLayer)
            // Mirror horizontally like a Face ID enrollment view
            previewLayer.setAffineTransform(CGAffineTransform(scaleX: -1, y: 1))
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        public override func layout() {
            super.layout()
            previewLayer.frame = bounds
        }
    }
}
