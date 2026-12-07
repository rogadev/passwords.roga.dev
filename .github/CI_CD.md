# CI/CD Workflow for Password Generator

This document explains the Continuous Integration and Continuous Deployment (CI/CD) workflows set up for the Password Generator project.

## CI/CD Overview

Three GitHub Actions workflows run in CI:

1. **Unit Tests** (`.github/workflows/unit-tests.yml`): Runs on every push and pull request to main/dev
2. **Guard main source branch** (`.github/workflows/guard-main-source.yml`): Required check on PRs targeting main — rejects any PR whose source is not this repository's `dev` branch
3. **Dependabot auto-merge** (`.github/workflows/dependabot-auto-merge.yml`): Turns on auto-merge for Dependabot's minor and patch PRs into dev

Browser and E2E tests are **not** run in CI by policy — they are long-running and expensive in cloud compute, so they run locally instead (see below).

Deployment is handled automatically by Vercel.

## Workflow Details

### Unit Tests Workflow

**File**: `.github/workflows/unit-tests.yml`

This workflow runs on every push to main/dev branches and on all pull requests. It:

- Sets up Node.js 26 (the version Vercel builds with, set by `engines.node` in `package.json`) and pnpm
- Installs dependencies
- Runs lint, the format check, and unit tests with Vitest (jsdom) in the **Run Unit Tests** job
- Builds the app in the **Build and check offline precache** job, and fails unless `dist/sw.js` precaches `index.html`, the JS and CSS bundles, and the fonts. A dependency change once left the service worker caching only the icons while the build and every test still passed.

A new push to a pull request cancels that pull request's older run. Pushes to main and dev always run to the end.

Both jobs are required checks on `dev`, so a pull request into `dev` can't merge until they pass. The repo owner can still push to `dev` directly.

### Dependabot Auto-merge Workflow

**File**: `.github/workflows/dependabot-auto-merge.yml`

Dependabot (`.github/dependabot.yml`) opens pull requests into `dev` every Monday, waiting 3 days after each release before proposing it:

- All minor and patch updates arrive together as one pull request. This workflow turns on auto-merge for it, and GitHub squash-merges it once the required checks pass.
- Major updates arrive as separate pull requests (Vitest's packages together, because they require matching versions) and stay open for review.

Dependabot security updates target `main` and are not auto-merged. Merged updates reach production only when `dev` is promoted to `main`.

### Guard Workflow

**File**: `.github/workflows/guard-main-source.yml`

Enforces the branching policy: only `dev` (from this repository, not a fork) may open a PR into `main`. Runs as a required status check on every PR targeting main.

### Local Pre-PR Gate

Browser tests (Vitest + Playwright Chromium) and E2E tests (Playwright Chromium/Firefox/WebKit) run locally. Before opening a PR into main, run:

```bash
pnpm ready   # unit + browser + E2E tests, then a production build
```

### Deployment

Deployment is handled automatically by Vercel. When changes are pushed to the main branch, Vercel automatically:

- Detects the changes
- Builds the application
- Deploys to production at [passwords.roga.dev](https://passwords.roga.dev)

No additional GitHub Actions workflow is needed for deployment.

## Pull Request Flow

1. Run `pnpm ready` locally and make sure it passes
2. Open a PR from `dev` into `main`
3. The **Unit Tests** and **Guard** workflows run as required checks
4. Once merged, Vercel automatically deploys the changes
