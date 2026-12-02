#!/usr/bin/env bash

# monitor.sh - Monitors a log file in real time using tail -F.
# Reports new login events as soon as they are added to the log file.

# Continues monitoring until the user presses Ctrl+C.
start_monitor() {
    local file="$1"

    # The file can be empty because we only wait for new lines to be added.
    validate_log_file "$file" yes || return 1

    print_section "Real-Time Monitoring"
    print_kv "Watching file" "$(short_path "$file")"
    print_kv "Failure threshold" "$FAIL_THRESHOLD"
    print_kv "Odd-hour window" "$(printf '%02d:00 - %02d:00' "$ODD_HOUR_START" "$ODD_HOUR_END")"
    printf '\n'
    msg_info "Waiting for new log entries. Press Ctrl+C to stop."
    printf '\n'

    # Ctrl+C stops tail and the reading loop.
    # This trap allows SecureWatch to continue running instead of closing immediately.
    trap 'printf "\n"' INT

    # -n 0: Skip all existing lines in the file.
    # -F: Continue monitoring the file even if it is recreated.
    tail -n 0 -F -- "$file" 2>/dev/null | watch_live_events

    trap - INT
    printf '%s' "$C_RESET"
    msg_info "Monitoring stopped."
}

# Reads new log lines from standard input and displays an alert for each login-related event.
# Failure counters start from zero each time monitoring begins.
watch_live_events() {
    local line count
    local -A live_failures=()

    while IFS= read -r line; do
        line="${line%$'\r'}"
        parse_line "$line" || continue

        case "$EV_TYPE" in
            FAILED)
                if [[ $EV_IP == "-" ]]; then
                    msg_warn "$EV_TIME  Failed login for $EV_USER (source address not recorded)"
                    continue
                fi
                count=$(( ${live_failures[$EV_IP]:-0} + 1 ))
                live_failures[$EV_IP]=$count

                if [[ $EV_DETAIL == "invalid" ]]; then
                    msg_warn "$EV_TIME  Failed login for invalid user $EV_USER from $EV_IP (attempt $count)"
                else
                    msg_warn "$EV_TIME  Failed login for $EV_USER from $EV_IP (attempt $count)"
                fi

                if (( count == FAIL_THRESHOLD )); then
                    msg_alert "$EV_TIME  Brute-force threshold reached: $EV_IP has $count failed attempts"
                fi
                ;;
            ACCEPTED)
                count=${live_failures[$EV_IP]:-0}
                if (( count >= FAIL_THRESHOLD )); then
                    msg_critical "$EV_TIME  $EV_USER logged in from $EV_IP after $count failed attempts"
                elif [[ $EV_USER == "root" ]]; then
                    msg_alert "$EV_TIME  Successful root login from $EV_IP"
                else
                    msg_success "$EV_TIME  Successful login: $EV_USER from $EV_IP ($EV_DETAIL)"
                fi
                if is_odd_hour "$EV_TIME"; then
                    msg_warn "$EV_TIME  This login happened inside the odd-hour window"
                fi
                live_failures[$EV_IP]=0
                ;;
            SUDO_CMD)
                msg_info "$EV_TIME  $EV_USER ran with sudo: $EV_COMMAND"
                ;;
            SUDO_FAIL)
                msg_warn "$EV_TIME  Failed sudo attempt by $EV_USER ($EV_DETAIL)"
                ;;
        esac
    done
}
