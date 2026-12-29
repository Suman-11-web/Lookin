import { useState } from 'react';
import { motion } from 'framer-motion';
import {
  Camera,
  Check,
  CloudOff,
  Cpu,
  Eye,
  KeyRound,
  Layers,
  Lock,
  Monitor,
  ShieldAlert,
  ShieldCheck,
  Sun,
  Moon,
  Trash2,
  UserCheck,
  Wifi,
} from 'lucide-react';
import BubbleBackdrop from './BubbleBackdrop';

const fadeUp = {
  initial: { opacity: 0, y: 28 },
  whileInView: { opacity: 1, y: 0 },
  viewport: { once: true, amount: 0.25 },
  transition: { duration: 0.8, ease: [0.22, 1, 0.36, 1] as const },
};

export default function Features() {
  const [settingsPreviewDark, setSettingsPreviewDark] = useState(false);
  const [identities, setIdentities] = useState([
    { name: 'Suman — Everyday', detail: '9 angles · Strict Biometric v2', enabled: true },
    { name: 'Suman — With Glasses', detail: '9 angles · Strict Biometric v2', enabled: true },
    { name: 'Studio Low-Light', detail: '9 angles · Strict Biometric v2', enabled: false },
  ]);
  const [trustedOnly, setTrustedOnly] = useState(true);

  const toggleIdentity = (index: number) => {
    setIdentities((prev) =>
      prev.map((item, i) => (i === index ? { ...item, enabled: !item.enabled } : item))
    );
  };

  return (
    <section
      id="features"
      className="relative py-20 sm:py-28 px-6 bg-[#EBF6FF] dark:bg-[#080D14] overflow-hidden transition-colors duration-300"
    >
      <BubbleBackdrop variant="ambient" />
      <div className="relative z-10 max-w-6xl mx-auto space-y-28 sm:space-y-36">
        {/* FEATURE 1: Your face stays yours. */}
        <motion.div
          {...fadeUp}
          className="grid grid-cols-1 lg:grid-cols-12 gap-12 lg:gap-16 items-center"
        >
          <div className="lg:col-span-5 space-y-5">
            <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#007AFF] dark:text-[#65E6A0]">
              01 · LOCAL PRIVACY
            </p>
            <h2 className="text-4xl sm:text-5xl font-semibold tracking-[-0.035em] leading-[1.08] text-[#1D1D1F] dark:text-[#F5F5F7]">
              Your face stays yours.
            </h2>
            <p className="text-[17px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
              Every camera frame is analyzed strictly in volatile memory and discarded the
              instant recognition finishes. LOOKIN converts your 9 enrollment angles into
              encrypted mathematical embeddings—never saving a single photograph to disk or
              transmitting a byte over the network.
            </p>
            <div className="pt-2 flex flex-wrap gap-3 text-[13px] text-[#1D1D1F] dark:text-[#F5F5F7]/85">
              <span className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-[#F5F5F7] dark:bg-[#111411] border border-black/[0.06] dark:border-white/[0.08]">
                <CloudOff className="w-3.5 h-3.5 text-[#007AFF] dark:text-[#65E6A0]" /> Zero Cloud Calls
              </span>
              <span className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-[#F5F5F7] dark:bg-[#111411] border border-black/[0.06] dark:border-white/[0.08]">
                <Lock className="w-3.5 h-3.5 text-[#30D158] dark:text-[#55DFFF]" /> AES-256-GCM Vault
              </span>
            </div>
          </div>

          <div className="lg:col-span-7">
            <div className="apple-panel rounded-[28px] p-7 sm:p-9">
              <div className="flex items-center justify-between mb-7">
                <span className="text-[12px] font-medium tracking-wider uppercase text-[#6E6E73] dark:text-[#86868B]">
                  In-Memory Biometric Pipeline
                </span>
                <span className="inline-flex items-center gap-1.5 text-[11px] font-semibold text-[#1E9E3E] dark:text-[#65E6A0] px-2.5 py-1 rounded-full bg-[#30D158]/12 border border-[#30D158]/25">
                  <span className="w-1.5 h-1.5 rounded-full bg-[#30D158] dark:bg-[#65E6A0]" />
                  Offline Verified
                </span>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
                <div className="rounded-2xl bg-white dark:bg-[#111411] border border-black/[0.06] dark:border-white/[0.07] p-5">
                  <Camera className="w-5 h-5 text-[#007AFF] dark:text-[#55DFFF] mb-4" />
                  <h3 className="text-[14px] font-semibold text-[#1D1D1F] dark:text-[#F5F5F7]">
                    1. RAM Capture
                  </h3>
                  <p className="mt-1.5 text-[12.5px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
                    720p HD buffer read in memory with zero disk writes.
                  </p>
                </div>

                <div className="rounded-2xl bg-white dark:bg-[#111411] border border-[#007AFF]/25 dark:border-[#65E6A0]/25 p-5">
                  <KeyRound className="w-5 h-5 text-[#28CD41] dark:text-[#65E6A0] mb-4" />
                  <h3 className="text-[14px] font-semibold text-[#1D1D1F] dark:text-[#F5F5F7]">
                    2. Encrypted Vector
                  </h3>
                  <p className="mt-1.5 text-[12.5px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
                    Sealed in <code className="text-[#007AFF] dark:text-[#65E6A0]">identities.enc</code> behind Touch ID.
                  </p>
                </div>

                <div className="rounded-2xl bg-white dark:bg-[#111411] border border-black/[0.06] dark:border-white/[0.07] p-5">
                  <Trash2 className="w-5 h-5 text-[#6E6E73] dark:text-[#86868B] mb-4" />
                  <h3 className="text-[14px] font-semibold text-[#1D1D1F] dark:text-[#F5F5F7]">
                    3. Frame Purged
                  </h3>
                  <p className="mt-1.5 text-[12.5px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
                    Raw pixels dropped immediately after vector extraction.
                  </p>
                </div>
              </div>
            </div>
          </div>
        </motion.div>

        {/* FEATURE 2: Engineered for recognition. */}
        <motion.div
          {...fadeUp}
          className="grid grid-cols-1 lg:grid-cols-12 gap-12 lg:gap-16 items-center"
        >
          <div className="lg:col-span-7 order-2 lg:order-1">
            <div className="apple-panel rounded-[28px] p-7 sm:p-9 space-y-6">
              <div className="flex items-center justify-between">
                <div>
                  <p className="text-[12px] font-medium uppercase tracking-wider text-[#6E6E73] dark:text-[#86868B]">
                    Strict Biometric v2.1 Engine
                  </p>
                  <p className="text-[15px] font-semibold text-[#1D1D1F] dark:text-[#F5F5F7] mt-0.5">
                    Multi-Channel Fusion · Accelerate vDSP
                  </p>
                </div>
                <span className="px-3 py-1 rounded-full text-[11px] font-mono font-semibold bg-[#007AFF]/10 dark:bg-[#55DFFF]/10 text-[#007AFF] dark:text-[#55DFFF] border border-[#007AFF]/20 dark:border-[#55DFFF]/25">
                  3-Frame Lock
                </span>
              </div>

              <div className="space-y-5">
                {[
                  {
                    name: 'Zero-Mean Vision FeaturePrint',
                    weight: '40% weight',
                    floor: 'Floor >= 0.50',
                    score: 88,
                    color: 'from-[#007AFF] to-[#5AC8FA] dark:from-[#65E6A0] dark:to-[#55DFFF]',
                  },
                  {
                    name: 'Center-Weighted 6x6 Facial HOG Texture',
                    weight: '40% weight',
                    floor: 'Floor >= 0.58',
                    score: 84,
                    color: 'from-[#5AC8FA] to-[#30D158] dark:from-[#55DFFF] dark:to-[#65E6A0]',
                  },
                  {
                    name: '24-D Euclidean Facial Geometry',
                    weight: '20% weight',
                    floor: 'Floor >= 0.56',
                    score: 91,
                    color: 'from-[#30D158] to-[#007AFF] dark:from-[#65E6A0] dark:to-[#65E6A0]',
                  },
                ].map((channel) => (
                  <div key={channel.name} className="space-y-2">
                    <div className="flex items-center justify-between text-[13px]">
                      <span className="font-medium text-[#1D1D1F] dark:text-[#F5F5F7]">
                        {channel.name}
                      </span>
                      <span className="font-mono text-[11.5px] text-[#6E6E73] dark:text-[#86868B]">
                        {channel.weight} · {channel.floor}
                      </span>
                    </div>
                    <div className="h-2 w-full rounded-full bg-black/[0.06] dark:bg-[#111411] overflow-hidden border border-black/[0.04] dark:border-white/[0.06]">
                      <motion.div
                        initial={{ width: 0 }}
                        whileInView={{ width: `${channel.score}%` }}
                        viewport={{ once: true }}
                        transition={{ duration: 1.0, ease: [0.22, 1, 0.36, 1] }}
                        className={`h-full rounded-full bg-gradient-to-r ${channel.color}`}
                      />
                    </div>
                  </div>
                ))}
              </div>

              <div className="pt-3 border-t border-black/[0.07] dark:border-white/[0.07] flex flex-wrap items-center justify-between gap-2 text-[12px] text-[#6E6E73] dark:text-[#86868B]">
                <span className="inline-flex items-center gap-1.5">
                  <Cpu className="w-3.5 h-3.5 text-[#007AFF] dark:text-[#55DFFF]" />
                  Hardware SIMD via Apple Accelerate vDSP
                </span>
                <span className="font-mono font-medium text-[#1E9E3E] dark:text-[#65E6A0]">
                  Core Region 1.45x Weighted
                </span>
              </div>
            </div>
          </div>

          <div className="lg:col-span-5 order-1 lg:order-2 space-y-5">
            <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#007AFF] dark:text-[#55DFFF]">
              02 · BIOMETRIC PRECISION
            </p>
            <h2 className="text-4xl sm:text-5xl font-semibold tracking-[-0.035em] leading-[1.08] text-[#1D1D1F] dark:text-[#F5F5F7]">
              Engineered for recognition.
            </h2>
            <p className="text-[17px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
              Single-vector models can be fooled by lighting or similar faces. LOOKIN's
              Strict Biometric v2.1 engine fuses zero-mean Apple Vision FeaturePrints,
              center-weighted 6×6 Facial HOG texture, and 24-dimensional facial geometry—all
              accelerated with Apple <code className="text-[#1D1D1F] dark:text-[#F5F5F7]">vDSP</code> SIMD math
              and protected by hard per-channel floors.
            </p>
          </div>
        </motion.div>

        {/* FEATURE 3: Security beyond recognition. */}
        <motion.div
          {...fadeUp}
          className="grid grid-cols-1 lg:grid-cols-12 gap-12 lg:gap-16 items-center"
        >
          <div className="lg:col-span-5 space-y-5">
            <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#007AFF] dark:text-[#65E6A0]">
              03 · ANTI-SPOOF LIVENESS
            </p>
            <h2 className="text-4xl sm:text-5xl font-semibold tracking-[-0.035em] leading-[1.08] text-[#1D1D1F] dark:text-[#F5F5F7]">
              Security beyond recognition.
            </h2>
            <p className="text-[17px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
              A matching face alone is never enough. LOOKIN runs a multi-cue liveness
              engine over a rolling frame window alongside a strict five-gate authentication
              pipeline—rejecting phone bezels and screen glare while confirming real blinks
              and 3D nose-to-eye parallax.
            </p>
          </div>

          <div className="lg:col-span-7">
            <div className="apple-panel rounded-[28px] p-7 sm:p-9 space-y-6">
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                <div className="rounded-2xl bg-white dark:bg-[#111411] border border-black/[0.06] dark:border-white/[0.07] p-5">
                  <div className="flex items-center gap-2 text-[#FF3B30] dark:text-[#FF6961] text-[12px] font-semibold uppercase tracking-wider mb-3">
                    <ShieldAlert className="w-4 h-4" />
                    Deny Cues (Instant Reject)
                  </div>
                  <ul className="space-y-2 text-[13px] text-[#6E6E73] dark:text-[#86868B]">
                    <li>• Rectangular phone &amp; tablet bezel framing</li>
                    <li>• Specular display glare &amp; flat screen luminance</li>
                    <li>• Blur &amp; low-sharpness spoof artifacts</li>
                  </ul>
                </div>

                <div className="rounded-2xl bg-white dark:bg-[#111411] border border-[#30D158]/25 p-5">
                  <div className="flex items-center gap-2 text-[#1E9E3E] dark:text-[#65E6A0] text-[12px] font-semibold uppercase tracking-wider mb-3">
                    <Eye className="w-4 h-4" />
                    Confirm Cues (Live Presence)
                  </div>
                  <ul className="space-y-2 text-[13px] text-[#6E6E73] dark:text-[#86868B]">
                    <li>• Natural eye-aspect-ratio blink close → reopen</li>
                    <li>• True 3D nose-vs-eye midpoint parallax</li>
                    <li>• Continuous multi-frame temporal coherence</li>
                  </ul>
                </div>
              </div>

              {/* Five-Gate Pipeline */}
              <div className="rounded-2xl bg-white dark:bg-[#0B0E0C] border border-black/[0.06] dark:border-white/[0.07] p-5">
                <p className="text-[11px] font-semibold uppercase tracking-[0.18em] text-[#6E6E73] dark:text-[#86868B] mb-3.5">
                  Five-Gate Authentication Pipeline
                </p>
                <div className="grid grid-cols-1 sm:grid-cols-5 gap-2">
                  {[
                    'Vault Auth',
                    'Lock Screen',
                    'Trusted Wi-Fi',
                    'v2.1 Match',
                    'Liveness OK',
                  ].map((gate, i) => (
                    <div
                      key={gate}
                      className="flex items-center gap-2 px-3 py-2 rounded-xl bg-[#F5F5F7] dark:bg-[#191E1B] border border-black/[0.05] dark:border-[#65E6A0]/20"
                    >
                      <span className="text-[10px] font-mono font-semibold text-[#007AFF] dark:text-[#55DFFF]">
                        0{i + 1}
                      </span>
                      <span className="text-[12px] font-medium text-[#1D1D1F] dark:text-[#F5F5F7] truncate">
                        {gate}
                      </span>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          </div>
        </motion.div>

        {/* FEATURE 4: Made for the Mac. */}
        <motion.div
          {...fadeUp}
          className="grid grid-cols-1 lg:grid-cols-12 gap-12 lg:gap-16 items-center"
        >
          <div className="lg:col-span-7 order-2 lg:order-1">
            <div className="apple-panel rounded-[28px] p-6 sm:p-8 space-y-5">
              <div className="flex items-center justify-between">
                <span className="text-[12px] font-medium uppercase tracking-wider text-[#6E6E73] dark:text-[#86868B]">
                  Native SwiftUI Settings Preview
                </span>
                <div className="inline-flex items-center p-1 rounded-full bg-white dark:bg-[#111411] border border-black/[0.08] dark:border-white/[0.09]">
                  <button
                    type="button"
                    onClick={() => setSettingsPreviewDark(false)}
                    className={`inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-[11.5px] font-medium transition-colors ${
                      !settingsPreviewDark
                        ? 'bg-[#007AFF] text-white'
                        : 'text-[#6E6E73] dark:text-[#86868B]'
                    }`}
                  >
                    <Sun className="w-3 h-3" />
                    Light
                  </button>
                  <button
                    type="button"
                    onClick={() => setSettingsPreviewDark(true)}
                    className={`inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-[11.5px] font-medium transition-colors ${
                      settingsPreviewDark
                        ? 'bg-[#1D1D1F] text-white dark:bg-[#2A2F2C]'
                        : 'text-[#6E6E73] dark:text-[#86868B]'
                    }`}
                  >
                    <Moon className="w-3 h-3" />
                    Dark
                  </button>
                </div>
              </div>

              <div
                className={`rounded-2xl overflow-hidden border transition-colors duration-300 ${
                  settingsPreviewDark
                    ? 'bg-[#1E1E20] border-white/[0.1] text-[#F5F5F7]'
                    : 'bg-[#F5F5F7] border-black/[0.08] text-[#1D1D1F]'
                }`}
              >
                <div className="grid grid-cols-12 min-h-[230px]">
                  <div
                    className={`col-span-4 p-3.5 border-r space-y-1.5 ${
                      settingsPreviewDark
                        ? 'bg-[#161618] border-white/[0.08]'
                        : 'bg-[#ECECEF] border-black/[0.07]'
                    }`}
                  >
                    <div className="flex items-center gap-1.5 mb-3.5 px-1">
                      <span className="w-2.5 h-2.5 rounded-full bg-[#FF5F56]" />
                      <span className="w-2.5 h-2.5 rounded-full bg-[#FFBD2E]" />
                      <span className="w-2.5 h-2.5 rounded-full bg-[#27C93F]" />
                    </div>
                    {[
                      { label: 'Overview', active: true },
                      { label: 'Identities', active: false },
                      { label: 'Security', active: false },
                      { label: 'Notch & Light', active: false },
                      { label: 'Face Lab', active: false },
                    ].map((row) => (
                      <div
                        key={row.label}
                        className={`px-2.5 py-1.5 rounded-lg text-[11.5px] font-medium ${
                          row.active
                            ? 'bg-[#007AFF] text-white'
                            : settingsPreviewDark
                              ? 'text-[#A1A1A6]'
                              : 'text-[#515154]'
                        }`}
                      >
                        {row.label}
                      </div>
                    ))}
                  </div>

                  <div className="col-span-8 p-4 space-y-3">
                    <div
                      className={`rounded-xl p-3.5 border flex items-center justify-between ${
                        settingsPreviewDark
                          ? 'bg-[#2A2A2C] border-white/[0.08]'
                          : 'bg-white border-black/[0.06]'
                      }`}
                    >
                      <div className="flex items-center gap-3">
                        <img src="./logo.png" alt="LOOKIN Icon" className="w-9 h-9 rounded-lg" />
                        <div>
                          <p className="text-[12.5px] font-semibold">Lookin Face Unlock</p>
                          <p
                            className={`text-[10.5px] ${
                              settingsPreviewDark ? 'text-[#98989D]' : 'text-[#6E6E73]'
                            }`}
                          >
                            Active &amp; Ready · macOS Native
                          </p>
                        </div>
                      </div>
                      <span className="w-8 h-4.5 rounded-full bg-[#34C759] flex items-center justify-end p-0.5">
                        <span className="w-3.5 h-3.5 rounded-full bg-white shadow" />
                      </span>
                    </div>

                    <div
                      className={`rounded-xl p-3.5 border space-y-2 ${
                        settingsPreviewDark
                          ? 'bg-[#2A2A2C] border-white/[0.08]'
                          : 'bg-white border-black/[0.06]'
                      }`}
                    >
                      {['Camera Access', 'Accessibility', 'Keychain Vault'].map((perm) => (
                        <div key={perm} className="flex items-center justify-between text-[11.5px]">
                          <span>{perm}</span>
                          <span className="inline-flex items-center gap-1 text-[#28CD41] font-medium">
                            <Check className="w-3 h-3" /> Granted
                          </span>
                        </div>
                      ))}
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>

          <div className="lg:col-span-5 order-1 lg:order-2 space-y-5">
            <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#007AFF] dark:text-[#55DFFF]">
              04 · NATIVE MACOS CRAFT
            </p>
            <h2 className="text-4xl sm:text-5xl font-semibold tracking-[-0.035em] leading-[1.08] text-[#1D1D1F] dark:text-[#F5F5F7]">
              Made for the Mac.
            </h2>
            <p className="text-[17px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
              Zero Electron bloat. Built from the ground up in Swift 6 and SwiftUI with a
              hardware-matched Dynamic Island HUD, native Light and Dark macOS System
              Settings appearance, automatic Edge Light for dark rooms, and tactile
              trackpad haptics.
            </p>
            <div className="pt-2 flex flex-wrap gap-3 text-[13px] text-[#1D1D1F] dark:text-[#F5F5F7]/85">
              <span className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-[#F5F5F7] dark:bg-[#111411] border border-black/[0.06] dark:border-white/[0.08]">
                <Monitor className="w-3.5 h-3.5 text-[#007AFF] dark:text-[#55DFFF]" /> Notch &amp; Notchless Displays
              </span>
              <span className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-[#F5F5F7] dark:bg-[#111411] border border-black/[0.06] dark:border-white/[0.08]">
                <Layers className="w-3.5 h-3.5 text-[#30D158] dark:text-[#65E6A0]" /> Pure SwiftUI
              </span>
            </div>
          </div>
        </motion.div>

        {/* FEATURE 5: Your identities. Your control. */}
        <motion.div
          {...fadeUp}
          className="grid grid-cols-1 lg:grid-cols-12 gap-12 lg:gap-16 items-center"
        >
          <div className="lg:col-span-5 space-y-5">
            <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#007AFF] dark:text-[#65E6A0]">
              05 · MULTI-IDENTITY &amp; TRUSTED PLACES
            </p>
            <h2 className="text-4xl sm:text-5xl font-semibold tracking-[-0.035em] leading-[1.08] text-[#1D1D1F] dark:text-[#F5F5F7]">
              Your identities. Your control.
            </h2>
            <p className="text-[17px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
              Enroll multiple appearances—everyday, with glasses, or low-light—and toggle
              each profile on or off in a click. Pair it with Trusted Places so Face Unlock
              runs automatically on your home or office Wi-Fi and pauses everywhere else.
            </p>
          </div>

          <div className="lg:col-span-7">
            <div className="apple-panel rounded-[28px] p-7 sm:p-9 space-y-5">
              <div className="space-y-3">
                {identities.map((id, idx) => (
                  <div
                    key={id.name}
                    className="flex items-center justify-between px-4 py-3.5 rounded-2xl bg-white dark:bg-[#111411] border border-black/[0.06] dark:border-white/[0.07]"
                  >
                    <div className="flex items-center gap-3.5">
                      <div
                        className={`w-9 h-9 rounded-full flex items-center justify-center border ${
                          id.enabled
                            ? 'bg-[#30D158]/15 border-[#30D158]/35 text-[#1E9E3E] dark:text-[#65E6A0]'
                            : 'bg-black/[0.04] dark:bg-white/[0.04] border-black/[0.07] dark:border-white/[0.08] text-[#6E6E73] dark:text-[#86868B]'
                        }`}
                      >
                        <UserCheck className="w-4 h-4" />
                      </div>
                      <div>
                        <p className="text-[14px] font-medium text-[#1D1D1F] dark:text-[#F5F5F7]">
                          {id.name}
                        </p>
                        <p className="text-[12px] text-[#6E6E73] dark:text-[#86868B]">{id.detail}</p>
                      </div>
                    </div>

                    <button
                      type="button"
                      role="switch"
                      aria-checked={id.enabled}
                      aria-label={`Toggle ${id.name}`}
                      onClick={() => toggleIdentity(idx)}
                      className={`w-11 h-6 rounded-full p-0.5 transition-colors duration-200 flex items-center ${
                        id.enabled
                          ? 'bg-[#34C759] dark:bg-[#65E6A0] justify-end'
                          : 'bg-black/[0.14] dark:bg-white/[0.14] justify-start'
                      }`}
                    >
                      <span className="w-5 h-5 rounded-full bg-white dark:bg-[#080A0B] shadow" />
                    </button>
                  </div>
                ))}
              </div>

              <div className="flex items-center justify-between px-4 py-3.5 rounded-2xl bg-white dark:bg-[#0D1210] border border-[#007AFF]/20 dark:border-[#55DFFF]/20">
                <div className="flex items-center gap-3">
                  <Wifi className="w-4 h-4 text-[#007AFF] dark:text-[#55DFFF]" />
                  <div>
                    <p className="text-[13.5px] font-medium text-[#1D1D1F] dark:text-[#F5F5F7]">
                      Trusted Places Policy
                    </p>
                    <p className="text-[12px] text-[#6E6E73] dark:text-[#86868B]">
                      {trustedOnly
                        ? 'Active on Home_5G & Studio_WiFi · Paused on public networks'
                        : 'Active on all networks'}
                    </p>
                  </div>
                </div>
                <button
                  type="button"
                  onClick={() => setTrustedOnly((prev) => !prev)}
                  className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-[11.5px] font-medium bg-[#007AFF]/10 dark:bg-[#55DFFF]/12 text-[#007AFF] dark:text-[#55DFFF] border border-[#007AFF]/25 dark:border-[#55DFFF]/30 hover:opacity-85 transition-opacity"
                >
                  <ShieldCheck className="w-3.5 h-3.5" />
                  {trustedOnly ? 'Trusted Only' : 'Any Wi-Fi'}
                </button>
              </div>
            </div>
          </div>
        </motion.div>
      </div>
    </section>
  );
}
