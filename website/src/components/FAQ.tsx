import { useState } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { ChevronDown } from 'lucide-react';
import { APP_VERSION } from '../config/release';

const faqs = [
  {
    q: 'Does LOOKIN send my face data or password anywhere?',
    a: 'No. LOOKIN has zero cloud endpoints, zero analytics, and zero telemetry. Vision processing, liveness checks, and AES-256-GCM encryption execute 100% locally on your Mac.',
  },
  {
    q: 'Does LOOKIN work on both Apple Silicon and Intel Macs?',
    a: `Yes. Lookin v${APP_VERSION} ships as a macOS Universal Binary supporting both Apple Silicon (arm64) and Intel (x86_64) Macs running macOS 14.0 Sonoma or later.`,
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
    <section
      id="faq"
      className="py-24 sm:py-32 px-6 bg-[#F4FAFF] dark:bg-[#060A0F] border-t border-[#007AFF]/[0.08] dark:border-white/[0.06] transition-colors duration-300"
    >
      <div className="max-w-5xl mx-auto grid grid-cols-1 lg:grid-cols-12 gap-12">
        <div className="lg:col-span-4">
          <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#007AFF] dark:text-[#65E6A0] mb-3">
            FAQ
          </p>
          <h2 className="text-4xl sm:text-5xl font-bold tracking-[-0.035em] text-[#1D1D1F] dark:text-[#F5F5F7] leading-[1.06]">
            <span className="text-[#1D1D1F] dark:text-white">F</span>
            <span className="text-[#C7C7CC] dark:text-[#48484A]">requently</span>
            <br />
            <span className="text-[#1D1D1F] dark:text-white">A</span>
            <span className="text-[#C7C7CC] dark:text-[#48484A]">sked</span>
            <br />
            <span className="text-[#1D1D1F] dark:text-white">Q</span>
            <span className="text-[#C7C7CC] dark:text-[#48484A]">uestions</span>
          </h2>
        </div>

        <div className="lg:col-span-8 divide-y divide-black/[0.08] dark:divide-white/[0.08] border-y border-black/[0.08] dark:border-white/[0.08]">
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
                  <span className="text-[16px] font-medium text-[#1D1D1F] dark:text-[#F5F5F7] group-hover:text-[#007AFF] dark:group-hover:text-[#65E6A0] transition-colors">
                    {item.q}
                  </span>
                  <ChevronDown
                    className={`w-4.5 h-4.5 shrink-0 text-[#86868B] transition-transform duration-300 ${
                      isOpen ? 'rotate-180 text-[#007AFF] dark:text-[#65E6A0]' : ''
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
                      <p className="pt-3.5 text-[14.5px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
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
