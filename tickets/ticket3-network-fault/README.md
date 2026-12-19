# Ticket 3 — The intern cannot see the shared folder

**Pair:** Tair Katranov and Aruzhan Amirgali
**Who did which machine:** Windows guest : Tair. Ubuntu guest: Aruzhan.
**Files:** [transcript-windows.md](transcript-windows.md) · [transcript-linux.md](transcript-linux.md) · [explanation.md](explanation.md) · [evidence/](evidence/)

## 1. What was asked

From: Madina S. (Accounts) · Subject: internet not working on the new machines

> "The intern cannot open the shared folder and says the internet is broken. I checked on my machine and everything is fine. Both new computers have the problem. It was working on Friday. Please fix today, we have reporting."

## 2. What was actually needed

The message already narrows the problem down:

- **"It was working on Friday"** means something changed on these machines. The office network itself did not break.
- **"My machine is fine"** means the network works. The fault is local to the two new computers.
- **"The internet is broken"** is too vague. On Windows, even the gateway did not answer; the name lookup failure was a consequence of blocked outbound traffic. On Ubuntu, the gateway and an internet IP answered, but name lookup timed out. The two machines had different faults.

What was needed: each VM reaches its gateway and an address on the internet, resolves names, and still does so after a restart.

## 3. What I did

### Windows guest (Lab02), done by Tair

We worked from the bottom up and wrote each command into the transcript as we ran it.

1. **Adapter.** The Ethernet adapter was enabled and connected, so the link was fine.
2. **Address.** `ipconfig /all` showed a complete configuration: 10.0.2.15/24, gateway 10.0.2.2, DNS 10.0.2.3, DHCP on, lease obtained the same day. Addressing was not the problem.
3. **Gateway and internet.** `ping 10.0.2.2` and `ping 8.8.8.8` both returned "General failure". Because the gateway is on our own subnet, the problem was on the machine itself and not in the office network or in DNS.
4. **Layer 2 and routing.** `arp -a` had an entry for the gateway, so the machine could talk to the virtual network. `route print` showed a normal default route via 10.0.2.2 and no persistent routes. Routing was ruled out.
5. **Names and TCP.** `nslookup google.com` timed out, and `Test-NetConnection 8.8.8.8 -Port 53` failed for TCP as well as ping. So it was not only ICMP, and DNS was only a victim.
6. **Firewall.** The active profile was ON with the normal policy `BlockInbound,AllowOutbound`. That left a specific rule as the suspect. Filtering the active rules for enabled outbound blocks returned exactly one: **"Delivery Optimization (Outbound)"**.

**Root cause.** That rule is enabled on all profiles (Domain, Private, Public), direction Out, action Block, with local and remote address `Any`, protocol `Any` and no group. It blocks all outbound traffic from every program, including traffic to the gateway. Its name imitates a Windows feature, but it has no group and comes from a local setting, so it does not look like a built-in rule.

**Proof of cause (temporary fix).** We disabled only that rule and repeated the same tests that had failed. The gateway ping (4/4), `ping 8.8.8.8` (4/4, about 83 ms) and `nslookup google.com` (an answer from 10.0.2.3) all succeeded.

**Fix.** We deleted the rule: `netsh advfirewall firewall delete rule name="Delivery Optimization (Outbound)" dir=out`. Deleted 1 rule(s). Ok.

**After reboot.** The gateway ping (4/4), `ping 8.8.8.8` (4/4, about 83 ms) and `nslookup google.com` (an answer from 10.0.2.3) all succeeded.

**Second adapter.** The VM has only one network adapter, so there was no second adapter to check.

### Ubuntu guest, done by Aruzhan

I checked one layer at a time and recorded the commands, including checks that did not lead to the answer, in [the Linux transcript](transcript-linux.md).

1. **Adapter and address.** `ip link` showed `enp0s3` as `UP,LOWER_UP`. `ip addr` showed `192.168.56.36/16`, so the adapter was connected and had an IPv4 address.
2. **Route and gateway.** `ip route` showed a default route via `192.168.0.1`. `ping -c 4 192.168.0.1` got 4/4 replies, and `ip neigh` listed that gateway as `REACHABLE`. The local path to the gateway worked.
3. **Internet by IP.** `ping -c 4 8.8.8.8` got 4/4 replies. Internet connectivity by IP worked even while names failed. `tracepath 8.8.8.8` ended with `Too many hops`; this was a dead end and did not identify the fault.
4. **Name resolution.** `getent hosts google.com` returned no output twice, and `resolvectl query google.com` timed out. `resolvectl status` showed the upstream DNS server as `10.255.255.53`. `/etc/resolv.conf` pointed to `127.0.0.53`, which is the normal local stub for `systemd-resolved`, not the upstream server.

**Root cause.** `/etc/netplan/00-installer-config.yaml` had `dhcp4: true` but also `dhcp4-overrides: use-dns: false` and `nameservers: addresses: [10.255.255.53]`. This made Ubuntu ignore DNS supplied by DHCP and use the manually configured server, which timed out. The address, route and IP connectivity were not the fault.

**Proof of cause (temporary fix).** I ran `sudo resolvectl dns enp0s3 1.1.1.1`. Then the same `getent hosts google.com` check that had failed returned four addresses. This isolated the problem to the DNS configuration without changing the persistent file yet.

**Fix.** I changed only the nameserver address in `/etc/netplan/00-installer-config.yaml` from `[10.255.255.53]` to `[1.1.1.1]`. `sudo netplan generate` completed without an error, then I ran `sudo netplan apply` and rebooted the VM. An attempt to read the file with plain `cat` produced `Permission denied`; `sudo cat` confirmed the saved value.

**After reboot.** `resolvectl status` showed `1.1.1.1` as the current DNS server. `getent hosts google.com` returned four addresses, and `ping -c 4 8.8.8.8` got 4/4 replies. The DNS change survived the reboot. The gateway had been verified before the fix; the supplied after-reboot evidence does not include a second gateway ping or a separate shared-folder server test.

**Second adapter.** `ip link` showed only `enp0s3` besides the loopback interface, so there was no second network adapter to check.

### Which shell made the fault easier to find

On Windows, PowerShell was easier for the decisive step. `Get-NetFirewallRule` could filter the whole rule set down to enabled outbound block rules and returned a single suspicious rule, whereas `netsh advfirewall firewall show rule name=all` prints every rule and has to be searched by hand. CMD with `netsh` was easier for saving clean text evidence: in Windows PowerShell 5.1 `>` writes UTF-16, which `findstr` could not read. On Ubuntu, Bash made the DNS fault straightforward to isolate: `resolvectl status` displayed the active DNS server, `getent hosts` gave a direct name-resolution test, and `cat` exposed the persistent Netplan setting.

## 4. Evidence

| File | What it proves |
|---|---|
| `win-route-fault.txt` | The IPv4 route table during the fault: a normal default route via 10.0.2.2 on 10.0.2.15 and no persistent routes, so routing was not the cause. |
| `win-fw-block-rules.txt` | The only enabled outbound block rule in the active firewall configuration is "Delivery Optimization (Outbound)", profile Any. |
| `win-fw-rule-details.txt` | The rule's details: enabled, direction Out, action Block, profiles Domain, Private and Public, local IP Any, remote IP Any, protocol Any, no grouping, source Local Setting. |
| `win-after-disable1.txt` | With only that rule disabled, the gateway answers: 4/4 replies, 0% loss. |
| `win-after-disable2.txt` | With the rule disabled, `ping 8.8.8.8` gets 4/4 replies, about 83 ms. |
| `win-after-disable3.txt` | With the rule disabled, `nslookup google.com` resolves through 10.0.2.3. |
| `win-fw-out.txt` | The first outbound-rule dump, saved in UTF-16; this led to the unsuccessful `findstr` search recorded as a dead end. |
| `linux-ip-link.txt` | `enp0s3` was up and had a working link. |
| `linux-ip-addr.txt` | Ubuntu had `192.168.56.36/16` on `enp0s3`. |
| `linux-ip-route.txt` | A default route via `192.168.0.1` existed. |
| `linux-tracepath.txt` | The tracepath dead end: `Too many hops` did not establish the cause. |
| `linux-ping-gateway.txt` | The gateway answered 4/4 pings before the fix. |
| `linux-ip-neigh.txt` | The gateway appeared as `REACHABLE`. |
| `linux-ping-ip.txt` | `8.8.8.8` answered 4/4 pings while DNS was failing. |
| `linux-resolvectl-status.txt` | The upstream DNS server during the fault was `10.255.255.53`. |
| `linux-resolv-conf.txt` | `/etc/resolv.conf` used the normal local `127.0.0.53` stub. |
| `linux-getent-hosts.txt` | Name resolution worked after temporarily switching the DNS server to `1.1.1.1`. |
| `linux-dns-after-reboot.txt` | The active DNS server was still `1.1.1.1` after reboot. |
| `linux-getent-after-reboot.txt` | `google.com` resolved after reboot. |
| `linux-ping-after-reboot.txt` | Internet connectivity by IP remained working after reboot. |
| `linux-netplan-before.txt` | Shows wrong settings of DNS. |

## 5. What I would do differently

Dead ends, all recorded in the Windows transcript:

- **A typing mistake in `netsh`.** I left out the word `firewall` in `netsh advfirewall show rule ...`, got "command was not found", and the error text was saved into the evidence file.
- **`findstr` on a UTF-16 file.** The file saved with PowerShell's `>` could not be searched. I should have used CMD or `Out-File -Encoding utf8` from the start.
- **A wrong PowerShell command.** `Get-NetFirewallRule -DisplayName ... -Action Block` failed with AmbiguousParameterSet, so the variable stayed empty and the commands after it failed with null errors. Filtering with `Where-Object` fixed it.

The one that cost the most time was `netsh advfirewall firewall show rule name=all dir=out verbose > evidence\win-fw-out.txt` took me about an hour to search through.

Next time, when a ping to the gateway fails with "General failure" while `ipconfig` and `route print` look correct, I would go straight to the outbound firewall rules (enabled block rules in `Get-NetFirewallRule`) before looking at DNS.

On Ubuntu, `tracepath 8.8.8.8` took time but did not locate the fault; a direct gateway ping and an IP ping answered the more useful questions. I also tried plain `cat` on a root-owned Netplan file and got `Permission denied`, then repeated it with `sudo`. Next time, once the gateway and an internet IP answer but a name does not, I would check `resolvectl status`, test the configured DNS, and inspect Netplan earlier.

---

*AI use is declared in the AI table of the repository's root README.*
