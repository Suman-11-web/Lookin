import { motion } from 'framer-motion';
import {
  Code2,
  Cpu,
  Eye,
  KeyRound,
  Layers,
  Shield,
} from 'lucide-react';

const technologies = [
  { name: 'Swift 6', role: 'Strict concurrency native core', icon: Code2 },
  { name: 'SwiftUI', role: 'Official macOS interface & HUD', icon: Layers },
  { name: 'Apple Vision', role: 'Neural landmarks & FeaturePrint', icon: Eye },
  { name: 'Accelerate / vDSP', role: 'Hardware SIMD vector math', icon: Cpu },
  { name: 'AES-256-GCM', role: 'Authenticated local encryption', icon: Shield },
  { name: 'macOS Keychain', role: 'Touch ID protected master key', icon: KeyRound },
];

export default function Technology() {
  return (
    <section className="py-24 sm:py-32 px-6 bg-[#EBF6FF] dark:bg-[#060A0F] transition-colors duration-300">
      <div className="max-w-6xl mx-auto">
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.35 }}
          transition={{ duration: 0.7 }}
          className="text-center max-w-xl mx-auto mb-14"
        >
          <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#007AFF] dark:text-[#55DFFF] mb-3">
            NATIVE STACK
          </p>
          <h2 className="text-3xl sm:text-5xl font-semibold tracking-[-0.03em] text-[#1D1D1F] dark:text-[#F5F5F7]">
            Built exclusively on Apple frameworks.
          </h2>
        </motion.div>

        <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-3.5">
          {technologies.map((tech, idx) => {
            const Icon = tech.icon;
            return (
              <motion.div
                key={tech.name}
                initial={{ opacity: 0, y: 18 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true, amount: 0.25 }}
                transition={{
                  duration: 0.55,
                  delay: idx * 0.06,
                  ease: [0.22, 1, 0.36, 1],
                }}
                whileHover={{ y: -4 }}
                className="rounded-2xl bg-white dark:bg-[#111411] border border-black/[0.06] dark:border-white/[0.08] hover:border-[#007AFF]/40 dark:hover:border-[#65E6A0]/35 p-5 text-center transition-colors duration-300 shadow-sm dark:shadow-none"
              >
                <div className="mx-auto w-10 h-10 rounded-xl bg-[#007AFF]/10 dark:bg-[#191E1B] border border-[#007AFF]/15 dark:border-white/[0.08] flex items-center justify-center mb-3.5">
                  <Icon className="w-4.5 h-4.5 text-[#007AFF] dark:text-[#55DFFF]" />
                </div>
                <p className="text-[14px] font-semibold text-[#1D1D1F] dark:text-[#F5F5F7]">
                  {tech.name}
                </p>
                <p className="mt-1 text-[11.5px] leading-snug text-[#6E6E73] dark:text-[#86868B]">
                  {tech.role}
                </p>
              </motion.div>
            );
          })}
        </div>
      </div>
    </section>
  );
}
