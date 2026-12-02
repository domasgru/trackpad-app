#!/bin/bash
# Every test of the package. With no arguments, in two processes: the modal session benches (`ModalSessions`) alone,
# then everything else. A real modal session nests the main run loop that every main-actor test shares; beside the
# other UI suites, which run in parallel in the same process, it was seen to end that loop, and Swift's async main then
# exits 0 mid-run: no summary, no failure, and the tests after it never ran.
#
# Each process must print a summary for every test run it starts, so an early exit fails here whatever ends it.
# Arguments, such as `--filter`, go to one `swift test` with the same check.
set -euo pipefail
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
cd "$(dirname "$0")/../LauncherKit"

log=$(mktemp -t launcherkit-tests)
trap 'rm -f "$log"' EXIT

run() {
  swift test "$@" 2>&1 | tee "$log"
  local started finished
  started=$(grep -c "Test run started" "$log" || true)
  finished=$(grep -c "Test run with" "$log" || true)
  if [ "$started" -ne "$finished" ]; then
    echo "test.sh: $((started - finished)) of $started test runs ended without a summary; their remaining tests never ran." >&2
    exit 1
  fi
}

if [ $# -gt 0 ]; then
  run "$@"
else
  run --skip ModalSessions
  run --skip-build --filter ModalSessions
fi
