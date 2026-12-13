# Transcript: Linux VM (Ubuntu 24.04, lab03-ubuntu)

- Transcript written after running the commands; the Expected column was filled in afterwards.

## Part 1: Baseline before the fault

| Command | Expected | Got | Concluded |
|---|---|---|---|
| ip route | default route via the gateway | default via 192.168.73.1 dev enp0s1, plus 192.168.73.0/24 | routing table is healthy |
| ping -c 3 192.168.73.1 | reply from the gateway | 0% loss, ~0.4 ms | gateway reachable |
| ping -c 3 8.8.8.8 | reply | 0% loss, ~131 ms | IPv4 internet works |
| ping -c 3 google.com | reply | 0% loss, reply from 142.251.14.101 | name resolution works |
| cat /etc/resolv.conf | a DNS server | nameserver 127.0.0.53 (systemd-resolved stub) | DNS handled by the local stub resolver, normal for Ubuntu |
| cat /etc/hosts | only localhost entries | localhost and the VM's own name only | nothing overrides names |
| sudo ufw status | no blocking rules | Status: inactive | ufw is not filtering |
| sudo iptables -S | no blocking rules | all policies ACCEPT | no packet filtering |
| env \| grep -i proxy | no proxy | no output | no proxy set |

## Part 2: Initial network configuration review

| Command | Expected | Got | Concluded |
|---|---|---|---|
| ls /etc/netplan/ | a netplan file | 50-cloud-init.yaml | this is the file that controls the network |
| sudo cp /etc/netplan/*.yaml ~/netplan.backup | backup created | first sudo password attempt failed ("Sorry, try again") | dead end: password typo, I repeated the command later |
| cat /etc/netplan/50-cloud-init.yaml | file content | Permission denied | dead end: the file is readable only by root, I need sudo |
| ls -l ~/netplan.backup | backup exists | -rw------- root root, 65 bytes | backup is in place |
| sudo cat /etc/netplan/50-cloud-init.yaml | netplan config | network: version 2, enp0s1, dhcp4: true | simple DHCP-only config |

## Part 3: Network configuration change

| Command | Expected | Got | Concluded |
|---|---|---|---|
| sudo nano /etc/netplan/50-cloud-init.yaml (I pasted the whole config again under the old one) | two extra lines added | the file had two "network:" blocks; I did not save | dead end: a duplicated block would break netplan, exited without saving |
| sudo tee /etc/netplan/50-cloud-init.yaml (added dhcp4-overrides: use-routes: false) | file with the extra setting | content as intended | DHCP is now told to ignore the routes it receives |
| sudo netplan apply | applied without error | no output | applied |
| ip route | no default route | only 192.168.73.0/24 and 192.168.73.1, no "default via" line | fault is in place |

## Part 4: Diagnosis

| Command | Expected | Got | Concluded |
|---|---|---|---|
| ip -br addr | enp0s1 UP with a 192.168.x.x address | enp0s1 UP 192.168.73.2/24 | interface and address are fine |
| ping -c 3 192.168.73.1 | reply from the gateway | 0% loss | gateway reachable, layers 1 and 2 are fine |
| ping -c 3 8.8.8.8 | reply | ping: connect: Network is unreachable | this is a refusal from the kernel, not packet loss: no route to outside IPv4 |
| ping -c 3 google.com | reply | replied from an IPv6 address (2a00:1450:...) | misleading: IPv6 works, so a successful ping by name does not prove IPv4 works |
| ip route | default via 192.168.73.1 | no default route | the cause: the IPv4 default route is missing |

## Part 5: Temporary fix

| Command | Expected | Got | Concluded |
|---|---|---|---|
| sudo ip route add default via 192.168.73.1 | route appears | default via 192.168.73.1 dev enp0s1 appears in ip route | route restored by hand |
| ping -c 3 8.8.8.8 | reply | 0% loss, ~123 ms | IPv4 internet works again |
| ping -4 -c 3 google.com | reply over IPv4 | reply from 192.178.183.100, 0% loss | fixed for now |
| sudo netplan apply, then ip route | — | the default route disappeared again | the manual fix does not survive netplan apply, because the config still says use-routes: false |

## Part 6: Permanent fix

| Command | Expected | Got | Concluded |
|---|---|---|---|
| sudo tee /etc/netplan/50-cloud-init.yaml (original config, dhcp4: true only) | original config restored | cat shows the original config | the setting that blocked routes is removed |
| sudo netplan apply, ip route, ping -c 3 8.8.8.8, ping -4 -c 3 google.com | default route returns | ip route printed nothing; ping 8.8.8.8: Network is unreachable; ping google.com: Temporary failure in name resolution | not verified why: maybe DHCP had not answered yet. I rebooted without waiting |
| sudo reboot | VM comes back | SSH connection closed, I reconnected later | reboot done |
| sudo cat /etc/netplan/50-cloud-init.yaml | still the original config | original config | cloud-init did not overwrite the file |
| ip route | default route from DHCP | default via 192.168.73.1 dev enp0s1 proto dhcp | the route comes back by itself from DHCP |
| ping -c 3 8.8.8.8 | reply | 0% loss, ~124 ms | works |
| ping -4 -c 3 google.com | reply | 0% loss | the fix survives a reboot |

## Root cause

The network connectivity problem was caused by the Netplan configuration. The setting `dhcp4-overrides: use-routes: false` prevented the system from installing the default route provided by DHCP. Restoring the original DHCP configuration allowed the default route to return after reboot.
