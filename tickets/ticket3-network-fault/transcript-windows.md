# Transcript — Windows guest (Lab02)

Rows are in the order the commands were run. Dead ends are kept in. Long output is saved in `evidence/` and linked from the row. This table was put together from the screenshots and saved output of the lab session, with AI help (declared in the root README).

[TODO: add the Step 0 "before the fault" row if you saved `evidence\windows-beforefault.txt`.]

## Finding the fault

| # | Command | Expected | Got | Concluded |
|---|---|---|---|---|
| 1 | `ping 8.8.8.8` | replies from 8.8.8.8 | "General failure." ×4; sent 4, received 0, lost 4 (100% loss) | I pinged an IP, so DNS is not involved. "General failure" means the packets are not even being sent. Suspect the address, the route or filtering; not yet which |
| 2 | `netsh interface show interface` | Ethernet Enabled / Connected | Enabled, Connected, Dedicated, "Ethernet" | The adapter is on and linked, so layer 1 is fine. The address has not been checked yet |
| 3 | `ipconfig /all` | an address, mask, gateway and DNS server | The first screen showed only the top (host name Lab02, IP routing disabled), so I scrolled to the adapter: DHCP on, IPv4 10.0.2.15, mask 255.255.255.0, gateway 10.0.2.2, DHCP server 10.0.2.2, DNS 10.0.2.3, lease obtained 18 Dec 2026 13:35 | The address setup is complete and plausible (10.0.2.x is VirtualBox NAT, not 192.168.x.x). So it is not DHCP, the mask or the DNS settings. Still nothing leaves, so check the route table and the gateway next |
| 4 | `route print -4 > evidence\win-route-fault.txt` | a default route via the gateway | `0.0.0.0/0` via 10.0.2.2 on 10.0.2.15, metric 25; on-link route for 10.0.2.0/24; Persistent Routes: None ([file](evidence/win-route-fault.txt)) | The route table is correct, so the fault is not routing |
| 5 | `ping 10.0.2.2` | reply from the gateway | "General failure." ×4, 100% loss | The gateway is on my own subnet, so this is not routing, DNS or the internet. Something on this machine stops the packet |
| 6 | `arp -a` | an entry for the gateway | 10.0.2.2 dynamic, 52-54-00-12-35-00 (10.0.2.3 has the same MAC) | ARP is answered, so layer 2 works and the virtual cable and NAT are fine. The same MAC for both addresses is normal for VirtualBox NAT. The block must be at the IP level on this machine, so suspect the firewall |
| 7 | `netsh advfirewall show currentprofile` | firewall on, outbound allowed | Public profile, State ON, Firewall Policy `BlockInbound,AllowOutbound` | The default policy is normal. If it is the firewall, a specific rule is doing it |
| 8 | `netsh advfirewall show rule name=all dir=out verbose > win-fw-out.txt` | a list of outbound rules | "The following command was not found: advfirewall show rule name=all dir=out verbose." | **Dead end.** I left out the word `firewall`, and the error text went into the output file. Reran with the correct command (row 11) |
| 9 | `nslookup google.com` | an IP address | 4× "DNS request timed out", Server: UnKnown, Address: 10.0.2.3, "Request to UnKnown timed-out" | The DNS server address is the right one but it is unreachable, which is the same symptom as the gateway. "UnKnown" only means the reverse name of 10.0.2.3 is missing. DNS is a victim here, not the cause |
| 10 | `Test-NetConnection 8.8.8.8 -Port 53` | TCP connect succeeds | "TCP connect failed", "Ping failed with status: 11050", PingSucceeded False, TcpTestSucceeded False, source 10.0.2.15 | Not only ICMP: TCP fails too. Everything leaving this machine is blocked |
| 11 | `netsh advfirewall firewall show rule name=all dir=out verbose > win-fw-out.txt` | a list of outbound rules | A file too large to read in screenshots [TODO: confirm you reran it and where it was saved] | Too long to read by eye. I need to filter instead |
| 12 | `findstr /n /i "Block" win-fw-out.txt` | lines containing "Block" | "FINDSTR: Warning - input file ... is in Unicode format." | **Dead end.** PowerShell's `>` saved the file as UTF-16, which `findstr` cannot search. I switched to filtering inside PowerShell |
| 13 | `Get-NetFirewallRule -PolicyStore ActiveStore -Direction Outbound -Action Block -Enabled True \| Format-Table DisplayName,Profile -AutoSize > evidence\win-fw-block-rules.txt` | no block rules, or a few I recognise | One rule: "Delivery Optimization (Outbound)", Profile Any ([file](evidence/win-fw-block-rules.txt)) | One enabled outbound block rule applies on every network. It is the prime suspect. I still need to see what it matches |

## Looking closely at the suspect rule

| # | Command | Expected | Got | Concluded |
|---|---|---|---|---|
| 14 | `$r = Get-NetFirewallRule -DisplayName "Delivery Optimization (Outbound)" -Action Block` | the rule stored in `$r` | "Parameter set cannot be resolved using the specified named parameters" (AmbiguousParameterSet) | **Dead end.** `-DisplayName` and `-Action` cannot be combined, so `$r` stayed empty |
| 15 | `$r \| Format-List DisplayName,DisplayGroup,...` then `$r \| Get-NetFirewallAddressFilter \| Format-List RemoteAddress` | rule properties; the address filter | The first printed nothing; the second: "Cannot validate argument on parameter 'AssociatedNetIPsecMainModeRule'. The argument is null." | **Dead end, same cause as row 14.** The variable was empty, hence the null argument |
| 16 | `$r = Get-NetFirewallRule -PolicyStore ActiveStore -DisplayName "Delivery Optimization (Outbound)" \| Where-Object { $_.Action -eq 'Block' -and $_.Direction -eq 'Outbound' }` | `$r` holds the rule | No output | An assignment prints nothing, so empty output does not mean failure. The next row shows it worked |
| 17 | `$r \| Format-List DisplayName,DisplayGroup,Description,Enabled,Direction,Action,Profile,PolicyStoreSource,PolicyStoreSourceType` | a normal Windows rule | Enabled True, Outbound, Block, Profile Any, DisplayGroup empty, Description empty, PolicyStoreSource PersistentStore, Type Local | Not a built-in rule: no group, no description, a local rule. Because it is in the local store, `netsh` can delete it |
| 18 | `$r \| Get-NetFirewallAddressFilter \| Format-List RemoteAddress` | a specific address | `RemoteAddress : Internet` | See row 20, which gives a different reading |
| 19 | `$r \| Get-NetFirewallPortFilter \| Format-List Protocol,RemotePort` and `$r \| Get-NetFirewallApplicationFilter \| Format-List Program` | specific protocol, port and program | Protocol Any, RemotePort Any, Program Any | The rule applies to all protocols, ports and programs, so it blocks everything |
| 20 | `netsh advfirewall firewall show rule name="Delivery Optimization (Outbound)" verbose > evidence\win-fw-rule-details.txt` | the same rule details | Enabled Yes, Direction Out, Profiles Domain,Private,Public, no grouping, LocalIP Any, **RemoteIP Any**, Protocol Any, Action Block, rule source Local Setting ([file](evidence/win-fw-rule-details.txt)) | The saved text says RemoteIP Any, while the PowerShell address filter in row 18 said Internet. `Any` fits the retest below, where even the gateway was blocked. [TODO: say which reading you trust and why] |

## Temporary fix: prove the cause

| # | Command | Expected | Got | Concluded |
|---|---|---|---|---|
| 21 | `netsh advfirewall firewall set rule name="Delivery Optimization (Outbound)" dir=out new enable=no` | the rule is disabled | "Updated 1 rule(s). Ok." | Temporary fix: only the suspect rule is switched off. The firewall itself stays on |
| 22 | `ping 10.0.2.2 > evidence\win-after-disable1.txt` | reply from the gateway | 4/4 replies, <1 ms, 0% loss ([file](evidence/win-after-disable1.txt)) | The gateway is reachable again, so this rule was blocking it |
| 23 | `ping 8.8.8.8 > evidence\win-after-disable2.txt` | replies | 4/4 replies, about 83 ms, 0% loss ([file](evidence/win-after-disable2.txt)) | The internet by IP works. The cause is confirmed: the outbound block rule |
| 24 | `nslookup google.com > evidence\win-after-disable3.txt` | an IP address | Answer from 10.0.2.3 with IPv6 and IPv4 addresses for google.com ([file](evidence/win-after-disable3.txt)) | Names resolve again. DNS was never broken; it was blocked |

## Permanent fix and after-reboot check

| # | Command | Expected | Got | Concluded |
|---|---|---|---|---|
| 25 | `netsh advfirewall firewall delete rule name="Delivery Optimization (Outbound)" dir=out` | "Deleted 1 rule(s)." | "No rules match the specified criteria." | Nothing was left to delete: the rule was already gone when this ran. [TODO: if an earlier delete printed "Deleted 1 rule(s).", add that as its own row before this one] |
| 26 | `netsh advfirewall firewall show rule name="Delivery Optimization (Outbound)"` | "No rules match the specified criteria." | "No rules match the specified criteria." | The rule is no longer in the configuration |
| 27 | **Reboot** | | [TODO: boot-time proof, saved as `evidence/win-boot-time.txt`] | [TODO: confirm that rows 28–33 were run after this restart] |
| 28 | `ping 10.0.2.2` | reply from the gateway | 4/4 replies, <1 ms, 0% loss | The gateway is reachable with the rule deleted |
| 29 | `ping 8.8.8.8` | replies | 4/4 replies, 82–84 ms (average 83 ms), 0% loss | The internet by IP works without the rule |
| 30 | `nslookup google.com` | an IP address | Answer from 10.0.2.3 with several IPv6 and IPv4 addresses | Names resolve |
| 31 | `Test-NetConnection google.com -Port 443` (stand-in for the shared folder) | TcpTestSucceeded True | TcpTestSucceeded True (RemoteAddress 142.251.14.100, source 10.0.2.15) | A connection to a website on the internet opens by name, which is our stand-in for the shared folder |
| 32 | `Get-NetFirewallRule -PolicyStore ActiveStore -Direction Outbound -Action Block -Enabled True` | no output | "No matching MSFT_NetFirewallRule objects found by CIM query" (ObjectNotFound) | That error is how this command reports an empty result: there are no enabled outbound block rules, so the rule did not come back |
| 33 | `ipconfig /all` | the same address, gateway and DNS as in row 3 | DHCP on; IPv4 10.0.2.15; mask 255.255.255.0; gateway 10.0.2.2; DHCP server 10.0.2.2; DNS 10.0.2.3; new lease obtained 19 Dec 2026 19:43. The interface number in the IPv6 addresses is now %4 (it was %3 in row 3) | The address setup is unchanged, so the fix did not touch it. The changed interface number does not affect the IPv4 settings. [TODO: be ready to say why it changed, or leave this remark out] |

The VM has one network adapter, so there was no second adapter to check.

[TODO: rows 28–33 so far exist only as screenshots. Save them as text in `evidence/` and link them from the rows.]
