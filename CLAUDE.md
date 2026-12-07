# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Client-side password generator PWA built with Vue 3 + Vite. Deployed at passwords.roga.dev via Vercel. Fully offline-capable — no backend, no server-side logic. Uses `crypto.getRandomValues()` for cryptographically secure password generation.

## Commands

```bash
pnpm dev              # Start dev server (localhost:5173)
pnpm build            # Production build
pnpm test             # Unit tests (jsdom via vitest)
pnpm test:watch       # Unit tests in watch mode
pnpm test:browser     # Browser tests (Playwright-backed vitest)
pnpm test:all         # Unit + browser tests
pnpm test:e2e         # Playwright end-to-end tests
pnpm test:e2e:ui      # Playwright E2E with interactive UI
pnpm ready            # Full pre-PR gate: unit + browser + E2E tests, then build
```

Run a single test file: `pnpm vitest run tests/unit/urlParams.test.js`

Use Node.js 26 locally. `engines.node` in `package.json` pins it to `26.x`, which Vercel builds with and CI runs; Vitest 5 and jsdom 31 do not run on Node 20.

## Architecture

- **State management**: Reactive store via `src/stores/settingsStore.js` (Vue `reactive()` composable, not Vuex/Pinia). Single source of truth consumed by all components via `useSettings()`. All mutators (`updateSetting()`, `toggleSetting()`, `setSettings()`) enforce a cross-field invariant via `enforceInvariants()` — it auto-disables `ruleNoLeadingSpecial` when both letter sets are excluded. Always mutate settings through these mutators (never `Object.assign` onto the reactive object) so the invariant holds.
- **Password generation**: Pure function in `src/utils/password.js` — takes options object, returns password string or `"Error: ..."` string on failure. Error strings are checked with `startsWith('Error:')` in the UI. Key invariants: lengths outside 1–128 are rejected with an error (the UI clamps input to this range before it reaches the generator); each enabled (and not fully excluded) character set contributes at least one guaranteed character; `getRandomInt()` uses rejection sampling over `Uint32Array` to avoid modulo bias; the result is Fisher-Yates shuffled. The `ruleNoLeadingSpecial` rule runs _after_ shuffling, swapping the leading char with the first letter found.
- **URL params**: `src/utils/urlParams.js` handles bidirectional sync between settings and URL query string (`?len=24&exUpper&exSym`). Boolean params use presence-means-true convention. Only non-default values are serialized (keeps URLs clean). Settings load from URL on mount (via `setSettings()` so store invariants apply), and URL updates on setting changes via `history.replaceState`, debounced 200ms because Safari throttles `replaceState` calls. The keys are remapped (`length`→`len`, `excludeUppercase`→`exUpper`, etc.) in the `PARAM_KEYS` map.
- **Component hierarchy**: `App.vue` → `PasswordGenerator.vue` (orchestrator) → `OptionsPanel.vue`, `KeyboardExcluder.vue`, `NetworkMonitor.vue`
- **Network monitor**: `NetworkMonitor.vue` monkey-patches `window.fetch`, `XMLHttpRequest`, and `navigator.sendBeacon` to log outbound requests, demonstrating that generation is fully local. Interception is lazy (starts only when the panel opens) and originals are restored on unmount.
- **PWA / offline**: `vite-plugin-pwa` (configured in `vite.config.js`) generates a service worker with `registerType: 'autoUpdate'`. Workbox precaches all build assets including self-hosted fonts (`woff`/`woff2`), so the app works fully offline. Build target supports Safari 14+.

## Testing

Three test tiers with separate configs:

- **Unit tests** (`tests/unit/`): `vitest.config.js`, jsdom environment
- **Browser tests** (`tests/browser/`): `vitest.browser.config.js`, real Chromium via Playwright
- **E2E tests** (`tests/e2e/`): `playwright.config.js`, runs against dev server (auto-started locally)

CI runs lint, format, and unit tests, plus a production build that fails unless the service worker precaches `index.html`, the JS and CSS bundles, and the fonts. Browser and E2E tests are run locally by policy (to save CI compute) — run `pnpm ready` before opening a PR. Locally, E2E runs Chromium + Firefox + WebKit.

The site maintains itself: Dependabot opens weekly PRs into `main`, `.github/workflows/dependabot-auto-merge.yml` squash-merges the patch and minor ones once the checks required on `main` pass, and Vercel deploys them. Major updates arrive as separate PRs (Vitest's packages together) and are reviewed by hand. `.github/workflows/health-check.yml` fails, which emails the owner, when the site is down, `pnpm audit` finds an advisory, the build breaks, or a Dependabot PR has waited more than 3 days. See `.github/CI_CD.md`.

Because Dependabot merges into `main` directly, `dev` falls behind. Merge `main` into `dev` before starting any work.

## Styling

Tailwind CSS v4 with PostCSS. Global styles in `src/main.css`, component-scoped styles via `<style scoped>`. Dark theme (zinc-950 background) with emerald accent color.
