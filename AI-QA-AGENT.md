# AI QA Agent — playbook

An AI agent layer on top of the deterministic suites. The agent explores the
demo app in a real browser through **Playwright MCP** (`@playwright/mcp`),
probes edge cases the scripted tests do not cover, runs the API collection
through the **Postman CLI**, and writes a markdown report. It also **writes
Playwright test scripts**: after exploring, it turns what it found into real
spec files under `e2e/ai-generated/`, runs them, and fixes them until they
pass. The deterministic suites stay the ground truth — the agent is the
explorer and the script-writer, not a replacement.

## What stays deterministic (never replaced)

| Suite | Command | Baseline (verified 9 Dec 2026) |
|---|---|---|
| Playwright E2E, 13 tests | `npm run test:e2e` | 13 passed |
| Newman API, 10 requests / 12 assertions | `npm run test:api` | 0 failed |
| Postman CLI, same collection | `postman collection run postman/qa-e2e-lab.collection.json -e postman/staging.environment.json` | 10 requests, 12 assertions, 0 failed, no login needed |

## The agent loop

1. **Explore** — navigate the demo app with the Playwright MCP browser tools
   (`browser_navigate`, `browser_snapshot`, `browser_click`,
   `browser_type`). Log in with the seeded account (`qa@example.com` /
   `Password123!`) and walk the real flows: read, create, rename, complete,
   delete, logout.
2. **Plan** — from the README and what the app shows, list edge cases the
   scripted suite does not cover (empty title, blank edit, invalid login,
   logged-out deep link, very long title, special characters, double
   complete/delete).
3. **Execute** — run each planned check in the browser through MCP and
   record pass/fail with the exact steps.
4. **Re-verify** — anything that looks like a bug is reproduced a SECOND time
   from a fresh browser state before it is written up. A single-run oddity is
   not a finding.
5. **API** — run the Postman CLI collection and record its real counts.
6. **Report** — write `reports/ai-qa-<date>.md` (passed / failed / issues with
   repro steps). Every number comes from a run that happened; if nothing was
   found, the report says so.

## Generate mode — "test this website"

Saying "test this website" means the agent prepares the test cases itself
instead of the user writing them. After exploring, a second agent run:

1. **Explores** the same way (MCP: navigate, snapshot, click, type) and
   notes the REAL behaviour of cases the scripted suite does not cover:
   logout then back-button, logged-out deep link to `/app.html`, a
   250-character title, an HTML/script title, reload persistence.
2. **Writes specs** into `e2e/ai-generated/` with its own file tools —
   MCP is the agent's hands and eyes in the browser, it does NOT write
   test files; file-writing is a separate agent capability. Specs are
   TypeScript, reuse the `LoginPage`/`TodoPage` page objects, use testids,
   never use sleeps (Playwright auto-waiting only), and use unique todo
   titles per test. Logged-out tests start from a clean browser state
   (`test.use({ storageState: { cookies: [], origins: [] } })`) because
   the project otherwise loads a saved login.
3. **Runs them** with `npx playwright test e2e/ai-generated/`.
4. **Fixes or files** — a failing spec is fixed in the SCRIPT (wrong
   selector, timing, expectation) and re-run. The app is never edited to
   make a test pass. If the app is genuinely broken, that is filed as a
   real bug with repro steps, and no spec is written asserting the broken
   behaviour.
5. **Proves it** — the run script then re-runs the generated specs a
   second time, clean, with no agent involved. A spec only counts once it
   passes that clean re-run.

Prompt: `scripts/ai-qa-generate-prompt.md`. The full pipeline runs it
automatically as step 5 of `scripts/run-ai-qa.sh`.

## Run it

```bash
npm ci
bash scripts/run-ai-qa.sh
# report lands in reports/ai-qa-<date>.md
```

The script runs the deterministic baseline first, then the Postman CLI, then
the agent (opencode headless, `gemini-3.5-flash-lite`, Playwright MCP).
It starts and stops the demo server itself.

## Live demo (for the interview)

```bash
npm run seed && npm start          # demo app on http://127.0.0.1:3000
bash scripts/run-ai-qa.sh          # full run, ~15 minutes, report at the end
```

Or drive the browser by hand in front of the interviewer: open opencode in
this repo (`opencode`, the `playwright` MCP server is configured in
`opencode.json`) and say "test this website" — the agent explores, writes
specs into `e2e/ai-generated/`, runs them, and reports. The prompts it runs
under are `scripts/ai-qa-prompt.md` (explore) and
`scripts/ai-qa-generate-prompt.md` (write specs).

## Rules for the agent

- Never edit the existing specs (`e2e/*.spec.ts`), `e2e/pages/`,
  `e2e/auth.setup.ts`, `demo-app/`, or `postman/`. New spec files go ONLY
  in `e2e/ai-generated/`.
- Never claim a result without running it; never report a bug reproduced once.
- If the Postman CLI is unavailable, fall back to Newman (`npm run test:api`)
  and say so in the report.
- MCP config: `opencode.json` is what opencode loads; `.mcp.json` is the same
  server for Claude Code. The server is `npx -y @playwright/mcp@latest
  --browser chromium` — the `--browser chromium` flag matters: without it the
  server looks for Google Chrome, which is not installed here, and every
  browser call fails.
