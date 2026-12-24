# Amirgali Aruzhan. Group-5.
## Step 3 — The fifteen questions.
### Q1 — stop a service
**Answer:** `Stop-Service`. The `-Force` parameter stops a service even if it has dependent services.  
**Path:** `Get-Command -Verb Stop` → `Get-Help Stop-Service -Examples` → `Get-Help Stop-Service -Parameter Force`  

### Q2 — list a folder and its subfolders
**Answer:** `Get-ChildItem`, with the `-Recurse` parameter.  
**Path:** `Get-Command -Noun ChildItem` → `Get-Help Get-ChildItem -Parameter Recurse`  

### Q3 — show hidden files
**Answer:** `-Force` shows hidden items together with the normal ones. Yes, there is more than one way: `-Hidden` or `-Attributes Hidden` shows only the hidden items.  
**Path:** `Get-Help Get-ChildItem -Full | more`  

### Q4 — 20 newest System events
**Answer:** `Get-WinEvent -LogName System -MaxEvents 20`  
**Path:** `Get-Help Get-WinEvent -Examples` → `Get-Help Get-WinEvent -Parameter MaxEvents`  

### Q5 — wildcards in Get-Process -Name
**Answer:** Yes, `-Name` accepts wildcards such as `svc*`. The line of help: `Accept wildcard characters?  true`  
**Path:** `Get-Help Get-Process -Parameter Name`  

### Q6 — what is gci
**Answer:** `gci` is an alias of `Get-ChildItem`. The other aliases on my machine are `dir` and `ls`.  
**Path:** `Get-Alias gci` → `Get-Alias -Definition Get-ChildItem`  

### Q7 — cmdlets with the noun Item
**Answer:** There are 9: `Clear-Item`, `Copy-Item`, `Get-Item`, `Invoke-Item`, `Move-Item`, `New-Item`, `Remove-Item`, `Rename-Item`, `Set-Item`.  
**Path:** `Get-Command -Noun Item -CommandType Cmdlet` (error) → `Get-Command -Noun Item` → `(Get-Command -Noun Item).Count`  
**Note (optional):** `-Noun` and `-CommandType` cannot be used together: "Parameter set cannot be resolved".

### Q8 — Create or New
**Answer:** `New`. `Create` is not in the list of approved verbs. `Get-Verb` shows the list.  
**Path:** `Get-Command -Noun Verb` → `Get-Verb`  

### Q9 — memory properties of a process
**Answer:** `WorkingSet64`, `PrivateMemorySize64`, `PagedMemorySize64`, `VirtualMemorySize64`.  
**Path:** `Get-Process | Get-Member`  

### Q10 — type of Get-Service objects
**Answer:** `System.ServiceProcess.ServiceController`  
**Path:** `Get-Service | Get-Member`  
**Note (optional):** `Get-Member` showed the TypeName as `System.Service.ServiceController#StartupType`. The property types in the same output use the `System.ServiceProcess` namespace.

### Q11 — comparison operators
**Answer:** `about_Comparison_Operators`. The case-sensitive equality operator is `-ceq`.  
**Path:** `Get-Help about_Comparison*` → `Get-Help about_Comparison_Operators | more`  

### Q12 — TCP port 443
**Answer:** `Test-Connection example.com -TcpPort 443`  
**Path:** `Get-Command *connection*` → `Get-Help Test-Connection -Parameter TcpPort`  

### Q13 — what -WhatIf does
**Answer:** `-WhatIf` shows what would happen if the command ran, without actually running it. `about_CommonParameters` explains it.  
**Path:** `Get-Help Stop-Service -Parameter WhatIf` → `Get-Help about_CommonParameters | more`  

### Q14 — export to CSV
**Answer:** `Export-Csv`. The `-NoClobber` parameter stops it from overwriting an existing file.  
**Path:** `Get-Command -Noun Csv` → `Get-Help Export-Csv -Parameter NoClobber`  

### Q15 — execution policy
**Answer:** The policy on my machine is `RemoteSigned`. `Set-ExecutionPolicy` changes it, and `-Scope CurrentUser` changes it only for my user.  
**Path:** `Get-Command *ExecutionPolicy*` → `Get-ExecutionPolicy` → `Get-Help Set-ExecutionPolicy -Parameter Scope`  

## Step 4 — three questions in CMD

### Q1 — stop a service
**CMD command:** `sc stop <service>` or `net stop <service>`  
**Help I read:** `help` → `sc /?` → `sc stop /?` (failed) → `net help stop`  
**Could not find:** neither help page I read shows a parameter like `-Force`. `net help stop` only says that stopping one service can stop others. `sc stop /?` did not show help: it treated `/?` as a service name and returned `OpenService FAILED 123`.

### Q2 — list a folder and its subfolders
**CMD command:** `dir /s`  
**Help I read:** `help` → `dir /?`  
**Could not find:** nothing was missing for this question.

### Q3 — show hidden files
**CMD command:** `dir /a` shows all files including hidden ones; `dir /a:h` shows only hidden files.  
**Help I read:** `dir /?`  
**Could not find:** the help does not clearly say what `/A` does without any attributes.

## Step 5 — which help system was harder

CMD help was harder for me. In PowerShell, `Get-Command -Verb Stop` led me to `Stop-Service`, while CMD's `help` only gives one list of names to read through, and `net` is not even in it. The CMD help pages are not consistent: `dir /?` worked, `net` needed `net help stop`, and `sc stop /?` ended with `OpenService FAILED 123`. `Get-Help Stop-Service -Examples` showed an example with a service that has dependent services, but `net help stop` had no examples. In PowerShell I could also check what a command returns with `Get-Member`, which I did not find in CMD's help. PowerShell was not perfect either: `Get-Command -Noun Item -CommandType Cmdlet` gave a parameter set error.
