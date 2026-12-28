#!/usr/bin/env bash
set -euo pipefail

PLAY_LARP="/mnt/games/gta6/play-larp.sh"
PLAY_PENGVIN="/mnt/games/gta6/play-pengvin.sh"
LOG_FILE="/mnt/games/gta6/logs/picker-launch.log"
# shellcheck source=/dev/null
source "$HOME/.local/bin/picker-theme.sh"

BACKEND="larp"
DRY_RUN_LIST=""
DRY_RUN_LABEL=""
DRY_LABEL_ARG=""

# Parsing des arguments CLI (compatibles avec les anciens appels)
while [[ $# -gt 0 ]]; do
  case "$1" in
    --backend)
      BACKEND="$2"
      shift 2
      ;;
    --dry-run-list)
      DRY_RUN_LIST="1"
      if [[ $# -ge 2 && "$2" != --* ]]; then
        BACKEND="$2"
        shift 2
      else
        shift
      fi
      ;;
    --dry-run-label)
      DRY_RUN_LABEL="1"
      if [[ $# -ge 2 ]]; then
        DRY_LABEL_ARG="$2"
        shift 2
      else
        printf 'Erreur: --dry-run-label nécessite un argument\n' >&2
        exit 1
      fi
      ;;
    *)
      printf 'Option inconnue: %s\n' "$1" >&2
      exit 1
      ;;
  esac
done

case "$BACKEND" in
  larp|pengvin) ;;
  *) printf 'Erreur: backend inconnu "%s" (larp|pengvin)\n' "$BACKEND" >&2; exit 1 ;;
esac

LABELS_COMMON=(
  "1440p 30fps · FSR 3.1 (Défaut)"
  "1440p 30fps · FSR 4 Upgrade"
  "1440p 30fps · FSR 3.1 + MangoHud"
  "1440p 60fps · FSR 3.1 + Frame Gen 2x"
  "1440p 60fps · FSR 3.1 + FG 2x + MangoHud"
  "1080p 60fps · FSR 3.1 (Fluide)"
  "1080p 60fps · FSR 3.1 + Frame Gen 2x"
  "1080p 60fps · FSR 4 Upgrade + MangoHud"
  "1080p 60fps · FSR 1 Gamescope"
  "1440p 30fps · Natif (Sans FSR)"
  "1440p 60fps · FSR 4 Upgrade + FG 2x"
  "1440p 30fps · Series X + FSR 3.1"
)

load_labels() {
  local backend="$1"
  LABELS=("${LABELS_COMMON[@]}")
  if [[ "$backend" == "larp" ]]; then
    LABELS+=("Terminal · Menu interactif play-larp")
  else
    LABELS+=("Interface · Launcher GUI PengVIn")
    LABELS+=("Terminal · Menu interactif play-pengvin")
  fi
}

build_rows() {
  ROWS=()
  local i
  for i in "${!LABELS[@]}"; do
    if (( i == 0 )); then
      ROWS+=("●  ${LABELS[i]}")
    else
      ROWS+=("○  ${LABELS[i]}")
    fi
  done
}

resolve_cmd() {
  local backend="$1" label="$2"
  local script="$PLAY_LARP"
  [[ "$backend" == "pengvin" ]] && script="$PLAY_PENGVIN"

  case "$label" in
    "1440p 30fps · FSR 3.1 (Défaut)")
      CMD=("$script" --preset 1440p30 --fsr fsr3) ;;
    "1440p 30fps · FSR 4 Upgrade")
      CMD=("$script" --preset 1440p30 --fsr fsr4) ;;
    "1440p 30fps · FSR 3.1 + MangoHud")
      CMD=("$script" --preset 1440p30 --fsr fsr3 --mangohud on) ;;
    "1440p 60fps · FSR 3.1 + Frame Gen 2x")
      CMD=("$script" --preset 1440p60 --fsr fsr3-fg) ;;
    "1440p 60fps · FSR 3.1 + FG 2x + MangoHud")
      CMD=("$script" --preset 1440p60 --fsr fsr3-fg --mangohud on) ;;
    "1080p 60fps · FSR 3.1 (Fluide)")
      CMD=("$script" --preset 1080p60 --fsr fsr3) ;;
    "1080p 60fps · FSR 3.1 + Frame Gen 2x")
      CMD=("$script" --preset 1080p60 --fsr fsr3-fg) ;;
    "1080p 60fps · FSR 4 Upgrade + MangoHud")
      CMD=("$script" --preset 1080p60 --fsr fsr4 --mangohud on) ;;
    "1080p 60fps · FSR 1 Gamescope")
      CMD=("$script" --preset 1080p60 --fsr fsr1) ;;
    "1440p 30fps · Natif (Sans FSR)")
      CMD=("$script" --preset 1440p30 --fsr off) ;;
    "1440p 60fps · FSR 4 Upgrade + FG 2x")
      CMD=("$script" --preset 1440p60 --fsr fsr4-fg) ;;
    "1440p 30fps · Series X + FSR 3.1")
      CMD=("$script" --preset 1440p30 --fsr fsr3 --console series-x) ;;
    "Terminal · Menu interactif play-larp")
      [[ "$backend" == "larp" ]] || return 1
      CMD=(kitty -1 "$PLAY_LARP") ;;
    "Interface · Launcher GUI PengVIn")
      [[ "$backend" == "pengvin" ]] || return 1
      CMD=("$PLAY_PENGVIN" --gui) ;;
    "Terminal · Menu interactif play-pengvin")
      [[ "$backend" == "pengvin" ]] || return 1
      CMD=(kitty -1 "$PLAY_PENGVIN") ;;
    *)
      return 1 ;;
  esac
}

run_gta_fuzzel() {
  local prompt="$1" count="$2" sel="$3"
  shift 3
  local fconf="${XDG_CONFIG_HOME:-$HOME/.config}/hypr-profiles/themes/hyprprofile-fuzzel.ini"
  local lines=$(( count > 12 ? 12 : count ))
  local border_rgba
  border_rgba="$(hyprprofile_accent_rgba)"

  local -a fargs=(
    --dmenu
    --index
    --match-mode fzf
    --prompt "$prompt"
    --lines "$lines"
    --width 48
    --select-index="$sel"
    --override="key-bindings.custom-1=y Y"
  )
  [[ -f "$fconf" ]] && fargs+=(--config "$fconf")
  fargs+=(--border-color "$border_rgba")

  printf '%s\n' "$@" | fuzzel "${fargs[@]}" 2>/dev/null
}

if [[ -n "$DRY_RUN_LIST" ]]; then
  load_labels "$BACKEND"
  build_rows
  printf 'BACKEND=%s\n' "$BACKEND"
  printf 'THEME=%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/hypr-profiles/themes/hyprprofile-fuzzel.ini"
  printf 'BORDER=%s\n' "$(hyprprofile_accent_rgba)"
  printf '%s\n' "${ROWS[@]}"
  exit 0
fi

if [[ -n "$DRY_RUN_LABEL" ]]; then
  if ! resolve_cmd "$BACKEND" "$DRY_LABEL_ARG"; then
    printf 'Erreur: label inconnu "%s" pour backend "%s"\n' "$DRY_LABEL_ARG" "$BACKEND" >&2
    exit 1
  fi
  printf 'BACKEND=%s\nCHOICE=%s\nCMD=' "$BACKEND" "$DRY_LABEL_ARG"
  printf '%q ' "${CMD[@]}"
  printf '\n'
  exit 0
fi

SEL=0
while true; do
  load_labels "$BACKEND"
  build_rows
  if [[ "$BACKEND" == "larp" ]]; then
    PROMPT="gta vi · LARP  [Y → pengVIn] "
  else
    PROMPT="gta vi · pengVIn  [Y → LARP] "
  fi

  rc=0
  IDX="$(run_gta_fuzzel "$PROMPT" "${#ROWS[@]}" "$SEL" "${ROWS[@]}")" || rc=$?

  if [[ "$rc" -eq 10 ]]; then
    # custom-1 (touche y ou Y) : bascule entre LARP et pengVIn
    if [[ "${IDX:-}" =~ ^[0-9]+$ ]]; then
      SEL="$IDX"
    else
      SEL=0
    fi
    if [[ "$BACKEND" == "larp" ]]; then
      BACKEND="pengvin"
    else
      BACKEND="larp"
    fi
    # Borner l'index si la liste change de taille
    load_labels "$BACKEND"
    (( SEL >= ${#LABELS[@]} )) && SEL=0
    continue
  elif [[ "$rc" -ne 0 ]]; then
    exit 0
  fi

  break
done

if [[ -z "${IDX:-}" || ! "$IDX" =~ ^[0-9]+$ ]] || (( IDX >= ${#LABELS[@]} )); then
  exit 0
fi

CHOICE="${LABELS[$IDX]}"
resolve_cmd "$BACKEND" "$CHOICE"

if pgrep -f 'larp\.exe' >/dev/null 2>&1; then
  if command -v notify-send >/dev/null 2>&1; then
    notify-send "GTA VI" "Une instance du jeu (larp.exe) tourne déjà."
  fi
  exit 0
fi

if pgrep -f 'pengvin (run|title)' >/dev/null 2>&1; then
  if command -v notify-send >/dev/null 2>&1; then
    notify-send "GTA VI" "Une instance du jeu (PengVIn) tourne déjà."
  fi
  exit 0
fi

if command -v notify-send >/dev/null 2>&1; then
  notify-send "GTA VI (${BACKEND})" "Lancement : $CHOICE"
fi

mkdir -p "$(dirname "$LOG_FILE")"
setsid -f "${CMD[@]}" > "$LOG_FILE" 2>&1 < /dev/null
