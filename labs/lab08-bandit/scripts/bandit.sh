#!/usr/bin/env bash
set -euo pipefail

# Usage: ./bandit.sh <level>
# Connect to the requested OverTheWire Bandit level.

if [[ $# -ne 1 ]]; then
  printf 'Usage: %s <level>\n' "$0" >&2
  exit 1
fi

if [[ ! $1 =~ ^[0-9]+$ ]]; then
  printf 'Error: level must be a number.\n' >&2
  exit 1
fi

user="bandit${1}"
ssh -p 2220 "${user}@bandit.labs.overthewire.org"
