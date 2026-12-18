# shellcheck shell=bash
# Sourced by the check steps. STEPS is toJSON(steps), so each scan is named by its step ID, which is also its category.
set +e -uo pipefail
FAILURES=0
TEST=

if [[ "${OSTYPE:-}" == msys* ]]; then
  jq() { command jq "$@" | tr -d '\r'; }
fi

# begin <test> <step>...: for a job with several tests. action-lab.mjs --test=<test> reads up to the RESULT line.
begin() { TEST="$1"; echo "TEST $*"; }
ok() { echo "  ok: $1"; }
fail() { echo "::error title=check${TEST:+ $TEST}::$1"; FAILURES=$((FAILURES + 1)); }
same() { if [ "$2" = "$3" ]; then ok "$1 is '$2'"; else fail "$1 is '$2', expected '$3'"; fi; }
check() { local name="$1"; shift; if "$@" > /dev/null 2>&1; then ok "$name"; else fail "$name"; fi; }
check_not() { local name="$1"; shift; if "$@" > /dev/null 2>&1; then fail "$name"; else ok "$name"; fi; }
at_least() { [ "$(printf '%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]; }

out() { jq -r --arg s "$1" --arg o "$2" '.[$s].outputs[$o] // ""' <<< "$STEPS"; }
outcome() { jq -r --arg s "$1" '.[$s].outcome' <<< "$STEPS"; }
expect_out() { same "$1: $2" "$(out "$1" "$2")" "$3"; }

# counts <step> <high> <medium> <low> <suppressed> <packages>
expect_counts() {
  expect_out "$1" high-count "$2"
  expect_out "$1" medium-count "$3"
  expect_out "$1" low-count "$4"
  expect_out "$1" total-count $(($2 + $3 + $4))
  expect_out "$1" suppressed-count "$5"
  expect_out "$1" packages-scanned "$6"
}
expect_passed() { same "$1: outcome" "$(outcome "$1")" success; expect_out "$1" result passed; }
# The step failed before the gate, without a SARIF file.
expect_error() { same "$1: outcome" "$(outcome "$1")" failure; expect_out "$1" result error; expect_out "$1" sarif-file ''; }

unix() { if command -v cygpath > /dev/null 2>&1; then cygpath -u "$1"; else printf '%s' "$1"; fi; }
TEMP_DIR="$(unix "$RUNNER_TEMP")"
TOOLS="$TEMP_DIR/scan-ballerina-tools"
work() { ls -d "$TEMP_DIR/scan-ballerina-$1-"* | head -n1; }
sarif() { unix "$(out "$1" sarif-file)"; }
# The findings of a step as "rule path", sorted; suppressed ones end with " suppressed".
findings() {
  jq -r '.runs[0].results[] | "\(.ruleId) \(.locations[0].physicalLocation.artifactLocation.uri)"
    + (if (.suppressions // []) | length > 0 then " suppressed" else "" end)' "$(sarif "$1")" | sort
}
expect_findings() { same "$1: findings" "$(findings "$1" | paste -sd, -)" "$2"; }
rules() { jq -r '[.runs[0].results[].ruleId] | unique | join(",")' "$(sarif "$1")"; }

bal_version() { { bal version 2> /dev/null || bal.bat version; } | tr -d '\r' | sed -n 's/^Ballerina \([0-9][^ ]*\).*/\1/p'; }
active_tool() {
  { bal tool list 2> /dev/null || bal.bat tool list; } | tr -d '\r' | awk -F'|' '$2 ~ /^ *scan *$/ {
    match($3, /[0-9]+\.[0-9]+\.[0-9]+[^ ]*/); v = substr($3, RSTART, RLENGTH); if ($3 ~ /\*/) a = v; else if (f == "") f = v }
    END { print (a != "" ? a : f) }'
}
nothing_downloaded() { [ ! -d "$TOOLS" ] && ! command -v bal && ! command -v bal.bat; }
# .gitignore hides these, so they are looked for by name.
expect_clean() {
  same "changed files under packages/" "$(git status --porcelain -- packages | paste -sd, -)" ''
  same "files left by the scan" "$(find packages \( -name .scannerwork -o -name 'sonar-handoff*' -o -name .scan-ballerina.Scan.toml \
    -o -name ballerina-static-code-analysis-results.json \) | paste -sd, -)" ''
}
finish() {
  if [ "$FAILURES" -eq 0 ]; then echo "RESULT: ok"; else echo "RESULT: $FAILURES check(s) failed"; exit 1; fi
}
