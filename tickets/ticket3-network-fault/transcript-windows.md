# Transcript: Windows VM (CMD)
- This is the second run. The first attempt did not save the output of the broken state, so I repeated the fault, saved every output to a file and tested the fix with a reboot. Raw outputs are in `evidence/` (`windows-broken-diag.txt`, `windows-fix.txt`, `windows-after-reboot.txt`).
- The baseline in Part 1 was taken in the first session, when the VM was on the network 192.168.74.0/24.

## Part 1: Baseline before the fault

| Command | Expected | Got | Concluded |
|---|---|---|---|
| ipconfig /all | an IPv4 address from the DHCP server | Ethernet adapter, DHCP enabled: yes, IPv4 192.168.74.2/24, default gateway 192.168.74.1, DHCP server 192.168.74.1, DNS 192.168.74.1 | adapter has a valid DHCP configuration |
| ping -n 3 192.168.74.1 | reply from the gateway | 0% loss, under 1 ms | gateway reachable, layers 1 and 2 are fine |
| ping -n 3 8.8.8.8 | reply | 0% loss, 117 to 127 ms | IPv4 internet works |
| ping -n 3 google.com | reply | resolved to 142.251.20.101, 0% loss | name resolution works |
| route print | default route via the gateway | 0.0.0.0 / 0.0.0.0 via 192.168.74.1, metric 15 | routing table is healthy |
| netsh interface show interface | the adapter name | one adapter, named Ethernet, connected | name needed for the netsh commands |

## Part 2: Introducing the fault

| Command | Expected | Got | Concluded |
|---|---|---|---|
| netsh interface ip set address name="Ethernet" static 192.168.74.2 255.255.255.0 192.168.74.254 | static settings with a gateway that does not answer | (the command printed nothing I recorded; the effect is visible in Part 3) | DHCP is switched off and the default gateway is set by hand |

## Part 3: Diagnosis in the broken state (treated as if the cause was unknown)

| Command | Expected | Got | Concluded |
|---|---|---|---|
| ipconfig /all | DHCP enabled and a gateway ending in .1 | DHCP enabled: No; IPv4 192.168.74.2/24; default gateway 192.168.74.254 (plus an IPv6 link-local one); the only DNS servers listed are IPv6 link-local addresses | the adapter is configured by hand, the gateway is .254, and there is no IPv4 DNS server; I must check whether .254 and .1 are reachable |
| ping -n 3 192.168.74.1 | replies from the gateway | three lines "Reply from 192.168.74.2: Destination host unreachable", yet the summary says 0% loss | misleading summary: the "replies" come from my own address and mean "destination unreachable", so the gateway .1 is NOT reachable even though Windows prints 0% loss |
| ping -n 3 8.8.8.8 | reply | "Request timed out" three times, 100% loss | nothing gets out to the internet over IPv4 |
| ping -n 3 google.com | reply | resolved to the IPv6 address 2a00:1450:4001:c25::64, 0% loss | misleading again (same lesson as on Linux): it works over IPv6, so a successful ping by name does not prove that IPv4 works |
| route print | default route via the gateway | IPv4 default 0.0.0.0 via 192.168.74.254, metric 16; the same route is also listed under persistent routes (metric 1); IPv6 default route via fe80::740e:a4ff:fe4a:9a64 | the default route exists but points to .254, and it is persistent, so it would survive a reboot; the configuration itself has to be changed |

## Part 4: Fix

| Command | Expected | Got | Concluded |
|---|---|---|---|
| netsh interface ip set address Ethernet dhcp | adapter returns to DHCP | (output not recorded) | static address and gateway are removed |
| netsh interface ip set dns Ethernet dhcp | DNS from DHCP again | (output not recorded) | DNS is automatic again |
| ping -n 3 8.8.8.8 | reply | 0% loss, 124 to 133 ms | internet works again |

## Part 5: Reboot test

| Command | Expected | Got | Concluded |
|---|---|---|---|
| shutdown /r /t 0, then ipconfig /all | the fix survives, DHCP still on | DHCP enabled: Yes; IPv4 192.168.64.2/24; default gateway 192.168.64.1; DHCP server 192.168.64.1; DNS 192.168.64.1 | the fix survives a reboot, and DHCP gave a working configuration without any manual command |
| ping -n 3 8.8.8.8 | reply | 0% loss, 115 to 130 ms | internet works after the reboot |

Observation: after the reboot the VM was on the network 192.168.64.0/24, not on 192.168.74.0/24 as in the baseline. So the static values I typed (192.168.74.x) did not even match the current network, and only DHCP produced a correct configuration.

## Earlier side detours (first session)

| What I did | Got | Concluded |
|---|---|---|
| pasted lines of earlier output into CMD by mistake | "is not an internal or external command" errors | dead end: I pasted text instead of commands; nothing was changed |
| ssh from my Mac to the VM, port 22 | Operation timed out, while ping from the Mac to the VM worked | the network was fine, there was simply no SSH server on the VM |
| powershell Add-WindowsCapability OpenSSH.Server, then Start-Service sshd | Online: True, RestartNeeded: True; then "service sshd not found" | the new service only appears after a restart |

## Root cause

I replaced the DHCP configuration of the adapter with a static one: address 192.168.74.2, default gateway 192.168.74.254, and no IPv4 DNS server. The gateway did not answer (and the network the VM was really on turned out to be 192.168.64.0/24), so IPv4 traffic to the outside went nowhere, while IPv6 kept working. Returning the adapter to DHCP restored a correct address, gateway and DNS, and this survived a reboot.
