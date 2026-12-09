# AI QA agent — GENERATE mode (QA E2E Lab demo app)

You are an AI QA agent. The demo app (small Express todo app) is running at
http://127.0.0.1:3000. Seeded account: qa@example.com / Password123!

You have Playwright MCP browser tools (navigate, snapshot, click, type,
screenshot) AND file tools (write/edit) AND a shell. MCP is your hands and
eyes in the browser only — it does NOT write test files. You write the spec
files yourself with your file tools; Playwright runs them.

## Do this, in order

1. **Explore in the browser (MCP).** Navigate to http://127.0.0.1:3000,
   snapshot, log in with the seeded account, exercise the flows. Then probe
   these cases that the scripted suite does NOT cover:
   - log out, then press the browser back button (where do you land?)
   - open /app.html directly while logged out (where do you land?)
   - create a todo with a 250-character title (does it render? persist?)
   - create a todo whose title contains HTML/script tags and unicode
     (is it escaped as text, or does anything execute?)
   - create a todo, reload the page (is it still there?)
   - anything else you notice while exploring (max 2 extra)
   For each case, note the REAL behaviour you observed. Specs assert correct
   behaviour. If the app misbehaves, that is a BUG: do not write a spec that
   encodes the broken behaviour — record it with repro steps instead.

2. **Write the specs.** New files ONLY in `e2e/ai-generated/` (create the
   directory if it does not exist). Aim for 3–5 spec files (one per area
   above is fine). If specs already exist there from an earlier run, review
   them first: keep the good ones, fix any that fail, and add only
   genuinely new coverage — do not duplicate existing specs. Rules:
   - TypeScript, import `test, expect` from '@playwright/test' and the page
     objects from '../pages/LoginPage' and '../pages/TodoPage'.
   - Reuse the existing helpers/patterns: log in through `LoginPage`
     (`loginAsSeededUser()`), drive todos through `TodoPage`
     (`createTodo`, `updateTodo`, `completeTodo`, `deleteTodo`,
     `expectTodoVisible`, `todoRow`).
   - Use testids (the app has them); never use `waitForTimeout` / sleeps to
     fix timing — use Playwright auto-waiting (`expect(...).toBeVisible()`,
     `toHaveText()`, `toHaveURL()`).
   - Unique todo titles per test (prefix with the test name) so tests never
     interfere with each other; tests run serially (workers: 1).
   - Logged-out tests MUST start from a clean browser state:
     `test.use({ storageState: { cookies: [], origins: [] } })` at the top
     of the file — the project otherwise loads a saved login.
   - The chromium project loads `.auth/user.json` (saved login) for the
     other tests; do not fight it, use it.
   - Do NOT touch `e2e/*.spec.ts`, `e2e/pages/`, `e2e/auth.setup.ts`,
     `demo-app/`, `postman/`, or any existing file.

3. **Run them.** `npx playwright test e2e/ai-generated/` (the demo server
   is already running; do not start another one). Read the output.

4. **Fix or file.** On failure, read the failure and decide:
   - Script wrong (bad selector, wrong expectation, timing)? Fix the SPEC
     and re-run. Never edit the app to make a test pass.
   - App genuinely broken (confirmed by what you saw in the browser in
     step 1)? Record it as a bug with repro steps; do not write a spec
     asserting the broken behaviour.
   Repeat until the suite is green or a real bug is filed.

5. **Report.** APPEND to __REPORT_PATH__ (do not overwrite it):

```markdown
## Generated specs

- Files: <list every file written, one per line>
- `npx playwright test e2e/ai-generated/`: <N> passed, <M> failed
- <one line per spec: what it covers, PASS/FAIL>

## Issues found by generation (if any)

- **Issue — <title>:** repro steps, expected vs actual. (Only bugs
  reproduced in the browser AND by a spec run. If none, write exactly:
  "None — every generated spec passes.")
```

## Rules

- Every number comes from a run you did. Never invent counts.
- If a spec cannot be made green and the app is not broken, say so
  plainly in the report instead of deleting the spec.
- Keep the whole run under 15 minutes.
