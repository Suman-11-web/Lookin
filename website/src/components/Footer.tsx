const GITHUB_REPO = 'https://github.com/Suman-11-web/Lookin';
const GITHUB_RELEASES = [GITHUB_REPO, 'releases'].join('/');
const GITHUB_DOCS = `${GITHUB_REPO}#readme`;
const GITHUB_LICENSE = [GITHUB_REPO, 'blob', 'main', 'LICENSE'].join('/');

export default function Footer() {
  return (
    <footer className="bg-[#080A0B] border-t border-white/[0.08] py-14 px-6">
      <div className="max-w-6xl mx-auto">
        <div className="flex flex-col md:flex-row items-start md:items-center justify-between gap-8 pb-10 border-b border-white/[0.07]">
          <div className="space-y-2.5">
            <a href="#overview" className="inline-flex items-center gap-2.5">
              <img src="./logo.png" alt="LOOKIN Logo" className="w-7 h-7 rounded-[7px]" />
              <span className="text-[15px] font-semibold tracking-[0.06em] text-[#F5F5F7]">
                LOOKIN
              </span>
            </a>
            <p className="text-[13.5px] text-[#86868B]">
              Designed for macOS. Built with Swift.
            </p>
          </div>

          <nav
            aria-label="Footer Links"
            className="flex flex-wrap items-center gap-6 text-[13px] font-medium text-[#86868B]"
          >
            <a
              href={GITHUB_REPO}
              target="_blank"
              rel="noopener noreferrer"
              className="hover:text-[#F5F5F7] transition-colors"
            >
              GitHub
            </a>
            <a
              href={GITHUB_DOCS}
              target="_blank"
              rel="noopener noreferrer"
              className="hover:text-[#F5F5F7] transition-colors"
            >
              Documentation
            </a>
            <a
              href={GITHUB_RELEASES}
              target="_blank"
              rel="noopener noreferrer"
              className="hover:text-[#F5F5F7] transition-colors"
            >
              Releases
            </a>
            <a
              href={GITHUB_LICENSE}
              target="_blank"
              rel="noopener noreferrer"
              className="hover:text-[#F5F5F7] transition-colors"
            >
              MIT License
            </a>
          </nav>
        </div>

        <div className="pt-8 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3 text-[12px] text-[#86868B]">
          <p>© 2026 SUMAN M</p>
          <p>LOOKIN is an independent open-source project and is not affiliated with Apple Inc.</p>
        </div>
      </div>
    </footer>
  );
}
