import { useEffect, useState } from 'react';
import { motion, useScroll, useTransform, useReducedMotion } from 'framer-motion';
import { ArrowUpRight, Check, Download } from 'lucide-react';

const GITHUB_URL = 'https://github.com/Suman-11-web/Lookin';

export default function Hero() {
  const prefersReducedMotion = useReducedMotion();
  const { scrollY } = useScroll();
  const iconParallaxY = useTransform(scrollY, [0, 500], [0, prefersReducedMotion ? 0 : 48]);
  const [scanPhase, setScanPhase] = useState<'scanning' | 'recognized'>('scanning');

  useEffect(() => {
    if (prefersReducedMotion) return;
    const cycle = setInterval(() => {
      setScanPhase((prev) => (prev === 'scanning' ? 'recognized' : 'scanning'));
    }, 3400);
    return () => clearInterval(cycle);
  }, [prefersReducedMotion]);

  return (
    <section
      id="overview"
      className="relative min-h-screen flex flex-col items-center justify-center pt-28 pb-24 px-6 overflow-hidden"
    >
      {/* Ambient Emerald & Electric Cyan Studio Lighting */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-0 overflow-hidden"
      >
        <div className="absolute top-[-14%] left-1/2 -translate-x-1/2 w-[780px] h-[520px] rounded-full bg-[#65E6A0]/[0.07] blur-[140px]" />
        <div className="absolute top-[28%] left-1/2 -translate-x-1/2 w-[620px] h-[420px] rounded-full bg-[#55DFFF]/[0.06] blur-[150px]" />
      </div>

      <div className="relative z-10 max-w-4xl mx-auto text-center">
        {/* Eyebrow */}
        <motion.div
          initial={{ opacity: 0, y: 12 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.65, ease: [0.22, 1, 0.36, 1] }}
          className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-[#111411]/90 border border-white/[0.09] mb-8"
        >
          <span className="w-1.5 h-1.5 rounded-full bg-[#65E6A0] shadow-[0_0_8px_#65E6A0]" />
          <span className="text-[11px] font-semibold tracking-[0.22em] uppercase text-[#65E6A0]">
            INTRODUCING LOOKIN
          </span>
        </motion.div>

        {/* Main Display Heading */}
        <motion.h1
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.8, delay: 0.08, ease: [0.22, 1, 0.36, 1] }}
          className="text-5xl sm:text-7xl md:text-[84px] font-semibold tracking-[-0.04em] leading-[1.03] text-gradient-hero"
        >
          Your Mac.
          <br />
          Recognizes You.
        </motion.h1>

        {/* Supporting Copy */}
        <motion.p
          initial={{ opacity: 0, y: 18 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.8, delay: 0.18, ease: [0.22, 1, 0.36, 1] }}
          className="mt-7 max-w-2xl mx-auto text-lg sm:text-[21px] leading-[1.5] text-[#86868B] font-normal"
        >
          Experience a new way to unlock your Mac. Intelligent facial recognition,
          private on-device processing, and a beautifully native macOS experience.
        </motion.p>

        {/* Hero CTAs */}
        <motion.div
          initial={{ opacity: 0, y: 16 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.75, delay: 0.28, ease: [0.22, 1, 0.36, 1] }}
          className="mt-10 flex flex-col sm:flex-row items-center justify-center gap-4"
        >
          <a
            href="#download"
            className="inline-flex items-center justify-center gap-2.5 px-7 py-3.5 rounded-full text-[15px] font-semibold bg-[#F5F5F7] text-[#080A0B] hover:bg-white transition-all duration-300 hover:scale-[1.02] hover:shadow-[0_0_36px_rgba(101,230,160,0.3)] w-full sm:w-auto"
          >
            <Download className="w-4 h-4" />
            Download for macOS
          </a>
          <a
            href={GITHUB_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center justify-center gap-2 px-7 py-3.5 rounded-full text-[15px] font-medium text-[#F5F5F7] bg-[#191E1B]/80 border border-white/[0.11] hover:border-[#55DFFF]/40 hover:bg-[#191E1B] transition-all duration-300 w-full sm:w-auto"
          >
            Explore on GitHub
            <ArrowUpRight className="w-4 h-4 text-[#55DFFF]" />
          </a>
        </motion.div>
      </div>

      {/* Floating LOOKIN Dark-Glass Biometric Icon Showcase */}
      <motion.div
        style={{ y: iconParallaxY }}
        initial={{ opacity: 0, scale: 0.92, y: 26 }}
        animate={{ opacity: 1, scale: 1, y: 0 }}
        transition={{ duration: 1.0, delay: 0.36, ease: [0.22, 1, 0.36, 1] }}
        className="relative z-10 mt-16 sm:mt-20 flex flex-col items-center"
      >
        <motion.div
          animate={prefersReducedMotion ? undefined : { y: [0, -10, 0] }}
          transition={{ duration: 5.8, repeat: Infinity, ease: 'easeInOut' }}
          className="relative flex items-center justify-center w-[280px] h-[280px] sm:w-[320px] sm:h-[320px]"
        >
          {/* Outer Emerald Illumination Halo */}
          <div
            aria-hidden="true"
            className="absolute inset-4 rounded-[58px] bg-gradient-to-br from-[#65E6A0]/25 via-[#55DFFF]/15 to-transparent blur-[38px]"
          />

          {/* Orbital Recognition Rings */}
          <motion.div
            aria-hidden="true"
            animate={prefersReducedMotion ? undefined : { rotate: 360 }}
            transition={{ duration: 22, repeat: Infinity, ease: 'linear' }}
            className="absolute inset-0 rounded-full border border-[#65E6A0]/[0.18]"
            style={{
              borderStyle: 'dashed',
              borderWidth: '1px',
            }}
          />
          <motion.div
            aria-hidden="true"
            animate={prefersReducedMotion ? undefined : { rotate: -360 }}
            transition={{ duration: 16, repeat: Infinity, ease: 'linear' }}
            className="absolute inset-5 rounded-full border border-[#55DFFF]/[0.16]"
          />

          {/* Dark Glass Squircle Pedestal */}
          <div className="relative w-[208px] h-[208px] sm:w-[228px] sm:h-[228px] rounded-[50px] bg-gradient-to-b from-[#1A211E] via-[#0F1311] to-[#080A0B] p-6 border border-[#65E6A0]/30 shadow-[0_32px_90px_rgba(0,0,0,0.85),0_0_55px_rgba(101,230,160,0.16),inset_0_1px_1px_rgba(255,255,255,0.18)] overflow-hidden flex items-center justify-center">
            {/* Specular Top Reflective Highlight */}
            <div
              aria-hidden="true"
              className="pointer-events-none absolute -top-12 inset-x-4 h-24 rounded-full bg-gradient-to-b from-white/[0.14] to-transparent blur-md"
            />

            {/* Actual Repository LOOKIN App Icon with Electric Cyan Biometric Accent */}
            <div className="relative w-32 h-32 sm:w-36 sm:h-36 flex items-center justify-center">
              <img
                src="./logo.png"
                alt="LOOKIN Application Icon"
                className="w-full h-full object-contain drop-shadow-[0_12px_28px_rgba(85,223,255,0.32)]"
              />

              {/* Animated Electric Cyan Scanning Beam */}
              {!prefersReducedMotion && (
                <motion.div
                  aria-hidden="true"
                  animate={{
                    y: [-68, 68, -68],
                    opacity: scanPhase === 'scanning' ? [0.15, 0.95, 0.15] : 0,
                  }}
                  transition={{ duration: 2.6, repeat: Infinity, ease: 'easeInOut' }}
                  className="pointer-events-none absolute inset-x-[-14px] h-[2.5px] rounded-full bg-gradient-to-r from-transparent via-[#55DFFF] to-transparent shadow-[0_0_18px_#55DFFF,0_0_6px_#65E6A0]"
                />
              )}

              {/* Recognition Pulse Ring */}
              {!prefersReducedMotion && scanPhase === 'recognized' && (
                <motion.div
                  aria-hidden="true"
                  initial={{ scale: 0.84, opacity: 0.85 }}
                  animate={{ scale: 1.24, opacity: 0 }}
                  transition={{ duration: 0.9, ease: 'easeOut' }}
                  className="pointer-events-none absolute inset-0 rounded-[34px] border-2 border-[#65E6A0]"
                />
              )}
            </div>
          </div>
        </motion.div>

        {/* Subtle Live Status Pill (Visual Preview) */}
        <div className="mt-4 inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-[#111411]/90 border border-white/[0.08]">
          {scanPhase === 'recognized' ? (
            <>
              <span className="flex items-center justify-center w-4 h-4 rounded-full bg-[#65E6A0]/20 text-[#65E6A0]">
                <Check className="w-2.5 h-2.5 stroke-[3]" />
              </span>
              <span className="text-[12px] font-medium text-[#65E6A0] tracking-wide">
                Presence Recognized
              </span>
            </>
          ) : (
            <>
              <span className="w-2 h-2 rounded-full bg-[#55DFFF] animate-pulse" />
              <span className="text-[12px] font-medium text-[#86868B] tracking-wide">
                On-Device Biometric Scan
              </span>
            </>
          )}
        </div>
      </motion.div>
    </section>
  );
}
