#!/usr/bin/env bash
# Every program in installer/packages.txt must exist in the Arch repos or in AUR.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit; BAD=0; aur=()
mapfile -t list < <(grep -v '^#' installer/packages.txt | tr ' ' '\n' | grep .)
list+=(intel-media-driver bibata-cursor-theme-bin flat-remix flat-remix-gtk)
for p in "${list[@]}"; do pacman -Si "$p" >/dev/null 2>&1 || pacman -Sgq "$p" >/dev/null 2>&1 || [[ -n "$(pacman -Ssq "^$p\$" 2>/dev/null)" ]] || aur+=("$p"); done
for p in "${aur[@]}"; do
  n="$(curl -fsS --retry 3 --max-time 20 "https://aur.archlinux.org/rpc/v5/info/$p" | python3 -c 'import json,sys; print(json.load(sys.stdin)["resultcount"])')" || { echo "  could not ask AUR about $p"; BAD=$((BAD+1)); continue; }
  if [[ "$n" == 1 ]]; then echo "  AUR   $p"; else echo "  FAIL  $p does not exist"; BAD=$((BAD+1)); fi
done
echo "${#list[@]} programs, ${#aur[@]} from AUR, $BAD failed"; (( BAD == 0 ))
