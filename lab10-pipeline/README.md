# Lab 10: The fleet report

## How to run it

Needs PowerShell 7 (tested on macOS 27, works on Windows and Linux too). From any folder:

```powershell
pwsh -File <path-to-repo>/labs/lab10-pipeline/scripts/Get-FleetReport.ps1
```

All paths are built from `$PSScriptRoot`, so the script works from any working directory. It reads `input/staff.csv` and `input/inventory.csv` and writes `output/fleet-clean.csv` and `output/fleet-report.html`. In `staff.csv` the hostname `CHANGE-ME` of E1001 was replaced with my own machine's hostname (the only manual edit of the input).

## What was wrong with the input

| Problem | How I found it | Rows | What the script does |
|---|---|---|---|
| Same EmployeeId twice (E1007 exact copy; E1015 differs in case and spaces) | `Group-Object EmployeeId \| Where-Object Count -gt 1` | 2 extra | keeps the first, counts the rest |
| Department spelled many ways (IT / it / I.T. / Information Technology, Finance / finance / FIN, HR / Human Resources, Sales / sales) | `Group-Object Department -CaseSensitive` | 8 | maps every spelling to IT, Finance, HR, Sales or Logistics; unknown spelling is flagged |
| Spaces around values (E1006, E1011, E1015) | `$_ -ne $_.Trim()` on every field | 3 | trims all fields |
| E-mail in capitals (E1009) | `Where-Object { $_.Email -cne $_.Email.ToLower() }` | 1 | lower-cases e-mail |
| Date in dd.MM.yyyy (E1003, E1009, E1020) | `Where-Object HireDate -notmatch '^\d{4}-\d{2}-\d{2}$'` | 3 | converted to yyyy-MM-dd |
| Ambiguous date 03/04/2023 (E1011) | same command | 1 | FLAGGED (could be 3 April or 4 March) |
| Impossible date 2023-02-30 (E1018) | `TryParseExact` with `yyyy-MM-dd` | 1 | FLAGGED |
| Empty required field (no EmployeeId for Arman Dzhaksybekov, no Hostname for E1014, no Department for E1017) | `Where-Object { -not $_.EmployeeId -or ... }` | 3 | FLAGGED |
| Machine not in inventory (ALM-SAL-04, ALM-FIN-05, ALM-HR-03) | `$_.Hostname -notin $inv.Hostname` | 3 | FLAGGED "no machine report" |
| Machines with no owner (ALM-OLD-07, ALM-MTG-01) | `$inv.Hostname -notin $staff.Hostname` | 2 machines | listed separately in the report |

## Rows

| Rows in | Duplicates removed | Rows flagged | Rows OK |
|---|---|---|---|
| 25 | 2 | 6 | 17 |

Check: in = OK + flagged + duplicates, so 25 = 17 + 6 + 2. The script verifies this itself and stops with an error if the numbers do not add up.

Flagged rows (reasons are in the `Issue` column of `fleet-clean.csv`): Arman Dzhaksybekov (no EmployeeId, no machine report), E1011 (ambiguous date), E1014 (empty hostname), E1017 (empty department), E1018 (impossible date, no machine report), E1019 (no machine report).

## What did not work the first time

- Setting up: my first search for the input files in Downloads found only an old, unrelated `staff-broken.csv`, and I had two `labs` folders (`~/labs` and `~/Desktop/labs`). I used `git rev-parse --show-toplevel` to find out which one is the real repository.
- Regional settings: on my Mac numbers are printed with a comma (`43,3`), while `inventory.csv` uses a dot (`112.4`). The live row would not have matched the other rows and `[double]` comparisons could break, so the script formats all numbers with `InvariantCulture`.
- macOS instead of Windows: the Windows `Get-CimInstance` commands do not exist here, so the live data comes from `sysctl -n hw.memsize` (memory), `Get-PSDrive` on `/` (disk), `Get-Uptime` and `[Environment]::UserName`. `Get-PSDrive` also lists a second drive, `Temp`, which is the same disk, so I only use `/`.
- Git: `git push` failed the first time because the branch had no upstream (fixed with `--set-upstream origin main`), and `.DS_Store` ended up in the commit, so I removed it with `git rm --cached`.

