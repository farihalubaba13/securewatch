#!/usr/bin/env bash

# SecureWatch - Linux Authentication Log Analyzer and Security Monitor
# CSE 210: Operating Systems Lab - Bash Project
#
# Main script: Loads the configuration and modules from lib/.
# Handles command-line options and starts the interactive menu.
#
# Usage: ./securewatch.sh [-f log_file] [-t threshold] [-r | -m] [-n] [-h]

# Stops the script with a clear message if it is run with sh instead of bash.
if [ -z "${BASH_VERSION:-}" ]; then
    echo "SecureWatch must be run with Bash. Try: bash securewatch.sh" >&2
    exit 1
fi
if (( BASH_VERSINFO[0] < 4 )); then
    echo "SecureWatch needs Bash 4.0 or newer. Your version is $BASH_VERSION." >&2
    exit 1
fi

APP_VERSION="1.0"

# The project folder is the folder that contains this script. Finding it
# this way lets SecureWatch run correctly from any working directory.
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$PROJECT_ROOT/config/securewatch.conf"

for module in utils parser analyzer detector monitor report; do
    module_path="$PROJECT_ROOT/lib/$module.sh"
    if [[ ! -r $module_path ]]; then
        echo "SecureWatch cannot start: missing file $module_path" >&2
        exit 1
    fi
    # shellcheck source=/dev/null
    source "$module_path"
done


# Program state


ACTION="menu"        # menu, report or monitor
CLI_LOG_FILE=""      # log file given with -f
CLI_THRESHOLD=""     # threshold given with -t
LOG_LOADED=0         # 1 after a log file has been loaded successfully
# shellcheck disable=SC2034  # TOTAL_LINES is read in lib/analyzer.sh and lib/report.sh
TOTAL_LINES=0
TOTAL_RECORDS=0
EVENTS_FILE=""       # temporary file holding the parsed event table


# Configuration


# Loads config/securewatch.conf and replaces invalid values with defaults.
load_config() {
    LOG_FILE="sample_logs/auth_sample.log"
    FAIL_THRESHOLD=5
    ODD_HOUR_START=0
    ODD_HOUR_END=5
    REPORT_DIR="reports"
    TOP_LIMIT=5
    USE_COLOR="auto"

    if [[ -r $CONFIG_FILE ]]; then
        # shellcheck source=/dev/null
        source "$CONFIG_FILE"
    else
        msg_warn "Configuration file not found. Default settings will be used."
    fi

    setup_colors

    if [[ $USE_COLOR != "auto" && $USE_COLOR != "yes" && $USE_COLOR != "no" ]]; then
        msg_warn "USE_COLOR must be auto, yes or no. Using auto."
        USE_COLOR="auto"
        setup_colors
    fi
    if ! is_positive_integer "$FAIL_THRESHOLD"; then
        msg_warn "FAIL_THRESHOLD '$FAIL_THRESHOLD' is not a positive whole number. Using 5."
        FAIL_THRESHOLD=5
    fi
    if ! is_positive_integer "$TOP_LIMIT"; then
        msg_warn "TOP_LIMIT '$TOP_LIMIT' is not a positive whole number. Using 5."
        TOP_LIMIT=5
    fi
    if ! is_valid_hour "$ODD_HOUR_START" || ! is_valid_hour "$ODD_HOUR_END"; then
        msg_warn "ODD_HOUR_START and ODD_HOUR_END must be hours from 0 to 23. Using 0 and 5."
        ODD_HOUR_START=0
        ODD_HOUR_END=5
    fi

    # Remove leading zeros, so "05" is stored as 5.
    ODD_HOUR_START=$(( 10#$ODD_HOUR_START ))
    ODD_HOUR_END=$(( 10#$ODD_HOUR_END ))
    if (( ODD_HOUR_START == ODD_HOUR_END )); then
        msg_warn "ODD_HOUR_START and ODD_HOUR_END cannot be equal. Using 0 and 5."
        ODD_HOUR_START=0
        ODD_HOUR_END=5
    fi

    LOG_FILE=$(resolve_project_path "$LOG_FILE")
    REPORT_DIR=$(resolve_project_path "$REPORT_DIR")
}


# Command-line options


show_help() {
    cat <<EOF
SecureWatch $APP_VERSION - Linux Authentication Log Analyzer and Security Monitor

Usage: ./securewatch.sh [options]

Without options, SecureWatch opens the interactive menu.

Options:
  -f FILE     Analyze FILE instead of the log set in the config file
  -t NUMBER   Failed attempts from one IP that count as brute force
              (current value: $FAIL_THRESHOLD)
  -r          Generate a security report and exit
  -m          Watch the log file for new entries (real-time monitoring)
  -n          Turn off colored output
  -h          Show this help and exit

Examples:
  ./securewatch.sh
  ./securewatch.sh -f ~/Documents/F/auth_copy.log
  ./securewatch.sh -t 3 -r
  ./securewatch.sh -m -f sample_logs/live_demo.log
EOF
}

# Remembers the requested action and rejects -r and -m used together.
set_action() {
    if [[ $ACTION != "menu" && $ACTION != "$1" ]]; then
        msg_error "Options -r and -m cannot be used together."
        exit 2
    fi
    ACTION="$1"
}

parse_args() {
    local option

    while getopts ":f:t:rmnh" option; do
        case "$option" in
            f) CLI_LOG_FILE="$OPTARG" ;;
            t) CLI_THRESHOLD="$OPTARG" ;;
            r) set_action "report" ;;
            m) set_action "monitor" ;;
            n) USE_COLOR="no" ;;
            h) show_help; exit 0 ;;
            :)
                msg_error "Option -$OPTARG needs a value."
                msg_info "Run ./securewatch.sh -h to see how to use it."
                exit 2
                ;;
            \?)
                msg_error "Unknown option: -$OPTARG"
                msg_info "Run ./securewatch.sh -h to see the available options."
                exit 2
                ;;
        esac
    done
    shift $(( OPTIND - 1 ))

    if (( $# > 0 )); then
        msg_error "Unexpected argument: $1"
        msg_info "Use -f before a log file name, for example: ./securewatch.sh -f $1"
        exit 2
    fi

    setup_colors

    if [[ -n $CLI_THRESHOLD ]]; then
        if ! is_positive_integer "$CLI_THRESHOLD"; then
            msg_error "Invalid threshold '$CLI_THRESHOLD'. Use a whole number from 1 to 999999."
            exit 2
        fi
        FAIL_THRESHOLD=$CLI_THRESHOLD
    fi
    if [[ -n $CLI_LOG_FILE ]]; then
        LOG_FILE=$(clean_path_input "$CLI_LOG_FILE")
    fi
}


# Menu


show_menu() {
    local status

    print_banner
    if (( LOG_LOADED == 1 )); then
        status="$TOTAL_RECORDS login-related records"
        print_kv "  Log file" "$(short_path "$LOG_FILE")"
        print_kv "  Records loaded" "$status"
    else
        printf '  %-31s: %s%s%s\n' "  Log file" "$C_YELLOW" "none loaded (use option 1)" "$C_RESET"
    fi
    print_kv "  Brute-force threshold" "$FAIL_THRESHOLD failed attempts"
    print_rule "-" "$C_CYAN"

    printf '\n'
    printf '   %s 1.%s Log Validation and Information\n'   "$C_CYAN" "$C_RESET"
    printf '   %s 2.%s Failed Login Analysis\n'            "$C_CYAN" "$C_RESET"
    printf '   %s 3.%s Invalid User Detection\n'           "$C_CYAN" "$C_RESET"
    printf '   %s 4.%s Brute-force Attack Detection\n'     "$C_CYAN" "$C_RESET"
    printf '   %s 5.%s Successful Login After Failures\n'  "$C_CYAN" "$C_RESET"
    printf '   %s 6.%s Root Login Monitoring\n'            "$C_CYAN" "$C_RESET"
    printf '   %s 7.%s Odd-Hour Login Detection\n'         "$C_CYAN" "$C_RESET"
    printf '   %s 8.%s Sudo Activity Monitoring\n'         "$C_CYAN" "$C_RESET"
    printf '   %s 9.%s Generate Security Report\n'         "$C_CYAN" "$C_RESET"
    printf '   %s10.%s Real-Time Monitoring\n'             "$C_CYAN" "$C_RESET"
    printf '   %s11.%s Firewall Block Suggestions\n'       "$C_CYAN" "$C_RESET"
    printf '   %s12.%s Exit\n'                             "$C_CYAN" "$C_RESET"
    printf '\n'
    print_rule "=" "$C_CYAN"
}

# Runs one analysis feature, but only when a log file is loaded.
run_feature() {
    clear_screen
    if (( LOG_LOADED == 0 )); then
        msg_error "No log file is loaded. Use option 1 to choose a log file."
    else
        "$1"
    fi
    pause
}

# Option 1: shows details of the current log and lets the user load another one.
menu_log_info() {
    local new_path

    clear_screen
    if (( LOG_LOADED == 1 )); then
        show_log_info
    else
        print_section "Log Validation and Information"
        msg_warn "No log file is loaded at the moment."
    fi

    printf '\n  Enter another log file path, or press Enter to keep the current one:\n  > '
    read -r new_path || return 0
    new_path=$(clean_path_input "$new_path")

    if [[ -n $new_path ]]; then
        if load_log "$new_path"; then
            msg_success "Loaded $(short_path "$LOG_FILE") ($TOTAL_RECORDS login-related records)."
        elif (( LOG_LOADED == 1 )); then
            msg_info "The previous log file is still in use."
        fi
    fi
}

# Option 10: asks which file to watch, then starts monitoring.
menu_monitor() {
    local target

    clear_screen
    printf '\n  File to watch (press Enter for %s):\n  > ' "$(short_path "$LOG_FILE")"
    read -r target || return 0
    target=$(clean_path_input "$target")
    if [[ -z $target ]]; then
        target="$LOG_FILE"
    fi
    start_monitor "$target"
}

run_menu() {
    local choice

    while true; do
        clear_screen
        show_menu
        printf '  %sEnter your choice [1-12]:%s ' "$C_BOLD" "$C_RESET"

        # read fails when input ends (Ctrl+D); exit instead of looping forever.
        if ! read -r choice; then
            printf '\n'
            exit 0
        fi

        case "$choice" in
            1)  menu_log_info; pause ;;
            2)  run_feature show_failed_summary ;;
            3)  run_feature show_invalid_users ;;
            4)  run_feature show_bruteforce ;;
            5)  run_feature show_success_after_failure ;;
            6)  run_feature show_root_logins ;;
            7)  run_feature show_odd_hour_logins ;;
            8)  run_feature show_sudo_activity ;;
            9)  run_feature generate_report ;;
            10)
                menu_monitor
                # Monitoring uses its own Ctrl+C handler, so restore the menu's handler.
                trap handle_interrupt INT
                pause
                ;;
            11) run_feature show_block_suggestions ;;
            12)
                printf '\n'
                msg_success "Thank you for using SecureWatch."
                exit 0
                ;;
            *)
                msg_error "Invalid choice '$choice'. Please enter a number from 1 to 12."
                pause
                ;;
        esac
    done
}


# Start and exit


# Runs automatically when the program exits, for any reason.
cleanup() {
    if [[ -n $EVENTS_FILE && -f $EVENTS_FILE ]]; then
        rm -f -- "$EVENTS_FILE"
    fi
    printf '%s' "${C_RESET:-}"
}

# Runs when Ctrl+C is pressed in the menu.
handle_interrupt() {
    printf '\n'
    msg_info "Interrupted. Closing SecureWatch."
    exit 130
}

main() {
    setup_colors
    check_dependencies || exit 1
    load_config
    parse_args "$@"

    EVENTS_FILE=$(mktemp "${TMPDIR:-/tmp}/securewatch.XXXXXX") || {
        msg_error "Could not create a temporary file."
        exit 1
    }
    trap cleanup EXIT

    case "$ACTION" in
        report)
            load_log "$LOG_FILE" || exit 1
            generate_report || exit 1
            show_overall_summary
            ;;
        monitor)
            start_monitor "$LOG_FILE" || exit 1
            ;;
        menu)
            trap handle_interrupt INT
            if ! load_log "$LOG_FILE"; then
                msg_warn "SecureWatch will start without a loaded log file."
                pause
            fi
            run_menu
            ;;
    esac
}

main "$@"
