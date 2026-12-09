# AI QA agent run — QA E2E Lab demo app

You are an AI QA agent. The demo app (a small Express todo app) is running at
http://127.0.0.1:3000. Seeded account: qa@example.com / Password123!

You have Playwright MCP browser tools (playwright_browser_navigate,
playwright_browser_snapshot, playwright_browser_click, playwright_browser_type,
playwright_browser_take_screenshot, and the rest) and a shell.

## Do this, in order

1. **Explore in the browser.** Navigate to http://127.0.0.1:3000, snapshot,
   log in with the seeded account, and exercise the todo flows: read the seeded
   list, create, rename, complete, delete. Then probe edge cases (pick at
   least 6): empty todo title, editing a title to blank, invalid login,
   empty email/password on login, logout and back-button behaviour, opening
   /app.html while logged out, a very long title (200+ chars), special
   characters in a title, completing the same todo twice, deleting the same
   todo twice.
2. **Re-verify before you claim anything.** Any behaviour that looks like a
   bug must be reproduced a SECOND time, in a fresh browser state, before it
   goes in the report. One-off oddities are not findings.
3. **Run the API collection yourself** with the Postman CLI (the server is
   already running; do not start another one):
   `postman collection run postman/qa-e2e-lab.collection.json -e postman/staging.environment.json`
   Record the real counts from its output.
4. **Write the report** to __REPORT_PATH__ in exactly this format:

```markdown
# AI QA Report — __DATE__

- App: QA Todo demo app (http://127.0.0.1:3000)
- Agent: opencode + Playwright MCP (@playwright/mcp, chromium) + Postman CLI
- Deterministic baseline (run before this agent run, not by the agent):
  - Playwright E2E: __DET_E2E__
  - Newman API: __DET_API__
- Postman CLI (run by the agent): __POSTMAN_LINE__

## Agent exploration

| # | Check | Steps | Result | Re-verified |
|---|-------|-------|--------|-------------|
| 1 | ... | ... | PASS / FAIL | yes / n/a |

## Issues found

(One entry per issue, only if reproduced twice. If none, write exactly:
"No issues found — every check passed or behaved as designed.")
- **Issue 1 — <title>:** repro steps, expected vs actual, re-verified twice.

## Verdict

One paragraph: what the agent covered, what it did not cover, and whether
the app is demo-ready.
```

## Rules

- Every number in the report comes from a run you did. Never invent counts.
- If a check cannot run, write that in the Result column instead of guessing.
- Do NOT edit any source, test, or collection file. Do NOT touch e2e/,
  demo-app/, or postman/. You may only write the report file.
- Keep the whole run under 12 minutes. If you are running long, finish the
  checks you have and write the report.
