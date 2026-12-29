import { useState, useEffect } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { Menu, X, ArrowUpRight, Download } from 'lucide-react';

const GITHUB_URL = 'https://github.com/Suman-11-web/Lookin';

const navLinks = [
  { label: 'Overview', href: '#overview' },
  { label: 'Features', href: '#features' },
  { label: 'Security', href: '#security' },
];

export default function Navbar() {
  const [scrolled, setScrolled] = useState(false);
  const [mobileOpen, setMobileOpen] = useState(false);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 18);
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  return (
    <header
      className={`fixed top-0 inset-x-0 z-50 transition-all duration-300 ${
        scrolled
          ? 'glass-nav border-b border-white/[0.08]'
          : 'bg-transparent border-b border-transparent'
      }`}
    >
      <nav
        aria-label="Primary Navigation"
        className="max-w-6xl mx-auto px-6 h-16 flex items-center justify-between"
      >
        {/* LOOKIN Brand */}
        <a
          href="#overview"
          className="flex items-center gap-2.5 group focus:outline-none focus-visible:ring-2 focus-visible:ring-[#65E6A0] rounded-lg"
        >
          <img
            src="./logo.png"
            alt="LOOKIN Logo"
            className="w-7 h-7 rounded-[7px] transition-transform duration-300 group-hover:scale-105"
          />
          <span className="text-[15px] font-semibold tracking-[0.06em] text-[#F5F5F7]">
            LOOKIN
          </span>
        </a>

        {/* Desktop Links */}
        <div className="hidden md:flex items-center gap-8">
          {navLinks.map((item) => (
            <a
              key={item.label}
              href={item.href}
              className="text-[13px] font-medium text-[#86868B] hover:text-[#F5F5F7] transition-colors duration-200"
            >
              {item.label}
            </a>
          ))}
          <a
            href={GITHUB_URL}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-1 text-[13px] font-medium text-[#86868B] hover:text-[#F5F5F7] transition-colors duration-200"
          >
            GitHub
            <ArrowUpRight className="w-3.5 h-3.5 opacity-70" />
          </a>
        </div>

        {/* Desktop Download CTA */}
        <div className="hidden md:flex items-center">
          <a
            href="#download"
            className="inline-flex items-center gap-1.5 px-4 py-1.5 rounded-full text-[13px] font-medium bg-[#F5F5F7] text-[#080A0B] hover:bg-white transition-all duration-200 hover:shadow-[0_0_24px_rgba(101,230,160,0.28)]"
          >
            <Download className="w-3.5 h-3.5" />
            Download
          </a>
        </div>

        {/* Mobile Menu Toggle */}
        <button
          type="button"
          aria-label={mobileOpen ? 'Close navigation menu' : 'Open navigation menu'}
          aria-expanded={mobileOpen}
          onClick={() => setMobileOpen((prev) => !prev)}
          className="md:hidden p-2 rounded-lg text-[#F5F5F7] hover:bg-white/[0.06] transition-colors"
        >
          {mobileOpen ? <X className="w-5 h-5" /> : <Menu className="w-5 h-5" />}
        </button>
      </nav>

      {/* Mobile Drawer */}
      <AnimatePresence>
        {mobileOpen && (
          <motion.div
            initial={{ opacity: 0, y: -8 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -8 }}
            transition={{ duration: 0.2 }}
            className="md:hidden glass-nav border-b border-white/[0.08] px-6 py-5 space-y-4"
          >
            {navLinks.map((item) => (
              <a
                key={item.label}
                href={item.href}
                onClick={() => setMobileOpen(false)}
                className="block text-[15px] font-medium text-[#F5F5F7]/90 hover:text-[#65E6A0] transition-colors"
              >
                {item.label}
              </a>
            ))}
            <a
              href={GITHUB_URL}
              target="_blank"
              rel="noopener noreferrer"
              onClick={() => setMobileOpen(false)}
              className="flex items-center gap-1.5 text-[15px] font-medium text-[#86868B] hover:text-[#F5F5F7]"
            >
              GitHub
              <ArrowUpRight className="w-4 h-4" />
            </a>
            <a
              href="#download"
              onClick={() => setMobileOpen(false)}
              className="inline-flex items-center justify-center gap-2 w-full py-2.5 rounded-full text-[14px] font-semibold bg-[#F5F5F7] text-[#080A0B]"
            >
              <Download className="w-4 h-4" />
              Download for macOS
            </a>
          </motion.div>
        )}
      </AnimatePresence>
    </header>
  );
}
