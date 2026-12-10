# SecureWatch

**Linux Authentication Log Analyzer and Security Monitoring System**

SecureWatch is a menu-based command-line application developed using Bash. It reads Linux authentication logs, finds suspicious login activities, shows colored alerts, and saves security reports as text files.

This project was developed for **CSE 210: Operating Systems Lab**.

---

## Problem Statement

Servers that allow remote logins often receive many password-guessing attempts. Each attempt is saved in the authentication log, but these logs are usually long and difficult to read manually.

An administrator needs a simple way to answer questions like:

- Which IP addresses are trying to guess passwords?
- Did any of these attempts succeed?
- Who logged in as root, or at unusual hours?
- Who used `sudo`, and were there any failed attempts?

## Objectives

1. Automatically analyze authentication logs and show a summary of login activities.
2. Find suspicious activities such as brute-force attacks, invalid usernames, successful logins after repeated failures, root logins, and logins at unusual hours.
3. Monitor log files in real time and show alerts when new events happen.
4. Create clear security reports and suggest firewall commands for suspicious IP addresses.
5. Provide a simple and consistent terminal interface that works on common Linux distributions.

## Features

| # | Feature | Description |
|---|---|---|
| 1 | Log validation and information | Checks whether the log file exists, can be read, and is not empty. It also shows file details, record counts, and the date range. |
| 2 | Failed login analysis | Counts failed login attempts and shows the most active source IP addresses and targeted usernames. |
| 3 | Invalid user detection | Shows login attempts made with usernames that do not exist on the server. |
| 4 | Brute-force detection | Finds IP addresses that have reached the configured number of failed login attempts. |
| 5 | Login after repeated failures | Checks events in time order and shows a critical alert if an IP address logs in after reaching the failure limit. |
| 6 | Root login monitoring | Shows successful root logins. Failed root login attempts are shown separately. |
| 7 | Odd-hour login detection | Shows successful logins within a selected time period. The default period is 00:00 - 05:00. |
| 8 | Sudo activity monitoring | Shows commands run with sudo and failed sudo attempts. |
| 9 | Security report | Creates a complete security report with a timestamp and saves it in the `reports/` folder. |
| 10 | Real-time monitoring | Uses `tail -F` to watch a log file and shows alerts when new events appear. Press Ctrl+C to stop. |
| 11 | Firewall block suggestions | Shows ufw, firewalld, or iptables commands for suspicious IP addresses. These commands are never executed automatically. |
| 12 | Menu and command-line options | Provides an interactive menu and supports the `-f`, `-t`, `-r`, `-m`, `-n`, and `-h` options. |

## Technologies Used

- Bash 4.0 or newer
- Standard Linux tools: `grep`, `awk`, `sed`, `sort`, `uniq`, `cut`, `tr`, `tail`, `head`, `wc`, `date`, `mktemp`, `find`
- ShellCheck for checking the code
- GitHub for storing and sharing the project

## Requirements

- A Linux system such as Ubuntu, Debian, Linux Mint, or Fedora
- Bash 4.0 or newer (`bash --version`)
- The tools listed above, which are already available on almost all Linux distributions

## Installation

**Using Git:**

```bash
git clone https://github.com/farihalubaba13/securewatch.git
cd securewatch
chmod +x securewatch.sh tests/run_tests.sh
```

**Without Git:**

Open the repository page, click **Code > Download ZIP**, and then run these commands in the folder where the ZIP file was saved:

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
│   ├── run_tests.sh        Automated tests
│   └── manual_tests.md     Manual test cases and results (T1-T17)
├── screenshots/            Screenshots used in the project report
├── docs/                   Project proposal and project report (PDF)
│   ├── SecureWatch_Project_Proposal.pdf
│   └── SecureWatch_Project_Report.pdf
├── README.md
└── .gitignore
├── README.md
└── .gitignore
```

### How the Modules Work Together

1. `securewatch.sh` finds the project folder, loads the modules, and reads the settings from `config/securewatch.conf`.
2. `parser.sh` reads the log file once and saves every login-related line as a tab-separated event record in a temporary file.
3. `analyzer.sh`, `detector.sh`, and `report.sh` read these event records. Because of this, every feature understands the log data in the same way.
4. `monitor.sh` uses the same parser to process new log lines as they appear.

## How to Run

```bash
./securewatch.sh
```

Or, if the file does not have execute permission:

```bash
bash securewatch.sh
```

SecureWatch can be started from any folder because it automatically finds its own project files.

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

Enter a number and press Enter to select an option. After viewing each screen, press Enter to return to the main menu.

Option 1 also allows users to load a different log file.

## Command-Line Options

| Option | Meaning |
|---|---|
| `-f FILE` | Uses `FILE` for analysis instead of the log file set in the configuration. |
| `-t NUMBER` | Sets the number of failed attempts from one IP address that counts as a brute-force attack (1 - 999999). |
| `-r` | Creates a security report and then exits. |
| `-m` | Starts real-time monitoring. |
| `-n` | Turns off colored output. |
| `-h` | Shows help information and exits. |

**Examples:**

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
| `LOG_FILE` | `sample_logs/auth_sample.log` | The log file used for analysis when `-f` is not given. |
| `FAIL_THRESHOLD` | `5` | The number of failed attempts from one IP address needed to show a brute-force alert. |
| `ODD_HOUR_START` | `0` | The starting hour of the odd-hour time period (0-23). |
| `ODD_HOUR_END` | `5` | The ending hour of the odd-hour time period. This hour is not included. |
| `REPORT_DIR` | `reports` | The folder where security reports are saved. |
| `TOP_LIMIT` | `5` | The number of rows shown in ranked tables. |
| `USE_COLOR` | `auto` | Controls colored output using `auto`, `yes`, or `no`. |

If any setting has an invalid value, the program uses the default value and shows a warning.

## Using a Real Authentication Log

| Distribution | Log file |
|---|---|
| Ubuntu, Debian, Linux Mint | `/var/log/auth.log` |
| Fedora, RHEL, CentOS | `/var/log/secure` |

These files can only be read by administrators. Do not run SecureWatch as root. Instead, make a copy of the log file and analyze that copy:

```bash
sudo cp /var/log/auth.log ~/Documents/F/auth_copy.log
sudo chown "$USER": ~/Documents/F/auth_copy.log
./securewatch.sh -f ~/Documents/F/auth_copy.log
```

Some Linux systems save login records only in the systemd journal. In that case, first export the records into a text file:

```bash
sudo journalctl -t sshd -t sshd-session -t sudo -o short --no-pager > ~/Documents/F/journal_auth.log
./securewatch.sh -f ~/Documents/F/journal_auth.log
```

A desktop computer without an SSH server may have very few or no SSH login records. The sample log is included so that all features can be demonstrated on any computer.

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

## Screenshots

**Main menu**

![Main menu](screenshots/02_menu.png)

**Brute-force attack detection**

![Brute-force detection](screenshots/06_bruteforce.png)

**Successful login after repeated failures**

![Login after failures](screenshots/07_login_after_failures.png)

**Real-time monitoring**

![Real-time monitoring](screenshots/12_monitoring.png)

**Automated tests**

![Automated tests](screenshots/19_automated_tests.png)

All other screenshots are available in the [`screenshots/`](screenshots/) folder.

## Testing

```bash
bash tests/run_tests.sh
```

The test script runs 19 automated checks. These checks cover missing files, empty files, invalid thresholds, menu input, detection results, report creation, help text, and Ctrl+C handling.

After testing, the script also removes the reports created during the tests. 

The manual test cases, with their steps, expected output and actual results, are listed in [`tests/manual_tests.md`](tests/manual_tests.md).

**Static analysis:**

```bash
shellcheck -x securewatch.sh lib/*.sh tests/run_tests.sh
```

## Team Members and Responsibilities

| Member | Student ID | Role | Responsibilities |
|---|---|---|---|
| Fariha Lubaba | 20255103240 | Team Leader and Lead Developer | Planned the project; developed the configuration, sample log, and main modules (`utils.sh`, `parser.sh`, `analyzer.sh`, `detector.sh`, `monitor.sh`); wrote the test script and README; captured project screenshots; managed the GitHub repository; formatted the proposal and report in LaTeX; guided the team. |
| Nawsheen Tabassum | 20255103206 | Developer | Developed the main program (`securewatch.sh`: menu, configuration loading, command-line options) and the report module (`report.sh`: security reports, firewall suggestions); tested all 12 features. |
| Amena Begum Akhi | 20244103074 | Documentation and Testing | Wrote the project proposal; performed manual testing (T1–T17); prepared the report from the title page to the screenshots. |
| Samiha Hafsa Sneha | 20261103237 | Documentation and Testing | Created the manual test cases (`tests/manual_tests.md`); performed manual testing (T1–T17); prepared the report from testing to the conclusion and the final PDF. |

## Limitations

- Classic syslog timestamps do not include a year. So, the program compares records based on their position in the log file instead of using the full date.
- Only IPv4 addresses are extracted. Lines containing IPv6 addresses are still counted, but the IP address is shown as `-`.
- Only password-based SSH failures (`Failed password`) are counted as failed logins.
- On real systems, one failed sudo attempt may create two log lines (a PAM line and a sudo summary line). Because of this, the failed sudo count may be higher than the actual number of attempts.
- Odd-hour detection uses a fixed daily time period and does not consider time zones or individual user schedules.
- Real-time monitoring counts failed attempts only from the time monitoring starts.

## Future Improvements

- Add IPv6 address support.
- Add CSV export for the event table.
- Add login time profiles for each user instead of using one fixed odd-hour time period.
- Add optional e-mail notifications for critical alerts.
- Add direct support for reading the systemd journal.
