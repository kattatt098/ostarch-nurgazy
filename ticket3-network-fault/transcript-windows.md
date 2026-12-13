# Transcript: Windows VM (CMD)

- The transcript was prepared after the commands were run; the Expected column was filled in afterwards.
- Output of the diagnostic commands in the broken state was not recorded (see "Gap" below).

## Part 1: Baseline before the fault

| Command | Expected | Got | Concluded |
|---|---|---|---|
| ipconfig /all | an IPv4 address from the DHCP server | Ethernet adapter, DHCP enabled: yes, IPv4 192.168.74.2/24, default gateway 192.168.74.1, DHCP server 192.168.74.1, DNS 192.168.74.1 | adapter has a valid DHCP configuration |
| ping -n 3 192.168.74.1 | reply from the gateway | 0% loss, under 1 ms | gateway reachable, layers 1 and 2 are fine |
| ping -n 3 8.8.8.8 | reply | 0% loss, 117 to 127 ms | IPv4 internet works |
| ping -n 3 google.com | reply | resolved to 142.251.20.101, 0% loss | name resolution works |
| route print | default route via the gateway | 0.0.0.0 / 0.0.0.0 via 192.168.74.1, metric 15 | routing table is healthy |
| netsh interface show interface | the adapter name | one adapter, named Ethernet, connected | name needed for the netsh commands |
| ipconfig /all > %USERPROFILE%\Desktop\ipconfig-before.txt | backup of the settings | file created | settings saved before the fault |

## Part 2: Network configuration change

| Command | Expected | Got | Concluded |
|---|---|---|---|
| netsh interface ip set address name="Ethernet" static 192.168.74.2 255.255.255.0 192.168.74.254 | the adapter is configured with the specified static IPv4 address and gateway | the VM lost internet access (the network icon in the taskbar was crossed out) | the configured gateway is 192.168.74.254; the correct gateway for this network is 192.168.74.1 |

## Part 3: Diagnosis in the broken state

| Command | Expected | Got | Concluded |
|---|---|---|---|
| pasted several lines of earlier output into CMD (by mistake) | nothing | errors such as "Постоянные" is not an internal or external command, "Ошибка в синтаксисе команды" | dead end: I pasted output text instead of commands, nothing was changed by it |
| ssh to the VM from the Mac (192.168.74.2, port 22) | a login prompt | ssh: connect to host 192.168.74.2 port 22: Operation timed out | dead end: nothing answers on port 22, there was no SSH server on the VM |
| ping -c 3 192.168.74.2 (from the Mac) | reply | 0% loss, ~3 ms | the VM is reachable at layer 3 from the local network, so the local network works; only access to the outside is broken |

**Gap:** The output of `ipconfig /all`, `ping` (gateway, 8.8.8.8, google.com), and `route print` was not saved while the connection problem was present. Therefore, this transcript does not contain direct command output showing the Windows network configuration in the broken state.

## Part 4: Fix

| Command | Expected | Got | Concluded |
|---|---|---|---|
| netsh interface ip set address Ethernet dhcp | adapter returns to DHCP | (output not recorded) | the adapter is configured to obtain its IP address automatically |
| netsh interface ip set dns Ethernet dhcp | DNS from DHCP again | (output not recorded) | the adapter is configured to obtain DNS settings automatically |
| ipconfig /all | DHCP enabled, gateway 192.168.74.1 | DHCP enabled: yes, IPv4 192.168.74.2/24, default gateway 192.168.74.1, lease obtained 09:58:36 | the original configuration is back |
| ping -n 3 8.8.8.8 | reply | 0% loss, 91 to 145 ms | internet works again |

## Root cause

The network connectivity problem was caused by an incorrect default gateway configuration. The adapter was using 192.168.74.254 instead of the correct gateway, 192.168.74.1. Restoring DHCP configuration returned the correct gateway and restored internet connectivity.
