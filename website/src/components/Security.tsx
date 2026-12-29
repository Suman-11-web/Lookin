import { motion } from 'framer-motion';
import {
  AlertTriangle,
  CloudOff,
  Cpu,
  KeyRound,
  Lock,
  MemoryStick,
} from 'lucide-react';

const securityPillars = [
  {
    icon: Cpu,
    title: 'On-Device Processing',
    description:
      'Vision analysis, liveness checks, and embedding comparison run locally on Apple Silicon and Intel CPUs.',
  },
  {
    icon: Lock,
    title: 'AES-256-GCM Encryption',
    description:
      'Both enrolled biometric vectors and your stored login password are sealed with authenticated 256-bit encryption.',
  },
  {
    icon: KeyRound,
    title: 'macOS Keychain',
    description:
      'The vault master key is protected by macOS Keychain with Touch ID userPresence and configurable auto-lock.',
  },
  {
    icon: CloudOff,
    title: 'No Cloud Dependency',
    description:
      'Zero external servers, zero analytics SDKs, zero telemetry endpoints. Everything stays offline by design.',
  },
  {
    icon: MemoryStick,
    title: 'In-Memory Camera Frames',
    description:
      'Video buffers live strictly in RAM during verification and are immediately discarded—never written to disk.',
  },
];

export default function Security() {
  return (
    <section
      id="security"
      className="relative py-28 sm:py-36 px-6 bg-[#111411] border-y border-white/[0.06] overflow-hidden"
    >
      {/* Subtle Radial Emerald Architectural Glow (zero-blur radial gradient) */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-x-0 top-0 h-[420px]"
        style={{
          background:
            'radial-gradient(ellipse 65% 65% at 50% 0%, rgba(101, 230, 160, 0.09) 0%, transparent 72%)',
        }}
      />

      <div className="relative z-10 max-w-6xl mx-auto">
        <motion.div
          initial={{ opacity: 0, y: 24 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.35 }}
          transition={{ duration: 0.75, ease: [0.22, 1, 0.36, 1] }}
          className="text-center max-w-2xl mx-auto mb-16"
        >
          <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#65E6A0] mb-4">
            SECURITY ARCHITECTURE
          </p>
          <h2 className="text-4xl sm:text-6xl font-semibold tracking-[-0.035em] text-[#F5F5F7]">
            Private by architecture.
          </h2>
          <p className="mt-5 text-[17px] leading-relaxed text-[#86868B]">
            Privacy isn't a toggle in LOOKIN—it is the foundation. Every cryptographic
            boundary is native to macOS and auditable in open-source Swift.
          </p>
        </motion.div>

        {/* Five Architectural Pillars */}
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-5 gap-4">
          {securityPillars.map((item, idx) => {
            const Icon = item.icon;
            return (
              <motion.div
                key={item.title}
                initial={{ opacity: 0, y: 22 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true, amount: 0.25 }}
                transition={{
                  duration: 0.65,
                  delay: idx * 0.07,
                  ease: [0.22, 1, 0.36, 1],
                }}
                className="rounded-2xl bg-[#191E1B]/80 border border-white/[0.08] p-6 glass-card-hover flex flex-col justify-between"
              >
                <div>
                  <div className="w-10 h-10 rounded-xl bg-[#080A0B] border border-[#65E6A0]/25 flex items-center justify-center mb-5">
                    <Icon className="w-4.5 h-4.5 text-[#65E6A0]" />
                  </div>
                  <h3 className="text-[15px] font-semibold text-[#F5F5F7] mb-2">
                    {item.title}
                  </h3>
                  <p className="text-[13px] leading-relaxed text-[#86868B]">
                    {item.description}
                  </p>
                </div>
              </motion.div>
            );
          })}
        </div>

        {/* Honest Security Transparency Disclaimer */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.3 }}
          transition={{ duration: 0.75, delay: 0.15 }}
          className="mt-10 rounded-2xl bg-[#080A0B]/90 border border-[#55DFFF]/20 p-6 sm:p-8 flex flex-col sm:flex-row items-start gap-5"
        >
          <div className="w-10 h-10 shrink-0 rounded-xl bg-[#55DFFF]/10 border border-[#55DFFF]/30 flex items-center justify-center">
            <AlertTriangle className="w-5 h-5 text-[#55DFFF]" />
          </div>
          <div className="space-y-1.5">
            <h3 className="text-[15px] font-semibold text-[#F5F5F7]">
              Hardware Transparency
            </h3>
            <p className="text-[14px] leading-relaxed text-[#86868B]">
              Standard Mac webcams do not include Apple's TrueDepth infrared hardware.
              LOOKIN provides software-based facial authentication and is not a
              replacement for hardware-backed Touch ID. High-resolution video replay
              cannot be reliably defeated by ordinary 2D webcams.
            </p>
          </div>
        </motion.div>
      </div>
    </section>
  );
}
