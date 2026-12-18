# Ticket 3: "The intern cannot see the shared folder"

## 1. The request and how this report was produced

Madina S. (Accounts) reported that the internet did not work on the two new machines, one Windows and one Linux, and that it had worked on Friday.

How this work was done, stated honestly:
- Because I introduced both faults myself, I knew the cause in advance. The Linux diagnosis follows the layers one by one as if the cause was unknown, but it is not a blind search.
- The Expected column in both transcripts was filled in after running the commands.
- On Windows my first attempt did not save the output of the broken state, so I repeated the fault, saved every output to a file and tested the fix with a reboot (see `evidence/`).

Files: `transcript-linux.md`, `transcript-windows.md`, `explanation.md`, `evidence/`.

## 2. Diagnosis

### 2.1 Linux (Ubuntu 24.04, bash)

I went from the bottom layer upwards:
- `ip -br addr`: the interface was up with an address, so layers 1 and 2 were fine.
- `ping` to the gateway: replies, so the local network worked.
- `ping 8.8.8.8`: "Network is unreachable". This message comes from the kernel and means there is no route, which is different from packet loss.
- `ping google.com`: it succeeded, but the reply came from an IPv6 address, so it did not prove that IPv4 worked. This was a misleading result.
- `ip route`: no `default via` line. That showed the cause: the IPv4 default route was missing.

### 2.2 Windows (Windows 11, CMD)

- `ipconfig /all`: DHCP was off, the address was static 192.168.74.2/24, the default gateway was 192.168.74.254 and there was no IPv4 DNS server.
- `ping` to the gateway 192.168.74.1: three lines "Destination host unreachable" coming from my own address, but the summary line said "0% loss". The summary was misleading: the gateway was not reachable.
- `ping 8.8.8.8`: "Request timed out", 100% loss.
- `ping google.com`: it succeeded, but over IPv6, so it did not prove that IPv4 worked (the same trap as on Linux).
- `route print`: an IPv4 default route via 192.168.74.254 existed and was also listed as a persistent route, so it would survive a reboot. The cause had to be fixed in the adapter configuration.
- Side detour: `ssh` from my Mac to the VM timed out on port 22 while `ping` from the Mac worked, so the network was fine and there was just no SSH server on the VM.

### 2.3 Which shell made the search easier

For this fault bash on Linux was easier. `ip route` printed a short table and the missing `default via` line was visible at once, and "Network is unreachable" pointed to routing. On Windows `ipconfig /all` and `route print` print long output with IPv6 sections, and a wrong gateway leaves the default route in place, so the table alone does not show the problem: the route exists, only the pings go unanswered. `ping` also printed "0% loss" for the gateway while every reply was "Destination host unreachable" from my own address, so its summary line alone was misleading. Copying output also differed: I used SSH from my Mac to the Linux VM and could copy every command, while on Windows I had no SSH server and, with the internet down, no easy way to get text out of the VM.

## 3. Faults, fixes and whether they last

| Machine | Fault I introduced | Fix | Survives a reboot? |
|---|---|---|---|
| Linux | `dhcp4-overrides: use-routes: false` in `/etc/netplan/50-cloud-init.yaml`, so the default route from DHCP was never installed | temporary: `sudo ip route add default via 192.168.73.1`; permanent: restored the original netplan config and applied it | Yes, checked after `sudo reboot` (the route came back from DHCP) |
| Windows | `netsh interface ip set address name="Ethernet" static 192.168.74.2 255.255.255.0 192.168.74.254`, a static address with a gateway that does not exist | `netsh interface ip set address Ethernet dhcp` and `netsh interface ip set dns Ethernet dhcp` | Yes, checked after `shutdown /r /t 0`: DHCP gave 192.168.64.2 with gateway 192.168.64.1 and `ping 8.8.8.8` worked |

On Linux the temporary fix was lost as soon as I ran `sudo netplan apply`, because the configuration file still blocked the route. The cause has to be removed in the file.

## 4. Decisions and trade-offs

- **Temporary or permanent fix on Linux:** `ip route add` brings the internet back in one command, but it is lost at the next `netplan apply` or reboot. I used it only to prove the hypothesis and then fixed the configuration file.
- **Static gateway or DHCP on Windows:** I could have typed the correct gateway into the static configuration. I returned the adapter to DHCP instead, because a hand-written gateway would break again whenever the network changes.
- **Reboot test:** rebooting proves that a fix is permanent, but it also risks losing access to the VM. I did it on both VMs (each has a console as a fallback).

## 5. What I would do differently

- Write the Expected column before running each command, not afterwards.
- Save the output of every command to a file from the first minute, so that no state is missing from the transcript (as happened for Windows in the broken state).
- Install the SSH server on Windows before breaking the network; I could not install it afterwards because the internet was down.
- Check the VM's current address before choosing the fault values: after the reboot the Windows VM turned out to be on 192.168.64.0/24, while I had used 192.168.74.x from an old session.

## Evidence

Terminal outputs are in the transcripts. The `evidence/` folder contains screenshots of the key outputs.
