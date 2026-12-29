import { ArrowUpRight, Download } from 'lucide-react';

const GITHUB_REPO = 'https://github.com/Suman-11-web/Lookin';
const GITHUB_RELEASES = [GITHUB_REPO, 'releases'].join('/');
const GITHUB_DOCS = `${GITHUB_REPO}#readme`;
const GITHUB_LICENSE = [GITHUB_REPO, 'blob', 'main', 'LICENSE'].join('/');
const DIRECT_DMG_URL =
  'https://github.com/Suman-11-web/Lookin/releases/download/v1.2.5/Lookin-1.2.5.dmg';

interface FooterProps {
  theme: 'light' | 'dark';
}

export default function Footer({ theme }: FooterProps) {
  const isDark = theme === 'dark';

  return (
    <footer
      className={`relative pt-24 pb-32 px-6 overflow-hidden transition-colors duration-500 ${
        isDark ? 'footer-sky-dark text-[#F5F5F7]' : 'footer-sky-light text-[#0B1B2E]'
      }`}
    >
      <div className="relative z-10 max-w-6xl mx-auto">
        {/* Signature Centered Apple Sky-Blue Brand Horizon */}
        <div className="flex flex-col items-center text-center pb-16">
          <div className="inline-flex items-center gap-4 mb-5">
            <img
              src="./logo.png"
              alt="LOOKIN Logo"
              className="w-14 h-14 sm:w-16 sm:h-16 rounded-[16px] shadow-[0_14px_38px_rgba(0,40,95,0.28)]"
            />
            <span className="text-4xl sm:text-5xl font-bold tracking-[-0.03em] text-white drop-shadow-[0_4px_20px_rgba(0,45,105,0.24)]">
              Lookin
            </span>
          </div>
          <p className="text-[16px] sm:text-[18px] font-medium text-white/90 max-w-md">
            Your Mac. Your Face. Your Presence.
          </p>
          <p className="mt-1.5 text-[13.5px] text-white/75">
            Designed for macOS. Built with Swift.
          </p>

          <div className="mt-7 flex flex-wrap items-center justify-center gap-3">
            <a
              href={DIRECT_DMG_URL}
              className="inline-flex items-center gap-2 px-6 py-2.5 rounded-full text-[13.5px] font-semibold bg-[#1D1D1F] text-white hover:bg-black dark:bg-[#F5F5F7] dark:text-[#080A0B] transition-all hover:scale-[1.02] shadow-lg"
            >
              <Download className="w-3.5 h-3.5" />
              Download Lookin v1.2.5 (.dmg)
            </a>
            <a
              href={GITHUB_REPO}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-1.5 px-5 py-2.5 rounded-full text-[13.5px] font-semibold bg-white/20 backdrop-blur-xl border border-white/35 text-white hover:bg-white/30 transition-colors"
            >
              Star on GitHub
              <ArrowUpRight className="w-3.5 h-3.5" />
            </a>
          </div>
        </div>

        {/* Clean Structured Footer Columns & Legal Bar */}
        <div className="rounded-3xl bg-white/20 dark:bg-black/35 backdrop-blur-2xl border border-white/30 dark:border-white/10 p-6 sm:p-8 shadow-[0_16px_48px_rgba(0,30,75,0.14)]">
          <div className="flex flex-col md:flex-row items-start md:items-center justify-between gap-6 pb-6 border-b border-white/25 dark:border-white/10">
            <div className="flex items-center gap-2.5">
              <img src="./logo.png" alt="LOOKIN" className="w-6 h-6 rounded-[6px]" />
              <span className="text-[14px] font-semibold tracking-[0.05em] text-white">
                LOOKIN
              </span>
              <span className="text-[12px] text-white/70">· Open-Source macOS Face Unlock</span>
            </div>

            <nav
              aria-label="Footer Links"
              className="flex flex-wrap items-center gap-5 sm:gap-7 text-[13px] font-medium text-white/85"
            >
              <a
                href={GITHUB_REPO}
                target="_blank"
                rel="noopener noreferrer"
                className="hover:text-white transition-colors"
              >
                GitHub
              </a>
              <a
                href={GITHUB_DOCS}
                target="_blank"
                rel="noopener noreferrer"
                className="hover:text-white transition-colors"
              >
                Documentation
              </a>
              <a
                href={GITHUB_RELEASES}
                target="_blank"
                rel="noopener noreferrer"
                className="hover:text-white transition-colors"
              >
                Releases
              </a>
              <a
                href={GITHUB_LICENSE}
                target="_blank"
                rel="noopener noreferrer"
                className="hover:text-white transition-colors"
              >
                MIT License
              </a>
            </nav>
          </div>

          <div className="pt-5 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-2 text-[12px] text-white/80">
            <p className="font-medium">© 2026 SUMAN M</p>
            <p className="text-white/75">
              LOOKIN is an independent open-source project and is not affiliated with Apple Inc.
            </p>
          </div>
        </div>
      </div>
    </footer>
  );
}
