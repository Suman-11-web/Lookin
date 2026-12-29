<div align="center">

<br>

<img src="Resources/logo.png" alt="Lookin" width="132" height="132" />

<br>

<h3><strong>Lookin</strong></h3>

<p><strong>Native, on-device Face Unlock for macOS.</strong><br>
Unlock your Mac with a glance—pure Swift 6, hardware-fitted Dynamic Island HUD, and zero cloud dependencies.</p>

<p>
  <a href="https://github.com/Suman-11-web/Lookin/releases/download/v1.2.5/Lookin-1.2.5.dmg"><img src="Resources/assets/badge-version.svg" alt="Release v1.2.5" /></a>
  <img src="Resources/assets/badge-macos.svg" alt="macOS 14.0+" />
  <img src="Resources/assets/badge-arch.svg" alt="Universal Binary" />
  <img src="Resources/assets/badge-swift.svg" alt="Built with Swift 6" />
  <a href="LICENSE"><img src="Resources/assets/badge-license.svg" alt="MIT License" /></a>
</p>

<br>

<p>
  <a href="https://github.com/Suman-11-web/Lookin/releases/download/v1.2.5/Lookin-1.2.5.dmg">
    <img src="Resources/assets/download-macos.svg" alt="Download Lookin v1.2.5 for macOS" width="214" />
  </a>
</p>

<p>
  <a href="https://lookinofficial.vercel.app/">Website</a> &nbsp;·&nbsp;
  <a href="#features">Features</a> &nbsp;·&nbsp;
  <a href="#how-it-works">How It Works</a> &nbsp;·&nbsp;
  <a href="#privacy--security">Privacy & Security</a> &nbsp;·&nbsp;
  <a href="#installation">Installation</a> &nbsp;·&nbsp;
  <a href="#build-from-source">Build</a> &nbsp;·&nbsp;
  <a href="#faq">FAQ</a>
</p>

<br>

</div>

<div align="center">

| Processing | Encryption | Notch Motion | Build Toolchain |
| :---: | :---: | :---: | :---: |
| **100% On-Device** | **AES-256-GCM + Keychain** | **120Hz ProMotion** | **Swift 6 (No Xcode)** |

</div>

<br>

**Lookin** brings fluid, iPhone-style Face ID unlocking to macOS using your Mac's built-in camera or an external webcam. Designed and engineered from scratch in native **Swift 6** and **SwiftUI** by **SUMAN M**, Lookin combines a hardware-matched Dynamic Island notch overlay, an official macOS System Settings interface, and an `Accelerate`-powered biometric engine—keeping every frame, embedding, and credential strictly on your machine.

<br>

> [!WARNING]
> **Security Transparency — Read Before Installing**
>
> Mac webcams are 2D RGB cameras and do not include Apple's TrueDepth infrared depth sensors.
> - With **Heavy Liveness** enabled, Lookin blocks printed photos and phone/tablet screens using screen glare, device bezel detection, real blink cycles, and 3D nose-vs-eye parallax.
> - A 2D webcam cannot reliably defeat a high-resolution video replay of your face.
> - Because macOS does not provide a third-party biometric login API, Lookin unlocks your Mac by typing your encrypted login password at the lock screen once all five security gates succeed.
>
> Treat Lookin as a fast, private convenience layer alongside—not a replacement for—hardware Touch ID.

---

## Features

<table>
  <tr>
    <td width="50%" valign="top">
      <h4>Dynamic Island Notch HUD</h4>
      Precision-fitted to the MacBook hardware notch (and automatically adapts into a centered floating pill on notchless displays). Renders in pure OLED black with Apple Face ID Green, a 120Hz 4-ring Quaternion 3D orbital spin on match, an animated checkmark, and an out-of-phase red shake on rejection.
    </td>
    <td width="50%" valign="top">
      <h4>64-Tick iPhone-Style Face Setup</h4>
      Focused OLED enrollment experience featuring a 64-tick luminous progress ring, live 60fps head-tracking glow, and natural free-flow 360° head-roll capture across 9 angles. Camera images are converted to vectors in memory and discarded immediately.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h4>Strict Biometric v2.1 Engine</h4>
      SIMD-accelerated with Apple <code>Accelerate</code> (<code>vDSP</code>) over a 720p HD zero-backlog camera pipeline. Fuses zero-mean Vision FeaturePrint, center-weighted 6×6 Facial HOG texture, and 24-d Euclidean geometry with hard per-channel similarity floors.
    </td>
    <td width="50%" valign="top">
      <h4>Multi-Cue Anti-Spoof Liveness</h4>
      Evaluates a rolling frame window across independent <strong>Deny cues</strong> (screen glare &amp; rectangular phone/tablet bezels) and <strong>Confirm cues</strong> (real blink close→reopen cycles &amp; 3D head-turn parallax). Configurable as <em>Heavy</em>, <em>Light</em>, or <em>Off</em>.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h4>Official macOS System Settings UI</h4>
      Native macOS desktop interface with Light Mode as default, an instant Light/Dark toolbar switcher, multi-identity management, Trusted Wi-Fi Places, automatic low-light Edge Light, and trackpad haptics.
    </td>
    <td width="50%" valign="top">
      <h4>Face Lab Telemetry</h4>
      Built-in live diagnostic console displaying real-time similarity score, FPS, head yaw/pitch angles, liveness status, screen glare ratio, ambient luminance, and the recent lock-screen event log.
    </td>
  </tr>
</table>

---

## How It Works

1. **Enroll your face in 360°** — Open **Identities → Add Face** and move your head smoothly in a circle. Lookin extracts 9 angle embeddings in memory and immediately discards every raw camera frame.
2. **Store your login password behind Touch ID** — Your Mac password is encrypted with a 256-bit **AES-256-GCM** master key held inside macOS Keychain (`userPresence` protected) with an auto-locking session timer.
3. **Wake or lock your Mac** — Lookin activates automatically on wake, lock, or Spacebar press at the lock screen, expanding smoothly from your MacBook's notch.
4. **Verify & unlock** — Once your face matches across 3 consecutive frames and passes liveness, the notch plays the 3D orbital spin and checkmark while Lookin unlocks your Mac.

---

## Privacy & Security

### Zero-Image Biometric Storage
Lookin never writes camera images to disk and makes zero network requests. Enrolled templates (`identities.enc`) and credentials (`credentials.enc`) are encrypted locally with **AES-256-GCM**, gated by a 256-bit key in macOS Keychain. You can toggle individual identities or erase all vault data instantly from **Security & Liveness**.

### Five-Gate Unlock Pipeline
Lookin never enters your password on a face match alone. Every unlock must clear all five independent gates in sequence:

```text
1. Vault Session Authorized   ──▶  Touch ID / Keychain session is active and within auto-lock timeout
2. Lock Screen Verified       ──▶  macOS login screen is genuinely active
3. Trusted Place Cleared      ──▶  Connected Wi-Fi is trusted (when Trusted Places is enabled)
4. Strict Biometric Match     ──▶  3 consecutive frames pass threshold & all 3 channel floors
5. Liveness Confirmed         ──▶  Zero spoof cues (glare/bezel) + verified blink or 3D parallax
```

---

## Installation

### Requirements
- **macOS 14.0 Sonoma or later**
- **Apple Silicon (`arm64`) or Intel (`x86_64`) Mac**
- Built-in FaceTime HD camera or external USB webcam

### Install via Universal DMG
1. Download the latest Universal installer directly: [**Lookin-1.2.5.dmg**](https://github.com/Suman-11-web/Lookin/releases/download/v1.2.5/Lookin-1.2.5.dmg) *(Apple Silicon & Intel)*.
2. Open the `.dmg` and drag **Lookin.app** into `/Applications`.
3. Clear the macOS Gatekeeper quarantine flag on first launch (required for ad-hoc signed open-source builds):
   ```bash
   xattr -cr /Applications/Lookin.app && open /Applications/Lookin.app
   ```
4. Unlock the Keychain Vault with Touch ID on **Overview**, save your Mac login password under **Identities**, and enroll your face.

### Permissions

| Permission | Purpose | Privacy Guarantee |
| :--- | :--- | :--- |
| **Camera** | Live face recognition and liveness checks | Strictly in-memory; never saved to disk |
| **Accessibility** | Enters your decrypted password at the lock screen | Fires only after all 5 security gates pass |
| **Touch ID / Keychain** | Protects the 256-bit AES-GCM vault master key | Auto-locks after your configured idle timeout |
| **Location** *(Optional)* | Reads current Wi-Fi SSID for **Trusted Places** | Used only when Trusted Wi-Fi filtering is enabled |

---

## Build from Source

Lookin compiles natively using Apple's Swift 6 Command Line Tools (`swiftc`)—no full Xcode installation required.

```bash
# Clone the repository
git clone https://github.com/Suman-11-web/Lookin.git
cd Lookin

# Compile & package Lookin.app (Swift 6 Release)
chmod +x scripts/build_app.sh scripts/build_dmg.sh
./scripts/build_app.sh

# Launch Lookin
open build/Lookin.app
```

To build a distributable Universal `.dmg` locally:
```bash
bash scripts/build_universal.sh 1.2.5
```

---

## FAQ

<details>
<summary><strong>Does Lookin send my face data or password to any server?</strong></summary>
<br>
No. Lookin has zero cloud endpoints, zero analytics, and zero telemetry. All vision processing, liveness verification, and AES-256-GCM encryption execute 100% locally on your Mac.
</details>

<details>
<summary><strong>Can I enroll multiple appearances (glasses, beard) or multiple people?</strong></summary>
<br>
Yes. Add as many identities as you want under <strong>Identities → Add Face</strong>. Each profile can be toggled on or off individually without deleting it.
</details>

<details>
<summary><strong>Does Lookin work in low-light rooms?</strong></summary>
<br>
Yes. <strong>Edge Light</strong> monitors ambient luminance and automatically casts a soft white border glow around your screen when the room is dark.
</details>

<details>
<summary><strong>Does it work on Intel Macs and Macs without a notch?</strong></summary>
<br>
Yes. GitHub Releases ship a Universal binary (<code>arm64</code> + <code>x86_64</code>). On displays without a hardware notch, Lookin displays a centered Dynamic Island–style floating pill.
</details>

---

<div align="center">

<br>

**Founded & Developed by SUMAN M**

Released under the [MIT License](LICENSE) · Copyright © 2026 **SUMAN M**

</div>
