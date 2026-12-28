# Helper partagé pour appliquer le thème fuzzel de hyprprofile (SUPER + Y)

hyprprofile_accent_rgba() {
  local root="${HYPRPROFILE_ROOT:-${XDG_CONFIG_HOME:-$HOME/.config}/hypr-profiles}"
  local accent="" look_name="" look_conf="" prof_conf=""

  if [[ -f "$root/state/look" ]]; then
    look_name="$(tr -d '[:space:]' < "$root/state/look" 2>/dev/null || true)"
    look_conf="$root/looks/$look_name/look.conf"
    if [[ -n "$look_name" && -f "$look_conf" ]]; then
      accent="$(sed -n 's/^LOOK_ACCENT="\([^"]*\)".*/\1/p' "$look_conf" | head -n 1)"
    fi
  fi

  if [[ -z "$accent" ]]; then
    prof_conf="$root/active/profile.conf"
    if [[ -f "$prof_conf" ]]; then
      accent="$(sed -n 's/^ACCENT="\([^"]*\)".*/\1/p' "$prof_conf" | head -n 1)"
    fi
  fi

  accent="${accent:-#8ab4f8}"
  local hex="${accent#\#}"
  printf '%sff\n' "${hex:0:6}"
}

hyprprofile_fuzzel_run() {
  local prompt="$1" count="$2" width="${3:-34}"
  shift 3
  local fconf="${XDG_CONFIG_HOME:-$HOME/.config}/hypr-profiles/themes/hyprprofile-fuzzel.ini"
  local lines=$(( count > 12 ? 12 : count ))
  local border_rgba
  border_rgba="$(hyprprofile_accent_rgba)"

  local -a fargs=(--dmenu --index --match-mode fzf --prompt "$prompt " --lines "$lines" --width "$width")
  [[ -f "$fconf" ]] && fargs+=(--config "$fconf")
  fargs+=(--border-color "$border_rgba")

  printf '%s\n' "$@" | fuzzel "${fargs[@]}" 2>/dev/null || true
}
