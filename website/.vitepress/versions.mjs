import { existsSync, readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

export const LATEST_VERSION = '1.3.0';

export const VERSION_PATTERN = /^\d+\.\d+\.\d+$/;
export const WEBSITE_DIR = fileURLToPath(new URL('../', import.meta.url));
export const VERSIONS_DIR = join(WEBSITE_DIR, 'versions');
export const SIDEBAR_FILE = 'sidebar.json';

export const SKIPPED_DIRECTORIES = new Set([
  '.vitepress',
  '_parts',
  'node_modules',
  'public',
  'versions'
]);

function newestFirst(left, right) {
  const a = left.split('.').map(Number);
  const b = right.split('.').map(Number);
  for (let index = 0; index < 3; index++) {
    if (a[index] !== b[index]) return b[index] - a[index];
  }
  return 0;
}

function listArchivedVersions() {
  if (!existsSync(VERSIONS_DIR)) return [];

  const versions = readdirSync(VERSIONS_DIR).filter(name =>
    statSync(join(VERSIONS_DIR, name)).isDirectory()
  );
  for (const version of versions) {
    if (!VERSION_PATTERN.test(version)) {
      throw new Error(
        `versions: website/versions/${version} is not named like a version (1.1.0)`
      );
    }
    if (version === LATEST_VERSION) {
      throw new Error(
        `versions: website/versions/${version} archives the latest version, which the root of the site serves; delete the folder or raise LATEST_VERSION`
      );
    }
    if (!existsSync(join(VERSIONS_DIR, version, SIDEBAR_FILE))) {
      throw new Error(
        `versions: website/versions/${version} has no ${SIDEBAR_FILE}; archive it again with npm run docs:archive`
      );
    }
  }
  return versions.sort(newestFirst);
}

function pageRoutes(directory, prefix) {
  const routes = [];
  const visit = current => {
    for (const name of readdirSync(current)) {
      const full = join(current, name);
      if (statSync(full).isDirectory()) {
        if (!SKIPPED_DIRECTORIES.has(name)) visit(full);
      } else if (name.endsWith('.md')) {
        const page = relative(directory, full).split(sep).join('/');
        routes.push(
          `${prefix}${page.replace(/(^|\/)index\.md$/, '$1').replace(/\.md$/, '')}`
        );
      }
    }
  };
  visit(directory);
  return routes.sort();
}

export const ARCHIVED_VERSIONS = listArchivedVersions();

export const VERSION_SIDEBARS = Object.fromEntries(
  ARCHIVED_VERSIONS.map(version => [
    `/${version}/`,
    JSON.parse(readFileSync(join(VERSIONS_DIR, version, SIDEBAR_FILE), 'utf8'))
  ])
);

export const VERSION_PAGES = {
  [LATEST_VERSION]: pageRoutes(WEBSITE_DIR, '/'),
  ...Object.fromEntries(
    ARCHIVED_VERSIONS.map(version => [
      version,
      pageRoutes(join(VERSIONS_DIR, version), `/${version}/`)
    ])
  )
};
