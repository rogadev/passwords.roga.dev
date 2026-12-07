# CI/CD Workflow for Password Generator

This document explains the Continuous Integration and Continuous Deployment (CI/CD) workflows set up for the Password Generator project.

## CI/CD Overview

The site maintains itself. Dependabot keeps the packages current, its patch and minor updates merge into `main` on their own once CI passes, and Vercel deploys every change to `main`. A scheduled health check emails the owner when something needs a person.

Four GitHub Actions workflows run in CI:

1. **Unit Tests** (`.github/workflows/unit-tests.yml`): Runs on every push and pull request to main/dev
2. **Guard main source branch** (`.github/workflows/guard-main-source.yml`): Required check on PRs targeting main — rejects any PR that doesn't come from this repository's `dev` branch or from Dependabot
3. **Dependabot auto-merge** (`.github/workflows/dependabot-auto-merge.yml`): Turns on auto-merge for Dependabot's patch and minor PRs into main
4. **Health check** (`.github/workflows/health-check.yml`): Checks the production site every day and the dependencies every Thursday, and fails when something needs a person

Browser and E2E tests are **not** run in CI by policy — they are long-running and expensive in cloud compute, so they run locally instead (see below).

Deployment is handled automatically by Vercel.

## Workflow Details

### Unit Tests Workflow

**File**: `.github/workflows/unit-tests.yml`

This workflow runs on every push to main/dev branches and on all pull requests. It:

- Sets up Node.js 26 (the version Vercel builds with, set by `engines.node` in `package.json`) and pnpm
- Installs dependencies
- Runs lint, the format check, and unit tests with Vitest (jsdom) in the **Run Unit Tests** job
- Builds the app in the **Build and check offline precache** job, and fails unless `dist/sw.js` precaches `index.html`, the JS and CSS bundles, and the fonts (`.github/scripts/check-precache.sh`). A dependency change once left the service worker caching only the icons while the build and every test still passed.

A new push to a pull request cancels that pull request's older run. Pushes to main and dev always run to the end.

**Run Unit Tests**, **Build and check offline precache**, and **Verify PR source is dev** are required checks on `main`, so a pull request into `main` can't merge until they pass.

### Dependabot and Auto-merge

**Files**: `.github/dependabot.yml`, `.github/workflows/dependabot-auto-merge.yml`

Dependabot opens pull requests into `main` every Monday, waiting 3 days after each release before proposing it:

- All npm patch and minor updates arrive together as one pull request, and GitHub Actions updates as another.
- Major npm updates arrive as separate pull requests (Vitest's packages together, because they require matching versions).
- Security updates arrive whenever an advisory is published, without the 3-day wait.

The auto-merge workflow turns on auto-merge only for npm updates that Dependabot marks as patch or minor. GitHub squash-merges each one once the required checks pass, and Vercel deploys it. Major updates, GitHub Actions updates, and any update whose type can't be read stay open for review.

### Health Check Workflow

**File**: `.github/workflows/health-check.yml`

GitHub emails a failed scheduled run to the user who last changed the workflow's schedule. Each job fails, and so sends that email, when something needs a person:

| Job                             | Runs      | Fails when                                                                                                                                                                                                                                    |
| ------------------------------- | --------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Production site is up           | Daily     | The page, its JS or CSS, the service worker, or the manifest doesn't load from passwords.roga.dev (`.github/scripts/check-site.sh`), or Vercel hasn't deployed the latest commit on `main` within 3 hours (`.github/scripts/check-deploy.sh`) |
| Dependencies are safe and build | Thursdays | `pnpm audit` reports an advisory, a unit test fails, or the build or precache check fails                                                                                                                                                     |
| No Dependabot PRs waiting       | Thursdays | A Dependabot pull request has been open more than 3 days: a major update to review, or an update whose checks failed (`.github/scripts/check-dependabot-prs.sh`)                                                                              |

Run it on demand from the Actions tab (**Health check** → **Run workflow**) to check everything at once.

Fixes for advisories Dependabot can't handle, usually packages deep in the dependency tree, go in `pnpm.overrides` in `package.json`.

GitHub turns off scheduled workflows in a public repository after 60 days without commits. Dependabot's merges normally keep the repository active; if the schedule is turned off, GitHub emails a warning, and it can be turned back on from the Actions tab.

### Guard Workflow

**File**: `.github/workflows/guard-main-source.yml`

Enforces the branching policy: only `dev` (from this repository, not a fork), or a Dependabot update branch, may open a PR into `main`. Runs as a required status check on every PR targeting main.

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

Dependabot's changes land on `main` without going through `dev`, so `dev` falls behind `main` between pieces of human work.

1. Merge `main` into `dev` before starting work
2. Run `pnpm ready` locally and make sure it passes
3. Open a PR from `dev` into `main`
4. The **Unit Tests** and **Guard** workflows run as required checks
5. Once merged, Vercel automatically deploys the changes
