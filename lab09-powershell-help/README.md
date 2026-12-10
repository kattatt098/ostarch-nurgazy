# Lab 9 - The help-system scavenger hunt

## Q1
**Answer:** Cmdlet: `Stop-Service`, parameter: `-Force`.
**Path:** `Get-Command service` → `Get-Command *service*` → `Get-Help Stop-Service -Examples` → `Get-Help Stop-Service -Parameter *`
**Result:** In the parameter list, the help for `-Force` says it stops the service even if other services depend on it.

## Q2
**Answer:** `Get-Command -Noun Process`
**Path:** `Get-Help Get-Command` → `Get-Help Get-Command -Parameter *` → `Get-Command -Noun Process`

## Q3
**Answer:** `-Recurse` (searches through all subdirectories) and `-Depth` (limits the search depth).
**Path:** `Get-Help Get-ChildItem -Parameter Dep*` → `Get-Help Get-ChildItem -Parameter Rec*` → `Get-ChildItem test` → `Get-ChildItem test -Recurse` → `Get-ChildItem test -Recurse -Depth 1`.
**Preparation:** `New-Item -ItemType Directory -Force test/a/b/c` (nested test folders to verify the parameters).
**Result:** `Get-ChildItem test` showed only folder `a`. With `-Recurse` it showed `a`, `b` and `c`. With `-Recurse -Depth 1` it stopped at `b` and did not show `c`.

## Q4
**Answer:** `Get-ChildItem -Hidden` (shows only hidden items). `-Force` also shows hidden items, but together with regular ones.
**Path:** `New-Item -ItemType File -Force test/.secret.txt` → `Get-ChildItem test` → `Get-Help Get-ChildItem -Parameter Hid*` → `Get-ChildItem test -Hidden` → `Get-ChildItem test -Force`
**Preparation:** Created a hidden file `.secret.txt` in the `test` directory.
**Result:** `Get-ChildItem test` did not show `.secret.txt`. `Get-ChildItem test -Hidden` showed the hidden file. `Get-ChildItem test -Force` showed both the folder `a` and `.secret.txt`.

## Q5
**Answer:**
- `?` → `Where-Object`
- `%` → `ForEach-Object`
- `sort` → `Sort-Object` (confirmed on Windows)
**Path:** `Get-Help Get-Alias -Examples` → `Get-Alias -Name sort` (error: no such alias, dead end) → `Get-Alias -Name '%'` → `Get-Alias -Name '?'` → `Get-Command sort` → `Get-Command *sort*` → `Get-Alias -Definition Sort-Object` (error: no alias for Sort-Object on this system) → `Get-Alias -Name sort` (Windows: `sort -> Sort-Object`)
**Notes:** `Get-Alias -Name '?'` also returned `%`, `h` and `r`, because `?` works as a single-character wildcard in the name. On macOS, `sort` is an external program (Application), not an alias. 

## Q6
**Answer:** Cmdlet: `Get-Content`, parameter: `-Tail` (used as `Get-Content test.txt -Tail 10`).
**Path:** `1..30 | Set-Content test.txt` → `Get-Content test.txt` → `Get-Command *Content*` → `Get-Help Get-Content -Parameter *` → `Get-Content test.txt -Tail 10`
**Preparation:** Created `test.txt` with the numbers 1 to 30, one per line.
**Result:** `Get-Content test.txt` showed all 30 lines. `Get-Content test.txt -Tail 10` showed only the last 10 lines (numbers 21 to 30).

## Q7
**Answer:** Topic: `about_Comparison_Operators`. Case-sensitive equality operator: `-ceq`.
**Path:** `Get-Help about_*` → `Get-Help about_Comparison_Operators`
**Evidence:** The help states: "-ceq is the case-sensitive version of -eq". It also explains that adding `c` after the dash makes a comparison operator case-sensitive.

## Q8
**Answer:** `WorkingSet64`
**Path:** `Get-Process | Get-Member -MemberType Property` → `Get-Process | Select-Object Name, WorkingSet64, VirtualMemorySize64, PagedMemorySize64 -First 5`
**Evidence:** `Get-Member` listed several memory-related properties. I compared `WorkingSet64`, `VirtualMemorySize64` and `PagedMemorySize64` on real processes. I chose `WorkingSet64` because it is the amount of physical memory the process currently uses (my reading of the property, not a quote from the help). The other two are about virtual and paged memory.

## Q9
**Answer:** `Get-Process | Sort-Object -Property CPU -Descending | Select-Object -Property Name, CPU -First 5`
**Path:** `Get-Command *sort*` → `Get-Help Sort-Object -Parameter *` → `Get-Help Select-Object -Parameter First` → `Get-Process | Sort-Object -Property CPU -Descending | Select-Object -Property Name, CPU -First 5`
**Result:** The pipeline printed five processes with only `Name` and `CPU`, sorted from highest to lowest CPU (top one: com.apple.WebKit.WebContent, 462.035).

## Q10
**Answer:** Cmdlet: `Test-Connection`, parameter: `-TcpPort`.
**Candidates checked:**
- `Test-Connection` (found in `Get-Command *test*` on macOS, PowerShell 7). Its `-TcpPort` parameter takes the TCP port number; the help says the cmdlet returns `$true` if a connection is made and `$false` if not.
- `Test-NetConnection` (name known from earlier experience, not listed by `Get-Command *test*` on macOS). `Get-Help` could not find it in this session.
**Path:** `Get-Command *test*` → `Get-Help Test-Connection -Parameter *` → `Get-Help Test-NetConnection -Parameter *` (dead end on macOS) → `Test-Connection google.com -TcpPort 443`
**Result:** `True`, the TCP connection to port 443 succeeded.

## Q11
**Answer:** Cmdlet: `Import-Csv`, parameter: `-Delimiter`.
**Path:** `Get-Command *csv*` → `Get-Help Import-Csv -Parameter *` → `"Name;Age`nAnna;20`nBob;25" | Set-Content people.csv` → `Import-Csv people.csv` → `Import-Csv people.csv -Delimiter ';'`
**Preparation:** Created `people.csv` with semicolon-separated values.
**Result:** Without `-Delimiter`, each row came out as one column (`Name;Age`). With `-Delimiter ';'` (the help says a semicolon must be in single quotes), the data split into `Name` and `Age` columns.


## Q12
**Answer:** `Get-ExecutionPolicy -List` displays the current execution policy for all scopes. On my macOS machine, all five scopes return `Unrestricted`. The scopes are explained in the help topic `about_Execution_Policies`.

| Scope | ExecutionPolicy |
|---|---|
| MachinePolicy | Unrestricted |
| UserPolicy | Unrestricted |
| Process | Unrestricted |
| CurrentUser | Unrestricted |
| LocalMachine | Unrestricted |

**Path:** `Get-Command *executionpolicy*` → `Get-Help Get-ExecutionPolicy -Examples` → `Get-ExecutionPolicy -List` → `Get-Help about_Execution_Policies`
**Explanation:** The `about_Execution_Policies` topic contains the section "Execution policy scope and precedence". It explains the five scopes:
- `MachinePolicy` — set by Group Policy for all users.
- `UserPolicy` — set by Group Policy for the current user.
- `Process` — affects only the current PowerShell session.
- `CurrentUser` — affects only the current user.
- `LocalMachine` — affects all users on the computer.

The precedence order is: `MachinePolicy`, `UserPolicy`, `Process`, `CurrentUser`, and `LocalMachine` (highest to lowest).
**macOS note:** According to the help documentation, execution policies are not enforced on non-Windows platforms. The default policy is `Unrestricted`, which behaves like `Bypass`, and it cannot be changed.


## Q13
**Answer:** `Get-WinEvent` with the `-LogName` and `-MaxEvents` parameters.
**Path:** `Get-Command *event*` → `Get-Help Get-WinEvent -Examples` → `Get-Help Get-WinEvent -Parameter *` → `Get-Help Get-EventLog -Examples` → `Get-Help Get-EventLog -Parameter *` → `Get-WinEvent -LogName System -MaxEvents 20 | Measure-Object` → `Get-WinEvent -LogName System -MaxEvents 20`.
**Alternative:** `Get-EventLog` also supports reading event logs using `-LogName` and limiting the number of records using `-Newest`.
**Result:** `Measure-Object` returned `Count: 20`. The second command displayed 20 entries from the `System` event log.


## Q14
**Answer:** `Get-Date` returns an object of type `System.DateTime`. The `AddDays()` method adds a specified number of days to the date.
**Path:** `Get-Date | Get-Member` → `Get-Date | Get-Member -MemberType Method` → `(Get-Date).AddDays(30)`.
**Evidence:**
- `TypeName: System.DateTime` confirms the object type.
- `AddDays` appears in the list of methods.
- Tested `(Get-Date).AddDays(30)`.
**Result:** The command returned January 9, 2027, which is 30 days after December 10, 2026.


## Q15
**Answer:** `-WhatIf` — a risk mitigation parameter documented in `about_CommonParameters`. It shows what a command would do without actually executing it.
**Path:** `Get-Help about_CommonParameters` → `Get-Help about_CommonParameters | Select-String -Pattern 'without'` → `New-Item testfile.txt` → `Remove-Item testfile.txt -WhatIf` → `Get-ChildItem testfile.txt` → `Remove-Item testfile.txt`
**Result:** `Remove-Item testfile.txt -WhatIf` showed what would be removed without deleting anything. `Get-ChildItem testfile.txt` confirmed that the file still existed. Then I deleted it with `Remove-Item testfile.txt`.


## CMD comparison

The help output I used for these three questions is saved in `evidence/cmd-equivalents.txt`.

### Q3 (CMD)

**Answer:** Subfolders: `dir /S`. Depth limit: no equivalent found.

**Path:** `dir /?` → `mkdir test\a\b\c` → `dir test` → `dir test /S` → `tree /?`

**Result:** `dir /?` lists `/S` ("files from the specified directory and all its subdirectories"). `dir test` showed only the folder `a`, and `dir test /S` showed `a`, `b` and `c`. Neither `dir /?` nor `tree /?` (which has only `/F` and `/A`) has a switch that limits the number of levels, so I could not find a depth limit in the CMD help.

### Q4 (CMD)

**Answer:** `dir /A:H` (attribute `H` = hidden files).

**Path:** `dir /?` → `echo test > .secret.txt` → `attrib +h .secret.txt` → `dir` (hidden file not shown) → `dir /A:<letter>` (error, dead end: I typed a placeholder instead of a letter) → `dir /A:X` (file not found, dead end) → `dir /A:H`

**Result:** `dir /?` lists attributes under `/A`, where `H` stands for hidden files. Plain `dir` showed only the folder `evidence`. `dir /A:H` showed only `.secret.txt`. The two failed attempts used an invalid attribute (`X` matched nothing).

### Q6 (CMD)

**Answer:** No single CMD command shows the last N lines of a file. The closest option is `more +21 test.txt`, but it starts from a line number I have to know in advance.

**Path:** `(for /L %i in (1,1,30) do @echo %i) > test.txt` → `help` → `TYPE /?` → `MORE /?` → `FIND /?` → `FINDSTR /?` (garbled output, wrong code page) → `SORT /?` (garbled) → `chcp 65001`, then the evidence file was recreated → `more +21 test.txt`

**Result:**
- `TYPE /?` shows only the syntax `TYPE [drive:][path]filename`, with no switches.
- `FIND /?` has `/V`, `/C`, `/N` and `/I`, all for searching lines, none for choosing the last ones.
- `FINDSTR /?` lists only search options and regular expressions.
- `SORT /?` has `/R` (reverse order) and `/+n`, which change the order of lines, not which lines are shown.
- `MORE /?` has `+n` (start displaying at line n). `more +21 test.txt` printed 21 to 30, but only because I already knew the file has 30 lines.

The help of the commands I checked has no equivalent of `Get-Content -Tail 10`.

**Note:** The help of `FINDSTR` and `SORT` first appeared as garbled text, because these programs print in a different code page than the console. I fixed it with `chcp 65001` and recreated the evidence file.

## Closing paragraph

For Q6, CMD was harder to get an answer out of than PowerShell. In PowerShell, I used `Get-Command *Content*` and `Get-Help Get-Content -Parameter *` to find the `-Tail` parameter. In CMD, I checked the help of five commands: `TYPE`, `MORE`, `FIND`, `FINDSTR` and `SORT`, and none of them had an option to show the last N lines. It became difficult at `MORE /?`: the `+n` switch looked close, and `more +21 test.txt` did print 21 to 30, but only because I already knew the file had 30 lines, so I could not call it an equivalent of `-Tail 10`. Q3 was similar: `dir /?` has `/S` for subfolders, but neither `dir /?` nor `tree /?` mentions depth, so the CMD help alone cannot prove that an equivalent of `-Depth` does not exist. I learned that even after checking several help pages, I cannot prove that a feature does not exist; I can only say that I did not find it in the commands I checked.
