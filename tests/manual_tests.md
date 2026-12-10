# SecureWatch Manual Tests (T1-T17)

Run all commands from the project folder. To see the exit code, run `echo $?` right after a command.

For menu tests, start the program with `bash securewatch.sh`, then type the option number.

| ID | Steps | Expected output | Actual result | Status |
|---|---|---|---|---|
| T1 | `bash securewatch.sh -r` | Summary with risk level HIGH; exit 0 | Risk level HIGH shown; exit 0 | Pass |
| T2 | `bash securewatch.sh -r -f missing.log` | "Log file not found"; exit 1 | Error shown; exit 1 | Pass |
| T3 | `touch /tmp/empty.log`, then `bash securewatch.sh -r -f /tmp/empty.log` | "The log file is empty"; exit 1 | Warning shown; exit 1 | Pass |
| T4a | `bash securewatch.sh -t abc -r` | Rejected; exit 2 | "Invalid threshold 'abc'"; exit 2 | Pass |
| T4b | `bash securewatch.sh -t -3 -r` | Rejected; exit 2 | "Invalid threshold '-3'"; exit 2 | Pass |
| T5 | Menu option 4 | Alert for 203.0.113.5 | Alert shown for 203.0.113.5 | Pass |
| T5b | Menu option 4 | 12 failures, threshold 5 | "12 failed attempts (threshold 5)" | Pass |
| T6 | Menu option 5 | Critical alert for manal | manal from 192.0.2.44 after 8 failures | Pass |
| T7 | Menu option 6 | Root login at 03:14:22 listed | Listed with source 10.0.0.25 | Pass |
| T8 | Menu option 7 | 03:14:22 login reported as odd-hour | Root login reported | Pass |
| T9 | Type 99 in the menu | Invalid choice error | "Invalid choice '99'" | Pass |
| T10 | `bash securewatch.sh -r`, then `ls reports` | One new time-stamped report | Report count increased by one | Pass |
| T11 | `bash securewatch.sh -h` | Help text; exit 0 | Usage text shown; exit 0 | Pass |
| T12 | See below | Monitoring stops cleanly; exit 0 | Event shown, then "Monitoring stopped"; exit 0 | Pass |
| T13 | Menu option 3 | 8 invalid-user attempts | 8 attempts reported | Pass |
| T14 | Menu option 8 | 2 failed sudo attempts | 2 attempts reported | Pass |
| T15 | Menu option 11 | Commands displayed, not run | Notice "never runs these commands" shown | Pass |
| T16 | See below | 1 brute-force source | 1 source reported | Pass |
| T17 | See below | 1 invalid-user attempt | 1 attempt reported | Pass |

## T12 steps

1. In terminal 1:

       touch sample_logs/live_demo.log
       bash securewatch.sh -m -f sample_logs/live_demo.log

2. In terminal 2 (same folder):

       echo "Nov 26 10:00:00 srv01 sshd[4242]: Failed password for root from 203.0.113.99 port 51000 ssh2" >> sample_logs/live_demo.log

3. Check that terminal 1 shows the event, then press Ctrl+C there.

## T16 steps

    echo "Nov 20 10:00:00 srv01 sshd[1]: Failed password for root from 198.51.100.9 port 22 ssh2" > /tmp/one.log
    bash securewatch.sh -r -t 1 -f /tmp/one.log

## T17 steps

    echo "2026-11-25T03:12:44.512094+06:00 laptop sshd-session[2201]: Failed password for invalid user admin from 198.51.100.23 port 51022 ssh2" > /tmp/iso.log
    bash securewatch.sh -r -f /tmp/iso.log
