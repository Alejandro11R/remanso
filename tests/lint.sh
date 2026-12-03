#!/usr/bin/env bash
# Looks for syntax mistakes in every file of the repo.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit; BAD=0; N=0
fail() { BAD=$((BAD+1)); printf '  FAIL  %s\n' "$*"; }
files() { { git ls-files -z -co --exclude-standard 2>/dev/null || find . -type f -not -path './.git/*' -print0; } | while IFS= read -r -d '' f; do if [[ -f "$f" ]]; then printf '%s\0' "$f"; fi; done; }
while IFS= read -r -d '' f; do
  n="${f##*/}"; first="$(head -c 120 "$f" | tr -d '\0' | head -1)"
  case "$n" in
    RofiEmoji.sh) continue ;;                       # has data after "exit": not all of it is a script
    *.lua) N=$((N+1)); luac -p "$f" >/dev/null || fail "$f" ;;
    *.json) N=$((N+1)); python3 -c 'import json,sys; json.load(open(sys.argv[1],encoding="utf8"))' "$f" 2>/dev/null || fail "$f" ;;
    *.py) N=$((N+1)); python3 -c 'import ast,sys; ast.parse(open(sys.argv[1],encoding="utf8").read())' "$f" || fail "$f" ;;
    *) case "$first" in
         '#!'*python*) N=$((N+1)); python3 -c 'import ast,sys; ast.parse(open(sys.argv[1],encoding="utf8").read())' "$f" || fail "$f" ;;
         '#!'*bash*) N=$((N+1)); bash -n "$f" || fail "$f" ;;
         '#!'*sh) N=$((N+1)); sh -n "$f" || fail "$f" ;;
       esac ;;
  esac
done < <(files)
# Links in the READMEs must exist
for f in *.md; do while read -r l; do [[ -e "$l" || -e "public_overlay/$l" ]] || fail "$f: $l does not exist"; done < <(grep -oE '\]\([^)#]+\)|src="[^"]+"' "$f" | sed -E 's/^\]\(//; s/\)$//; s/^src="//; s/"$//' | grep -v '^http'); done
# Personal paths must not slip in (the private repo keeps its own)
if [[ ! -f installer/.personal ]]; then while IFS= read -r -d '' f; do if grep -IlqE '/home/[a-z0-9_]+/(\.config|Documentos|Documents)' "$f"; then fail "$f: personal path"; fi; done < <(files); fi
if command -v shellcheck >/dev/null; then shellcheck -S warning install.sh update.sh uninstall.sh tests/*.sh || fail shellcheck; else echo "  (shellcheck is not installed: skipped)"; fi
echo "$N files checked, $BAD failed"; (( BAD == 0 ))
