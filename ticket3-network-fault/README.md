# Ticket 3: "The intern cannot see the shared folder"

## 1. The request and how this report was produced

Madina S. (Accounts) reported that the internet did not work on the two new machines, one Windows and one Linux, and that it had worked on Friday.

Notes on the report:
- The Expected column in both transcripts was filled in after running the commands.
- On Windows I did not save the output of the diagnostic commands while the fault was active; the gap is marked in `transcript-windows.md`.

Files: `transcript-linux.md`, `transcript-windows.md`, `explanation.md`, `evidence/`.

## 2. Linux machine (Ubuntu 24.04, bash)

- **Root cause:** in `/etc/netplan/50-cloud-init.yaml` I added `dhcp4-overrides: use-routes: false` and ran `sudo netplan apply`.
- **Diagnosis:** `ip -br addr` showed the interface up with an address; `ping` to the gateway worked; `ping 8.8.8.8` returned "Network is unreachable"; `ip route` had no default route.
- **Misleading result:** `ping google.com` succeeded, but the reply came from an IPv6 address, so it did not prove that IPv4 worked.
- **Temporary fix:** `sudo ip route add default via 192.168.73.1` restored the internet, but `sudo netplan apply` removed the route again.
- **Permanent fix:** I restored the original config (`dhcp4: true` only) and applied it. After `sudo reboot` the default route came back from DHCP and the pings worked.

## 3. Windows machine (Windows 11, CMD)

- **Root cause:** `netsh interface ip set address name="Ethernet" static 192.168.74.2 255.255.255.0 192.168.74.254`, a static address with a gateway that does not exist (the real gateway is 192.168.74.1).
- **Baseline before the fault:** `ipconfig /all`, three pings and `route print` all showed a healthy configuration.
- **Diagnosis:** the VM lost internet access; the output of the diagnostic commands in the broken state was not recorded (see the gap in the transcript).
- **Fix:** `netsh interface ip set address Ethernet dhcp` and `netsh interface ip set dns Ethernet dhcp`. Afterwards `ipconfig /all` showed DHCP enabled with the gateway 192.168.74.1, and `ping 8.8.8.8` had 0% loss.
- **Not recorded:** whether I restarted the Windows VM after the fix.

## 4. Root causes and whether the fixes last

| Machine | Root cause | Fix survives a reboot? |
|---|---|---|
| Linux | `use-routes: false` in the netplan config, so the default route received from DHCP was never installed | Yes, checked after `sudo reboot` |
| Windows | static address with a non-existent default gateway instead of DHCP | The settings are saved in the adapter configuration, but I did not record a reboot test |

The Linux case also shows that a temporary fix (`ip route add`) is lost when the network configuration is reapplied, so the cause has to be removed in the configuration file.

## 5. Which shell made the search easier

For this fault bash on Linux was easier. `ip route` printed a short table and the missing `default via` line was visible at once, and `ping 8.8.8.8` answered "Network is unreachable", which is a different message from packet loss and pointed to routing rather than to the remote side. On Windows `ipconfig /all` and `route print` print long Russian-language output with IPv6 sections, and a fault that leaves the default route in place with a wrong gateway shows no error: the route exists, only the pings go unanswered, so the table alone does not reveal the problem. Copying the output also differed: I connected to the Linux VM from my Mac over SSH and could copy every command, while on Windows I had no SSH server and, once the internet was broken, no easy way to move text out of the VM.
