import { motion } from 'framer-motion';
import { ArrowUpRight, Download, Moon, Sun } from 'lucide-react';

const GITHUB_URL = 'https://github.com/Suman-11-web/Lookin';
const DIRECT_DMG_URL =
  'https://github.com/Suman-11-web/Lookin/releases/download/v1.2.5/Lookin-1.2.5.dmg';

interface FloatingNavProps {
  theme: 'light' | 'dark';
  onToggleTheme: () => void;
}

export default function FloatingNav({ theme, onToggleTheme }: FloatingNavProps) {
  const isDark = theme === 'dark';

  return (
    <>
      {/* Minimal Subtle Top Bar (Unobtrusive — lets the light-blue hero breathe) */}
      <header className="fixed top-0 inset-x-0 z-40 pointer-events-none">
        <div className="max-w-6xl mx-auto px-6 h-16 flex items-center justify-between">
          <a
            href="#overview"
            className="pointer-events-auto inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-white/15 dark:bg-black/30 backdrop-blur-xl border border-white/25 dark:border-white/10 text-white text-[13px] font-semibold tracking-[0.04em] shadow-sm hover:bg-white/25 transition-colors"
          >
            <img src="./logo.png" alt="LOOKIN" className="w-5 h-5 rounded-[5px]" />
            <span>LOOKIN</span>
          </a>

          <div className="pointer-events-auto flex items-center gap-2">
            <a
              href={GITHUB_URL}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-1 px-3.5 py-1.5 rounded-full bg-white/15 dark:bg-black/30 backdrop-blur-xl border border-white/25 dark:border-white/10 text-white text-[12.5px] font-medium hover:bg-white/25 transition-colors"
            >
              GitHub
              <ArrowUpRight className="w-3.5 h-3.5 opacity-80" />
            </a>
          </div>
        </div>
      </header>

      {/* Signature Floating Bottom Liquid-Glass Dock Navigation */}
      <motion.nav
        aria-label="Floating Dock Navigation"
        initial={{ opacity: 0, y: 24 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.7, delay: 0.25, ease: [0.22, 1, 0.36, 1] }}
        className="fixed bottom-5 inset-x-0 z-50 flex justify-center px-4 pointer-events-none"
      >
        <div className="pointer-events-auto flex items-center gap-2 sm:gap-2.5 max-w-full">
          {/* Brand Pill */}
          <a
            href="#overview"
            className={`hidden sm:inline-flex items-center gap-2.5 px-4 py-2.5 rounded-full transition-transform duration-200 hover:scale-[1.03] ${
              isDark ? 'floating-dock-dark text-[#F5F5F7]' : 'floating-dock-light text-[#1D1D1F]'
            }`}
          >
            <img src="./logo.png" alt="LOOKIN Logo" className="w-6 h-6 rounded-[6px]" />
            <span className="text-[14px] font-semibold tracking-[-0.01em]">Lookin</span>
          </a>

          {/* Main Navigation + Theme + Download Pill */}
          <div
            className={`flex items-center gap-1 sm:gap-1.5 p-1.5 rounded-full ${
              isDark ? 'floating-dock-dark' : 'floating-dock-light'
            }`}
          >
            {[
              { label: 'Features', href: '#features' },
              { label: 'Security', href: '#security' },
              { label: 'FAQ', href: '#faq' },
            ].map((item) => (
              <a
                key={item.label}
                href={item.href}
                className={`px-3 sm:px-3.5 py-2 rounded-full text-[12.5px] sm:text-[13px] font-medium transition-colors ${
                  isDark
                    ? 'text-[#D1D1D6] hover:text-white hover:bg-white/[0.08]'
                    : 'text-[#3A3A3C] hover:text-[#000000] hover:bg-black/[0.05]'
                }`}
              >
                {item.label}
              </a>
            ))}

            {/* Light / Dark Mode Switcher */}
            <button
              type="button"
              onClick={onToggleTheme}
              aria-label={isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode'}
              title={isDark ? 'Switch to Light Mode' : 'Switch to Dark Mode'}
              className={`p-2 rounded-full transition-colors ${
                isDark
                  ? 'text-[#55DFFF] hover:bg-white/[0.1]'
                  : 'text-[#007AFF] hover:bg-black/[0.06]'
              }`}
            >
              {isDark ? <Sun className="w-4 h-4" /> : <Moon className="w-4 h-4" />}
            </button>

            {/* Primary Direct DMG Download CTA */}
            <a
              href={DIRECT_DMG_URL}
              className={`inline-flex items-center gap-1.5 px-4 sm:px-5 py-2 rounded-full text-[12.5px] sm:text-[13px] font-semibold transition-all duration-200 hover:scale-[1.02] ${
                isDark
                  ? 'bg-[#F5F5F7] text-[#080A0B] hover:bg-white shadow-[0_0_20px_rgba(85,223,255,0.25)]'
                  : 'bg-[#1D1D1F] text-white hover:bg-black shadow-[0_4px_14px_rgba(0,0,0,0.22)]'
              }`}
            >
              <Download className="w-3.5 h-3.5" />
              <span>Download</span>
            </a>
          </div>
        </div>
      </motion.nav>
    </>
  );
}
