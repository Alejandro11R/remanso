# Idioma de los mensajes: ~/.config/alejodots/language ("es" o "en"). Sin archivo, el del sistema.
# Uso:  . lang.sh;  t "texto en español" "text in English"
ALEJO_LANG="$(cat "${XDG_CONFIG_HOME:-$HOME/.config}/alejodots/language" 2>/dev/null || true)"
[[ -n "$ALEJO_LANG" ]] || ALEJO_LANG="${LC_ALL:-${LC_MESSAGES:-${LANG:-en}}}"
t() { if [[ "$ALEJO_LANG" == es* ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
