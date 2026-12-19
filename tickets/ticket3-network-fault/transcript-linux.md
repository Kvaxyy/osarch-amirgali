| Command | Expected | Got | Concluded |
|---|---|---|---|
| `ip link` | Network adapter is UP | `enp0s3` is `UP,LOWER_UP`; [output](evidence/linux-ip-link.txt) | The adapter is working. |
| `ip addr` | Adapter has an IPv4 address | `enp0s3` has `192.168.56.36/16`; [output](evidence/linux-ip-addr.txt) | The adapter received an address. |
| `ip route` | A default route exists | Default via `192.168.0.1`; [output](evidence/linux-ip-route.txt) | A route out is configured. |
| `tracepath 8.8.8.8` | Route reaches 8.8.8.8 | `???`, then `no reply` and `Too many hops`; [output](evidence/linux-tracepath.txt) | Dead end: this did not identify the fault. Check the gateway directly. |
| `ping -c 4 192.168.0.1` | Gateway replies | 4/4 replies; [output](evidence/linux-ping-gateway.txt) | The gateway is reachable. |
| `ip neigh` | Gateway appears as a neighbour | `192.168.0.1` is `REACHABLE`; [output](evidence/linux-ip-neigh.txt) | Local network communication works. |
| `ping -c 4 8.8.8.8` | Internet IP replies | 4/4 replies; [output](evidence/linux-ping-ip.txt) | Internet access by IP works. |
| `resolvectl status` | A usable DNS server is configured | DNS server is `10.255.255.53`; [output](evidence/linux-resolvectl-status.txt) | Check whether this DNS server resolves names. |
| `cat /etc/resolv.conf` | See resolver configuration | Local stub `127.0.0.53`; [output](evidence/linux-resolv-conf.txt) | This is the normal systemd-resolved stub, not the upstream DNS server. |
| `getent hosts google.com` | IP addresses for google.com | No output | Name resolution failed. |
| `getent hosts google.com` | IP addresses for google.com | No output again | Failure is repeatable. |
| `resolvectl query google.com` | IP addresses for google.com | `connection timed out` | The configured DNS is not answering this query. |
| `sudo resolvectl dns enp0s3 1.1.1.1` | Temporarily set a different DNS server | No output or error | Temporary DNS change was accepted; test it. |
| `getent hosts google.com` | IP addresses for google.com | Returned four IPv6 addresses; [output](evidence/linux-getent-temporary.txt) | Names resolve with `1.1.1.1`; the DNS setting is the cause area. |
| `ls /etc/netplan` | Find the network configuration file | `00-installer-config.yaml` | Inspect this file for the persistent DNS setting. |
| `sudo cat /etc/netplan/*.yaml` | See the persistent DNS setting | `use-dns: false` and `addresses: [10.255.255.53]` | Ubuntu ignores DHCP DNS and uses the manually configured server that timed out. |
| `sudo nano /etc/netplan/00-installer-config.yaml` | Replace the faulty DNS address | Changed `[10.255.255.53]` to `[1.1.1.1]` | Persistent configuration edited; verify it. |
| `cat /etc/netplan/00-installer-config.yaml` | Read the edited file | `Permission denied` | Dead end: this file requires `sudo` to read. |
| `sudo cat /etc/netplan/00-installer-config.yaml` | Confirm the saved edit | `addresses: [1.1.1.1]` | The new DNS address is saved in the file. |
| `sudo netplan generate` | Configuration passes syntax check | No error | Netplan accepted the configuration. |
| `sudo netplan apply` | Apply the configuration | No error (check against your terminal) | Configuration applied. |
| `sudo reboot` | Restart the VM | VM restarted | Now test whether the fix persists. |
| `resolvectl status` | DNS is `1.1.1.1` after reboot | Current DNS server is `1.1.1.1`; [output](evidence/linux-dns-after-reboot.txt) | The DNS setting persisted. |
| `getent hosts google.com` | Name resolves after reboot | Returned four IPv6 addresses; [output](evidence/linux-getent-after-reboot.txt) | Name resolution works after reboot. |
| `ping -c 4 8.8.8.8` | Internet IP replies after reboot | 4/4 replies; [output](evidence/linux-ping-after-reboot.txt) | Internet access by IP still works after reboot. |
