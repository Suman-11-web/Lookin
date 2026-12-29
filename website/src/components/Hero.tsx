import { useEffect, useState } from 'react';
import { motion, useScroll, useTransform, useReducedMotion } from 'framer-motion';
import { ArrowUpRight, Check, Download, ShieldCheck } from 'lucide-react';

const GITHUB_URL = 'https://github.com/Suman-11-web/Lookin';
const DIRECT_DMG_URL =
  'https://github.com/Suman-11-web/Lookin/releases/download/v1.2.5/Lookin-1.2.5.dmg';

interface HeroProps {
  theme: 'light' | 'dark';
}

export default function Hero({ theme }: HeroProps) {
  const isDark = theme === 'dark';
  const prefersReducedMotion = useReducedMotion();
  const { scrollY } = useScroll();
  const iconParallaxY = useTransform(scrollY, [0, 500], [0, prefersReducedMotion ? 0 : 42]);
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
      className={`relative min-h-[96vh] flex flex-col items-center justify-center pt-28 pb-24 px-6 overflow-hidden transition-colors duration-500 ${
        isDark ? 'hero-sky-dark' : 'hero-sky-light'
      }`}
    >
      {/* Subtle Apple Architectural Light Grid */}
      <div aria-hidden="true" className="pointer-events-none absolute inset-0 hero-light-rays" />

      <div className="relative z-10 max-w-4xl mx-auto text-center">
        {/* Eyebrow Pill */}
        <motion.div
          initial={{ opacity: 0, y: 12 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.65, ease: [0.22, 1, 0.36, 1] }}
          className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full bg-white/15 backdrop-blur-xl border border-white/30 mb-8 shadow-sm"
        >
          <span className="w-1.5 h-1.5 rounded-full bg-[#65E6A0] shadow-[0_0_8px_#65E6A0]" />
          <span className="text-[11px] font-semibold tracking-[0.22em] uppercase text-white">
            INTRODUCING LOOKIN · v1.2.5 UNIVERSAL
          </span>
        </motion.div>

        {/* Main Display Heading */}
        <motion.h1
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.8, delay: 0.08, ease: [0.22, 1, 0.36, 1] }}
          className="text-5xl sm:text-7xl md:text-[86px] font-bold tracking-[-0.04em] leading-[1.02] text-white drop-shadow-[0_4px_28px_rgba(0,48,112,0.22)]"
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
          className="mt-7 max-w-2xl mx-auto text-lg sm:text-[21px] leading-[1.48] text-white/90 font-normal"
        >
          Experience a new way to unlock your Mac. Intelligent facial recognition,
          private on-device processing, and a beautifully native macOS experience.
        </motion.p>

        {/* Hero CTAs (Direct DMG Download + GitHub) */}
        <motion.div
          initial={{ opacity: 0, y: 16 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.75, delay: 0.28, ease: [0.22, 1, 0.36, 1] }}
          className="mt-10 flex flex-col sm:flex-row items-center justify-center gap-3.5"
        >
          <a
            href={DIRECT_DMG_URL}
            className="inline-flex items-center justify-center gap-2.5 px-7 py-3.5 rounded-full text-[15px] font-semibold bg-[#1D1D1F] text-white hover:bg-black dark:bg-[#F5F5F7] dark:text-[#080A0B] dark:hover:bg-white transition-all duration-300 hover:scale-[1.02] shadow-[0_14px_34px_rgba(0,0,0,0.24)] w-full sm:w-auto"
          >
            <Download className="w-4 h-4" />
            Download for macOS
          </a>
          <a
            href={GITHUB_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center justify-center gap-2 px-7 py-3.5 rounded-full text-[15px] font-semibold text-white bg-white/18 backdrop-blur-xl border border-white/35 hover:bg-white/28 transition-all duration-300 w-full sm:w-auto"
          >
            Explore on GitHub
            <ArrowUpRight className="w-4 h-4" />
          </a>
        </motion.div>

        {/* Quick Compatibility Pills */}
        <motion.div
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          transition={{ duration: 0.8, delay: 0.38 }}
          className="mt-6 flex flex-wrap items-center justify-center gap-2.5 text-[12px] font-medium text-white/85"
        >
          <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-white/14 backdrop-blur-md border border-white/20">
            <ShieldCheck className="w-3.5 h-3.5 text-[#65E6A0]" /> 100% On-Device
          </span>
          <span className="px-3 py-1 rounded-full bg-white/14 backdrop-blur-md border border-white/20">
            macOS 14.0+ · Apple Silicon &amp; Intel
          </span>
          <span className="px-3 py-1 rounded-full bg-white/14 backdrop-blur-md border border-white/20">
            Free &amp; Open Source (MIT)
          </span>
        </motion.div>
      </div>

      {/* Floating LOOKIN Dark-Glass Biometric Icon Showcase */}
      <motion.div
        style={{ y: iconParallaxY }}
        initial={{ opacity: 0, scale: 0.92, y: 26 }}
        animate={{ opacity: 1, scale: 1, y: 0 }}
        transition={{ duration: 1.0, delay: 0.36, ease: [0.22, 1, 0.36, 1] }}
        className="relative z-10 mt-14 sm:mt-16 flex flex-col items-center"
      >
        <motion.div
          animate={prefersReducedMotion ? undefined : { y: [0, -10, 0] }}
          transition={{ duration: 5.8, repeat: Infinity, ease: 'easeInOut' }}
          className="relative flex items-center justify-center w-[264px] h-[264px] sm:w-[304px] sm:h-[304px]"
        >
          {/* Outer Emerald & Cyan Illumination Halo */}
          <div
            aria-hidden="true"
            className="absolute inset-4 rounded-[58px] bg-gradient-to-br from-[#65E6A0]/35 via-[#55DFFF]/30 to-transparent blur-[36px]"
          />

          {/* Orbital Recognition Rings */}
          <motion.div
            aria-hidden="true"
            animate={prefersReducedMotion ? undefined : { rotate: 360 }}
            transition={{ duration: 22, repeat: Infinity, ease: 'linear' }}
            className="absolute inset-0 rounded-full border border-white/35 dark:border-[#65E6A0]/25"
            style={{ borderStyle: 'dashed', borderWidth: '1px' }}
          />
          <motion.div
            aria-hidden="true"
            animate={prefersReducedMotion ? undefined : { rotate: -360 }}
            transition={{ duration: 16, repeat: Infinity, ease: 'linear' }}
            className="absolute inset-5 rounded-full border border-white/25 dark:border-[#55DFFF]/25"
          />

          {/* Dark Glass Squircle Pedestal */}
          <div className="relative w-[196px] h-[196px] sm:w-[218px] sm:h-[218px] rounded-[48px] bg-gradient-to-b from-[#161C20]/95 via-[#0D1215]/95 to-[#080A0B] p-5 border border-white/30 dark:border-[#65E6A0]/30 shadow-[0_32px_85px_rgba(0,30,75,0.45),0_0_50px_rgba(101,230,160,0.22),inset_0_1px_1px_rgba(255,255,255,0.25)] overflow-hidden flex items-center justify-center">
            {/* Specular Top Reflective Highlight */}
            <div
              aria-hidden="true"
              className="pointer-events-none absolute -top-12 inset-x-4 h-24 rounded-full bg-gradient-to-b from-white/[0.18] to-transparent blur-md"
            />

            {/* Real Repository LOOKIN Light-Blue App Icon */}
            <div className="relative w-32 h-32 sm:w-36 sm:h-36 flex items-center justify-center">
              <img
                src="./logo.png"
                alt="LOOKIN Application Icon"
                className="w-full h-full object-contain drop-shadow-[0_12px_28px_rgba(85,223,255,0.38)]"
              />

              {/* Animated Electric Cyan Scanning Beam */}
              {!prefersReducedMotion && (
                <motion.div
                  aria-hidden="true"
                  animate={{
                    y: [-66, 66, -66],
                    opacity: scanPhase === 'scanning' ? [0.2, 0.98, 0.2] : 0,
                  }}
                  transition={{ duration: 2.6, repeat: Infinity, ease: 'easeInOut' }}
                  className="pointer-events-none absolute inset-x-[-14px] h-[2.5px] rounded-full bg-gradient-to-r from-transparent via-[#55DFFF] to-transparent shadow-[0_0_18px_#55DFFF,0_0_8px_#65E6A0]"
                />
              )}

              {/* Recognition Pulse Ring */}
              {!prefersReducedMotion && scanPhase === 'recognized' && (
                <motion.div
                  aria-hidden="true"
                  initial={{ scale: 0.84, opacity: 0.9 }}
                  animate={{ scale: 1.24, opacity: 0 }}
                  transition={{ duration: 0.9, ease: 'easeOut' }}
                  className="pointer-events-none absolute inset-0 rounded-[34px] border-2 border-[#65E6A0]"
                />
              )}
            </div>
          </div>
        </motion.div>

        {/* Live Status Micro-Indicator */}
        <div
          className={`mt-4 inline-flex items-center gap-2 px-4 py-1.5 rounded-full backdrop-blur-xl border shadow-sm ${
            isDark
              ? 'bg-[#111411]/90 border-white/[0.1] text-[#F5F5F7]'
              : 'bg-white/85 border-black/[0.06] text-[#1D1D1F]'
          }`}
        >
          {scanPhase === 'recognized' ? (
            <>
              <span className="flex items-center justify-center w-4 h-4 rounded-full bg-[#30D158]/20 text-[#24B547] dark:text-[#65E6A0]">
                <Check className="w-2.5 h-2.5 stroke-[3]" />
              </span>
              <span className="text-[12px] font-semibold text-[#1E9E3E] dark:text-[#65E6A0] tracking-wide">
                Presence Recognized
              </span>
            </>
          ) : (
            <>
              <span className="w-2 h-2 rounded-full bg-[#007AFF] dark:bg-[#55DFFF] animate-pulse" />
              <span className="text-[12px] font-medium text-[#6E6E73] dark:text-[#86868B] tracking-wide">
                On-Device Biometric Scan
              </span>
            </>
          )}
        </div>
      </motion.div>
    </section>
  );
}
