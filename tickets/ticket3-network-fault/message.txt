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
- **"The internet is broken"** is too vague. On the Windows machine the symptoms were much wider than the internet: even the gateway on our own subnet did not answer. The failing name lookup was the most visible symptom, but it was a consequence and not the cause.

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

[TODO: path through the layers, root cause, temporary fix, permanent fix, after-reboot check.]

### Which shell made the fault easier to find

[TODO: complete after the Linux side.] On Windows, PowerShell was easier for the decisive step. `Get-NetFirewallRule` could filter the whole rule set down to enabled outbound block rules and returned a single suspicious rule, whereas `netsh advfirewall firewall show rule name=all` prints every rule and has to be searched by hand. CMD with `netsh` was easier for saving clean text evidence: in Windows PowerShell 5.1 `>` writes UTF-16, which `findstr` could not read.

## 4. Evidence

| File | What it proves |
|---|---|
| `win-route-fault.txt` | The IPv4 route table during the fault: a normal default route via 10.0.2.2 on 10.0.2.15 and no persistent routes, so routing was not the cause. |
| `win-fw-block-rules.txt` | The only enabled outbound block rule in the active firewall configuration is "Delivery Optimization (Outbound)", profile Any. |
| `win-fw-rule-details.txt` | The rule's details: enabled, direction Out, action Block, profiles Domain, Private and Public, local IP Any, remote IP Any, protocol Any, no grouping, source Local Setting. |
| `win-after-disable1.txt` | With only that rule disabled, the gateway answers: 4/4 replies, 0% loss. |
| `win-after-disable2.txt` | With the rule disabled, `ping 8.8.8.8` gets 4/4 replies, about 83 ms. |
| `win-after-disable3.txt` | With the rule disabled, `nslookup google.com` resolves through 10.0.2.3. |
| `win-fw-out.txt` | [TODO: describe, or drop if it is not needed. It is the first attempt at dumping outbound rules and was saved in UTF-16.] |

[TODO: add the before-fault ping files, the after-reboot files, and the Linux evidence.]

## 5. What I would do differently

Dead ends, all recorded in the Windows transcript:

- **A typing mistake in `netsh`.** I left out the word `firewall` in `netsh advfirewall show rule ...`, got "command was not found", and the error text was saved into the evidence file.
- **`findstr` on a UTF-16 file.** The file saved with PowerShell's `>` could not be searched. I should have used CMD or `Out-File -Encoding utf8` from the start.
- **A wrong PowerShell command.** `Get-NetFirewallRule -DisplayName ... -Action Block` failed with AmbiguousParameterSet, so the variable stayed empty and the commands after it failed with null errors. Filtering with `Where-Object` fixed it.

The one that cost the most time was `netsh advfirewall firewall show rule name=all dir=out verbose > evidence\win-fw-out.txt` took me about an hour to search through.

Next time, when a ping to the gateway fails with "General failure" while `ipconfig` and `route print` look correct, I would go straight to the outbound firewall rules (enabled block rules in `Get-NetFirewallRule`) before looking at DNS.

---

*AI use is declared in the AI table of the repository's root README.*
