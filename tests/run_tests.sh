#!/usr/bin/env bash

# run_tests.sh - Runs automated tests for SecureWatch.
# Each test runs the actual program and checks its output and exit code.

# Usage (from the project folder): bash tests/run_tests.sh

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$TEST_DIR")"
APP="$PROJECT_ROOT/securewatch.sh"
SAMPLE_LOG="$PROJECT_ROOT/sample_logs/auth_sample.log"
REPORT_DIR="$PROJECT_ROOT/reports"

PASSED=0
FAILED=0

if [[ -t 1 ]]; then
    GREEN=$'\033[32m'
    RED=$'\033[31m'
    BOLD=$'\033[1m'
    RESET=$'\033[0m'
else
    GREEN="" RED="" BOLD="" RESET=""
fi

# Stores temporary test files.
# The marker file helps identify and remove only the reports created during testing.
WORK_DIR=$(mktemp -d)
MARKER="$WORK_DIR/start_marker"
touch "$MARKER"

# shellcheck disable=SC2317,SC2329  # called by the EXIT trap 
cleanup() {
    find "$REPORT_DIR" -maxdepth 1 -name 'securewatch_*' -newer "$MARKER" -delete 2>/dev/null
    rm -rf -- "$WORK_DIR"
}
trap cleanup EXIT

# Records and prints the result of one test.
# Usage: record_result <id> <description> <0 for pass, 1 for fail> [details]
record_result() {
    local id="$1" description="$2" result="$3" details="${4:-}"

    if (( result == 0 )); then
        PASSED=$(( PASSED + 1 ))
        printf '  %s[PASS]%s %-4s %s\n' "$GREEN" "$RESET" "$id" "$description"
    else
        FAILED=$(( FAILED + 1 ))
        printf '  %s[FAIL]%s %-4s %s\n' "$RED" "$RESET" "$id" "$description"
        if [[ -n $details ]]; then
            printf '         %s\n' "$details"
        fi
    fi
}

# Runs a command and checks its exit code and output.
# Usage: check <id> <description> <expected exit code> <pattern> <command...>
check() {
    local id="$1" description="$2" expected_status="$3" pattern="$4"
    local output status
    shift 4

    output=$("$@" 2>&1)
    status=$?

    if (( status != expected_status )); then
        record_result "$id" "$description" 1 "Expected exit code $expected_status, got $status"
    elif ! grep -qE -- "$pattern" <<< "$output"; then
        record_result "$id" "$description" 1 "Expected output matching: $pattern"
    else
        record_result "$id" "$description" 0
    fi
}

# Sends menu choices to the program as if the user typed them.
# Usage: run_menu "4" -> selects option 4, presses Enter, then selects 12 (Exit).
# shellcheck disable=SC2317,SC2329  # called through check()
run_menu() {
    printf '%s\n\n12\n' "$1" | bash "$APP" -n
}

# T12 requires a real Ctrl+C, so we send the INT signal to the monitor's entire process group.
# This simulates how a terminal handles Ctrl+C.
test_monitor_interrupt() {
    local live_log="$WORK_DIR/live.log" output="$WORK_DIR/monitor.out" pid status

    : > "$live_log"

    set -m
    bash "$APP" -n -m -f "$live_log" > "$output" 2>&1 &
    pid=$!
    set +m

    sleep 2
    echo "Nov 26 10:00:00 srv01 sshd[4242]: Failed password for root from 203.0.113.99 port 51000 ssh2" >> "$live_log"
    sleep 1
    kill -INT -- "-$pid" 2>/dev/null
    wait "$pid"
    status=$?

    if (( status == 0 )) && grep -q "203.0.113.99" "$output" && grep -q "Monitoring stopped" "$output"; then
        record_result "T12" "Ctrl+C stops real-time monitoring cleanly" 0
    else
        record_result "T12" "Ctrl+C stops real-time monitoring cleanly" 1 "Exit code $status. Output saved in the test folder."
    fi
}



printf '\n%sSecureWatch automated tests%s\n' "$BOLD" "$RESET"
printf '%s\n\n' "----------------------------------------------------------------"

if [[ ! -f $APP || ! -f $SAMPLE_LOG ]]; then
    printf '  %s[FAIL]%s securewatch.sh or the sample log is missing.\n' "$RED" "$RESET"
    exit 1
fi

check "T1" "Valid sample log produces a summary" 0 \
    "Overall risk level +: HIGH" \
    bash "$APP" -n -r -f "$SAMPLE_LOG"

check "T2" "Missing log file shows a clear error" 1 \
    "Log file not found" \
    bash "$APP" -n -r -f "$WORK_DIR/missing.log"

: > "$WORK_DIR/empty.log"
check "T3" "Empty log file shows a warning" 1 \
    "The log file is empty" \
    bash "$APP" -n -r -f "$WORK_DIR/empty.log"

check "T4a" "Threshold 'abc' is rejected" 2 \
    "Invalid threshold 'abc'" \
    bash "$APP" -n -t abc -r

check "T4b" "Threshold '-3' is rejected" 2 \
    "Invalid threshold '-3'" \
    bash "$APP" -n -t -3 -r

check "T5" "Brute-force alert for 203.0.113.5 (12 failures)" 0 \
    "Possible brute-force attack from 203\.0\.113\.5" \
    run_menu 4

check "T5b" "Alert shows 12 failed attempts and threshold 5" 0 \
    "12 failed attempts \(threshold 5\)" \
    run_menu 4

check "T6" "Critical alert for login after 8 failures" 0 \
    "CRITICAL\] manal logged in from 192\.0\.2\.44 after 8 failed attempts" \
    run_menu 5

check "T7" "Successful root login is listed" 0 \
    "03:14:22 +root +10\.0\.0\.25" \
    run_menu 6

check "T8" "Login at 03:14 is reported as odd-hour" 0 \
    "Nov 20 +03:14:22 +root" \
    run_menu 7

check "T9" "Invalid menu choice shows an error" 0 \
    "Invalid choice '99'" \
    run_menu 99

before=$(find "$REPORT_DIR" -maxdepth 1 -name 'securewatch_report_*.txt' | wc -l)
bash "$APP" -n -r > /dev/null 2>&1
after=$(find "$REPORT_DIR" -maxdepth 1 -name 'securewatch_report_*.txt' | wc -l)
if (( after == before + 1 )); then
    record_result "T10" "Report is saved with a timestamped name" 0
else
    record_result "T10" "Report is saved with a timestamped name" 1 "Reports before: $before, after: $after"
fi

check "T11" "Option -h shows the help text" 0 \
    "^Usage: " \
    bash "$APP" -h

test_monitor_interrupt

check "T13" "Invalid usernames are counted separately (8)" 0 \
    "8 failed attempts used usernames that do not exist" \
    run_menu 3

check "T14" "Both failed sudo attempts are found" 0 \
    "Failed sudo attempts +: 2" \
    run_menu 8

check "T15" "Block suggestions are only displayed" 0 \
    "never runs these commands" \
    run_menu 11

printf '%s\n' "Nov 20 10:00:00 srv01 sshd[1]: Failed password for root from 198.51.100.9 port 22 ssh2" > "$WORK_DIR/one.log"
check "T16" "Threshold from -t is used (1 failure, -t 1)" 0 \
    "Brute-force sources +: 1" \
    bash "$APP" -n -r -t 1 -f "$WORK_DIR/one.log"

printf '%s\n' "2026-11-25T03:12:44.512094+06:00 laptop sshd-session[2201]: Failed password for invalid user admin from 198.51.100.23 port 51022 ssh2" > "$WORK_DIR/iso.log"
check "T17" "Modern ISO timestamp format is understood" 0 \
    "Invalid user attempts +: 1" \
    bash "$APP" -n -r -f "$WORK_DIR/iso.log"



printf '\n%s\n' "----------------------------------------------------------------"
printf '  Results: %s%d passed%s, %s%d failed%s\n\n' \
    "$GREEN" "$PASSED" "$RESET" "$RED" "$FAILED" "$RESET"

if (( FAILED > 0 )); then
    exit 1
fi
exit 0
