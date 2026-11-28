# Lab 7 — CLI dojo

All twenty challenges were solved in `cmd` (Windows 11) with no graphical tool; the only window clicked was the UAC consent box for challenge 18. The time column is the clock of the Windows machine when the challenge was solved. Challenges 8, 12 and 18 were solved in a later session (28.11.2026); all others on 26.11.2026.

| # | Challenge | Command | Time |
|---|-----------|---------|------|
| 1 | Print the full path of the directory you are in | `cd` | 11:23 |
| 2 | Show the computer name and the logged-in account | `hostname & whoami` | 11:24 |
| 3 | Create `C:\dojo\logs\old` and `C:\dojo\backup` with one command | `mkdir C:\dojo\logs\old C:\dojo\backup` | 11:26 |
| 4 | Create `notes.txt` with "dojo started" and the current time | `(echo dojo started& echo %time%) > C:\dojo\notes.txt` | 11:28 |
| 5 | Show the full path of the `ping` program | `where ping` | 11:26 |
| 6 | Show only the IPv4 address, default gateway and DNS servers | `ipconfig /all \| findstr /i /c:"IPv4" /c:"шлюз" /c:"DNS-серверы"` | 11:38 |
| 7 | Save the process list to `procs.txt`, print its line count | `tasklist > C:\dojo\procs.txt` then `find /c /v "" C:\dojo\procs.txt` | 11:39 |
| 8 | Start Notepad, find its PID, end it by PID | `start notepad`, `tasklist \| findstr /i notepad`, `taskkill /PID 9508 /F` | 11:14 (28.11) |
| 9 | Print only the ERROR lines of `app.log` | `findstr "ERROR" C:\dojo\logs\app.log` | 11:42 |
| 10 | Print how many lines are not INFO lines | `findstr /v "INFO" C:\dojo\logs\app.log \| find /c /v ""` | 11:43 |
| 11 | Copy `app.log` to `backup`, show both sizes with one `dir` | `copy C:\dojo\logs\app.log C:\dojo\backup` then `dir C:\dojo\logs\app.log C:\dojo\backup\app.log` | 11:44 |
| 12 | `dir C:\nothing-here` with nothing on screen, error into `errors.txt` | `dir C:\nothing-here >nul 2> C:\dojo\errors.txt` | 11:30 (28.11) |
| 13 | Ping the gateway once, print "gateway OK" or "gateway DOWN" | `ping -6 -n 1 fe80::740e:a4ff:fe4a:9a64%6 >nul && echo gateway OK \|\| echo gateway DOWN` | 11:56 |
| 14 | Lines mentioning user1, case-insensitive, with line numbers | `findstr /i /n "user1" C:\dojo\logs\app.log` | 11:57 |
| 15 | Print `scores.txt` from highest to lowest | `sort /r C:\dojo\scores.txt` | 11:57 |
| 16 | Processes using more than 50 MB of memory | `tasklist /fi "memusage gt 51200"` | 11:58 |
| 17 | Which process listens on TCP port 135 (name, not PID) | `netstat -ano \| findstr ":135" \| findstr LISTENING` then `tasklist /fi "pid eq 540"` | 12:09 |
| 18 | Make `dojo.test` resolve to 127.0.0.1, prove it, undo it, prove that | `echo 127.0.0.1 dojo.test >> C:\Windows\System32\drivers\etc\hosts`, `ping -n 1 dojo.test`, `findstr /v "dojo.test" C:\Windows\System32\drivers\etc\hosts > C:\hosts.tmp`, `copy /y C:\hosts.tmp C:\Windows\System32\drivers\etc\hosts`, `ping -n 1 dojo.test` | 11:18 (28.11) |
| 19 | Every file under `C:\dojo` with its path and size in bytes | `for /r C:\dojo %f in (*) do @echo %f %~zf` | 12:32 |
| 20 | Mirror `logs` to `backup\logs` with a log file, three scenarios | `robocopy C:\dojo\logs C:\dojo\backup\logs /MIR /LOG:C:\dojo\robocopy.log` (then `/LOG+:` for the following runs), `echo %errorlevel%` after each | 12:35 |

## Explanations

14 — why more than one line. `user1` is not a whole word, it is a substring: it also matches `user10` to `user19` (ten INFO lines), and the ERROR line and the WARN line for `user1`. That is thirteen lines in total, at line numbers 1, 10–19, 31 and 38.

17 — port 135. `netstat -ano` shows the process id (540) of the TCP listener on port 135 and `tasklist /fi "pid eq 540"` turns it into a name: `svchost.exe`.

20 — the exit codes. `robocopy` returns a bit mask, not an error flag:

| Run | What happened | Exit code |
|---|---|---|
| First mirror | the log files were copied to the new destination | 1 (files copied) |
| After adding `new.txt` to the source | `new.txt` was copied | 1 (files copied) |
| After deleting `new.txt` from the source | `/MIR` removed the extra file from the destination, nothing was copied | 2 (extra files detected) |
| Mirror once more | source and destination are already identical | 0 (nothing to do) |

Codes 0 to 7 are success; 8 and above would mean a real failure. The full log of every run is in `C:\dojo\robocopy.log` (`/LOG+:` appends to it).
