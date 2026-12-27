import { defineConfig } from 'astro/config';
import { fileURLToPath } from 'node:url';
import mdx from '@astrojs/mdx';
import starlight from '@astrojs/starlight';
import { unified } from '@astrojs/markdown-remark';

import {
  polipagePreset,
  enforcePageShape,
  canonicalSlugs,
} from './src/preset/index.js';
import { PROFILES } from './src/preset/profiles.js';
import { withTheme } from './src/preset/theme/with-theme.js';
import { rehypeInlineCodeBreaks } from './src/preset/theme/inline-code-breaks.js';

// The preset lives at docs/src/preset/. It's vendored from the
// sdk-docs-preset reference repo; see docs/src/preset/README.md.
// The `@preset` alias is what every MDX file uses to import shared
// components (e.g. `@preset/components/ApiKeyCallout.astro`) and the
// shared CSS path (`@preset/styles/poli-page.css`).
const presetRoot = fileURLToPath(new URL('./src/preset', import.meta.url));

// The pages show the example app's own files, imported as `@example-app/...?raw`:
// the contract tests run that code.
const exampleAppRoot = fileURLToPath(new URL('../example-app', import.meta.url));

// This site has no home page (`/` redirects to Install), but the vendored
// integration profile still lists `index.mdx` as required. Drop that one entry
// here, in the config, since nothing under src/preset/ is edited by hand.
PROFILES.integration.requiredPages = PROFILES.integration.requiredPages.filter(
  (page) => page !== 'index.mdx',
);

// The page-set lint, with the integration profile. It runs in
// `markdown.processor`: `.md` pages use it, and `mdx()` inherits it for `.mdx`
// pages (mdx 8 deprecates its own `remarkPlugins` option). The theme's rehype
// plugin goes there too: `rehypePlugins` on `mdx()` would replace the
// processor's list, dropping Expressive Code and the heading anchors.
const lint = [enforcePageShape, [canonicalSlugs, { profile: 'integration' }]];

// Run `astro build` from this folder (`npm run build` in docs/): the preset
// and the lint read the pages from the working directory.
export default defineConfig({
  site: 'https://poli-page.github.io',
  base: '/rubyonrails',
  // The site has no home page: `/` opens on Install.
  redirects: { '/': '/rubyonrails/getting-started/install/' },
  vite: {
    resolve: {
      alias: { '@preset': presetRoot, '@example-app': exampleAppRoot },
    },
  },
  markdown: {
    processor: unified({
      remarkPlugins: lint,
      rehypePlugins: [rehypeInlineCodeBreaks],
    }),
  },
  integrations: [
    starlight(
      withTheme(
        polipagePreset({
          profile: 'integration',
          framework: 'Rails',
          repo: 'poli-page/rubyonrails',
        }),
      ),
    ),
    // After starlight(), so Starlight uses this mdx() instead of its own.
    mdx({ optimize: true, gfm: true }),
  ],
});
