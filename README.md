<div align="center">

<br>

<img src="Resources/logo.png" alt="Lookin Logo" width="128" height="128" />

# Lookin

### Native, On-Device Face Unlock for macOS

**Pure Swift 6** · **macOS 14.0+** · **Apple Silicon & Intel Universal** · **100% On-Device** · **MIT License**

<br>

[Download](#-installation) &nbsp;·&nbsp; [Highlights](#-what-makes-lookin-different) &nbsp;·&nbsp; [Security](#-privacy--security-architecture) &nbsp;·&nbsp; [Build from Source](#-build-from-source-no-xcode-required) &nbsp;·&nbsp; [FAQ](#-frequently-asked-questions)

</div>

<br>

**Lookin** brings fluid, iPhone-grade Face ID unlocking to your Mac using the built-in webcam or an external camera. Engineered from scratch in native **Swift 6** and **SwiftUI** by **SUMAN M**, Lookin combines a hardware-fitted Dynamic Island notch HUD, an official macOS System Settings interface, and a SIMD-accelerated multi-channel biometric engine—without ever sending a single frame or byte off your Mac.

<br>

> [!IMPORTANT]
> ### Security Transparency — Read Before Installing
> Mac webcams are 2D RGB cameras and do not include Apple's TrueDepth infrared depth projector.
> - **Photo & Screen Spoofs:** With **Heavy Liveness** enabled, Lookin rejects printed photos and phone/tablet screens using screen glare, device bezel detection, blink cycles, and 3D nose-vs-eye parallax.
> - **Video Replay Limitation:** A 2D webcam cannot reliably defeat a high-resolution video playback of your face.
> - **Lock-Screen Mechanism:** Because macOS does not expose a third-party biometric login API, Lookin unlocks your Mac by typing your encrypted login password directly at the lock screen once all 5 security gates pass.
>
> **Lookin is a private convenience layer—not a replacement for hardware Touch ID.**

---

## ✨ What Makes Lookin Different

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>🟢 Dynamic Island Notch HUD</h3>
      Hardware-fitted to your MacBook's notch (with a sleek floating pill on notchless Macs). Features pure OLED black, Apple Face ID Green, a 120Hz 4-ring Quaternion 3D orbital spin on match, an animated checkmark, and an out-of-phase red shake on rejection.
    </td>
    <td width="50%" valign="top">
      <h3>🎯 64-Tick iPhone-Style Setup</h3>
      Focused OLED Face ID enrollment screen with a 64-tick luminous green progress ring, live 60fps head-tracking glow, and natural free-flow 360° head-roll capture across 9 angles—no photos are ever written to disk.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>⚡ Strict Biometric v2.1 Engine</h3>
      Powered by Apple's <code>Accelerate</code> (<code>vDSP</code>) SIMD math over a 720p HD zero-backlog pipeline. Fuses zero-mean Vision FeaturePrint, center-weighted 6×6 Facial HOG texture, and 24-d Euclidean facial geometry with hard per-channel floors.
    </td>
    <td width="50%" valign="top">
      <h3>🛡️ Multi-Cue Anti-Spoof Liveness</h3>
      Evaluates a rolling frame window for both <strong>Deny cues</strong> (screen glare & rectangular phone/tablet bezels) and <strong>Confirm cues</strong> (real blink close→reopen cycles & 3D head-turn parallax).
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>🎨 Official macOS Settings UI</h3>
      Clean, native macOS System Settings desktop app with Light Mode as default, an instant Light/Dark toolbar switcher, multi-identity management, Trusted Wi-Fi Places, Edge Light, and live Face Lab diagnostics.
    </td>
    <td width="50%" valign="top">
      <h3>🔐 AES-256-GCM Keychain Vault</h3>
      Both your face embeddings and Mac password are encrypted at rest with <strong>AES-256-GCM</strong>. The 256-bit master key lives inside macOS Keychain behind Touch ID with configurable auto-lock timeouts.
    </td>
  </tr>
</table>

---

## 🚀 Installation

### System Requirements
- **macOS 14.0 Sonoma or later** (Apple Silicon `arm64` & Intel `x86_64` Universal Binary)
- Built-in FaceTime HD camera or any external USB webcam

### Quick Install via Universal DMG
1. Open the **Releases** section of this repository and download the latest **`Lookin-*.dmg`**.
2. Open the `.dmg` and drag **Lookin.app** into your **Applications** folder.
3. Because Lookin is an ad-hoc signed open-source build, clear the macOS Gatekeeper quarantine flag on first launch:
   ```bash
   xattr -cr /Applications/Lookin.app && open /Applications/Lookin.app
   ```
4. Launch **Lookin**, unlock the Keychain Vault with Touch ID, save your Mac login password, and enroll your face in **Identities → Add Face**.

---

## 🔑 Required Permissions

| Permission | Purpose | Scope |
|---|---|---|
| **Camera** | Reads live video frames for face verification | Strictly in-memory; images are never saved |
| **Accessibility** | Types your decrypted password into the macOS lock screen | Triggered only after all 5 unlock gates pass |
| **Touch ID / Keychain** | Protects the 256-bit AES-GCM vault master key | Session auto-locks after your chosen idle period |
| **Location** *(Optional)* | Reads current Wi-Fi SSID for **Trusted Places** | Used only if you enable Trusted Wi-Fi filtering |

---

## 🔒 Privacy & Security Architecture

### Zero-Image Biometric Storage
During enrollment, each of the 9 head angles is converted in memory into a normalized hybrid biometric vector and encrypted immediately into `identities.enc` using **AES-256-GCM**. Raw camera frames are discarded the instant analysis finishes.

### The 5-Gate Unlock Pipeline
Lookin will **never** type your password on a face match alone. Every unlock must satisfy all five independent gates:

```text
[1] Vault Session Authorized (Touch ID / Keychain active & not auto-locked)
 └─▶ [2] Lock Screen Verified (macOS login screen is genuinely active)
      └─▶ [3] Trusted Place Passed (Current Wi-Fi is trusted, if enabled)
           └─▶ [4] Strict Biometric v2.1 Match (3 consecutive frames ≥ threshold & all channel floors passed)
                └─▶ [5] Multi-Cue Liveness Passed (No screen glare/bezel + real blink or 3D parallax)
                     └─▶ Unlock Mac via Accessibility HID
```

### Live Telemetry with Face Lab
Inspect the engine transparently at any time in the built-in **Face Lab** tab—view real-time similarity score, per-frame FPS, head yaw/pitch angles, liveness cues, screen glare ratio, ambient luminance, and the live lock-screen event log.

---

## 🛠️ Build from Source (No Xcode Required)

Lookin compiles directly with Apple's Swift 6 Command Line Tools (`swiftc`)—no full Xcode installation needed:

```bash
# 1. Clone the repository
git clone https://github.com/Suman-11-web/Lookin.git
cd Lookin

# 2. Build Lookin.app (Release, Swift 6)
chmod +x scripts/build_app.sh scripts/build_dmg.sh
./scripts/build_app.sh

# 3. Launch
open build/Lookin.app
```

To package a distributable `.dmg` locally:
```bash
SKIP_APP_BUILD=1 bash scripts/build_dmg.sh 1.2.3
```

---

## ❓ Frequently Asked Questions

<details>
<summary><strong>Does Lookin upload my face data or password anywhere?</strong></summary>
<br>
No. Lookin has zero analytics, zero telemetry servers, and zero cloud dependencies. Face recognition, liveness detection, and AES-256-GCM encryption run 100% locally on your Mac.
</details>

<details>
<summary><strong>Can I enroll multiple appearances (with/without glasses) or multiple users?</strong></summary>
<br>
Yes. Open <strong>Identities → Add Face</strong> to enroll multiple profiles or appearances. You can toggle individual identities on or off or erase all vault data with a single click.
</details>

<details>
<summary><strong>Does it work in dark rooms?</strong></summary>
<br>
Yes. <strong>Edge Light</strong> automatically detects low ambient luminance and casts a soft white glow around the edges of your display to illuminate your face.
</details>

<details>
<summary><strong>Does it support Intel Macs and Macs without a notch?</strong></summary>
<br>
Yes. GitHub Releases ship a Universal binary (<code>arm64</code> + <code>x86_64</code>). On displays without a hardware notch, the HUD adapts cleanly into a centered Dynamic Island–style floating pill.
</details>

---

## 👨‍💻 Founder & Developer

Designed, architected, and developed by **SUMAN M**.

## 📄 License

Lookin is open-source software licensed under the [MIT License](LICENSE).

<div align="center">
  <sub>Copyright © 2026 <strong>SUMAN M</strong>. Built natively in Swift 6 for macOS.</sub>
</div>
