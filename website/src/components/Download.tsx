import { useState } from 'react';
import { motion } from 'framer-motion';
import { ArrowUpRight, Check, Copy, Cpu, Download as DownloadIcon, Terminal } from 'lucide-react';

const GITHUB_REPO = 'https://github.com/Suman-11-web/Lookin';
const DIRECT_DMG_URL =
  'https://github.com/Suman-11-web/Lookin/releases/download/v1.2.5/Lookin-1.2.5.dmg';
const GATEKEEPER_CMD = 'xattr -cr /Applications/Lookin.app && open /Applications/Lookin.app';

export default function Download() {
  const [copied, setCopied] = useState(false);

  const handleCopy = async () => {
    try {
      await navigator.clipboard.writeText(GATEKEEPER_CMD);
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    } catch {
      setCopied(false);
    }
  };

  return (
    <section
      id="download"
      className="relative py-24 sm:py-32 px-6 bg-[#F5F5F7] dark:bg-[#111411] border-t border-black/[0.06] dark:border-white/[0.06] overflow-hidden transition-colors duration-300"
    >
      <div className="relative z-10 max-w-4xl mx-auto text-center">
        <motion.div
          initial={{ opacity: 0, y: 24 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.35 }}
          transition={{ duration: 0.75, ease: [0.22, 1, 0.36, 1] }}
        >
          <img
            src="./logo.png"
            alt="LOOKIN App Icon"
            className="w-20 h-20 mx-auto mb-7 rounded-[20px] shadow-[0_16px_42px_rgba(0,122,255,0.28)]"
          />

          <h2 className="text-4xl sm:text-6xl font-semibold tracking-[-0.035em] text-[#1D1D1F] dark:text-[#F5F5F7]">
            Meet your new way to unlock.
          </h2>
          <p className="mt-5 max-w-xl mx-auto text-[17px] leading-relaxed text-[#6E6E73] dark:text-[#86868B]">
            Download <strong className="text-[#1D1D1F] dark:text-[#F5F5F7]">Lookin v1.2.5</strong>{' '}
            directly as a Universal macOS DMG—free and open source under the MIT License.
          </p>

          {/* Direct DMG Download Buttons */}
          <div className="mt-10 flex flex-col sm:flex-row items-center justify-center gap-3.5">
            <a
              href={DIRECT_DMG_URL}
              className="inline-flex items-center justify-center gap-2.5 px-6 py-3.5 rounded-full text-[14.5px] font-semibold bg-[#007AFF] text-white hover:bg-[#0066D6] dark:bg-[#F5F5F7] dark:text-[#080A0B] dark:hover:bg-white transition-all duration-300 hover:scale-[1.02] shadow-[0_10px_28px_rgba(0,122,255,0.28)] w-full sm:w-auto"
            >
              <DownloadIcon className="w-4 h-4" />
              Download for Apple Silicon
            </a>

            <a
              href={DIRECT_DMG_URL}
              className="inline-flex items-center justify-center gap-2.5 px-6 py-3.5 rounded-full text-[14.5px] font-medium bg-white dark:bg-[#191E1B] text-[#1D1D1F] dark:text-[#F5F5F7] border border-black/[0.1] dark:border-white/[0.12] hover:border-[#007AFF]/50 dark:hover:border-[#65E6A0]/45 transition-all duration-300 w-full sm:w-auto"
            >
              <Cpu className="w-4 h-4 text-[#007AFF] dark:text-[#55DFFF]" />
              Download for Intel Mac
            </a>

            <a
              href={GITHUB_REPO}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center justify-center gap-2 px-6 py-3.5 rounded-full text-[14.5px] font-medium text-[#6E6E73] dark:text-[#86868B] hover:text-[#1D1D1F] dark:hover:text-[#F5F5F7] border border-black/[0.08] dark:border-white/[0.08] transition-all duration-300 w-full sm:w-auto"
            >
              View Source on GitHub
              <ArrowUpRight className="w-4 h-4" />
            </a>
          </div>

          {/* Compatibility Info from Project README */}
          <div className="mt-10 rounded-3xl bg-white dark:bg-[#191E1B]/85 border border-black/[0.07] dark:border-white/[0.08] p-6 text-left max-w-2xl mx-auto space-y-4 shadow-sm dark:shadow-none">
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 text-[12.5px]">
              <div className="rounded-xl bg-[#F5F5F7] dark:bg-[#080A0B]/70 border border-black/[0.05] dark:border-white/[0.06] px-4 py-3">
                <p className="text-[#6E6E73] dark:text-[#86868B]">Compatibility</p>
                <p className="font-semibold text-[#1D1D1F] dark:text-[#F5F5F7] mt-0.5">
                  macOS 14.0 Sonoma+
                </p>
              </div>
              <div className="rounded-xl bg-[#F5F5F7] dark:bg-[#080A0B]/70 border border-black/[0.05] dark:border-white/[0.06] px-4 py-3">
                <p className="text-[#6E6E73] dark:text-[#86868B]">Architecture</p>
                <p className="font-semibold text-[#1D1D1F] dark:text-[#F5F5F7] mt-0.5">
                  Universal (arm64 + x86_64)
                </p>
              </div>
              <div className="rounded-xl bg-[#F5F5F7] dark:bg-[#080A0B]/70 border border-black/[0.05] dark:border-white/[0.06] px-4 py-3">
                <p className="text-[#6E6E73] dark:text-[#86868B]">Release</p>
                <p className="font-semibold text-[#1D1D1F] dark:text-[#F5F5F7] mt-0.5">
                  v1.2.5 · Lookin-1.2.5.dmg
                </p>
              </div>
            </div>

            <div className="rounded-xl bg-[#1D1D1F] dark:bg-[#080A0B] border border-black/10 dark:border-white/[0.08] px-4 py-3 flex items-center justify-between gap-3">
              <div className="flex items-center gap-2.5 min-w-0">
                <Terminal className="w-4 h-4 text-[#65E6A0] shrink-0" />
                <code className="text-[12px] font-mono text-[#F5F5F7]/90 truncate">
                  {GATEKEEPER_CMD}
                </code>
              </div>
              <button
                type="button"
                onClick={handleCopy}
                className="shrink-0 inline-flex items-center gap-1.5 px-3 py-1 rounded-lg text-[11.5px] font-medium bg-white/10 text-[#F5F5F7] border border-white/15 hover:bg-white/15 transition-colors"
              >
                {copied ? (
                  <>
                    <Check className="w-3.5 h-3.5 text-[#65E6A0]" />
                    Copied
                  </>
                ) : (
                  <>
                    <Copy className="w-3.5 h-3.5 text-[#AEAEB2]" />
                    Copy
                  </>
                )}
              </button>
            </div>
            <p className="text-[11.5px] text-[#6E6E73] dark:text-[#86868B]">
              First-launch Gatekeeper command for ad-hoc signed open-source builds after dragging
              Lookin.app into /Applications.
            </p>
          </div>
        </motion.div>
      </div>
    </section>
  );
}
