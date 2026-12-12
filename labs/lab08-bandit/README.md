# Lab 8 — Bandit 0–12 and a Bash script

**Pair:** [Name 1] / [Name 2]  
**Date:** 12 December 2026

## Levels

The table records the command that revealed the password for the next level. Passwords are kept in a private file outside this repository.

| Level | Command | Reasoning |
| --- | --- | --- |
| 0 → 1 | `ls -la`<br>`cat readme` | The goal points to a file named `readme` in the home directory, so I listed the files and read that file. |
| 1 → 2 | `ls -la`<br>`cat ./-` | The filename is `-`, which `cat` would otherwise treat as standard input; the `./` prefix makes it a file path. |
| 2 → 3 | `ls -la`<br>`cat ./--spaces\ in\ this\ filename--` | The filename contains spaces, so escaping each space keeps the shell from splitting it into separate arguments. |
| 3 → 4 | `ls -la inhere`<br>`cat inhere/...Hiding-From-You` | The target is hidden in `inhere`; `ls -la` shows names beginning with a dot so I could read it. |
| 4 → 5 | `file ./inhere/*`<br>`cat ./inhere/-file07` | `file` identified the only human-readable file as ASCII text, so I read that file. |
| 5 → 6 | `find inhere -type f -size 1033c ! -executable`<br>`cat inhere/maybehere07/.file2` | The goal gives the file's size and says it is not executable, so `find` narrowed the search to the matching file. |
| 6 → 7 | `find / -type f -user bandit7 -group bandit6 -size 33c 2>/dev/null`<br>`cat /var/lib/dpkg/info/bandit7.password` | The goal specifies the owner, group, and size; `find` matched those properties and suppressed inaccessible-directory errors. |
| 7 → 8 | `grep "millionth" data.txt` | The password is on the line containing `millionth`, so `grep` selected that line. |
| 8 → 9 | `sort data.txt \| uniq -u` | The wanted line occurs once; sorting brings duplicates together so `uniq -u` can isolate it. |
| 9 → 10 | `strings data.txt \| grep "==="` | `strings` extracts readable text from the file, and `grep` keeps the line marked by several `=` characters. |
| 10 → 11 | `base64 -d data.txt` | The file contains Base64-encoded text, so decoding it reveals the next password. |
| 11 → 12 | `tr 'A-Za-z' 'N-ZA-Mn-za-m' < data.txt` | The text uses ROT13, so `tr` shifts each letter by 13 positions while leaving other characters unchanged. |
| 12 → 13 | `xxd -r data.txt > file.bin`, then `file` and the appropriate `gzip`, `bzip2`, and `tar` commands; finally `cat data8.bin` (full sequence below) | The source is a hex dump of files compressed in several layers, so I reversed the dump and checked the type after each extraction. |

### Level 12 → 13: extraction sequence

I worked in a temporary directory because the Bandit home directory is not writable. After each extraction, `file` showed which format to unpack next. The names produced by `tar` may differ; use the actual filenames it prints.

```bash
cd "$(mktemp -d)"
cp ~/data.txt .
xxd -r data.txt > file.bin
file file.bin

mv file.bin file.bin.gz
gzip -d file.bin.gz
file file.bin

mv file.bin file.bin.bz2
bzip2 -d file.bin.bz2
file file.bin

mv file.bin file.bin.gz
gzip -d file.bin.gz
file file.bin

tar -xvf file.bin
file data5.bin
tar -xvf data5.bin
file data6.bin

mv data6.bin data6.bin.bz2
bzip2 -d data6.bin.bz2
file data6.bin

tar -xvf data6.bin
file data8.bin
mv data8.bin data8.bin.gz
gzip -d data8.bin.gz
file data8.bin
cat data8.bin
```

## The script

`scripts/bandit.sh` will take one level number and connect to the corresponding `bandit` user over SSH on port 2220. It must reject a missing or nonnumeric argument with a clear error and a nonzero exit code. The script will not contain passwords; SSH will request the password at login.

## What did not work the first time

I tried to run `ssh` for the next level while still logged into the previous Bandit level. The server blocked the connection from localhost, so I learned to use `exit` and reconnect from my own computer.

## Evidence

The following text files will be added after the script is implemented and tested:

- `evidence/script-run-level-5.txt` — a successful connection using the script.
- `evidence/script-run-no-argument.txt` — the refusal message and exit code.
- `evidence/shellcheck-clean.txt` — ShellCheck output with no findings.

Before adding evidence to GitHub, check each file for passwords and remove any sensitive output.
