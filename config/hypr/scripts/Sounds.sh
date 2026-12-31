#!/usr/bin/env bash
# Sonidos del sistema:  Sounds.sh --volume | --screenshot | --error
# Los tuyos van en hypr/sounds: volume.ogg, screenshot.ogg y error.ogg.
case "${1:-}" in
  --volume) tuyo=volume; tema=audio-volume-change ;;
  --screenshot) tuyo=screenshot; tema=screen-capture ;;
  --error) tuyo=error; tema=dialog-error ;;
  *) echo "Sounds.sh --volume | --screenshot | --error" >&2; exit 2 ;;
esac
for f in "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/sounds/$tuyo.ogg" \
         {"$HOME/.local/share",/usr/share,/run/current-system/sw/share}/sounds/freedesktop/stereo/"$tema".{oga,ogg,wav}; do
  [[ -f "$f" ]] || continue
  for con in paplay pw-play; do
    if command -v "$con" >/dev/null; then "$con" "$f" >/dev/null 2>&1 & exit 0; fi
  done
done
exit 1
