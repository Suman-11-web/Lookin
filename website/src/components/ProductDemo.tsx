import { useEffect, useRef, useState } from 'react';
import { motion, AnimatePresence, useReducedMotion } from 'framer-motion';
import { Lock, Play, RotateCcw, ShieldAlert, Unlock, Wifi } from 'lucide-react';
import BubbleBackdrop from './BubbleBackdrop';

type DemoPhase = 'idle' | 'identifying' | 'orbitalSpin' | 'unlocked' | 'rejected';

const SEQUENCE_STEPS: { id: DemoPhase; label: string; caption: string; durationMs: number }[] = [
  {
    id: 'idle',
    label: '1. Standby',
    caption: 'Mac wakes on the lock screen. Hardware notch sits completely flush and silent.',
    durationMs: 1400,
  },
  {
    id: 'identifying',
    label: '2. Face Identifying',
    caption: 'Dynamic Island expands smoothly in OLED black with Lookin’s real Apple Face ID Green glyph.',
    durationMs: 1700,
  },
  {
    id: 'orbitalSpin',
    label: '3. Orbital Spin',
    caption: 'Strict Biometric v2.1 + 5-gate liveness converges via the 3D 4-ring quaternion orbital spin.',
    durationMs: 1350,
  },
  {
    id: 'unlocked',
    label: '4. Authenticated',
    caption: 'Bold checkmark + emerald ripple confirms presence and unlocks macOS automatically.',
    durationMs: 2800,
  },
];

/**
 * Real 60fps HTML5 Canvas renderer matching Lookin's native Swift NotchOverlayController:
 * - identifying: Exact Apple Face ID Green (#66E878) brackets + pill eyes + L-nose + smile
 * - orbitalSpin: 3D-projected 4-ring Quaternion Gyroscope Orbital Spin with #B8FFBF specular highlights
 * - unlocked:    Animated bold checkmark + expanding emerald ripple wave
 * - rejected:    Apple Red (#FF453A) out-of-phase shaking wrong-face with downturned mouth
 */
function LookinNotchCanvas({ phase, isVisible }: { phase: DemoPhase; isVisible: boolean }) {
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const phaseStartRef = useRef<number>(performance.now());
  const prefersReducedMotion = useReducedMotion();

  useEffect(() => {
    phaseStartRef.current = performance.now();
  }, [phase]);

  useEffect(() => {
    if (!isVisible) return;
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const size = 96;
    canvas.width = size * dpr;
    canvas.height = size * dpr;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);

    let rafId = 0;

    const drawFaceGlyph = (
      cx: number,
      cy: number,
      r: number,
      color: string,
      opts: {
        sad?: boolean;
        innerOffsetX?: number;
        outerOffsetX?: number;
        pulse?: number;
        glow?: string;
      } = {}
    ) => {
      const { sad = false, innerOffsetX = 0, outerOffsetX = 0, pulse = 1, glow = color } = opts;
      const s = r * pulse;
      const strokeW = Math.max(2.6, s * 0.105);

      ctx.save();
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      ctx.strokeStyle = color;
      ctx.lineWidth = strokeW;
      ctx.shadowColor = glow;
      ctx.shadowBlur = 10;

      // 4 Rounded Outer Brackets
      const b = s * 0.84;
      const arm = s * 0.34;
      const cr = s * 0.22;
      const ox = cx + outerOffsetX;

      const corners = [
        { sx: -1, sy: -1 },
        { sx: 1, sy: -1 },
        { sx: 1, sy: 1 },
        { sx: -1, sy: 1 },
      ];
      for (const c of corners) {
        ctx.beginPath();
        ctx.moveTo(ox + c.sx * (b - arm), cy + c.sy * b);
        ctx.lineTo(ox + c.sx * (b - cr), cy + c.sy * b);
        ctx.quadraticCurveTo(ox + c.sx * b, cy + c.sy * b, ox + c.sx * b, cy + c.sy * (b - cr));
        ctx.lineTo(ox + c.sx * b, cy + c.sy * (b - arm));
        ctx.stroke();
      }

      // Inner facial features (can shake out-of-phase on reject)
      const ix = cx + innerOffsetX;

      // Left & Right Vertical Pill Eyes
      const eyeX = s * 0.31;
      const eyeTop = cy - s * 0.27;
      const eyeBot = cy - s * 0.09;
      ctx.beginPath();
      ctx.moveTo(ix - eyeX, eyeTop);
      ctx.lineTo(ix - eyeX, eyeBot);
      ctx.moveTo(ix + eyeX, eyeTop);
      ctx.lineTo(ix + eyeX, eyeBot);
      ctx.stroke();

      // Classic Apple Face ID L-Nose
      ctx.beginPath();
      ctx.moveTo(ix + s * 0.02, cy - s * 0.25);
      ctx.lineTo(ix + s * 0.02, cy + s * 0.08);
      ctx.quadraticCurveTo(ix + s * 0.02, cy + s * 0.14, ix - s * 0.07, cy + s * 0.14);
      ctx.stroke();

      // Smile (or Downturned Reject Mouth)
      ctx.beginPath();
      if (sad) {
        ctx.moveTo(ix - s * 0.27, cy + s * 0.42);
        ctx.quadraticCurveTo(ix, cy + s * 0.22, ix + s * 0.27, cy + s * 0.42);
      } else {
        ctx.moveTo(ix - s * 0.29, cy + s * 0.3);
        ctx.quadraticCurveTo(ix, cy + s * 0.52, ix + s * 0.29, cy + s * 0.3);
      }
      ctx.stroke();

      ctx.restore();
    };

    const drawOrbitalSpin = (cx: number, cy: number, r: number, tSec: number) => {
      // Convergence factor smoothly tightens rings into a crisp circle near the end
      const converge = Math.min(1, Math.max(0, (tSec - 0.85) / 0.45));
      const tiltScale = 1 - converge * 0.92;

      const rings = [
        { rx: 0.72, ry: 0.35, speed: 5.2, phase: 0.0, width: 2.6 },
        { rx: -0.58, ry: 0.65, speed: -4.4, phase: 1.4, width: 2.3 },
        { rx: 0.42, ry: -0.78, speed: 6.1, phase: 2.7, width: 2.1 },
        { rx: -0.82, ry: -0.25, speed: -5.5, phase: 4.1, width: 1.9 },
      ];

      ctx.save();
      const segments = 36;
      const fov = 140;

      for (const ring of rings) {
        const rotZ = tSec * ring.speed + ring.phase;
        const tiltX = ring.rx * 1.18 * tiltScale;
        const tiltY = ring.ry * 1.18 * tiltScale;

        const cosX = Math.cos(tiltX);
        const sinX = Math.sin(tiltX);
        const cosY = Math.cos(tiltY);
        const sinY = Math.sin(tiltY);
        const cosZ = Math.cos(rotZ);
        const sinZ = Math.sin(rotZ);

        const pts: { x: number; y: number; z: number }[] = [];
        for (let i = 0; i <= segments; i++) {
          const theta = (i / segments) * Math.PI * 2;
          const x0 = Math.cos(theta) * r;
          const y0 = Math.sin(theta) * r;

          // Rotate Z
          const x1 = x0 * cosZ - y0 * sinZ;
          const y1 = x0 * sinZ + y0 * cosZ;
          const z1 = 0;

          // Rotate X
          const y2 = y1 * cosX - z1 * sinX;
          const z2 = y1 * sinX + z1 * cosX;

          // Rotate Y
          const x3 = x1 * cosY + z2 * sinY;
          const z3 = -x1 * sinY + z2 * cosY;

          const scale = fov / (fov - z3 * 0.75);
          pts.push({ x: cx + x3 * scale, y: cy + y2 * scale, z: z3 });
        }

        // Pass 1: Soft Phosphor Motion-Blur Halo (#66E878)
        ctx.beginPath();
        pts.forEach((p, idx) => (idx === 0 ? ctx.moveTo(p.x, p.y) : ctx.lineTo(p.x, p.y)));
        ctx.strokeStyle = 'rgba(102, 232, 120, 0.32)';
        ctx.lineWidth = ring.width + 4.2;
        ctx.shadowBlur = 0;
        ctx.stroke();

        // Pass 2: Crisp Core + Specular Front-Arc Highlight (#B8FFBF)
        for (let i = 0; i < segments; i++) {
          const a = pts[i];
          const b = pts[i + 1];
          const zNorm = (a.z + r) / (2 * r); // 0 = back, 1 = front
          ctx.beginPath();
          ctx.moveTo(a.x, a.y);
          ctx.lineTo(b.x, b.y);
          if (zNorm > 0.62) {
            ctx.strokeStyle = '#B8FFBF';
            ctx.lineWidth = ring.width * 1.08;
          } else {
            ctx.strokeStyle = `rgba(102, 232, 120, ${0.42 + zNorm * 0.58})`;
            ctx.lineWidth = ring.width * (0.72 + zNorm * 0.28);
          }
          ctx.stroke();
        }
      }

      // Subtle central emerald luminous core
      const coreGrad = ctx.createRadialGradient(cx, cy, 2, cx, cy, r * 0.55);
      coreGrad.addColorStop(0, 'rgba(184, 255, 191, 0.22)');
      coreGrad.addColorStop(1, 'rgba(102, 232, 120, 0)');
      ctx.fillStyle = coreGrad;
      ctx.beginPath();
      ctx.arc(cx, cy, r * 0.55, 0, Math.PI * 2);
      ctx.fill();

      ctx.restore();
    };

    const drawUnlocked = (cx: number, cy: number, r: number, tSec: number) => {
      const checkProg = Math.min(1, tSec / 0.34);
      const rippleProg = Math.min(1, tSec / 0.85);

      ctx.save();

      // Expanding Emerald Ripple Wave
      if (rippleProg < 1) {
        ctx.beginPath();
        ctx.arc(cx, cy, r * (0.85 + rippleProg * 0.65), 0, Math.PI * 2);
        ctx.strokeStyle = `rgba(102, 232, 120, ${(1 - rippleProg) * 0.7})`;
        ctx.lineWidth = 2.2;
        ctx.stroke();
      }

      // Outer Complete Circle (#66E878)
      ctx.beginPath();
      ctx.arc(cx, cy, r * 0.86, 0, Math.PI * 2);
      ctx.strokeStyle = '#66E878';
      ctx.lineWidth = 3.2;
      ctx.shadowColor = '#66E878';
      ctx.shadowBlur = 14;
      ctx.stroke();

      // Animated Bold Apple Checkmark
      const p1 = { x: cx - r * 0.36, y: cy + r * 0.03 };
      const p2 = { x: cx - r * 0.1, y: cy + r * 0.29 };
      const p3 = { x: cx + r * 0.38, y: cy - r * 0.24 };

      ctx.beginPath();
      ctx.lineCap = 'round';
      ctx.lineJoin = 'round';
      ctx.strokeStyle = '#B8FFBF';
      ctx.lineWidth = 4.2;
      ctx.moveTo(p1.x, p1.y);

      if (checkProg <= 0.42) {
        const k = checkProg / 0.42;
        ctx.lineTo(p1.x + (p2.x - p1.x) * k, p1.y + (p2.y - p1.y) * k);
      } else {
        const k = (checkProg - 0.42) / 0.58;
        ctx.lineTo(p2.x, p2.y);
        ctx.lineTo(p2.x + (p3.x - p2.x) * k, p2.y + (p3.y - p2.y) * k);
      }
      ctx.stroke();
      ctx.restore();
    };

    const render = (now: number) => {
      const tSec = prefersReducedMotion ? 0.5 : (now - phaseStartRef.current) / 1000;
      ctx.clearRect(0, 0, size, size);

      const cx = size / 2;
      const cy = size / 2;
      const r = 30;

      if (phase === 'identifying') {
        const breath = 1 + Math.sin(tSec * 4.5) * 0.035;
        drawFaceGlyph(cx, cy, r, '#66E878', { pulse: breath, glow: '#66E878' });
      } else if (phase === 'orbitalSpin') {
        drawOrbitalSpin(cx, cy, r * 0.88, tSec);
      } else if (phase === 'unlocked') {
        drawUnlocked(cx, cy, r, tSec);
      } else if (phase === 'rejected') {
        // Real out-of-phase Apple Face ID rejection shake
        const decay = Math.exp(-tSec * 2.8);
        const outerShake = Math.sin(tSec * 36) * 6.2 * decay;
        const innerShake = Math.sin(tSec * 36 - 0.72) * 9.5 * decay;
        drawFaceGlyph(cx, cy, r, '#FF453A', {
          sad: true,
          outerOffsetX: outerShake,
          innerOffsetX: innerShake,
          glow: '#FF453A',
        });
      }

      if (!prefersReducedMotion && phase !== 'idle') {
        rafId = requestAnimationFrame(render);
      }
    };

    rafId = requestAnimationFrame(render);
    return () => cancelAnimationFrame(rafId);
  }, [phase, isVisible, prefersReducedMotion]);

  return (
    <canvas
      ref={canvasRef}
      width={96}
      height={96}
      aria-hidden="true"
      className="w-[72px] h-[72px] sm:w-[82px] sm:h-[82px]"
    />
  );
}

export default function ProductDemo() {
  const sectionRef = useRef<HTMLElement | null>(null);
  const prefersReducedMotion = useReducedMotion();
  const [phase, setPhase] = useState<DemoPhase>('identifying');
  const [isAutoPlaying, setIsAutoPlaying] = useState(true);
  const [isInView, setIsInView] = useState(true);

  useEffect(() => {
    const el = sectionRef.current;
    if (!el || typeof IntersectionObserver === 'undefined') return;
    const io = new IntersectionObserver(([entry]) => setIsInView(entry.isIntersecting), { rootMargin: '120px' });
    io.observe(el);
    return () => io.disconnect();
  }, []);

  useEffect(() => {
    if (!isAutoPlaying || !isInView || prefersReducedMotion) return;
    if (phase === 'rejected') {
      const recover = setTimeout(() => setPhase('identifying'), 2200);
      return () => clearTimeout(recover);
    }
    const idx = SEQUENCE_STEPS.findIndex((s) => s.id === phase);
    const current = SEQUENCE_STEPS[idx === -1 ? 0 : idx];
    const timer = setTimeout(() => {
      const next = SEQUENCE_STEPS[(idx + 1) % SEQUENCE_STEPS.length];
      setPhase(next.id);
    }, current.durationMs);
    return () => clearTimeout(timer);
  }, [phase, isAutoPlaying, isInView, prefersReducedMotion]);

  const activeCaption =
    phase === 'rejected'
      ? 'Spoof or unrecognized face detected — Lookin shakes in Apple Red (#FF453A) and keeps macOS locked.'
      : SEQUENCE_STEPS.find((s) => s.id === phase)?.caption ?? '';

  const isNotchExpanded = phase !== 'idle';
  const isUnlocked = phase === 'unlocked';

  return (
    <section
      ref={sectionRef}
      id="demo"
      className="relative py-24 sm:py-32 px-6 bg-[#F4FAFF] dark:bg-[#060A0F] overflow-hidden transition-colors duration-300"
    >
      <BubbleBackdrop variant="ambient" />

      <div className="relative z-10 max-w-5xl mx-auto">
        {/* Section Header */}
        <motion.div
          initial={{ opacity: 0, y: 24 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.35 }}
          transition={{ duration: 0.75, ease: [0.22, 1, 0.36, 1] }}
          className="text-center max-w-2xl mx-auto mb-14"
        >
          <p className="text-[12px] font-semibold tracking-[0.2em] uppercase text-[#007AFF] dark:text-[#55DFFF] mb-4">
            REAL DYNAMIC ISLAND HUD
          </p>
          <h2 className="text-4xl sm:text-6xl font-semibold tracking-[-0.035em] text-[#1D1D1F] dark:text-[#F5F5F7]">
            Unlock with a glance.
          </h2>
          <p className="mt-4 text-[17px] leading-relaxed text-[#515154] dark:text-[#98A2B3]">
            Powered by Lookin’s real native notch animation—Apple Face ID Green glyph,
            3D quaternion orbital spin, and instant unlock confirmation.
          </p>
        </motion.div>

        {/* Realistic MacBook Pro Display Mockup */}
        <motion.div
          initial={{ opacity: 0, y: 32 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.85, ease: [0.22, 1, 0.36, 1] }}
          className="relative mx-auto max-w-4xl"
        >
          {/* Outer Aluminum & Black Glass Display Bezel */}
          <div className="rounded-[28px] sm:rounded-[34px] p-2.5 sm:p-3.5 bg-gradient-to-b from-[#2B3137] via-[#15181C] to-[#0B0D10] border border-white/20 shadow-[0_38px_100px_rgba(0,45,105,0.22)] dark:shadow-[0_42px_120px_rgba(0,0,0,0.85)]">
            {/* Inner MacBook Screen */}
            <div className="relative aspect-[16/10] w-full rounded-[20px] sm:rounded-[24px] overflow-hidden bg-[#060C14]">
              {/* Wallpaper Backdrop (transitions smoothly on Unlock) */}
              <div
                className="absolute inset-0 transition-all duration-700"
                style={{
                  background: isUnlocked
                    ? 'radial-gradient(ellipse 90% 80% at 25% 20%, rgba(56, 189, 248, 0.55), transparent 58%), radial-gradient(ellipse 80% 70% at 78% 78%, rgba(102, 232, 120, 0.32), transparent 60%), linear-gradient(155deg, #0D294D 0%, #104985 48%, #07192D 100%)'
                    : 'radial-gradient(ellipse 85% 75% at 50% 25%, rgba(0, 122, 255, 0.36), transparent 62%), radial-gradient(ellipse 70% 60% at 80% 85%, rgba(85, 223, 255, 0.2), transparent 60%), linear-gradient(180deg, #081A30 0%, #050D17 100%)',
                }}
              />

              {/* macOS Menu Bar */}
              <div className="relative z-10 flex items-center justify-between px-5 pt-2.5 text-[11px] font-medium text-white/80">
                <div className="flex items-center gap-3">
                  <span className="font-semibold text-white">Lookin</span>
                  <span className="hidden sm:inline opacity-70">Finder</span>
                  <span className="hidden sm:inline opacity-70">File</span>
                </div>
                <div className="flex items-center gap-2.5">
                  <Wifi className="w-3.5 h-3.5" />
                  <span>100%</span>
                  <span>Tue 9:41 AM</span>
                </div>
              </div>

              {/* REAL HARDWARE-MATCHED OLED DYNAMIC ISLAND NOTCH HUD */}
              <div className="absolute top-0 left-1/2 -translate-x-1/2 z-30 flex flex-col items-center">
                <motion.div
                  layout
                  transition={{ type: 'spring', stiffness: 360, damping: 28 }}
                  className="bg-[#000000] border-x border-b border-white/[0.08] shadow-[0_18px_50px_rgba(0,0,0,0.85)] flex flex-col items-center justify-center overflow-hidden"
                  style={{
                    width: isNotchExpanded ? 156 : 132,
                    height: isNotchExpanded ? 148 : 26,
                    borderBottomLeftRadius: isNotchExpanded ? 32 : 14,
                    borderBottomRightRadius: isNotchExpanded ? 32 : 14,
                  }}
                >
                  {/* Camera Lens Dot */}
                  <div className="absolute top-2.5 left-1/2 -translate-x-1/2 w-2 h-2 rounded-full bg-[#11151B] ring-1 ring-white/10 flex items-center justify-center">
                    <span
                      className={`w-1 h-1 rounded-full transition-colors duration-300 ${
                        phase === 'identifying' || phase === 'orbitalSpin'
                          ? 'bg-[#66E878] shadow-[0_0_6px_#66E878]'
                          : phase === 'rejected'
                            ? 'bg-[#FF453A] shadow-[0_0_6px_#FF453A]'
                            : 'bg-[#1F2937]'
                      }`}
                    />
                  </div>

                  {/* Real 60fps Lookin Canvas Animation */}
                  <AnimatePresence mode="wait">
                    {isNotchExpanded && (
                      <motion.div
                        key="hud-active"
                        initial={{ opacity: 0, scale: 0.82 }}
                        animate={{ opacity: 1, scale: 1 }}
                        exit={{ opacity: 0, scale: 0.82 }}
                        transition={{ duration: 0.25 }}
                        className="mt-4 flex flex-col items-center"
                      >
                        <LookinNotchCanvas phase={phase} isVisible={isInView} />
                        <span
                          className={`mt-1 text-[10.5px] font-semibold tracking-[0.06em] uppercase ${
                            phase === 'rejected' ? 'text-[#FF453A]' : 'text-[#66E878]'
                          }`}
                        >
                          {phase === 'identifying' && 'Face ID'}
                          {phase === 'orbitalSpin' && 'Verifying'}
                          {phase === 'unlocked' && 'Unlocked'}
                          {phase === 'rejected' && 'Try Again'}
                        </span>
                      </motion.div>
                    )}
                  </AnimatePresence>
                </motion.div>
              </div>

              {/* Lock Screen vs Unlocked Desktop Body */}
              <AnimatePresence mode="wait">
                {!isUnlocked ? (
                  <motion.div
                    key="lockscreen"
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    exit={{ opacity: 0, scale: 1.04 }}
                    transition={{ duration: 0.45 }}
                    className="absolute inset-0 flex flex-col items-center justify-between py-14 sm:py-16 px-6 text-white"
                  >
                    <div className="mt-12 sm:mt-16 text-center">
                      <p className="text-[13px] sm:text-[15px] font-medium text-white/75 tracking-wide">
                        Tuesday, December 29
                      </p>
                      <p className="text-5xl sm:text-7xl font-bold tracking-[-0.04em] text-white/95 leading-none mt-1">
                        9:41
                      </p>
                    </div>

                    {/* User Avatar & Password Pill */}
                    <div className="flex flex-col items-center gap-2.5">
                      <div className="w-11 h-11 rounded-full bg-white/15 backdrop-blur-xl border border-white/25 flex items-center justify-center shadow-lg">
                        <Lock className="w-4.5 h-4.5 text-white/90" />
                      </div>
                      <p className="text-[13px] font-semibold text-white">Suman</p>
                      <div className="px-4 py-1.5 rounded-full bg-white/12 backdrop-blur-xl border border-white/20 text-[11px] text-white/75">
                        {phase === 'rejected'
                          ? 'Face not recognized · Enter Password'
                          : phase === 'idle'
                            ? 'Look at your Mac to unlock'
                            : 'Lookin verifying live presence...'}
                      </div>
                    </div>
                  </motion.div>
                ) : (
                  <motion.div
                    key="desktop"
                    initial={{ opacity: 0, scale: 0.96 }}
                    animate={{ opacity: 1, scale: 1 }}
                    exit={{ opacity: 0 }}
                    transition={{ duration: 0.5, ease: [0.22, 1, 0.36, 1] }}
                    className="absolute inset-0 flex flex-col items-center justify-end pb-6 px-6"
                  >
                    {/* Unlocked Confirmation Banner */}
                    <div className="mb-auto mt-40 sm:mt-44 inline-flex items-center gap-2.5 px-5 py-2.5 rounded-2xl bg-white/14 backdrop-blur-2xl border border-white/25 text-white shadow-xl">
                      <Unlock className="w-4 h-4 text-[#66E878]" />
                      <span className="text-[13.5px] font-semibold">
                        Unlocked smoothly with Lookin
                      </span>
                    </div>

                    {/* Minimal macOS Dock */}
                    <div className="flex items-center gap-2.5 px-4 py-2 rounded-2xl bg-white/16 backdrop-blur-2xl border border-white/25 shadow-2xl">
                      <img src="./logo.png" alt="Lookin" className="w-8 h-8 rounded-lg shadow" />
                      <div className="w-8 h-8 rounded-lg bg-gradient-to-b from-[#38BDF8] to-[#0284C7]" />
                      <div className="w-8 h-8 rounded-lg bg-gradient-to-b from-[#34D399] to-[#059669]" />
                      <div className="w-8 h-8 rounded-lg bg-gradient-to-b from-[#FBBF24] to-[#D97706]" />
                      <div className="w-8 h-8 rounded-lg bg-gradient-to-b from-[#A78BFA] to-[#6D28D9]" />
                    </div>
                  </motion.div>
                )}
              </AnimatePresence>
            </div>
          </div>

          {/* Sleek MacBook Aluminum Hinge Lip */}
          <div className="mx-auto w-[92%] h-3.5 rounded-b-2xl bg-gradient-to-b from-[#C7D1DC] via-[#9AA6B4] to-[#6B7684] dark:from-[#3A4048] dark:via-[#24292F] dark:to-[#16191D] shadow-md" />
        </motion.div>

        {/* Interactive Sequence Controls + Real Reject Test */}
        <div className="mt-9 max-w-3xl mx-auto">
          <div className="flex flex-wrap items-center justify-center gap-2">
            {SEQUENCE_STEPS.map((step) => {
              const active = phase === step.id;
              return (
                <button
                  key={step.id}
                  type="button"
                  onClick={() => {
                    setIsAutoPlaying(false);
                    setPhase(step.id);
                  }}
                  className={`px-3.5 py-2 rounded-full text-[12.5px] font-medium transition-all ${
                    active
                      ? 'bg-[#007AFF] text-white shadow-[0_6px_20px_rgba(0,122,255,0.3)]'
                      : 'bg-white/80 dark:bg-white/[0.06] text-[#3A3A3C] dark:text-[#C7C7CC] border border-black/[0.07] dark:border-white/[0.1] hover:border-[#007AFF]/40'
                  }`}
                >
                  {step.label}
                </button>
              );
            })}

            <button
              type="button"
              onClick={() => {
                setIsAutoPlaying(false);
                setPhase('rejected');
              }}
              className={`inline-flex items-center gap-1.5 px-3.5 py-2 rounded-full text-[12.5px] font-medium transition-all ${
                phase === 'rejected'
                  ? 'bg-[#FF3B30] text-white shadow-[0_6px_20px_rgba(255,59,48,0.35)]'
                  : 'bg-[#FF3B30]/10 text-[#D70015] dark:text-[#FF6961] border border-[#FF3B30]/25 hover:bg-[#FF3B30]/18'
              }`}
            >
              <ShieldAlert className="w-3.5 h-3.5" />
              Test Reject
            </button>

            <button
              type="button"
              onClick={() => {
                setIsAutoPlaying((prev) => !prev);
                if (!isAutoPlaying) setPhase('identifying');
              }}
              className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-full text-[12.5px] font-medium bg-white/80 dark:bg-white/[0.06] text-[#1D1D1F] dark:text-[#F5F5F7] border border-black/[0.08] dark:border-white/[0.1] hover:border-[#007AFF]/40 transition-colors"
            >
              {isAutoPlaying ? (
                <>
                  <RotateCcw className="w-3.5 h-3.5 text-[#007AFF] dark:text-[#55DFFF]" />
                  Auto-Looping
                </>
              ) : (
                <>
                  <Play className="w-3.5 h-3.5 text-[#007AFF] dark:text-[#55DFFF]" />
                  Resume Loop
                </>
              )}
            </button>
          </div>

          <p className="mt-4 text-center text-[13.5px] text-[#515154] dark:text-[#98A2B3]">
            {activeCaption}
          </p>
          <p className="mt-1.5 text-center text-[11.5px] text-[#86868B]">
            Interactive visual preview of Lookin’s native Swift Dynamic Island HUD—not live webcam authentication.
          </p>
        </div>
      </div>
    </section>
  );
}
