import { useEffect, useRef } from 'react';

const INTERACTIVE_SELECTOR = 'a, button, [role="button"], [role="switch"], input, summary';

/**
 * Zero-re-render 120fps Apple biometric custom cursor.
 * Uses direct DOM transform: translate3d() inside a single rAF loop
 * with zero React state updates on mousemove and zero backdrop-filter cost.
 */
export default function CustomCursor() {
  const ringRef = useRef<HTMLDivElement | null>(null);
  const dotRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    const prefersReduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    const isFinePointer = window.matchMedia('(pointer: fine)').matches;
    if (prefersReduced || !isFinePointer) return;

    const ring = ringRef.current;
    const dot = dotRef.current;
    if (!ring || !dot) return;

    document.documentElement.classList.add('custom-cursor-active');

    let targetX = -100;
    let targetY = -100;
    let ringX = -100;
    let ringY = -100;
    let visible = false;
    let hovering = false;
    let clicking = false;
    let rafId = 0;

    const applyVisualState = () => {
      const opacity = visible ? '1' : '0';
      ring.style.opacity = opacity;
      dot.style.opacity = opacity;

      const ringScale = clicking ? 0.72 : hovering ? 1.42 : 1;
      ring.style.transform = `translate3d(${ringX}px, ${ringY}px, 0) translate3d(-50%, -50%, 0) scale(${ringScale})`;
      ring.style.borderRadius = hovering ? '11px' : '9999px';
      ring.style.borderColor = hovering
        ? 'rgba(101, 230, 160, 0.92)'
        : 'rgba(85, 223, 255, 0.78)';
      ring.style.backgroundColor = hovering
        ? 'rgba(101, 230, 160, 0.14)'
        : 'rgba(56, 182, 255, 0.06)';

      const dotScale = clicking ? 0.7 : hovering ? 1.25 : 1;
      dot.style.transform = `translate3d(${targetX}px, ${targetY}px, 0) translate3d(-50%, -50%, 0) scale(${dotScale})`;
      dot.style.backgroundColor = hovering ? '#65E6A0' : '#007AFF';
    };

    const tick = () => {
      const dx = targetX - ringX;
      const dy = targetY - ringY;
      ringX += dx * 0.24;
      ringY += dy * 0.24;

      const ringScale = clicking ? 0.72 : hovering ? 1.42 : 1;
      ring.style.transform = `translate3d(${ringX}px, ${ringY}px, 0) translate3d(-50%, -50%, 0) scale(${ringScale})`;

      if (Math.abs(dx) > 0.15 || Math.abs(dy) > 0.15) {
        rafId = requestAnimationFrame(tick);
      } else {
        ringX = targetX;
        ringY = targetY;
        ring.style.transform = `translate3d(${ringX}px, ${ringY}px, 0) translate3d(-50%, -50%, 0) scale(${ringScale})`;
        rafId = 0;
      }
    };

    const scheduleTick = () => {
      if (!rafId) rafId = requestAnimationFrame(tick);
    };

    const onMove = (e: MouseEvent) => {
      targetX = e.clientX;
      targetY = e.clientY;
      if (!visible) {
        visible = true;
        ringX = targetX;
        ringY = targetY;
        ring.style.opacity = '1';
        dot.style.opacity = '1';
      }
      const dotScale = clicking ? 0.7 : hovering ? 1.25 : 1;
      dot.style.transform = `translate3d(${targetX}px, ${targetY}px, 0) translate3d(-50%, -50%, 0) scale(${dotScale})`;
      scheduleTick();
    };

    const onOver = (e: MouseEvent) => {
      const target = e.target as HTMLElement | null;
      const next = Boolean(target?.closest(INTERACTIVE_SELECTOR));
      if (next !== hovering) {
        hovering = next;
        applyVisualState();
      }
    };

    const onLeave = () => {
      visible = false;
      ring.style.opacity = '0';
      dot.style.opacity = '0';
    };

    const onDown = () => {
      clicking = true;
      applyVisualState();
    };

    const onUp = () => {
      clicking = false;
      applyVisualState();
    };

    window.addEventListener('mousemove', onMove, { passive: true });
    document.addEventListener('mouseover', onOver, { passive: true });
    document.addEventListener('mouseleave', onLeave);
    window.addEventListener('mousedown', onDown);
    window.addEventListener('mouseup', onUp);

    return () => {
      if (rafId) cancelAnimationFrame(rafId);
      document.documentElement.classList.remove('custom-cursor-active');
      window.removeEventListener('mousemove', onMove);
      document.removeEventListener('mouseover', onOver);
      document.removeEventListener('mouseleave', onLeave);
      window.removeEventListener('mousedown', onDown);
      window.removeEventListener('mouseup', onUp);
    };
  }, []);

  return (
    <div
      aria-hidden="true"
      className="pointer-events-none fixed inset-0 z-[9999] overflow-hidden"
    >
      <div
        ref={ringRef}
        style={{
          opacity: 0,
          width: 30,
          height: 30,
          borderRadius: '9999px',
          borderColor: 'rgba(85, 223, 255, 0.78)',
          backgroundColor: 'rgba(56, 182, 255, 0.06)',
          willChange: 'transform',
          transition: 'border-radius 0.16s ease, border-color 0.16s ease, background-color 0.16s ease, opacity 0.15s ease',
        }}
        className="fixed top-0 left-0 border-[1.5px]"
      />
      <div
        ref={dotRef}
        style={{
          opacity: 0,
          width: 8,
          height: 8,
          backgroundColor: '#007AFF',
          willChange: 'transform',
          transition: 'background-color 0.14s ease, opacity 0.15s ease',
        }}
        className="fixed top-0 left-0 rounded-full ring-2 ring-white/85"
      />
    </div>
  );
}
