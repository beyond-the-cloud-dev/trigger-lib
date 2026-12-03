import { execFileSync } from 'node:child_process';
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  readdirSync,
  realpathSync,
  rmSync,
  statSync,
  writeFileSync
} from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, extname, join, relative, resolve, sep } from 'node:path';
import { pathToFileURL } from 'node:url';
import {
  LATEST_VERSION,
  SIDEBAR_FILE,
  SKIPPED_DIRECTORIES,
  VERSIONS_DIR,
  VERSION_PATTERN,
  WEBSITE_DIR
} from '../versions.mjs';

const REPO_ROOT = resolve(WEBSITE_DIR, '..');
const REPOSITORY = 'beyond-the-cloud-dev/trigger-lib';

const INCLUDE_PATTERN = /<!--\s*@include:\s*(.*?)\s*-->/g;
const INCLUDE_META_PATTERN = /#[\w-]+|\{\d*,\d*\}$/;
const SNIPPET_PATTERN = /^( {0,3})<<<(.*)$/;
const SNIPPET_PATH_PATTERN =
  /^(.+?(?:(?:\.([a-z0-9]+))?))(?:(#[\w-]+))?(?: ?(?:{(\d+(?:[,-]\d+)*)? ?(\S+)? ?(\S+)?}))? ?(?:\[(.+)\])?$/;
const FENCE_OPEN_PATTERN = /^\s*(`{3,}|~{3,})/;
const FENCE_CLOSE_PATTERN = /^\s*(`{3,}|~{3,})\s*$/;
const FRONTMATTER_PATTERN = /^---\r?\n[\s\S]*?\r?\n---(?:\r?\n|$)/;
const INLINE_CODE_PATTERN = /(`+)(?:.*?[^`])?\1(?!`)/g;
const INLINE_LINK_PATTERN = /(\]\()(\/(?!\/)[^)\s]*)/g;
const REFERENCE_LINK_PATTERN = /^(\s{0,3}\[[^\]]+\]:\s*)(\/(?!\/)\S*)/;
const HTML_LINK_PATTERN = /(\s(?:href|src)=["'])(\/(?!\/)[^"']*)/g;
const FRONTMATTER_LINK_PATTERN =
  /^(\s*(?:-\s+)?link:\s*)(['"]?)(\/(?!\/)[^'"\s]*)\2(\s*)$/;
const GITHUB_FILE_PATTERN = new RegExp(
  `(https://github\\.com/${REPOSITORY}/(?:blob|tree|raw)/)main(?=/)`,
  'g'
);
const GITHUB_RAW_PATTERN = new RegExp(
  `(https://raw\\.githubusercontent\\.com/${REPOSITORY}/)main(?=/)`,
  'g'
);
const DEPLOY_BUTTON_PATTERN =
  /https:\/\/githubsfdeploy\.herokuapp\.com[^"'\s)]*/g;

const USAGE = `Usage: npm run docs:archive -- <version> <git-ref>

Freezes the docs as they are at <git-ref> into website/versions/<version>/, served at /<version>/
with the sidebar of that ref, a banner, and no place in search, llms.txt or the sitemap.
Generated parts and <<< example imports are inlined, internal links get the /<version> prefix,
and links to files on GitHub and the deploy button point at the v<version> tag.

When a release branch starts documenting the next version:
  1. raise LATEST_VERSION in website/.vitepress/versions.mjs to the next version
  2. npm run docs:archive -- <previous version> main`;

const toPosix = path => path.split(sep).join('/');

function git(...args) {
  return execFileSync('git', ['-C', REPO_ROOT, ...args], {
    encoding: 'utf8',
    stdio: ['ignore', 'pipe', 'pipe']
  }).trim();
}

function commitOf(ref) {
  try {
    return git('rev-parse', '--verify', '--quiet', `${ref}^{commit}`);
  } catch {
    return null;
  }
}

function walk(directory, skipped) {
  const files = [];
  for (const name of readdirSync(directory)) {
    const full = join(directory, name);
    if (statSync(full).isDirectory()) {
      if (!skipped.has(name)) files.push(...walk(full, skipped));
    } else {
      files.push(full);
    }
  }
  return files;
}

function checkout(ref, workDir) {
  const tarball = join(workDir, 'ref.tar');
  const tree = join(workDir, 'tree');
  mkdirSync(tree);
  git('archive', '--format=tar', '-o', tarball, ref);
  execFileSync('tar', ['-xf', tarball, '-C', tree]);
  return tree;
}

function generateParts(tree) {
  const script = join(tree, 'website', '.vitepress', 'scripts', 'generate.mjs');
  if (!existsSync(script)) return;
  execFileSync(process.execPath, [script], {
    cwd: tree,
    stdio: ['ignore', 'ignore', 'inherit']
  });
}

async function loadSidebar(tree, ref) {
  const module = await import(
    pathToFileURL(join(tree, 'website', '.vitepress', 'apex-api.mjs')).href
  );
  if (!Array.isArray(module.sidebar)) {
    throw new Error(
      `archive: website/.vitepress/apex-api.mjs at ${ref} exports no sidebar array`
    );
  }
  return module.sidebar;
}

function createResolver(siteDir, pages, version) {
  const publicDir = join(siteDir, 'public');
  const assets = new Set(
    existsSync(publicDir)
      ? walk(publicDir, new Set()).map(file =>
          toPosix(relative(publicDir, file))
        )
      : []
  );

  return url => {
    const [, path, suffix] = url.match(/^([^#?]*)(.*)$/);
    const bare = path.replace(/\.(?:md|html)$/, '');
    const candidates = bare.endsWith('/')
      ? [`${bare}index.md`]
      : [`${bare}.md`, `${bare}/index.md`];
    if (candidates.some(candidate => pages.has(candidate.slice(1)))) {
      return `/${version}${path}${suffix}`;
    }
    if (assets.has(path.slice(1))) return url;
    return null;
  };
}

function inlineIncludes(text, file, context) {
  return text.replace(INCLUDE_PATTERN, (match, target) => {
    if (!target.length) return match;
    if (INCLUDE_META_PATTERN.test(target)) {
      throw new Error(
        `archive: ${context.display(file)} includes ${target}; regions and line ranges are not supported`
      );
    }
    const path =
      target[0] === '@'
        ? join(context.siteDir, target.slice(target[1] === '/' ? 2 : 1))
        : join(dirname(file), target);
    if (!existsSync(path)) {
      throw new Error(
        `archive: ${context.display(file)} includes ${target}, which does not exist`
      );
    }
    let content = readFileSync(path, 'utf8');
    if (extname(path) === '.md')
      content = content.replace(FRONTMATTER_PATTERN, '');
    context.counts.includes++;
    return inlineIncludes(content, path, context);
  });
}

function closesFence(line, fence) {
  const close = line.match(FENCE_CLOSE_PATTERN);
  return Boolean(
    close && close[1][0] === fence[0] && close[1].length >= fence.length
  );
}

function snippetFence(indent, raw, file, context) {
  const rawPath = raw.trim().replace(/^@/, context.siteDir).trim();
  const [
    filepath = '',
    extension = '',
    region = '',
    lines = '',
    lang = '',
    attrs = '',
    rawTitle = ''
  ] = (SNIPPET_PATH_PATTERN.exec(rawPath) || []).slice(1);
  if (region) {
    throw new Error(
      `archive: ${context.display(file)} imports <<< ${raw.trim()}; regions are not supported`
    );
  }
  const source = resolve(dirname(file), filepath);
  if (!existsSync(source) || !statSync(source).isFile()) {
    throw new Error(
      `archive: ${context.display(file)} imports <<< ${raw.trim()}, which does not exist`
    );
  }

  const content = readFileSync(source, 'utf8')
    .replace(/\r\n/g, '\n')
    .replace(/\n$/, '');
  const longestRun = Math.max(
    0,
    ...(content.match(/`+/g) ?? []).map(run => run.length)
  );
  const ticks = '`'.repeat(Math.max(3, longestRun + 1));
  const title = rawTitle || filepath.split('/').pop() || '';
  const info = `${lang || extension}${lines ? `{${lines}}` : ''}${title ? ` [${title}]` : ''}${attrs ? ` ${attrs}` : ''}`;

  context.counts.snippets++;
  return [
    `${indent}${ticks}${info}`,
    ...content.split('\n').map(line => (line ? `${indent}${line}` : line)),
    `${indent}${ticks}`
  ];
}

function inlineSnippets(text, file, context) {
  const output = [];
  let fence = null;

  for (const line of text.split('\n')) {
    if (fence) {
      if (closesFence(line, fence)) fence = null;
      output.push(line);
      continue;
    }
    const open = line.match(FENCE_OPEN_PATTERN);
    if (open) {
      fence = open[1];
      output.push(line);
      continue;
    }
    const snippet = line.match(SNIPPET_PATTERN);
    if (snippet) {
      output.push(...snippetFence(snippet[1], snippet[2], file, context));
    } else {
      output.push(line);
    }
  }

  return output.join('\n');
}

function rewriteLinks(text, page, context) {
  const lines = text.split('\n');
  const frontmatterEnd = lines[0] === '---' ? lines.indexOf('---', 1) : -1;
  let fence = null;

  const prefix = url => {
    const target = context.resolveLink(url);
    if (target === null) {
      context.problems.push(`${page}: ${url}`);
      return url;
    }
    if (target !== url) context.counts.links++;
    return target;
  };

  return lines
    .map((line, index) => {
      if (index > 0 && index < frontmatterEnd) {
        return line.replace(
          FRONTMATTER_LINK_PATTERN,
          (match, key, quote, url, rest) =>
            `${key}${quote}${prefix(url)}${quote}${rest}`
        );
      }
      if (fence) {
        if (closesFence(line, fence)) fence = null;
        return line;
      }
      const open = line.match(FENCE_OPEN_PATTERN);
      if (open) {
        fence = open[1];
        return line;
      }

      const spans = [];
      const masked = line.replace(INLINE_CODE_PATTERN, span => {
        spans.push(span);
        return `\u0000${spans.length - 1}\u0000`;
      });
      const rewritten = masked
        .replace(
          INLINE_LINK_PATTERN,
          (match, open, url) => `${open}${prefix(url)}`
        )
        .replace(
          REFERENCE_LINK_PATTERN,
          (match, label, url) => `${label}${prefix(url)}`
        )
        .replace(
          HTML_LINK_PATTERN,
          (match, attribute, url) => `${attribute}${prefix(url)}`
        );
      return rewritten.replace(
        /\u0000(\d+)\u0000/g,
        (match, index) => spans[Number(index)]
      );
    })
    .join('\n');
}

function pinRepositoryLinks(text, version, context) {
  const tag = `v${version}`;
  const pin = (match, base) => {
    context.counts.pinned++;
    return `${base}${tag}`;
  };
  return text
    .replace(GITHUB_FILE_PATTERN, pin)
    .replace(GITHUB_RAW_PATTERN, pin)
    .replace(DEPLOY_BUTTON_PATTERN, url => {
      if (!url.includes(`repo=${REPOSITORY.split('/')[1]}`)) return url;
      return url.replace(/([?&]ref=)main\b/, (match, key) => {
        context.counts.pinned++;
        return `${key}${tag}`;
      });
    });
}

function prefixSidebar(items, context) {
  return items.map(item => {
    const copy = { ...item };
    if (typeof item.link === 'string' && item.link.startsWith('/')) {
      const target = context.resolveLink(item.link);
      if (target === null) {
        context.problems.push(`sidebar › ${item.text}: ${item.link}`);
      } else {
        copy.link = target;
      }
    }
    if (Array.isArray(item.items))
      copy.items = prefixSidebar(item.items, context);
    return copy;
  });
}

export async function archive(version, ref) {
  if (!VERSION_PATTERN.test(version)) {
    throw new Error(`archive: ${version} is not a version like 1.1.0`);
  }
  if (version === LATEST_VERSION) {
    throw new Error(
      `archive: ${version} is LATEST_VERSION in website/.vitepress/versions.mjs; raise it to the next version first`
    );
  }
  const target = join(VERSIONS_DIR, version);
  if (existsSync(target)) {
    throw new Error(
      `archive: website/versions/${version} already exists; delete it to archive ${version} again`
    );
  }
  const commit = commitOf(ref);
  if (!commit)
    throw new Error(`archive: ${ref} is not a commit in this repository`);
  if (!commitOf(`refs/tags/v${version}`)) {
    throw new Error(
      `archive: tag v${version} does not exist; GitHub links in the archive point at it`
    );
  }

  const workDir = realpathSync(
    mkdtempSync(join(tmpdir(), 'trigger-lib-docs-'))
  );
  try {
    const tree = checkout(commit, workDir);
    const siteDir = join(tree, 'website');
    generateParts(tree);
    const sidebar = await loadSidebar(tree, ref);

    const pageFiles = walk(siteDir, SKIPPED_DIRECTORIES).filter(file =>
      file.endsWith('.md')
    );
    const pages = new Set(
      pageFiles.map(file => toPosix(relative(siteDir, file)))
    );
    const context = {
      siteDir,
      display: file => toPosix(relative(tree, file)),
      resolveLink: createResolver(siteDir, pages, version),
      counts: { includes: 0, snippets: 0, links: 0, pinned: 0 },
      problems: []
    };

    const outputs = new Map();
    for (const file of pageFiles) {
      const page = toPosix(relative(siteDir, file));
      let text = readFileSync(file, 'utf8');
      text = inlineIncludes(text, file, context);
      text = inlineSnippets(text, file, context);
      text = rewriteLinks(text, page, context);
      text = pinRepositoryLinks(text, version, context);
      outputs.set(page, text);
    }
    const frozenSidebar = prefixSidebar(sidebar, context);

    if (context.problems.length > 0) {
      throw new Error(
        `archive: ${context.problems.length} link(s) at ${ref} point at no page or public file:\n${context.problems.map(problem => `  ${problem}`).join('\n')}`
      );
    }

    for (const [page, text] of outputs) {
      const output = join(target, ...page.split('/'));
      mkdirSync(dirname(output), { recursive: true });
      writeFileSync(output, text);
    }
    writeFileSync(
      join(target, SIDEBAR_FILE),
      `${JSON.stringify(frozenSidebar, null, 2)}\n`
    );

    return { target, commit, pages: outputs.size, ...context.counts };
  } finally {
    rmSync(workDir, { recursive: true, force: true });
  }
}

if (
  process.argv[1] &&
  import.meta.url === pathToFileURL(process.argv[1]).href
) {
  const args = process.argv.slice(2);
  if (args.length !== 2 || args.includes('--help')) {
    console.log(USAGE);
    process.exitCode = args.includes('--help') ? 0 : 1;
  } else {
    const [version, ref] = args;
    try {
      const result = await archive(version, ref);
      console.log(
        `archive: ${toPosix(relative(process.cwd(), result.target)) || '.'} from ${ref} (${result.commit.slice(0, 7)}): ${result.pages} pages, ${result.includes} includes and ${result.snippets} example imports inlined, ${result.links} links prefixed, ${result.pinned} GitHub links pinned to v${version}`
      );
    } catch (error) {
      console.error(error.message);
      process.exitCode = 1;
    }
  }
}
