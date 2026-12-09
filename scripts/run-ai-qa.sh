#!/usr/bin/env bash
# AI QA run for qa-e2e-lab.
# 1. Deterministic baseline (Playwright E2E + Newman API) — ground truth.
# 2. Postman CLI run of the same collection — the agent's API step.
# 3. opencode agent (Playwright MCP) explores the demo app in a real browser,
#    re-verifies any finding twice, and writes reports/ai-qa-<date>.md.
# 4. Generate mode: a second opencode agent explores via MCP, WRITES new
#    Playwright specs into e2e/ai-generated/, runs them, fixes the scripts
#    (or files a real bug), and appends a "Generated specs" section.
# 5. Clean re-run of the generated specs with no agent involved — the proof
#    the specs stand on their own.
# Usage: bash scripts/run-ai-qa.sh   (from anywhere; it cds to the repo root)
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

DATE="$(date +%F)"
REPORT="reports/ai-qa-$DATE.md"
DETLOG="reports/deterministic-$DATE.log"
POSTMANLOG="reports/postman-cli-$DATE.log"
mkdir -p reports

# Free port 3000 first: the deterministic suites start their own servers, and
# Playwright reuses (without re-seeding) / Newman fails if one is already up.
fuser -k 3000/tcp 2>/dev/null || true
sleep 1

SERVER_PID=""
cleanup() {
  # Kill by port, not by PID: npm re-parents the node child, so killing the
  # npm PID alone leaves the server running.
  fuser -k 3000/tcp 2>/dev/null || true
}
trap cleanup EXIT

# Parse "N requests, M assertions, F failed" out of a Newman/Postman CLI log table.
counts_from_log() {
  local log="$1" req_line ass_line req_exec req_fail ass_exec ass_fail
  req_line=$(grep -i 'requests' "$log" | head -1 | tr -cd '0-9 \n')
  ass_line=$(grep -i 'assertions' "$log" | head -1 | tr -cd '0-9 \n')
  req_exec=$(echo "$req_line" | awk '{print $1}'); req_fail=$(echo "$req_line" | awk '{print $2}')
  ass_exec=$(echo "$ass_line" | awk '{print $1}'); ass_fail=$(echo "$ass_line" | awk '{print $2}')
  echo "$req_exec requests, $ass_exec assertions, $ass_fail failed"
}

echo "== 1/5 deterministic baseline (npm test) =="
if npm test > "$DETLOG" 2>&1; then
  DET_E2E="$(grep -oE '[0-9]+ passed' "$DETLOG" | head -1) (Playwright E2E)"
  DET_API="$(counts_from_log "$DETLOG") (Newman)"
  echo "baseline green: $DET_E2E; $DET_API"
else
  DET_E2E="FAILED — see $DETLOG"
  DET_API="FAILED — see $DETLOG"
  echo "WARNING: deterministic baseline FAILED (see $DETLOG). Continuing; the agent report must say so."
fi

echo "== 2/5 starting demo server =="
fuser -k 3000/tcp 2>/dev/null || true
sleep 1
npm run seed >/dev/null 2>&1
PORT=3000 nohup npm start > /tmp/ai-qa-server.log 2>&1 &
SERVER_PID=$!
for _ in $(seq 1 30); do
  if curl -sf -m 2 http://127.0.0.1:3000/health >/dev/null 2>&1; then break; fi
  sleep 1
done
curl -sf -m 2 http://127.0.0.1:3000/health >/dev/null 2>&1 || { echo "ERROR: demo server did not come up"; exit 1; }
echo "demo server up on :3000 (pid $SERVER_PID)"

echo "== 3/5 Postman CLI collection run =="
if postman collection run postman/qa-e2e-lab.collection.json \
    -e postman/staging.environment.json > "$POSTMANLOG" 2>&1; then
  POSTMAN_DUR="$(grep -E 'total run duration' "$POSTMANLOG" | sed 's/^ *//;s/|//g' | xargs)"
  POSTMAN_LINE="$(counts_from_log "$POSTMANLOG") ($POSTMAN_DUR)"
  echo "postman CLI green: $POSTMAN_LINE"
else
  POSTMAN_LINE="FAILED — see $POSTMANLOG"
  echo "WARNING: Postman CLI run FAILED (see $POSTMANLOG)."
fi

echo "== 4/5 AI agent exploration (opencode + Playwright MCP) =="
PROMPT_FILE="$(mktemp)"
sed -e "s|__REPORT_PATH__|$REPORT|g" \
    -e "s|__DATE__|$DATE|g" \
    -e "s|__DET_E2E__|$DET_E2E|g" \
    -e "s|__DET_API__|$DET_API|g" \
    -e "s|__POSTMAN_LINE__|$POSTMAN_LINE|g" \
    scripts/ai-qa-prompt.md > "$PROMPT_FILE"

# shellcheck disable=SC1091
source ~/.bashrc
timeout 900 ~/.opencode/bin/opencode run --auto -m gemini/gemini-3.5-flash-lite "$(cat "$PROMPT_FILE")" < /dev/null
AGENT_EXIT=$?
rm -f "$PROMPT_FILE"

if [ -f "$REPORT" ]; then
  echo "== exploration done: report at $REPORT (agent exit $AGENT_EXIT) =="
  grep -E '^## |^No issues|^# ' "$REPORT" | head -20
else
  echo "ERROR: agent finished (exit $AGENT_EXIT) but no report at $REPORT"
  exit 1
fi

echo "== 5/5 generate mode: agent writes specs, then clean re-run (no agent) =="
GEN_PROMPT_FILE="$(mktemp)"
sed -e "s|__REPORT_PATH__|$REPORT|g" \
    -e "s|__DATE__|$DATE|g" \
    scripts/ai-qa-generate-prompt.md > "$GEN_PROMPT_FILE"

# shellcheck disable=SC1091
source ~/.bashrc
timeout 900 ~/.opencode/bin/opencode run --auto -m gemini/gemini-3.5-flash-lite "$(cat "$GEN_PROMPT_FILE")" < /dev/null
GEN_EXIT=$?
rm -f "$GEN_PROMPT_FILE"
echo "generate agent exit $GEN_EXIT"

GENLOG="reports/generated-rerun-$DATE.log"
if [ -d e2e/ai-generated ] && [ -n "$(ls -A e2e/ai-generated 2>/dev/null)" ]; then
  npm run seed >/dev/null 2>&1
  if npx playwright test e2e/ai-generated/ --reporter=list > "$GENLOG" 2>&1; then
    GEN_RESULT="$(grep -oE '[0-9]+ passed' "$GENLOG" | head -1), exit 0"
    echo "generated specs clean re-run green: $GEN_RESULT"
  else
    GEN_RESULT="FAILED — see $GENLOG"
    echo "WARNING: generated specs clean re-run FAILED (see $GENLOG)."
  fi
else
  GEN_RESULT="no generated specs on disk — generate step produced none"
  echo "WARNING: $GEN_RESULT"
fi
{
  echo ""
  echo "## Clean re-run of generated specs (no agent, seeded)"
  echo "- Command: npm run seed && npx playwright test e2e/ai-generated/"
  echo "- Result: $GEN_RESULT"
} >> "$REPORT"

echo "== done: report at $REPORT (exploration exit $AGENT_EXIT, generate exit $GEN_EXIT) =="
