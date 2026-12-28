#!/usr/bin/env bash
set -euo pipefail

HEROIC_DIR="${HEROIC_DIR:-$HOME/.config/heroic}"
ACCOUNTS_DIR="$HEROIC_DIR/accounts"
TARGET_USER_JSON="$HEROIC_DIR/legendaryConfig/legendary/user.json"
HEROIC_GLOBAL_JSON="$HEROIC_DIR/config.json"
SUGAR_JSON="$HEROIC_DIR/GamesConfig/Sugar.json"
# shellcheck source=/dev/null
source "$HOME/.local/bin/picker-theme.sh"

detect_mangohud_state() {
  python3 - "$HEROIC_GLOBAL_JSON" "$SUGAR_JSON" <<'PY'
import json
import os
import sys

global_path, sugar_path = sys.argv[1], sys.argv[2]

def load_json(path):
    try:
        with open(path, "r", encoding="utf-8") as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}

def apply_env_opts(opts, env_mh, env_dis):
    if not isinstance(opts, list):
        return env_mh, env_dis
    for item in opts:
        if not isinstance(item, dict):
            continue
        key = item.get("key")
        if key == "MANGOHUD":
            env_mh = str(item.get("value", ""))
        elif key == "DISABLE_MANGOHUD":
            env_dis = str(item.get("value", ""))
    return env_mh, env_dis

def has_mangohud_wrapper(wrappers):
    if not isinstance(wrappers, list):
        return False
    return any(
        os.path.basename(str(w.get("exe", ""))) == "mangohud"
        for w in wrappers
        if isinstance(w, dict)
    )

env_mh = os.environ.get("MANGOHUD", "")
env_dis = os.environ.get("DISABLE_MANGOHUD", "")
show_mh = False
wrap_mh = False

global_cfg = load_json(global_path)
ds = global_cfg.get("defaultSettings")
if isinstance(ds, dict):
    show_mh = bool(ds.get("showMangohud", False))
    wrap_mh = has_mangohud_wrapper(ds.get("wrapperOptions", []))
    env_mh, env_dis = apply_env_opts(ds.get("enviromentOptions", []), env_mh, env_dis)

sugar_cfg = load_json(sugar_path)
sugar = sugar_cfg.get("Sugar")
if isinstance(sugar, dict):
    if "showMangohud" in sugar:
        show_mh = bool(sugar["showMangohud"])
    if "wrapperOptions" in sugar:
        wrap_mh = has_mangohud_wrapper(sugar["wrapperOptions"])
    env_mh, env_dis = apply_env_opts(sugar.get("enviromentOptions", []), env_mh, env_dis)

if env_dis == "1":
    print("0")
elif show_mh or wrap_mh or env_mh == "1":
    print("1")
else:
    print("0")
PY
}

apply_mangohud_state() {
  local target="$1"
  python3 - "$HEROIC_GLOBAL_JSON" "$SUGAR_JSON" "$target" <<'PY'
import json
import os
import sys
import tempfile

global_path, sugar_path, target_raw = sys.argv[1], sys.argv[2], sys.argv[3]
target = 1 if target_raw == "1" else 0

def load_json(path):
    try:
        with open(path, "r", encoding="utf-8") as f:
            data = json.load(f)
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}

def apply_env_opts(opts, env_mh, env_dis):
    if not isinstance(opts, list):
        return env_mh, env_dis
    for item in opts:
        if not isinstance(item, dict):
            continue
        key = item.get("key")
        if key == "MANGOHUD":
            env_mh = str(item.get("value", ""))
        elif key == "DISABLE_MANGOHUD":
            env_dis = str(item.get("value", ""))
    return env_mh, env_dis

def has_mangohud_wrapper(wrappers):
    if not isinstance(wrappers, list):
        return False
    return any(
        os.path.basename(str(w.get("exe", ""))) == "mangohud"
        for w in wrappers
        if isinstance(w, dict)
    )

def strip_mangohud_wrappers(wrappers):
    return [
        w for w in wrappers
        if not (isinstance(w, dict) and os.path.basename(str(w.get("exe", ""))) == "mangohud")
    ]

env_mh = os.environ.get("MANGOHUD", "")
env_dis = os.environ.get("DISABLE_MANGOHUD", "")
show_mh = False
wrap_mh = False

global_cfg = load_json(global_path)
ds = global_cfg.get("defaultSettings")
if isinstance(ds, dict):
    show_mh = bool(ds.get("showMangohud", False))
    wrap_mh = has_mangohud_wrapper(ds.get("wrapperOptions", []))
    env_mh, env_dis = apply_env_opts(ds.get("enviromentOptions", []), env_mh, env_dis)

inherited_dis = env_dis
inherited_effective = 0 if env_dis == "1" else (1 if (show_mh or wrap_mh or env_mh == "1") else 0)

data = load_json(sugar_path)
if not data:
    data = {"Sugar": {}, "version": "v0", "explicit": True}
if not isinstance(data.get("Sugar"), dict):
    data["Sugar"] = {}
data.setdefault("version", "v0")
data.setdefault("explicit", True)

sugar = data["Sugar"]
if not isinstance(sugar.get("enviromentOptions"), list):
    sugar["enviromentOptions"] = []
if not isinstance(sugar.get("wrapperOptions"), list):
    sugar["wrapperOptions"] = []

sugar["enviromentOptions"] = [
    e for e in sugar["enviromentOptions"]
    if not (isinstance(e, dict) and e.get("key") in ("MANGOHUD", "DISABLE_MANGOHUD"))
]

if target == inherited_effective:
    sugar.pop("showMangohud", None)
    if target == 0:
        sugar["wrapperOptions"] = strip_mangohud_wrappers(sugar["wrapperOptions"])
elif target == 0:
    sugar["showMangohud"] = False
    sugar["wrapperOptions"] = strip_mangohud_wrappers(sugar["wrapperOptions"])
    sugar["enviromentOptions"].append({"key": "MANGOHUD", "value": "0"})
else:
    if sugar.get("showMangohud") is False:
        sugar.pop("showMangohud", None)
    sugar["enviromentOptions"].append({"key": "MANGOHUD", "value": "1"})
    if inherited_dis == "1":
        sugar["enviromentOptions"].append({"key": "DISABLE_MANGOHUD", "value": "0"})

sugar_dir = os.path.dirname(sugar_path)
os.makedirs(sugar_dir, exist_ok=True)
mode = os.stat(sugar_path).st_mode & 0o777 if os.path.exists(sugar_path) else 0o644

tmp_path = None
try:
    with tempfile.NamedTemporaryFile(
        "w",
        encoding="utf-8",
        dir=sugar_dir,
        prefix=".Sugar.json.",
        suffix=".tmp",
        delete=False,
    ) as tf:
        tmp_path = tf.name
        json.dump(data, tf, indent=2)
        tf.write("\n")
    os.chmod(tmp_path, mode)
    os.replace(tmp_path, sugar_path)
except Exception:
    if tmp_path and os.path.exists(tmp_path):
        os.unlink(tmp_path)
    raise
PY
}

rl_prompt() {
  if [[ "$1" == "1" ]]; then
    printf 'rocket league · avec MangoHud\n'
  else
    printf 'rocket league · sans MangoHud\n'
  fi
}

rl_fuzzel_run() {
  local prompt="$1" selected_idx="$2"
  shift 2
  local fconf="${XDG_CONFIG_HOME:-$HOME/.config}/hypr-profiles/themes/hyprprofile-fuzzel.ini"
  local count="$#"
  local lines=$(( count > 12 ? 12 : count ))
  local border_rgba
  border_rgba="$(hyprprofile_accent_rgba)"

  local -a fargs=(
    --dmenu
    --index
    --match-mode fzf
    --prompt "$prompt "
    --placeholder "[y]"
    --lines "$lines"
    --width 44
    --override="key-bindings.custom-1=y Y"
  )
  [[ -n "$selected_idx" ]] && fargs+=(--select-index "$selected_idx")
  [[ -f "$fconf" ]] && fargs+=(--config "$fconf")
  fargs+=(--border-color "$border_rgba")

  printf '%s\n' "$@" | fuzzel "${fargs[@]}" 2>/dev/null
}

# Trie alt1..alt5 par ordre naturel et place main tout à la fin
mapfile -t ACCOUNTS < <(
  find "$ACCOUNTS_DIR" -maxdepth 1 -name "alt*.json" -printf "%f\n" | sed 's/\.json$//' | sort -V
  if [[ -f "$ACCOUNTS_DIR/main.json" ]]; then
    printf 'main\n'
  fi
)

if (( ${#ACCOUNTS[@]} == 0 )); then
  exit 0
fi

ACTIVE_ACCOUNT=""
if [[ -e "$TARGET_USER_JSON" ]]; then
  ACTIVE_ACCOUNT="$(basename "$(readlink -f "$TARGET_USER_JSON")" .json 2>/dev/null || true)"
fi

ROWS=()
for acc in "${ACCOUNTS[@]}"; do
  if [[ "$acc" == "$ACTIVE_ACCOUNT" ]]; then
    ROWS+=("●  $acc")
  else
    ROWS+=("○  $acc")
  fi
done

MANGOHUD_ENABLED="$(detect_mangohud_state)"

if [[ "${1:-}" == "--dry-run-list" ]]; then
  PROMPT="$(rl_prompt "$MANGOHUD_ENABLED")"
  printf 'THEME=%s\n' "${XDG_CONFIG_HOME:-$HOME/.config}/hypr-profiles/themes/hyprprofile-fuzzel.ini"
  printf 'BORDER=%s\n' "$(hyprprofile_accent_rgba)"
  if [[ "$MANGOHUD_ENABLED" == "1" ]]; then
    printf 'MANGOHUD=avec\n'
  else
    printf 'MANGOHUD=sans\n'
  fi
  printf 'PROMPT=%s\n' "$PROMPT"
  printf '%s\n' "${ROWS[@]}"
  exit 0
fi

MANGOHUD_TOGGLED=0
SELECTED_IDX=""
IDX=""

while true; do
  PROMPT="$(rl_prompt "$MANGOHUD_ENABLED")"
  rc=0
  OUT="$(rl_fuzzel_run "$PROMPT" "$SELECTED_IDX" "${ROWS[@]}")" || rc=$?

  if (( rc == 10 )); then
    MANGOHUD_ENABLED=$(( 1 - MANGOHUD_ENABLED ))
    MANGOHUD_TOGGLED=1
    apply_mangohud_state "$MANGOHUD_ENABLED"
    if [[ "${OUT:-}" =~ ^[0-9]+$ ]] && (( OUT < ${#ACCOUNTS[@]} )); then
      SELECTED_IDX="$OUT"
    fi
    continue
  fi

  if (( rc != 0 )); then
    exit 0
  fi

  IDX="$OUT"
  break
done

if [[ -z "${IDX:-}" || ! "$IDX" =~ ^[0-9]+$ ]] || (( IDX >= ${#ACCOUNTS[@]} )); then
  exit 0
fi

ACCOUNT="${ACCOUNTS[$IDX]}"

# Ferme Heroic proprement pour éviter qu'il n'écrase la session en cache
killall -q heroic || true
sleep 0.5

# Remplace uniquement le lien symbolique vers le user.json du compte sélectionné
rm -f "$TARGET_USER_JSON"
ln -s "$ACCOUNTS_DIR/$ACCOUNT.json" "$TARGET_USER_JSON"

if (( MANGOHUD_TOGGLED == 1 )); then
  apply_mangohud_state "$MANGOHUD_ENABLED"
fi

# Lance Rocket League directement via le protocole Heroic (Sugar = AppName de Rocket League)
xdg-open "heroic://launch/Sugar" >/dev/null 2>&1 &
