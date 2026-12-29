# Lookin — Native Face Unlock for macOS

**Lookin** is a 100% original, privacy-first macOS Face Unlock app built in Swift 6 & SwiftUI. It runs completely on-device using Apple's Vision, Core ML, AVFoundation, CryptoKit, and macOS Keychain frameworks—no Xcode required to build.

## Architecture & Highlights
- **On-Device Face Recognition (`FaceEmbeddingEngine`)**: Converts live camera frames in memory into L2-normalized embeddings using Apple Vision's neural feature print + 3D-invariant facial geometry, with automatic drop-in support for a compiled `Resources/Models/ArcFace.mlmodelc` (512-d Core ML model).
- **Multi-Cue Anti-Spoof Liveness (`LivenessEngine`)**: Rolling ~2.2s window combining **Deny cues** (screen glare detection + rectangular phone/tablet bezel detection) and **Confirm cues** (natural eye blink via Eye Aspect Ratio + 3D head/nose parallax).
- **Encrypted Biometric Vault (`VaultManager`)**: Both face embeddings (`identities.enc`) and your Mac unlock password (`credentials.enc`) are encrypted with **AES-256-GCM**. The 256-bit master key is stored in macOS Keychain and gated by Touch ID / device password, with configurable auto-lock timeouts.
- **5-Gate Unlock Pipeline (`LookinCoordinator`)**: Password entry only fires when all five conditions pass: authorized vault session, Mac genuinely at the lock screen, Trusted Place / Wi-Fi check, identity match above threshold across consecutive frames, and liveness verification.
- **Notch Dynamic Island HUD & Edge Light**: Floating borderless notch/pill overlay with spring animations, hover-to-retry with trackpad haptics, and automatic low-light screen edge glow.
- **Face Lab**: Built-in live telemetry console showing cosine similarity, capture quality, yaw/pitch, EAR blink value, glare ratio, ambient luminance, and FPS.

## Download (macOS Universal DMG)
Download the latest `Lookin-*.dmg` (Apple Silicon & Intel Universal) from the **Releases** section of this repository, drag **Lookin.app** to **Applications**, and if macOS Gatekeeper warns on first launch (ad-hoc signed open-source build), run:
```bash
xattr -cr /Applications/Lookin.app && open /Applications/Lookin.app
```

## Build from Source
```bash
chmod +x scripts/build_app.sh
./scripts/build_app.sh
open build/Lookin.app
```

## Security Note
Mac webcams are 2D RGB cameras without TrueDepth infrared depth sensors. Lookin is designed as a fast, privacy-preserving convenience layer and does not replace hardware Touch ID.

## License
Lookin is released under the [MIT License](LICENSE).
