import { useState } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { ChevronDown } from 'lucide-react';

const faqs = [
  {
    q: 'Does LOOKIN send my face data or password anywhere?',
    a: 'No. LOOKIN has zero cloud endpoints, zero analytics, and zero telemetry. Vision processing, liveness checks, and AES-256-GCM encryption execute 100% locally on your Mac.',
  },
  {
    q: 'Does LOOKIN work on both Apple Silicon and Intel Macs?',
    a: 'Yes. Published GitHub Releases ship as a macOS Universal Binary supporting both Apple Silicon (arm64) and Intel (x86_64) Macs running macOS 14.0 Sonoma or later.',
  },
  {
    q: 'What if my Mac does not have a notch?',
    a: 'On notchless MacBooks and external monitors, LOOKIN automatically adapts its Dynamic Island HUD into a centered floating pill at the top of the display.',
  },
  {
    q: 'Can I enroll multiple appearances or people?',
    a: 'Yes. Open Identities → Add Face to enroll multiple profiles—such as with glasses, different lighting, or trusted family members—and toggle any profile on or off independently.',
  },
  {
    q: 'Why does first launch require clearing Gatekeeper?',
    a: 'LOOKIN is a free, open-source project signed with an ad-hoc signature rather than a paid notarized certificate. Running xattr -cr /Applications/Lookin.app clears macOS quarantine once.',
  },
];

export default function FAQ() {
  const [openIndex, setOpenIndex] = useState<number | null>(0);

  return (
    <section className="py-24 sm:py-32 px-6 bg-[#080A0B] border-t border-white/[0.06]">
      <div className="max-w-5xl mx-auto grid grid-cols-1 lg:grid-cols-12 gap-12">
        <div className="lg:col-span-4">
          <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#65E6A0] mb-3">
            FAQ
          </p>
          <h2 className="text-3xl sm:text-4xl font-semibold tracking-[-0.03em] text-[#F5F5F7] leading-tight">
            Frequently
            <br />
            Asked
            <br />
            <span className="text-[#86868B]">Questions</span>
          </h2>
        </div>

        <div className="lg:col-span-8 divide-y divide-white/[0.08] border-y border-white/[0.08]">
          {faqs.map((item, idx) => {
            const isOpen = openIndex === idx;
            return (
              <div key={item.q} className="py-5">
                <button
                  type="button"
                  aria-expanded={isOpen}
                  onClick={() => setOpenIndex(isOpen ? null : idx)}
                  className="w-full flex items-center justify-between gap-4 text-left group"
                >
                  <span className="text-[16px] font-medium text-[#F5F5F7] group-hover:text-[#65E6A0] transition-colors">
                    {item.q}
                  </span>
                  <ChevronDown
                    className={`w-4.5 h-4.5 shrink-0 text-[#86868B] transition-transform duration-300 ${
                      isOpen ? 'rotate-180 text-[#65E6A0]' : ''
                    }`}
                  />
                </button>

                <AnimatePresence initial={false}>
                  {isOpen && (
                    <motion.div
                      initial={{ height: 0, opacity: 0 }}
                      animate={{ height: 'auto', opacity: 1 }}
                      exit={{ height: 0, opacity: 0 }}
                      transition={{ duration: 0.28, ease: [0.22, 1, 0.36, 1] }}
                      className="overflow-hidden"
                    >
                      <p className="pt-3.5 text-[14.5px] leading-relaxed text-[#86868B]">
                        {item.a}
                      </p>
                    </motion.div>
                  )}
                </AnimatePresence>
              </div>
            );
          })}
        </div>
      </div>
    </section>
  );
}
