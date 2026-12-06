# Lab 7 — CLI dojo
 
Pair: Amirgali A. + Kelis A. · Started: 16:25 · Finished: 17:00
 
Everything was done in the Command Prompt on the Windows guest, with no graphical tools. Working folder: `C:\dojo`.
 
| # | Challenge | Command | Time |
|---|-----------|---------|------|
| 1 | Print the current folder | `cd` | 16:25 |
| 2 | Create `C:\dojo\a\b\c` | `mkdir C:\dojo\a\b\c` | 16:25 |
| 3 | Write today's date into `info.txt` | `date /t > C:\dojo\info.txt` | 16:26 |
| 4 | Append the computer name, print the file | `echo %COMPUTERNAME% >> C:\dojo\info.txt`, then `type C:\dojo\info.txt` | 16:27 |
| 5 | Home folder and computer name | `echo %USERPROFILE% %COMPUTERNAME%` | 16:28 |
| 6 | `net*.exe` files in System32 | `dir /b C:\Windows\System32\net*.exe` | 16:29 |
| 7 | Count the `.dll` files in System32 | `dir /b C:\Windows\System32\*.dll \| find /c /v ""` | 16:29 |
| 8 | IPv4 address and gateway lines | `ipconfig \| findstr "IPv4 Gateway"` | 16:30 |
| 9 | MAC address | `getmac /v` | 16:36 |
| 10 | Ping the default gateway twice | `ping -n 2 10.0.2.2` | 16:36 |
| 11 | IP of ubuntu.com and the DNS server that answered | `nslookup ubuntu.com` | 16:37 |
| 12 | Route to 8.8.8.8 without name lookups | `tracert -d 8.8.8.8` | 16:38 |
| 13 | PID listening on port 135 | `netstat -ano \| findstr :135` | 16:39 |
| 14 | PID to program name | `tasklist /fi "PID eq 396"` | 16:39 |
| 15 | Start Notepad, end it | `start notepad`, then `taskkill /im notepad.exe` | 16:40 |
| 16 | Every `svchost.exe` with its services | `tasklist /svc /fi "imagename eq svchost.exe"` | 16:41 |
| 17 | Files in `C:\Windows\Logs` changed in the last 7 days | `forfiles /p C:\Windows\Logs /s /d +11/27/2026 /c "cmd /c echo @path @fdate"` | 16:43 |
| 18 | When the machine last booted | `systeminfo \| findstr /c:"System Boot Time"` | 16:43 |
| 19 | Mirror `C:\dojo` to `C:\dojocopy`, skip `*.txt`, write a log | `robocopy C:\dojo C:\dojocopy /MIR /XF *.txt /LOG:%USERPROFILE%\robocopy_dojo.log` | 16:44 |
| 20 | Check protected system files without repairing (Administrator) | `sfc /verifyonly` | 16:45 |
 
## Results
 
- 7: 3434 `.dll` files in System32.
- 8: IPv4 address 10.0.2.15. The gateway line the filter caught is the IPv6 one (`fe80::2%3`). The IPv4 gateway is 10.0.2.2, which is hop 1 in challenge 12.
- 9: MAC address 08-00-27-9E-23-26 on the adapter "Ethernet".
- 11: ubuntu.com resolves to 185.125.190.29, 185.125.190.20 and 185.125.190.21 (plus three IPv6 addresses). The DNS server that answered was 10.0.2.3, shown as "UnKnown" because it has no reverse name.
- 13 and 14: port 135 is listened on by PID 396, which is `svchost.exe`. In challenge 16 that process hosts `RpcEptMapper` and `RpcSs`.
- 17: in a normal window `forfiles` prints "Access is denied" for two protected folders (`MeasuredBoot`, `Telephony`). Those messages go to the screen, not into the evidence file.
- 18: last boot was 12/4/2026, 3:42:44 PM.
- 20: scans Windows system files for corruption and prints whether any integrity violations were found without actually repairing them. — what `sfc /verifyonly` means.
 
## Read the help
 
- 17: `forfiles /?` — the `/d` switch. A plain number such as `-7` selects files *older* than that many days (modified on or before today minus 7). To get files changed in the last 7 days I used `/d +11/27/2026`: the `+` means "on or after", and the date format is MM/dd/yyyy.
- 19: `robocopy /?` — `/MIR` mirrors a directory tree, `/XF *.txt` excludes files by name, `/LOG:file` writes the log to a file.
 
## Five hardest
 
`evidence/output-for-five-hardest.txt` — output of challenges 8, 13, 14, 16 and 17.
 
## What did not work the first time
 
- 5: I typed `%USERPROFILE% %COMPUTERNAME%` without `echo`, and the Command Prompt tried to run the folder path as a program. Fix: put `echo` in front.
- 9: I typed `/v` on its own and got "not recognized". A switch has to come after its command: `getmac /v`.
- 10: I first pinged 10.0.2.15, which is this machine's own address from challenge 8, not the gateway. The filter in challenge 8 only showed the IPv6 gateway line. The IPv4 gateway is 10.0.2.2 (hop 1 of the `tracert` in challenge 12).
- 19: `/LOG:C:\robocopy_dojo.log` failed with "Access is denied", because a normal user cannot create files in the root of `C:`. `robocopy` then stopped with "Invalid Parameter #6". I wrote the log to my user folder instead.
- 20: in the normal window `sfc` said I must be an administrator. I ran it again in the Administrator window.
- Evidence file: my first header for the `forfiles` block said "16", but that command is challenge 17. I rebuilt the file with the correct numbers.
 
## AI use
none
