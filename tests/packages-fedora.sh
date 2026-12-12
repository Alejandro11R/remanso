#!/usr/bin/env bash
# Every program in installer/packages.txt must have a Fedora name in installer/packages-fedora.txt,
# and every Fedora name must exist (official repos + the three COPR repos). Hyprland from them must
# be 0.57 or newer and read this repo's Lua configuration. Runs as root in a fedora container:
#   docker run --rm -v "$PWD:/r:ro" fedora:45 bash /r/tests/packages-fedora.sh
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit; BAD=0
fail() { echo "  FAIL  $*"; BAD=$((BAD+1)); }
T=installer/packages-fedora.txt
[[ -f $T ]] || { echo "  FAIL  $T is missing"; exit 1; }
mapfile -t arch < <(grep -v '^#' installer/packages.txt | tr ' ' '\n' | grep .)
arch+=(intel-media-driver bibata-cursor-theme-bin flat-remix flat-remix-gtk)
for p in "${arch[@]}"; do
  n="$(grep -v '^#' "$T" | awk -v p="$p" '$1 == p' | wc -l)"
  (( n == 1 )) || fail "$p has $n lines in $T"
done
mapfile -t fed < <(grep -v '^#' "$T" | awk 'NF > 1 { for (i = 2; i <= NF; i++) print $i }' | grep -v '^[-@]' | cut -d'|' -f1 | sort -u)

dnf -q -y install dnf5-plugins >/dev/null 2>&1 || dnf -q -y install 'dnf-command(copr)' >/dev/null 2>&1 || fail "no copr plugin"
for r in sdegler/hyprland alebastr/sway-extras yselkowitz/nwg-shell; do
  dnf -q -y copr enable "$r" >/dev/null 2>&1 || fail "could not enable COPR $r"
done
# A desktop Fedora already has tuned-ppd, and many have RPM Fusion's ffmpeg: installing what is
# missing (the installer's way, "a|b" alternatives included) must not clash with them
dnf -q -y install tuned-ppd >/dev/null 2>&1 || fail "could not install tuned-ppd"
v="$(rpm -E %fedora)"
dnf -q -y install "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-$v.noarch.rpm" >/dev/null 2>&1 \
  && dnf -q -y install ffmpeg >/dev/null 2>&1 || fail "could not install RPM Fusion's ffmpeg"
falta=()
while read -r p; do
  IFS='|' read -ra alts <<< "$p"; ok=0
  for x in "${alts[@]}"; do if rpm -q "$x" >/dev/null 2>&1; then ok=1; fi; done
  (( ok )) || falta+=("${alts[0]}")
done < <(grep -v '^#' "$T" | awk 'NF > 1 { for (i = 2; i <= NF; i++) print $i }' | grep -v '^[-@]')
sim="$(dnf install --assumeno "${falta[@]}" 2>&1 || true)"
# dnf does not stop on these: it leaves the package out (quickshell, once) and goes on
if grep -qiE '^ *problem|conflicts with|^Skipping packages' <<< "$sim"; then
  fail "installing what is missing clashes or leaves packages out"; grep -iE -A2 'problem|conflicts|^Skipping' <<< "$sim" | head -8
fi
# The password window: Polkit.sh must find the one Fedora installs
agente="$(dnf -q repoquery -l mate-polkit 2>/dev/null | grep -E 'polkit-mate-authentication-agent-1$' | head -n1)"
[[ -n "$agente" ]] && grep -qF "\"$agente\"" config/hypr/scripts/Polkit.sh || fail "Polkit.sh does not know where mate-polkit is (${agente:-not found})"
mapfile -t hay < <(dnf -q repoquery --available --qf '%{name}\n' "${fed[@]}" 2>/dev/null | sort -u)
for p in "${fed[@]}"; do grep -qx -- "$p" <<< "$(printf '%s\n' "${hay[@]}")" || fail "$p does not exist in Fedora"; done

if dnf -q -y install hyprland >/dev/null 2>&1; then
  v="$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)"
  [[ -n "$v" && "$(printf '%s\n0.57.0\n' "$v" | sort -V | head -1)" == 0.57.0 ]] || fail "Hyprland $v is older than 0.57"
  # Hyprland refuses to run as root: check the configuration as a normal user
  id tester >/dev/null 2>&1 || useradd -m tester
  TH="$(getent passwd tester | cut -d: -f6)"; TC="$TH/.config"
  rm -rf "$TC/hypr"; mkdir -p "$TC" /tmp/xdg-tester
  cp -R config/hypr "$TC/hypr"; chown -R tester: "$TC" /tmp/xdg-tester; chmod 700 /tmp/xdg-tester
  runuser -u tester -- env HOME="$TH" XDG_RUNTIME_DIR=/tmp/xdg-tester Hyprland --verify-config --config "$TC/hypr/hyprland.lua" >/tmp/verify.log 2>&1 \
    || { fail "Hyprland does not read the Lua configuration"; tail -5 /tmp/verify.log; }
else
  fail "hyprland does not install"
fi
# The downloads still exist and are the files whose sha256 is in the table
while read -r n url sum _; do
  got="$(curl -fsSL --retry 3 --max-time 600 "$url" | sha256sum | cut -c1-64)" || true
  [[ "$got" == "$sum" ]] || fail "$n: the download changed or is gone ($url)"
done < <(grep -v '^#' installer/descargas-fedora.txt | grep .)
echo "${#arch[@]} programs, ${#fed[@]} Fedora names, $BAD failed"; (( BAD == 0 ))
