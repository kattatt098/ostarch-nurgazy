# Lab 8 — Bandit 0–12

Pair: Nurgazy / none (worked alone)   Driver first half: me
Machine: MacBook Air (macOS), remote: bandit.labs.overthewire.org, port 2220
Date: 05.12.2026

## What I did

Levels 0–12 of the Bandit wargame over SSH. For each level the command and the reasoning are in the table below. Then I wrote scripts/bandit.sh, which takes a level number and connects to that level. Passwords are not published.

| Level | Command | Reasoning |
|-------|---------|-----------|
| 0 | `ssh bandit0@bandit.labs.overthewire.org -p 2220`, then `cat readme` | The password is stored in a plain text file in the home directory, so I list it with `ls` and read it with `cat`. |
| 1 | `cat ./-` | The file is named `-`, which `cat` would treat as "read from stdin", so I prefix it with `./` to make it a path. |
| 2 | `cat ./--spaces\ in\ this\ filename--` | The filename contains spaces and starts with dashes. Backslashes keep the spaces inside one argument, and `./` stops `cat` from reading the leading `--` as an option. |
| 3 | `ls -a` in `inhere`, then `cat ./...Hiding-From-You` | A plain `ls` hides files whose names start with a dot, so I list all files with `-a` and read the hidden one. |
| 4 | `file ./*`, then `cat ./-file07` | Only one of the ten files is human-readable. `file` identifies each file's type, so I read the one reported as ASCII text instead of printing binary data to my terminal. |
| 5 | `find . -type f -size 1033c ! -executable`, then `cat ./maybehere07/.file2` | Checking every file in many directories by hand is slow, so I let `find` filter by the three properties from the task: regular file, exactly 1033 bytes (`c` = bytes), not executable. Only one file matched. |
| 6 | `find / -type f -user bandit7 -group bandit6 -size 33c 2>/dev/null`, then `cat /var/lib/dpkg/info/bandit7.password` | The file could be anywhere on the server, so I search from `/` using the three properties from the task (owner, group, size). `2>/dev/null` discards the many "Permission denied" errors so the one real result is visible. |
| 7 | `grep millionth data.txt` | The file has too many lines to read by eye, so `grep` prints only the line containing the word `millionth`, and the password is next to it. |
| 8 | `sort data.txt \| uniq -u` | `uniq -u` only compares neighbouring lines, so I sort first to put identical lines next to each other, then print the one line that appears exactly once. |
| 9 | `strings data.txt \| grep '=='` | The file is mostly binary noise. `strings` extracts the readable text, and `grep` keeps only the lines with several `=` signs, where the password is. |
| 10 | `base64 -d data.txt` | The file contains Base64-encoded text, so `base64 -d` decodes it back into readable text. |
| 11 | `tr 'A-Za-z' 'N-ZA-Mn-za-m' < data.txt` | The text is ROT13 (each letter shifted by 13), so `tr` maps every letter back to its original, and numbers stay unchanged. |
| 12 | `mkdir /tmp/<name>`, `xxd -r data.txt > data2.bin`, then 8 rounds of `file X` followed by `gzip -dc X > Y`, `bzip2 -dc X > Y` or `tar -xf X` | The file is a hex dump of a file that was compressed many times. I work in a directory under `/tmp` because the home directory is read-only, turn the hex back into binary with `xxd -r`, and after each step run `file` to see which format is inside. The order was gzip, bzip2, gzip, tar, tar, bzip2, tar, gzip, and the last file is plain text. `gzip -d` refuses files without a `.gz` suffix, so I used `-dc` with redirection into a new file. |

## Result

Levels 0–12 solved. scripts/bandit.sh connects to the level given as its argument and refuses to run, with a clear message, if the argument is missing or not a number.

## What did not work the first time

- Logging in to level 2 failed three times with "Permission denied". I had saved the wrong text in my local password file because the clipboard was overwritten by something else I copied. `wc -c` showed 4 characters instead of 32, so I saved the password again and checked its length before every login.
- I ran `pbpaste` and `echo >> ~/bandit-pass.txt` on the server instead of on my Mac. `pbpaste` exists only on macOS and the server's home directory is read-only, so nothing was saved.
- On level 12, `gzip -d data2.bin` failed with "unknown suffix" because the file had no `.gz` ending. I used `gzip -dc data2.bin > data3` instead, which writes to a new file.

## Evidence

- [evidence/script-run-no-argument.txt](evidence/script-run-no-argument.txt) — the script refuses to run without an argument
- [evidence/script-run-level-5.txt](evidence/script-run-level-5.txt) — the script connecting to a real level
- [evidence/shellcheck-clean.txt](evidence/shellcheck-clean.txt) — ShellCheck reports no findings
