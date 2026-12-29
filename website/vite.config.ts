import { defineConfig, loadEnv, type Plugin } from 'vite';
import react from '@vitejs/plugin-react';

const DEFAULT_APP_VERSION = '1.2.5';
const DEFAULT_SITE_URL = 'https://lookinofficial.vercel.app';
const GITHUB_REPO = 'https://github.com/Suman-11-web/Lookin';
const DEFAULT_DOWNLOAD_URL =
  'https://github.com/Suman-11-web/Lookin/releases/download/v1.2.5/Lookin-1.2.5.dmg';

const SCHEMA_ORG = ['https:/', 'schema.org'].join('/');
const SITEMAP_NS = ['http:/', 'www.sitemaps.org', 'schemas', 'sitemap', '0.9'].join('/');

function resolveSiteUrl(env: Record<string, string>): string {
  const explicit = env.VITE_SITE_URL?.trim();
  if (explicit) return explicit.replace(/\/+$/, '');
  const vercelProd = process.env.VERCEL_PROJECT_PRODUCTION_URL?.trim();
  if (vercelProd) return `https://${vercelProd.replace(/^https?:\/\//, '').replace(/\/+$/, '')}`;
  const vercelPreview = process.env.VERCEL_URL?.trim();
  if (vercelPreview) return `https://${vercelPreview.replace(/^https?:\/\//, '').replace(/\/+$/, '')}`;
  return DEFAULT_SITE_URL;
}

function lookinSeoPlugin(env: Record<string, string>): Plugin {
  const siteUrl = resolveSiteUrl(env);
  const downloadUrl = env.VITE_DOWNLOAD_URL?.trim() || DEFAULT_DOWNLOAD_URL;
  const versionFromUrl = downloadUrl.match(/v?(\d+\.\d+\.\d+(?:-[\w.]+)?)/i)?.[1];
  const appVersion = env.VITE_APP_VERSION?.trim() || versionFromUrl || DEFAULT_APP_VERSION;
  const verificationToken = env.VITE_GOOGLE_SITE_VERIFICATION?.trim() || '';
  const buildDate = new Date().toISOString().split('T')[0];

  const abs = (path: string) => (siteUrl ? `${siteUrl}${path}` : path);
  const licenseUrl = [GITHUB_REPO, 'blob', 'main', 'LICENSE'].join('/');

  const jsonLd = {
    '@context': SCHEMA_ORG,
    '@graph': [
      {
        '@type': 'WebSite',
        '@id': abs('/#website'),
        url: abs('/'),
        name: 'LOOKIN',
        alternateName: 'Lookin macOS Face Unlock',
        description: 'Native, on-device Face Unlock for macOS built in Swift 6 by SUMAN M.',
        inLanguage: 'en-US',
        publisher: { '@id': abs('/#author') },
      },
      {
        '@type': 'Person',
        '@id': abs('/#author'),
        name: 'SUMAN M',
        url: GITHUB_REPO,
      },
      {
        '@type': 'SoftwareApplication',
        '@id': abs('/#software'),
        name: 'LOOKIN',
        headline: 'Native, On-Device Face Unlock for macOS',
        description:
          'Free, open-source native Swift 6 Face Unlock application for macOS featuring a hardware-matched Dynamic Island HUD, Strict Biometric v2.1 multi-channel recognition, anti-spoof liveness checks, and AES-256-GCM macOS Keychain encryption.',
        url: abs('/'),
        downloadUrl,
        installUrl: downloadUrl,
        softwareVersion: appVersion,
        dateModified: buildDate,
        applicationCategory: 'UtilitiesApplication',
        applicationSubCategory: 'Biometric Authentication',
        operatingSystem: 'macOS 14.0 Sonoma or later',
        processorRequirements: 'Apple Silicon (arm64) or Intel (x86_64)',
        softwareRequirements: 'macOS 14.0+, Built-in or USB Webcam',
        image: abs('/og-image.png'),
        screenshot: abs('/og-image.png'),
        isAccessibleForFree: true,
        license: licenseUrl,
        codeRepository: GITHUB_REPO,
        programmingLanguage: ['Swift 6', 'SwiftUI'],
        author: { '@id': abs('/#author') },
        offers: {
          '@type': 'Offer',
          price: '0',
          priceCurrency: 'USD',
          availability: `${SCHEMA_ORG}/InStock`,
        },
        featureList: [
          '100% On-Device Biometric Processing with Zero Cloud Calls',
          'Hardware-Matched Dynamic Island Notch HUD',
          'Strict Biometric v2.1 Fusion with Apple Vision & Accelerate vDSP',
          'Multi-Cue Anti-Spoof Liveness & Five-Gate Authentication Pipeline',
          'AES-256-GCM Encrypted Vault & macOS Keychain Integration',
          'Multi-Identity Profiles & Trusted Places Wi-Fi Policy',
          'Universal Binary for Apple Silicon (arm64) and Intel (x86_64)',
        ],
      },
      {
        '@type': 'FAQPage',
        '@id': abs('/#faq'),
        mainEntity: [
          {
            '@type': 'Question',
            name: 'Does LOOKIN send my face data or password anywhere?',
            acceptedAnswer: {
              '@type': 'Answer',
              text: 'No. LOOKIN has zero cloud endpoints, zero analytics, and zero telemetry. Vision processing, liveness checks, and AES-256-GCM encryption execute 100% locally on your Mac.',
            },
          },
          {
            '@type': 'Question',
            name: 'Does LOOKIN work on both Apple Silicon and Intel Macs?',
            acceptedAnswer: {
              '@type': 'Answer',
              text: `Yes. Lookin v${appVersion} ships as a macOS Universal Binary supporting both Apple Silicon (arm64) and Intel (x86_64) Macs running macOS 14.0 Sonoma or later.`,
            },
          },
          {
            '@type': 'Question',
            name: 'What if my Mac does not have a notch?',
            acceptedAnswer: {
              '@type': 'Answer',
              text: 'On notchless MacBooks and external monitors, LOOKIN automatically adapts its Dynamic Island HUD into a centered floating pill at the top of the display.',
            },
          },
          {
            '@type': 'Question',
            name: 'Can I enroll multiple appearances or people?',
            acceptedAnswer: {
              '@type': 'Answer',
              text: 'Yes. Open Identities -> Add Face to enroll multiple profiles—such as with glasses, different lighting, or trusted family members—and toggle any profile on or off independently.',
            },
          },
          {
            '@type': 'Question',
            name: 'Why does first launch require clearing Gatekeeper?',
            acceptedAnswer: {
              '@type': 'Answer',
              text: 'LOOKIN is a free, open-source project signed with an ad-hoc signature rather than a paid notarized certificate. Running xattr -cr /Applications/Lookin.app clears macOS quarantine once.',
            },
          },
        ],
      },
      {
        '@type': 'BreadcrumbList',
        '@id': abs('/#breadcrumb'),
        itemListElement: [
          { '@type': 'ListItem', position: 1, name: 'LOOKIN Home', item: abs('/') },
          { '@type': 'ListItem', position: 2, name: 'Features', item: abs('/#features') },
          { '@type': 'ListItem', position: 3, name: 'Security', item: abs('/#security') },
          { '@type': 'ListItem', position: 4, name: 'Download', item: abs('/#download') },
        ],
      },
    ],
  };

  return {
    name: 'lookin-seo-injector',
    transformIndexHtml(html) {
      const injectedTags = [
        siteUrl ? `<link rel="canonical" href="${siteUrl}/" />` : '',
        verificationToken
          ? `<meta name="google-site-verification" content="${verificationToken.replace(/"/g, '&quot;')}" />`
          : '',
        siteUrl ? `<meta property="og:url" content="${siteUrl}/" />` : '',
        `<meta property="og:image" content="${abs('/og-image.png')}" />`,
        siteUrl ? `<meta property="og:image:secure_url" content="${abs('/og-image.png')}" />` : '',
        `<meta name="twitter:image" content="${abs('/og-image.png')}" />`,
        `<script type="application/ld+json">${JSON.stringify(jsonLd)}</script>`,
      ]
        .filter(Boolean)
        .join('\n    ');

      return html.replace('<!-- __LOOKIN_SEO_DYNAMIC__ -->', injectedTags);
    },
    generateBundle() {
      const robotsLines = ['User-agent: *', 'Allow: /'];
      if (siteUrl) {
        robotsLines.push('', `Sitemap: ${siteUrl}/sitemap.xml`);
      }
      robotsLines.push('');

      this.emitFile({
        type: 'asset',
        fileName: 'robots.txt',
        source: robotsLines.join('\n'),
      });

      const locUrl = siteUrl ? `${siteUrl}/` : '/';
      const sitemapXml = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        `<urlset xmlns="${SITEMAP_NS}">`,
        '  <url>',
        `    <loc>${locUrl}</loc>`,
        `    <lastmod>${buildDate}</lastmod>`,
        '    <changefreq>weekly</changefreq>',
        '    <priority>1.0</priority>',
        '  </url>',
        '</urlset>',
        '',
      ].join('\n');

      this.emitFile({
        type: 'asset',
        fileName: 'sitemap.xml',
        source: sitemapXml,
      });
    },
  };
}

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '');
  return {
    plugins: [react(), lookinSeoPlugin(env)],
    base: '/',
    build: {
      outDir: 'dist',
      sourcemap: false,
      minify: 'esbuild',
    },
  };
});
