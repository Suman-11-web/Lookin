const DEFAULT_APP_VERSION = '1.2.5';
const DEFAULT_SITE_URL = 'https://lookinofficial.vercel.app';
const DEFAULT_GITHUB_REPO = 'https://github.com/Suman-11-web/Lookin';
const DEFAULT_DOWNLOAD_URL =
  'https://github.com/Suman-11-web/Lookin/releases/download/v1.2.5/Lookin-1.2.5.dmg';

const rawDownloadUrl = import.meta.env.VITE_DOWNLOAD_URL?.trim();
const rawAppVersion = import.meta.env.VITE_APP_VERSION?.trim();
const rawSiteUrl = import.meta.env.VITE_SITE_URL?.trim();

function extractFilenameFromUrl(url: string, fallbackVersion: string): string {
  try {
    const pathname = new URL(url).pathname;
    const lastSegment = pathname.split('/').filter(Boolean).pop();
    if (lastSegment && lastSegment.endsWith('.dmg')) {
      return decodeURIComponent(lastSegment);
    }
  } catch {
    // Fallback to standard Lookin naming convention
  }
  return `Lookin-${fallbackVersion}.dmg`;
}

function extractVersionFromUrl(url: string): string | null {
  const match = url.match(/v?(\d+\.\d+\.\d+(?:-[\w.]+)?)/i);
  return match ? match[1] : null;
}

export const DOWNLOAD_URL = rawDownloadUrl || DEFAULT_DOWNLOAD_URL;
export const APP_VERSION =
  rawAppVersion || extractVersionFromUrl(DOWNLOAD_URL) || DEFAULT_APP_VERSION;
export const DMG_FILENAME = extractFilenameFromUrl(DOWNLOAD_URL, APP_VERSION);
export const SITE_URL = (rawSiteUrl || DEFAULT_SITE_URL).replace(/\/+$/, '');

export const GITHUB_REPO = DEFAULT_GITHUB_REPO;
export const GITHUB_RELEASES = [GITHUB_REPO, 'releases'].join('/');
export const GITHUB_DOCS = `${GITHUB_REPO}#readme`;
export const GITHUB_LICENSE = [GITHUB_REPO, 'blob', 'main', 'LICENSE'].join('/');
