# SecureWatch

**Linux Authentication Log Analyzer and Security Monitoring System**

SecureWatch is a menu-driven command-line application written in Bash. It reads Linux authentication logs, finds suspicious login activity, prints colored alerts and saves plain-text security reports.

This project is developed for **CSE 210: Operating Systems Lab**.

---

## Problem Statement

Servers that accept remote logins receive a constant stream of password-guessing attempts. Every attempt is recorded in the authentication log, but the log is long and difficult to read by hand. An administrator needs a quick way to answer questions such as:

- Which IP addresses are trying to guess passwords?
- Did any of those attempts succeed?
- Who logged in as root, or at unusual hours?
- Who used `sudo`, and did anyone fail to use it?

## Objectives

1. Analyze authentication logs automatically and summarize login activity.
2. Detect suspicious behavior: brute-force attacks, invalid usernames, logins after repeated failures, root logins and odd-hour logins.
3. Monitor a log file in real time and raise alerts as events happen.
4. Produce clear security reports and safe firewall suggestions.
5. Provide a simple, consistent terminal interface that works on common Linux distributions.

## Features

| # | Feature | Description |
|---|---|---|
| 1 | Log validation and information | Checks that the log exists, is readable and is not empty, then shows file details, record counts and the date range |
| 2 | Failed login analysis | Counts failed attempts, ranks source IP addresses and targeted usernames |
| 3 | Invalid user detection | Lists attempts that used usernames that do not exist on the server |
| 4 | Brute-force detection | Flags any IP whose failed attempts reach the configured threshold |
| 5 | Login after repeated failures | Processes events in time order and raises a critical alert when an IP logs in after reaching the threshold |
| 6 | Root login monitoring | Lists successful root logins; failed root attempts are reported separately |
| 7 | Odd-hour login detection | Lists successful logins inside a configurable time window (default 00:00 - 05:00) |
| 8 | Sudo activity monitoring | Lists commands run with sudo and failed sudo attempts |
| 9 | Security report | Saves a complete timestamped report in `reports/` |
| 10 | Real-time monitoring | Follows a log file with `tail -F` and prints alerts for new events |
| 11 | Firewall block suggestions | Shows ufw, firewalld or iptables commands for attacking IPs. **Commands are never executed.** |
| 12 | Menu and command-line options | Interactive menu plus `-f`, `-t`, `-r`, `-m`, `-n` and `-h` options |

## Technologies Used

- Bash 4.0 or newer
- Standard Linux tools: `grep`, `awk`, `sed`, `sort`, `uniq`, `cut`, `tail`, `head`, `wc`, `date`, `mktemp`, `find`
- ShellCheck for static analysis
- Git and GitHub for version control

## Requirements

- A Linux system such as Ubuntu, Debian, Linux Mint or Fedora
- Bash 4.0 or newer (`bash --version`)
- The tools listed above, which are installed by default on almost every distribution

## Installation

With Git:

```bash
git clone https://github.com/farihalubaba13/securewatch.git
cd securewatch
chmod +x securewatch.sh tests/run_tests.sh
```

Without Git: open the repository page, click **Code > Download ZIP**, then:

```bash
unzip securewatch-main.zip
cd securewatch-main
chmod +x securewatch.sh tests/run_tests.sh
```

## Folder Structure

```text
securewatch/
├── securewatch.sh          Main script: options, configuration, menu
├── config/
│   └── securewatch.conf    Settings: log file, threshold, odd-hour window
├── lib/
│   ├── utils.sh            Colors, messages, layout, validation, paths
│   ├── parser.sh           Converts raw log lines into event records
│   ├── analyzer.sh         Log details, failed logins, invalid users, root, odd hours, sudo
│   ├── detector.sh         Brute force, login after failures, suspicious IPs, overall summary
│   ├── monitor.sh          Real-time monitoring with tail -F
│   └── report.sh           Report generation and firewall suggestions
├── sample_logs/
│   └── auth_sample.log     Sample log with planned attack scenarios
├── reports/                Generated reports
├── tests/
│   └── run_tests.sh        Automated tests
├── screenshots/            Screenshots used in the project report
├── README.md
└── .gitignore
```

### How the modules work together

1. `securewatch.sh` finds the project folder, loads the modules and reads `config/securewatch.conf`.
2. `parser.sh` reads the log once and writes every login-related line as a tab-separated event record into a temporary file.
3. `analyzer.sh`, `detector.sh` and `report.sh` read only these event records, so every feature interprets a log line the same way.
4. `monitor.sh` uses the same parser on new lines as they arrive.

## How to Run

```bash
./securewatch.sh
```

or, without execute permission:

```bash
bash securewatch.sh
```

SecureWatch can be started from any folder; it finds its own files automatically.

## Menu Usage

```text
================================================================
                     S E C U R E W A T C H
     Linux Authentication Log Analyzer and Security Monitor
================================================================
    Log file                     : sample_logs/auth_sample.log
    Records loaded               : 44 login-related records
    Brute-force threshold        : 5 failed attempts
----------------------------------------------------------------

    1. Log Validation and Information
    2. Failed Login Analysis
    3. Invalid User Detection
    4. Brute-force Attack Detection
    5. Successful Login After Failures
    6. Root Login Monitoring
    7. Odd-Hour Login Detection
    8. Sudo Activity Monitoring
    9. Generate Security Report
   10. Real-Time Monitoring
   11. Firewall Block Suggestions
   12. Exit

================================================================
  Enter your choice [1-12]:
```

Type a number and press Enter. After each screen, press Enter to return to the menu. Option 1 also lets you load a different log file.

## Command-Line Options

| Option | Meaning |
|---|---|
| `-f FILE` | Analyze `FILE` instead of the log set in the configuration file |
| `-t NUMBER` | Failed attempts from one IP that count as brute force (1 - 999999) |
| `-r` | Generate a security report and exit |
| `-m` | Start real-time monitoring |
| `-n` | Turn off colored output |
| `-h` | Show help and exit |

Examples:

```bash
./securewatch.sh -h
./securewatch.sh -r
./securewatch.sh -t 3 -r
./securewatch.sh -f ~/Documents/F/auth_copy.log
./securewatch.sh -m -f sample_logs/live_demo.log
```

## Configuration

`config/securewatch.conf`:

| Setting | Default | Meaning |
|---|---|---|
| `LOG_FILE` | `sample_logs/auth_sample.log` | Log analyzed when `-f` is not used |
| `FAIL_THRESHOLD` | `5` | Failed attempts from one IP that trigger a brute-force alert |
| `ODD_HOUR_START` | `0` | Start of the odd-hour window (hour, 0-23) |
| `ODD_HOUR_END` | `5` | End of the odd-hour window (not included) |
| `REPORT_DIR` | `reports` | Folder for saved reports |
| `TOP_LIMIT` | `5` | Rows shown in ranked tables |
| `USE_COLOR` | `auto` | `auto`, `yes` or `no` |

Invalid values are replaced with the defaults and a warning is shown.

## Using a Real Authentication Log

| Distribution | Log file |
|---|---|
| Ubuntu, Debian, Linux Mint | `/var/log/auth.log` |
| Fedora, RHEL, CentOS | `/var/log/secure` |

These files are readable only by administrators. Do not run SecureWatch as root; analyze a copy instead:

```bash
sudo cp /var/log/auth.log ~/Documents/F/auth_copy.log
sudo chown "$USER": ~/Documents/F/auth_copy.log
./securewatch.sh -f ~/Documents/F/auth_copy.log
```

Some systems keep login records only in the systemd journal. Export them into a text file first:

```bash
sudo journalctl -t sshd -t sshd-session -t sudo -o short --no-pager > ~/Documents/F/journal_auth.log
./securewatch.sh -f ~/Documents/F/journal_auth.log
```

A desktop computer without an SSH server will contain few or no SSH login records. The sample log is provided so that every feature can be demonstrated on any computer.

## Sample Output

```text
----------------------------------------------------------------
 Brute-force Attack Detection
----------------------------------------------------------------
  Failure threshold              : 5 failed attempts from one IP

  [ALERT] Possible brute-force attack from 203.0.113.5
          12 failed attempts (threshold 5)
          First attempt: Nov 20 03:10:02   Last attempt: Nov 20 03:10:50

----------------------------------------------------------------
 Successful Login After Repeated Failures
----------------------------------------------------------------
  [CRITICAL] manal logged in from 192.0.2.44 after 8 failed attempts
             Login time: Nov 20 22:16:45
```

## Testing

```bash
bash tests/run_tests.sh
```

The script runs 19 automated checks (missing files, empty files, invalid thresholds, menu input, detection results, report creation, help text and Ctrl+C handling) and removes the reports it creates.

Static analysis:

```bash
shellcheck -x securewatch.sh lib/*.sh tests/run_tests.sh
```

## Team Members and Responsibilities

| Member | Student ID | Role | Responsibilities |
|---|---|---|---|
| Fariha Lubaba | 20255103240 | Team Leader and Lead Developer | Selected the topic and planned the project; developed the configuration, sample log and core modules (`utils.sh`, `parser.sh`, `analyzer.sh`, `detector.sh`, `monitor.sh`); wrote the test script and README; captured the project screenshots; managed the GitHub repository; supervised the team |
| Nawsheen Tabassum | 20255103206 | Developer | Developed the main program (`securewatch.sh`: menu, configuration loading, command-line options) and the report module (`report.sh`: security reports, firewall suggestions); tested all 12 features |
| Amena Begum Akhi | 20244103074 | Documentation and Testing | Wrote the project proposal; performed manual testing (T1–T12); wrote report sections 1–5 (title page to screenshots) |
| Samiha Hafsa Sneha | 20261103237 | Documentation and Testing | Performed manual testing (T1–T12); wrote report sections 6–10 (testing to conclusion) and prepared the final PDF report |

## Limitations

- Classic syslog timestamps do not include a year, so records are compared by their position in the file, not by full date.
- Only IPv4 addresses are extracted. Lines with IPv6 addresses are still counted, with the IP shown as `-`.
- Only password-based SSH failures (`Failed password`) are counted as failed logins.
- On real systems one failed sudo attempt can produce two log lines (a PAM line and a sudo summary line), so the failed sudo count can be higher than the number of attempts.
- Odd-hour detection uses a fixed daily window and does not consider time zones or user schedules.
- Real-time monitoring counts failures only from the moment monitoring starts.

## Future Improvements

- IPv6 address support
- CSV export of the event table
- Per-user login time profiles instead of one fixed odd-hour window
- Optional e-mail notification for critical alerts
- Reading the systemd journal directly
