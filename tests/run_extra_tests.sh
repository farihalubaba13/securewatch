#!/usr/bin/env bash
# Extra tests: option errors and edge cases.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/securewatch.sh"
WORK_DIR=$(mktemp -d)
touch "$WORK_DIR/marker"
FAILED=0

cleanup() {
    find "$ROOT/reports" -maxdepth 1 -name 'securewatch_*' -newer "$WORK_DIR/marker" -delete 2>/dev/null
    rm -rf -- "$WORK_DIR"
}
trap cleanup EXIT

# Usage: check <description> <expected exit code> <pattern> <command...>
check() {
    local desc="$1" want="$2" pattern="$3" output status
    shift 3
    output=$("$@" 2>&1); status=$?
    if (( status == want )) && grep -qE -- "$pattern" <<< "$output"; then
        echo "[PASS] $desc"
    else
        echo "[FAIL] $desc (exit $status, expected $want and: $pattern)"; FAILED=1
    fi
}

# Usage: make_log <file> <number of failed logins>
make_log() {
    local i
    for (( i = 1; i <= $2; i++ )); do
        echo "Nov 20 10:00:0$i srv01 sshd[$i]: Failed password for root from 198.51.100.9 port 22 ssh2"
    done > "$1"
}

check "Unknown option"         2 "Unknown option: -z"        bash "$APP" -n -z
check "-f without a value"     2 "Option -f needs a value"   bash "$APP" -n -f
check "-t without a value"     2 "Option -t needs a value"   bash "$APP" -n -t
check "-r with -m"             2 "cannot be used together"   bash "$APP" -n -r -m
check "Extra argument"         2 "Unexpected argument"       bash "$APP" -n hello
check "Threshold 0"            2 "Invalid threshold '0'"     bash "$APP" -n -t 0 -r
check "Threshold too large"    2 "Invalid threshold"         bash "$APP" -n -t 1000000 -r

make_log "$WORK_DIR/four.log" 4
make_log "$WORK_DIR/five.log" 5
check "4 failures, no brute force" 0 "Brute-force sources +: 0" bash "$APP" -n -r -t 5 -f "$WORK_DIR/four.log"
check "5 failures, brute force"    0 "Brute-force sources +: 1" bash "$APP" -n -r -t 5 -f "$WORK_DIR/five.log"

cp "$WORK_DIR/five.log" "$WORK_DIR/my log.log"
check "Path with spaces"       0 "Brute-force sources +: 1"  bash "$APP" -n -r -f "$WORK_DIR/my log.log"

exit "$FAILED"
