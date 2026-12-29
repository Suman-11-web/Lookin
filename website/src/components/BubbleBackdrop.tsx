import type { CSSProperties } from 'react';

interface BubbleSpec {
  size: number;
  left: string;
  top: string;
  duration: string;
  delay: string;
  opacity: number;
  alt: boolean;
}

const HERO_BUBBLES: BubbleSpec[] = [
  { size: 220, left: '6%', top: '12%', duration: '11s', delay: '0s', opacity: 0.52, alt: false },
  { size: 130, left: '18%', top: '62%', duration: '9s', delay: '1.2s', opacity: 0.44, alt: true },
  { size: 280, left: '78%', top: '8%', duration: '13s', delay: '0.5s', opacity: 0.46, alt: true },
  { size: 96, left: '72%', top: '54%', duration: '8.5s', delay: '1.8s', opacity: 0.52, alt: false },
  { size: 165, left: '88%', top: '68%', duration: '10.5s', delay: '0.9s', opacity: 0.42, alt: true },
  { size: 74, left: '30%', top: '22%', duration: '7.5s', delay: '2.1s', opacity: 0.48, alt: false },
];

const AMBIENT_BUBBLES: BubbleSpec[] = [
  { size: 240, left: '-4%', top: '16%', duration: '14s', delay: '0s', opacity: 0.26, alt: false },
  { size: 170, left: '84%', top: '34%', duration: '12s', delay: '1.1s', opacity: 0.22, alt: true },
  { size: 190, left: '10%', top: '70%', duration: '15s', delay: '0.6s', opacity: 0.2, alt: false },
];

interface BubbleBackdropProps {
  variant: 'hero' | 'ambient';
}

export default function BubbleBackdrop({ variant }: BubbleBackdropProps) {
  const list = variant === 'hero' ? HERO_BUBBLES : AMBIENT_BUBBLES;

  return (
    <div
      aria-hidden="true"
      className="pointer-events-none absolute inset-0 overflow-hidden select-none"
      style={{ contain: 'strict' }}
    >
      {list.map((b, idx) => (
        <div
          key={`${variant}-${idx}`}
          style={
            {
              width: b.size,
              height: b.size,
              left: b.left,
              top: b.top,
              opacity: b.opacity,
              '--bubble-dur': b.duration,
              '--bubble-delay': b.delay,
            } as CSSProperties
          }
          className={`absolute rounded-full liquid-bubble ${
            b.alt ? 'animate-bubble-b' : 'animate-bubble-a'
          }`}
        />
      ))}
    </div>
  );
}
