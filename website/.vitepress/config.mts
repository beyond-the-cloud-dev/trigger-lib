import { defineConfig } from 'vitepress';
import llmstxt from 'vitepress-plugin-llms';
import { addOverviewLeaves, nav, sidebar } from './apex-api.mjs';
import { check, formatReport } from './scripts/check-docs.mjs';
import { generate } from './scripts/generate.mjs';
import {
  ARCHIVED_VERSIONS,
  LATEST_VERSION,
  VERSION_PAGES,
  VERSION_SIDEBARS
} from './versions.mjs';

// https://vitepress.dev/reference/site-config

const siteUrl = 'https://trigger.beyondthecloud.dev';
const siteTitle = 'Trigger Lib';
const siteDescription =
  'Open-source Apex trigger framework for Salesforce. One small class per concern in each trigger context, with record filtering, declared parent and related queries, a unit of work, bypasses and recursion control. Free, MIT licensed, part of Apex Fluently by Beyond The Cloud.';

const isArchived = (filePath: string) => filePath.startsWith('versions/');

generate();

export default defineConfig({
  lang: 'en-US',
  title: siteTitle,
  description: siteDescription,
  cleanUrls: true,
  srcExclude: ['**/_parts/**'],
  // Serve website/versions/<version>/** at /<version>/**
  rewrites: { 'versions/:version/:rest*': ':version/:rest*' },
  markdown: {
    languageAlias: { cls: 'apex', trigger: 'apex' }
  },
  head: [
    ['link', { rel: 'icon', href: '/favicon.ico' }],
    // Bing Webmaster Tools site verification
    [
      'meta',
      { name: 'msvalidate.01', content: 'E86DF40B08FDAC5301E67AD10EFB3E28' }
    ],
    ['meta', { name: 'author', content: 'Beyond The Cloud' }],
    ['meta', { property: 'og:type', content: 'website' }],
    ['meta', { property: 'og:site_name', content: siteTitle }],
    ['meta', { property: 'og:image', content: `${siteUrl}/og-image.png` }],
    ['meta', { name: 'twitter:card', content: 'summary_large_image' }],
    ['meta', { name: 'twitter:image', content: `${siteUrl}/og-image.png` }],
    [
      'script',
      { type: 'application/ld+json' },
      JSON.stringify({
        '@context': 'https://schema.org',
        '@type': 'SoftwareApplication',
        name: siteTitle,
        description: siteDescription,
        url: siteUrl,
        applicationCategory: 'DeveloperApplication',
        operatingSystem: 'Salesforce',
        license: 'https://opensource.org/licenses/MIT',
        codeRepository: 'https://github.com/beyond-the-cloud-dev/trigger-lib',
        isPartOf: {
          '@type': 'SoftwareApplication',
          name: 'Apex Fluently',
          url: 'https://apexfluently.beyondthecloud.dev'
        },
        offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD' },
        author: {
          '@type': 'Organization',
          name: 'Beyond The Cloud',
          url: 'https://beyondthecloud.dev',
          sameAs: [
            'https://github.com/beyond-the-cloud-dev',
            'https://www.linkedin.com/company/beyondtheclouddev'
          ]
        }
      })
    ],
    // Google Analytics (G-BEZCLFE9W9)
    [
      'script',
      {
        async: '',
        src: 'https://www.googletagmanager.com/gtag/js?id=G-BEZCLFE9W9'
      }
    ],
    [
      'script',
      {},
      `window.dataLayer = window.dataLayer || [];
      function gtag(){dataLayer.push(arguments);}
      gtag('js', new Date());
      gtag('config', 'G-BEZCLFE9W9');`
    ]
  ],
  sitemap: {
    hostname: siteUrl,
    // Archived versions carry noindex, so they stay out of the sitemap too
    transformItems: items =>
      items.filter(
        item =>
          !ARCHIVED_VERSIONS.some(version => item.url.startsWith(`${version}/`))
      )
  },
  vite: {
    plugins: [
      llmstxt({
        domain: siteUrl,
        ignoreFiles: ['versions/**/*'],
        sidebar: () => addOverviewLeaves(sidebar)
      })
    ]
  },
  buildEnd(siteConfig) {
    const result = check({
      websiteDir: siteConfig.srcDir,
      sidebar: siteConfig.site.themeConfig.sidebar['/'],
      nav
    });
    if (result.errors.length === 0) {
      console.log('check-docs: passed');
      return;
    }
    console.error(formatReport(result));
    if (process.env.CHECK_DOCS === 'warn') return;
    throw new Error(
      `check-docs found ${result.errors.length} problem(s), listed above; run node website/.vitepress/scripts/check-docs.mjs to reproduce`
    );
  },
  transformPageData(pageData) {
    const canonicalUrl = `${siteUrl}/${pageData.relativePath}`
      .replace(/index\.md$/, '')
      .replace(/\.md$/, '')
      .replace(/\/$/, '');
    pageData.frontmatter.head ??= [];
    pageData.frontmatter.head.push(
      ['link', { rel: 'canonical', href: canonicalUrl || siteUrl }],
      ['meta', { property: 'og:url', content: canonicalUrl || siteUrl }]
    );
    // Markdown twin built by vitepress-plugin-llms (llms.txt for the home page; none for archived versions),
    // served by middleware.js on Accept: text/markdown
    const markdownPath =
      pageData.relativePath === 'index.md'
        ? 'llms.txt'
        : pageData.relativePath.replace(/\/index\.md$/, '.md');
    if (!isArchived(pageData.filePath)) {
      pageData.frontmatter.head.push([
        'link',
        {
          rel: 'alternate',
          type: 'text/markdown',
          href: `${siteUrl}/${markdownPath}`
        }
      ]);
    }
    const pageTitle = pageData.frontmatter.title || pageData.title;
    pageData.frontmatter.head.push(
      [
        'meta',
        {
          property: 'og:title',
          content:
            pageTitle && pageTitle !== siteTitle
              ? `${pageTitle} | ${siteTitle}`
              : siteTitle
        }
      ],
      [
        'meta',
        {
          property: 'og:description',
          content:
            pageData.frontmatter.description ||
            pageData.description ||
            siteDescription
        }
      ]
    );
    // Keep archived versions out of search engines; they stay reachable via the version switcher
    if (isArchived(pageData.filePath)) {
      pageData.frontmatter.head.push([
        'meta',
        { name: 'robots', content: 'noindex, follow' }
      ]);
    }
  },
  themeConfig: {
    logo: '/logo.png',
    outline: [2, 3],
    search: {
      provider: 'local',
      options: {
        // Archived versions stay out of the index, so results never mix versions
        _render(src, env, md) {
          if (isArchived(env.relativePath)) return '';
          const html = md.render(src, env);
          return env.frontmatter?.search === false ? '' : html;
        },
        miniSearch: {
          options: {
            tokenize: (text: string) =>
              text
                .split(/[^A-Za-z0-9_]+/)
                .filter(Boolean)
                .flatMap(word => {
                  const parts = word.split(/(?<=[a-z0-9])(?=[A-Z])/);
                  return parts.length > 1 ? [word, ...parts] : [word];
                })
          }
        }
      }
    },
    // https://vitepress.dev/reference/default-theme-config
    nav: [
      ...nav.map(item => ({
        component: 'VersionedNavLink',
        props: { ...item, versions: ARCHIVED_VERSIONS }
      })),
      {
        component: 'VersionSwitcher',
        props: {
          latest: LATEST_VERSION,
          versions: ARCHIVED_VERSIONS,
          pages: VERSION_PAGES
        }
      }
    ],
    sidebar: { ...VERSION_SIDEBARS, '/': sidebar },
    footer: false,
    socialLinks: [
      {
        icon: 'github',
        link: 'https://github.com/beyond-the-cloud-dev/trigger-lib'
      },
      {
        icon: 'linkedin',
        link: 'https://www.linkedin.com/company/beyondtheclouddev'
      }
    ]
  }
});
