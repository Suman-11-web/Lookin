import { motion, useReducedMotion } from 'framer-motion';

interface BubbleSpec {
  size: number;
  left: string;
  top: string;
  duration: number;
  delay: number;
  driftY: number;
  driftX: number;
  opacity: number;
}

const HERO_BUBBLES: BubbleSpec[] = [
  { size: 220, left: '6%', top: '12%', duration: 11, delay: 0, driftY: -26, driftX: 14, opacity: 0.52 },
  { size: 130, left: '18%', top: '62%', duration: 9, delay: 1.2, driftY: -20, driftX: -12, opacity: 0.44 },
  { size: 290, left: '78%', top: '8%', duration: 13, delay: 0.5, driftY: -30, driftX: -16, opacity: 0.48 },
  { size: 96, left: '72%', top: '54%', duration: 8.5, delay: 1.8, driftY: -22, driftX: 10, opacity: 0.55 },
  { size: 165, left: '88%', top: '68%', duration: 10.5, delay: 0.9, driftY: -24, driftX: -14, opacity: 0.42 },
  { size: 74, left: '30%', top: '22%', duration: 7.5, delay: 2.1, driftY: -18, driftX: 8, opacity: 0.5 },
  { size: 118, left: '54%', top: '76%', duration: 9.8, delay: 0.4, driftY: -20, driftX: 12, opacity: 0.36 },
  { size: 58, left: '42%', top: '14%', duration: 7, delay: 1.5, driftY: -15, driftX: -8, opacity: 0.46 },
];

const AMBIENT_BUBBLES: BubbleSpec[] = [
  { size: 260, left: '-4%', top: '16%', duration: 14, delay: 0, driftY: -22, driftX: 12, opacity: 0.28 },
  { size: 180, left: '84%', top: '34%', duration: 12, delay: 1.1, driftY: -20, driftX: -14, opacity: 0.24 },
  { size: 220, left: '10%', top: '68%', duration: 15, delay: 0.6, driftY: -24, driftX: 10, opacity: 0.22 },
  { size: 140, left: '76%', top: '78%', duration: 11, delay: 1.8, driftY: -18, driftX: -10, opacity: 0.26 },
];

interface BubbleBackdropProps {
  variant: 'hero' | 'ambient';
}

export default function BubbleBackdrop({ variant }: BubbleBackdropProps) {
  const prefersReducedMotion = useReducedMotion();
  const list = variant === 'hero' ? HERO_BUBBLES : AMBIENT_BUBBLES;

  return (
    <div
      aria-hidden="true"
      className="pointer-events-none absolute inset-0 overflow-hidden select-none"
    >
      {list.map((b, idx) => (
        <motion.div
          key={`${variant}-${idx}`}
          animate={
            prefersReducedMotion
              ? undefined
              : {
                  y: [0, b.driftY, 0],
                  x: [0, b.driftX, 0],
                  scale: [1, 1.045, 1],
                }
          }
          transition={{
            duration: b.duration,
            delay: b.delay,
            repeat: Infinity,
            ease: 'easeInOut',
          }}
          style={{
            width: b.size,
            height: b.size,
            left: b.left,
            top: b.top,
            opacity: b.opacity,
          }}
          className="absolute rounded-full liquid-bubble"
        />
      ))}
    </div>
  );
}
