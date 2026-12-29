import { useEffect, useState } from 'react';
import { motion, useMotionValue, useSpring, useReducedMotion } from 'framer-motion';

export default function CustomCursor() {
  const prefersReducedMotion = useReducedMotion();
  const [enabled, setEnabled] = useState(false);
  const [visible, setVisible] = useState(false);
  const [hoveringInteractive, setHoveringInteractive] = useState(false);
  const [clicking, setClicking] = useState(false);

  const mouseX = useMotionValue(-100);
  const mouseY = useMotionValue(-100);

  const ringX = useSpring(mouseX, { stiffness: 320, damping: 28, mass: 0.45 });
  const ringY = useSpring(mouseY, { stiffness: 320, damping: 28, mass: 0.45 });

  useEffect(() => {
    if (prefersReducedMotion) return;
    // Only enable on fine pointer (mouse/trackpad) devices
    const mq = window.matchMedia('(pointer: fine)');
    if (!mq.matches) return;

    setEnabled(true);
    document.documentElement.classList.add('custom-cursor-active');

    const handleMove = (e: MouseEvent) => {
      mouseX.set(e.clientX);
      mouseY.set(e.clientY);
      if (!visible) setVisible(true);

      const target = e.target as HTMLElement | null;
      const interactive = Boolean(
        target?.closest('a, button, [role="button"], [role="switch"], input, summary')
      );
      setHoveringInteractive(interactive);
    };

    const handleEnter = () => setVisible(true);
    const handleLeave = () => setVisible(false);
    const handleDown = () => setClicking(true);
    const handleUp = () => setClicking(false);

    window.addEventListener('mousemove', handleMove, { passive: true });
    document.addEventListener('mouseenter', handleEnter);
    document.addEventListener('mouseleave', handleLeave);
    window.addEventListener('mousedown', handleDown);
    window.addEventListener('mouseup', handleUp);

    return () => {
      document.documentElement.classList.remove('custom-cursor-active');
      window.removeEventListener('mousemove', handleMove);
      document.removeEventListener('mouseenter', handleEnter);
      document.removeEventListener('mouseleave', handleLeave);
      window.removeEventListener('mousedown', handleDown);
      window.removeEventListener('mouseup', handleUp);
    };
  }, [prefersReducedMotion, mouseX, mouseY, visible]);

  if (!enabled || !visible) return null;

  return (
    <div
      aria-hidden="true"
      className="pointer-events-none fixed inset-0 z-[9999] overflow-hidden"
    >
      {/* Trailing Liquid-Glass Biometric Ring */}
      <motion.div
        style={{
          x: ringX,
          y: ringY,
          translateX: '-50%',
          translateY: '-50%',
        }}
        animate={{
          width: clicking ? 22 : hoveringInteractive ? 44 : 30,
          height: clicking ? 22 : hoveringInteractive ? 44 : 30,
          borderRadius: hoveringInteractive ? 14 : 999,
          borderColor: hoveringInteractive
            ? 'rgba(101, 230, 160, 0.9)'
            : 'rgba(85, 223, 255, 0.75)',
          backgroundColor: hoveringInteractive
            ? 'rgba(101, 230, 160, 0.12)'
            : 'rgba(56, 182, 255, 0.08)',
        }}
        transition={{ duration: 0.18, ease: 'easeOut' }}
        className="fixed top-0 left-0 border-[1.5px] backdrop-blur-[2px] shadow-[0_0_18px_rgba(85,223,255,0.28)]"
      />

      {/* Precision Center Dot */}
      <motion.div
        style={{
          x: mouseX,
          y: mouseY,
          translateX: '-50%',
          translateY: '-50%',
        }}
        animate={{
          scale: clicking ? 0.65 : hoveringInteractive ? 1.25 : 1,
          backgroundColor: hoveringInteractive ? '#65E6A0' : '#007AFF',
        }}
        transition={{ duration: 0.12 }}
        className="fixed top-0 left-0 w-2 h-2 rounded-full ring-2 ring-white/80 shadow-[0_0_10px_rgba(0,122,255,0.75)]"
      />
    </div>
  );
}
