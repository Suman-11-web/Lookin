import { useEffect, useState } from 'react';
import { motion, AnimatePresence, useReducedMotion } from 'framer-motion';
import { Check, Lock, RotateCcw, Unlock } from 'lucide-react';

type DemoStage = 'idle' | 'detected' | 'scanning' | 'recognizing' | 'unlocked';

const STAGES: { id: DemoStage; label: string; duration: number }[] = [
  { id: 'idle', label: '1. Idle', duration: 1800 },
  { id: 'detected', label: '2. Face Detected', duration: 1700 },
  { id: 'scanning', label: '3. Scanning', duration: 2200 },
  { id: 'recognizing', label: '4. Recognition', duration: 1500 },
  { id: 'unlocked', label: '5. Authenticated', duration: 2800 },
];

export default function ProductDemo() {
  const prefersReducedMotion = useReducedMotion();
  const [stageIndex, setStageIndex] = useState(0);
  const [autoPlay, setAutoPlay] = useState(true);

  const stage = STAGES[stageIndex].id;

  useEffect(() => {
    if (!autoPlay || prefersReducedMotion) return;
    const timer = setTimeout(() => {
      setStageIndex((prev) => (prev + 1) % STAGES.length);
    }, STAGES[stageIndex].duration);
    return () => clearTimeout(timer);
  }, [stageIndex, autoPlay, prefersReducedMotion]);

  const handleSelectStage = (idx: number) => {
    setAutoPlay(false);
    setStageIndex(idx);
  };

  const handleReplay = () => {
    setStageIndex(0);
    setAutoPlay(true);
  };

  const isExpanded = stage !== 'idle';

  return (
    <section className="relative py-24 sm:py-32 px-6 bg-white dark:bg-[#080A0B] transition-colors duration-300">
      <div className="max-w-5xl mx-auto">
        {/* Section Heading */}
        <motion.div
          initial={{ opacity: 0, y: 24 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.4 }}
          transition={{ duration: 0.75, ease: [0.22, 1, 0.36, 1] }}
          className="text-center max-w-2xl mx-auto mb-14 sm:mb-16"
        >
          <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#007AFF] dark:text-[#55DFFF] mb-4">
            DYNAMIC ISLAND EXPERIENCE
          </p>
          <h2 className="text-4xl sm:text-6xl font-semibold tracking-[-0.035em] text-[#1D1D1F] dark:text-[#F5F5F7]">
            Unlock with a glance.
          </h2>
          <p className="mt-5 text-[17px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
            LOOKIN lives seamlessly inside your MacBook notch—expanding only when
            needed, confirming your presence in milliseconds, and folding away as your
            desktop opens.
          </p>
        </motion.div>

        {/* Realistic MacBook Pro Hardware Frame */}
        <motion.div
          initial={{ opacity: 0, y: 32 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.25 }}
          transition={{ duration: 0.85, ease: [0.22, 1, 0.36, 1] }}
          className="relative mx-auto max-w-4xl"
        >
          {/* Ambient Sky/Emerald Backlight */}
          <div
            aria-hidden="true"
            className="pointer-events-none absolute -inset-6 rounded-[40px] bg-gradient-to-b from-[#007AFF]/[0.14] via-[#5AC8FA]/[0.08] to-transparent dark:from-[#65E6A0]/[0.09] dark:via-[#55DFFF]/[0.06] blur-3xl"
          />

          {/* Display Lid Bezel */}
          <div className="relative rounded-t-[26px] sm:rounded-t-[32px] bg-[#0B0D0E] p-2.5 sm:p-3.5 border border-black/15 dark:border-white/[0.14] shadow-[0_36px_90px_rgba(0,24,60,0.22)] dark:shadow-[0_40px_110px_rgba(0,0,0,0.9)]">
            {/* Inner Screen */}
            <div className="relative aspect-[16/10] w-full rounded-[18px] sm:rounded-[22px] overflow-hidden bg-[#07090A] border border-white/[0.06]">
              {/* macOS Sky-Blue & Aurora Wallpaper Backdrop */}
              <motion.div
                animate={{
                  scale: stage === 'unlocked' ? 1.04 : 1,
                  filter: stage === 'unlocked' ? 'brightness(1.1)' : 'brightness(0.88)',
                }}
                transition={{ duration: 0.8, ease: [0.22, 1, 0.36, 1] }}
                className="absolute inset-0"
                style={{
                  background:
                    'radial-gradient(ellipse 90% 70% at 50% 10%, rgba(56,182,255,0.45) 0%, rgba(10,132,255,0.22) 38%, rgba(11,17,24,0.94) 76%, #07090A 100%)',
                }}
              />

              {/* Subtle Top Menu Bar */}
              <motion.div
                animate={{ opacity: stage === 'unlocked' ? 1 : 0.35 }}
                transition={{ duration: 0.4 }}
                className="relative z-10 flex items-center justify-between px-5 pt-2 text-[11px] font-medium text-white/85"
              >
                <div className="flex items-center gap-4">
                  <span className="font-semibold">Finder</span>
                  <span className="hidden sm:inline text-white/65">File</span>
                  <span className="hidden sm:inline text-white/65">Edit</span>
                  <span className="hidden sm:inline text-white/65">View</span>
                </div>
                <div className="flex items-center gap-3 text-white/80">
                  <span>100%</span>
                  <span>9:41</span>
                </div>
              </motion.div>

              {/* LOOKIN Dynamic Island Notch HUD */}
              <div className="absolute top-0 left-1/2 -translate-x-1/2 z-30 flex flex-col items-center">
                <motion.div
                  layout
                  animate={{
                    width: isExpanded ? 196 : 132,
                    height: isExpanded ? 116 : 26,
                    borderBottomLeftRadius: isExpanded ? 28 : 14,
                    borderBottomRightRadius: isExpanded ? 28 : 14,
                  }}
                  transition={{ type: 'spring', stiffness: 320, damping: 28 }}
                  className="bg-black shadow-[0_18px_48px_rgba(0,0,0,0.92)] border-x border-b border-white/[0.08] flex flex-col items-center justify-between overflow-hidden"
                >
                  <div className="w-full h-6 flex items-center justify-center">
                    <div className="w-2 h-2 rounded-full bg-[#161B1A] ring-1 ring-white/[0.08] flex items-center justify-center">
                      <div
                        className={`w-1 h-1 rounded-full transition-colors duration-300 ${
                          stage === 'scanning' || stage === 'detected'
                            ? 'bg-[#65E6A0] shadow-[0_0_6px_#65E6A0]'
                            : 'bg-[#1D2A24]'
                        }`}
                      />
                    </div>
                  </div>

                  <AnimatePresence mode="wait">
                    {isExpanded && (
                      <motion.div
                        key={stage}
                        initial={{ opacity: 0, scale: 0.86 }}
                        animate={{ opacity: 1, scale: 1 }}
                        exit={{ opacity: 0, scale: 0.88 }}
                        transition={{ duration: 0.25 }}
                        className="flex-1 flex flex-col items-center justify-center pb-3"
                      >
                        {(stage === 'detected' || stage === 'scanning') && (
                          <div className="relative flex items-center justify-center w-12 h-12">
                            <svg
                              viewBox="0 0 48 48"
                              className="w-11 h-11 text-[#65E6A0]"
                              fill="none"
                              stroke="currentColor"
                              strokeWidth="3.2"
                              strokeLinecap="round"
                              strokeLinejoin="round"
                            >
                              <path d="M14 6H9a3 3 0 0 0-3 3v5" />
                              <path d="M34 6h5a3 3 0 0 1 3 3v5" />
                              <path d="M14 42H9a3 3 0 0 1-3-3v-5" />
                              <path d="M34 42h5a3 3 0 0 0 3-3v-5" />
                              <path d="M18 18v4" />
                              <path d="M30 18v4" />
                              <path d="M24 18v7a2 2 0 0 1-2 2h-1" />
                              <path d="M18 32c1.8 2.2 4 3 6 3s4.2-.8 6-3" />
                            </svg>
                            {stage === 'scanning' && !prefersReducedMotion && (
                              <motion.div
                                animate={{ y: [-18, 18, -18] }}
                                transition={{
                                  duration: 1.3,
                                  repeat: Infinity,
                                  ease: 'easeInOut',
                                }}
                                className="absolute inset-x-0 h-[2px] bg-gradient-to-r from-transparent via-[#55DFFF] to-transparent shadow-[0_0_10px_#55DFFF]"
                              />
                            )}
                          </div>
                        )}

                        {stage === 'recognizing' && (
                          <div className="relative w-12 h-12 flex items-center justify-center">
                            <motion.div
                              animate={prefersReducedMotion ? undefined : { rotate: 360 }}
                              transition={{ duration: 0.85, repeat: Infinity, ease: 'linear' }}
                              className="absolute inset-1 rounded-full border-2 border-transparent border-t-[#65E6A0] border-r-[#55DFFF] shadow-[0_0_14px_rgba(101,230,160,0.55)]"
                            />
                            <motion.div
                              animate={prefersReducedMotion ? undefined : { rotate: -360 }}
                              transition={{ duration: 0.65, repeat: Infinity, ease: 'linear' }}
                              className="absolute inset-2.5 rounded-full border-2 border-transparent border-b-[#65E6A0] border-l-[#65E6A0]/60"
                            />
                          </div>
                        )}

                        {stage === 'unlocked' && (
                          <motion.div
                            initial={{ scale: 0.75 }}
                            animate={{ scale: 1 }}
                            className="w-11 h-11 rounded-full border-2 border-[#65E6A0] bg-[#65E6A0]/15 flex items-center justify-center shadow-[0_0_24px_rgba(101,230,160,0.45)]"
                          >
                            <Check className="w-6 h-6 text-[#65E6A0] stroke-[2.8]" />
                          </motion.div>
                        )}

                        <span className="mt-1.5 text-[10px] font-medium tracking-wide text-white/75">
                          {stage === 'detected' && 'Face Detected'}
                          {stage === 'scanning' && 'Verifying Liveness'}
                          {stage === 'recognizing' && 'Matching Identity'}
                          {stage === 'unlocked' && 'Unlocked'}
                        </span>
                      </motion.div>
                    )}
                  </AnimatePresence>
                </motion.div>
              </div>

              {/* Lock Screen vs Unlocked Desktop */}
              <AnimatePresence mode="wait">
                {stage !== 'unlocked' ? (
                  <motion.div
                    key="lockscreen"
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0, scale: 1.03 }}
                    transition={{ duration: 0.45 }}
                    className="absolute inset-0 flex flex-col items-center justify-between pt-20 sm:pt-28 pb-10 px-6"
                  >
                    <div className="text-center">
                      <p className="text-xs sm:text-sm font-medium text-white/75 tracking-wide">
                        Tuesday, December 29
                      </p>
                      <p className="text-5xl sm:text-7xl font-semibold tracking-tight text-white mt-1">
                        9:41
                      </p>
                    </div>

                    <div className="flex flex-col items-center gap-2.5">
                      <div className="w-11 h-11 rounded-full bg-white/10 border border-white/20 backdrop-blur-md flex items-center justify-center">
                        <Lock className="w-4 h-4 text-white/85" />
                      </div>
                      <span className="text-[12px] font-medium text-white/90">Suman M</span>
                      <div className="px-4 py-1.5 rounded-full bg-black/35 border border-white/15 text-[11px] text-white/75 backdrop-blur-md">
                        {stage === 'idle'
                          ? 'Wake or press Space to scan'
                          : 'Looking for your face...'}
                      </div>
                    </div>
                  </motion.div>
                ) : (
                  <motion.div
                    key="desktop"
                    initial={{ opacity: 0, y: 14 }}
                    animate={{ opacity: 1, y: 0 }}
                    exit={{ opacity: 0 }}
                    transition={{ duration: 0.5, ease: [0.22, 1, 0.36, 1] }}
                    className="absolute inset-0 flex flex-col items-center justify-center px-6 pt-12"
                  >
                    <div className="inline-flex items-center gap-2.5 px-5 py-2.5 rounded-2xl bg-black/55 border border-[#65E6A0]/35 backdrop-blur-xl shadow-2xl">
                      <Unlock className="w-4 h-4 text-[#65E6A0]" />
                      <span className="text-sm font-medium text-white">
                        Welcome back — macOS Desktop Unlocked
                      </span>
                    </div>

                    <div className="absolute bottom-4 left-1/2 -translate-x-1/2 flex items-center gap-2.5 px-4 py-2 rounded-2xl bg-white/[0.12] border border-white/[0.18] backdrop-blur-xl">
                      <img src="./logo.png" alt="LOOKIN in Dock" className="w-7 h-7 rounded-lg" />
                      <div className="w-7 h-7 rounded-lg bg-white/[0.16]" />
                      <div className="w-7 h-7 rounded-lg bg-white/[0.16]" />
                      <div className="w-7 h-7 rounded-lg bg-white/[0.16]" />
                    </div>
                  </motion.div>
                )}
              </AnimatePresence>
            </div>
          </div>

          {/* MacBook Anodized Aluminum Base */}
          <div className="relative mx-auto w-[96%] h-3.5 sm:h-4 rounded-b-2xl bg-gradient-to-b from-[#D2D4D8] to-[#A6A9B0] dark:from-[#2A2E2C] dark:to-[#151817] border-x border-b border-black/10 dark:border-white/[0.1]">
            <div className="mx-auto w-24 h-1.5 rounded-b-lg bg-black/15 dark:bg-[#0B0D0E]/70" />
          </div>
        </motion.div>

        {/* Interactive Sequence Controls */}
        <div className="mt-10 flex flex-col items-center gap-4">
          <div className="flex flex-wrap items-center justify-center gap-2">
            {STAGES.map((item, idx) => {
              const active = idx === stageIndex;
              return (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => handleSelectStage(idx)}
                  className={`px-3.5 py-1.5 rounded-full text-[12px] font-medium transition-all duration-200 ${
                    active
                      ? 'bg-[#007AFF] text-white dark:bg-[#65E6A0]/15 dark:text-[#65E6A0] border border-[#007AFF] dark:border-[#65E6A0]/40'
                      : 'bg-[#F5F5F7] text-[#6E6E73] border border-black/[0.06] hover:text-[#1D1D1F] dark:bg-[#111411] dark:text-[#86868B] dark:border-white/[0.07] dark:hover:text-[#F5F5F7]'
                  }`}
                >
                  {item.label}
                </button>
              );
            })}
            <button
              type="button"
              onClick={handleReplay}
              className="inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-full text-[12px] font-medium bg-[#1D1D1F] text-white dark:bg-[#191E1B] dark:text-[#F5F5F7] border border-black/10 dark:border-white/[0.1] hover:opacity-90 transition-opacity"
            >
              <RotateCcw className="w-3.5 h-3.5 text-[#5AC8FA]" />
              Replay
            </button>
          </div>
          <p className="text-[12px] text-[#6E6E73] dark:text-[#86868B]">
            Interactive visual simulation of the macOS lock-screen sequence — not live authentication.
          </p>
        </div>
      </div>
    </section>
  );
}
