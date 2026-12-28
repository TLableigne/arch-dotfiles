#!/usr/bin/env bash
# Expose l'endpoint audio de la DualSense a SetupAPI dans le prefixe Wine,
# avec le ContainerId de la manette, pour que libScePad
# (scePadGetContainerIdInformation) le trouve -> active haptique / haut-parleur
# / "dialogues en vibrations" dans The Last of Us Part II sous Proton.
#
# Usage (options de lancement Steam) :
#   $HOME/.local/bin/tlou2-dualsense-audio.sh %command%

PFX="${STEAM_COMPAT_DATA_PATH:-/mnt/games/SteamDownload/steamapps/compatdata/2531310}/pfx"
REG="$PFX/system.reg"
LOG="${XDG_RUNTIME_DIR:-/tmp}/tlou2-dualsense-audio.log"
IFACE="{E6327CAD-DCEC-4949-AE8A-991E976A79D2}"   # GUID_DEVINTERFACE_AUDIO_RENDER

log() { echo "[$(date +%H:%M:%S)] $*" >> "$LOG"; }

patch_registry() {
  [ -f "$REG" ] || { log "system.reg introuvable: $REG"; return 1; }

  # 1) ContainerId de la manette : {PID VID - bus - devnum - 0000 - 0...0}
  local cid="" d v p b n
  for d in /sys/bus/usb/devices/*/; do
    v=$(cat "$d/idVendor" 2>/dev/null) || continue
    p=$(cat "$d/idProduct" 2>/dev/null) || continue
    [ "$v" = "054c" ] && [ "$p" = "0ce6" ] || continue
    b=$(cat "$d/busnum" 2>/dev/null); n=$(cat "$d/devnum" 2>/dev/null)
    cid=$(printf '{%s%s-%04X-%04X-0000-000000000000}' \
          "$(echo "$p" | tr 'a-z' 'A-Z')" "$(echo "$v" | tr 'a-z' 'A-Z')" "$b" "$n")
    break
  done
  [ -n "$cid" ] || { log "DualSense non branchee en USB, rien a faire"; return 1; }

  # 2) GUID de l'endpoint de rendu que winepulse a cree pour la manette
  local guid
  guid=$(awk '
    /^\[Software\\\\Microsoft\\\\Windows\\\\CurrentVersion\\\\MMDevices\\\\Audio\\\\Render\\\\\{/ {
      g = $0; sub(/.*Render\\\\/, "", g); sub(/\].*/, "", g); sub(/\\\\Properties/, "", g)
    }
    /VID_054C&PID_0CE6/ { if (g != "") { print g; exit } }
  ' "$REG")
  [ -n "$guid" ] || { log "endpoint audio DualSense absent de MMDevices"; return 1; }

  local epid="{0.0.0.00000000}.$guid"
  local ifkey="##?#SWD#MMDEVAPI#${epid}#${IFACE}"
  log "ContainerId=$cid endpoint=$epid"

  cp -f "$REG" "$REG.bak-dualsense" 2>/dev/null

  # 3) retire toute injection precedente, puis reecrit a jour
  local tmp="$REG.tmp-dualsense"
  awk '
    /^\[/ {
      drop = ($0 ~ /Enum\\\\SWD\\\\MMDEVAPI/ || $0 ~ /DeviceClasses\\\\\{E6327CAD-DCEC-4949-AE8A-991E976A79D2\}/)
    }
    !drop { print }
  ' "$REG" > "$tmp" || return 1

  local ts=$(date +%s)
  {
    echo
    echo "[System\\\\CurrentControlSet\\\\Enum\\\\SWD\\\\MMDEVAPI\\\\${epid}] $ts"
    echo '"Class"="MEDIA"'
    echo '"ClassGUID"="{4D36E96C-E325-11CE-BFC1-08002BE10318}"'
    echo '"CompatibleIDs"=str(7):""'
    echo '"ConfigFlags"=dword:00000000'
    echo "\"ContainerId\"=\"$cid\""
    echo '"DeviceDesc"="Wireless Controller"'
    echo '"HardwareId"=str(7):"SWD\\MMDEVAPI\\AudioEndpoints\0"'
    echo
    echo "[System\\\\CurrentControlSet\\\\Enum\\\\SWD\\\\MMDEVAPI\\\\${epid}\\\\Device Parameters] $ts"
    echo
    echo "[System\\\\CurrentControlSet\\\\Control\\\\DeviceClasses\\\\${IFACE}\\\\${ifkey}] $ts"
    echo "\"DeviceInstance\"=\"SWD\\\\MMDEVAPI\\\\${epid}\""
    echo
    echo "[System\\\\CurrentControlSet\\\\Control\\\\DeviceClasses\\\\${IFACE}\\\\${ifkey}\\\\#] $ts"
    echo "\"SymbolicLink\"=\"\\\\\\\\?\\\\SWD#MMDEVAPI#${epid}#${IFACE}\""
  } >> "$tmp"

  mv -f "$tmp" "$REG" && log "registre patche" || { log "echec ecriture"; return 1; }
}

if pgrep -f "wineserver.*$PFX" >/dev/null 2>&1; then
  log "wineserver deja actif sur le prefixe, patch ignore"
else
  patch_registry || log "patch non applique"
fi

exec "$@"
