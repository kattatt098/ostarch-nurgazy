# Labs 11 + 12: One tool, two shells, one new employee

## How to run it

| Entry | bash (`scripts/tool.sh`) | PowerShell (`scripts/tool.ps1`) |
|---|---|---|
| Menu | `./scripts/tool.sh` | `.\scripts\tool.ps1` |
| Disk usage | `./scripts/tool.sh disk` | `.\scripts\tool.ps1 -Action Disk` |
| Logged-on users | `./scripts/tool.sh users` | `.\scripts\tool.ps1 -Action Users` |
| Check an account | `./scripts/tool.sh check dabenova` | `.\scripts\tool.ps1 -Action Check -UserName dabenova` |
| Onboard | `sudo ./scripts/tool.sh newuser dabenova` | `.\scripts\tool.ps1 -Action NewUser -UserName dabenova` (as Administrator) |

## End state

| Item | Linux | Windows | Why |
|---|---|---|---|
| Account | dabenova | dabenova | A personal account, so her actions are not mixed with other people's. |
| Groups | dabenova + staff | Users + staff | Own group / Users: sign in and work with her own files. staff: access to what is shared by employees. |
| Administrator rights | not in sudo | not in Administrators | Her everyday work does not need to change the system (least privilege). |
| Home directory | /home/dabenova, mode 750 | created at first logon | Other ordinary users cannot read her files. |
| Password | set at onboarding, changed at first login | the same | The administrator should not keep knowing her password. |

## Which shell was easier

- **Disk usage:** bash was easier. `df -h` prints readable sizes at once, while `Get-PSDrive` printed Used and Free as long numbers of bytes.
- **Logged-on users:** about the same, one command each (`who` and `quser`). Both return lines of text, not objects.
- **Check an account:** bash was easier. `id` showed the user and all groups on one line, while in PowerShell I had to find the group list at the end of the long `net user` output.
- **Onboarding:** the steps are similar, but PowerShell needed two `Add-LocalGroupMember` calls where `useradd -G` did it in one. The Users group is also translated on my Russian Windows, so the script adds it by its SID.

## What did not work the first time

- I first copied an old version of `tool.sh` to Ubuntu, and `-h` answered "unknown action". I copied the new file and checked it again.
- `ValidateSet` rejects a wrong entry with a long PowerShell error. It is now on a function parameter inside `try`/`catch`, so the screen shows one line and the exit code is 2. The transcript still records a `TerminatingError` line.
- The first Windows schedule log had only one run because I read it too early. I registered the task again and waited longer.
