#!/usr/bin/env bash
set -uo pipefail

QS_CONFIG="${qsConfig:-ii}"
KEYRING_CHECK="$HOME/.config/quickshell/${QS_CONFIG}/scripts/keyring/is_unlocked.sh"

launch_app() {
    local app="$1"
    if command -v uwsm >/dev/null 2>&1 && uwsm check is-active >/dev/null 2>&1; then
        uwsm app -- "${app}" >/dev/null 2>&1 &
    else
        "${app}" >/dev/null 2>&1 &
    fi
}

# 1. Attendre que Quickshell réponde à l'IPC et activer le verrouillage dès que possible
qs_ready=0
for _ in $(seq 1 40); do
    if qs -c "${QS_CONFIG}" ipc call lock activate >/dev/null 2>&1; then
        qs_ready=1
        break
    fi
    sleep 0.2
done

# Fail-safe : ne jamais laisser la session déverrouillée au boot si Quickshell ne répond pas
if [[ ${qs_ready} -eq 0 ]]; then
    if ! pidof hyprlock >/dev/null 2>&1; then
        hyprlock >/dev/null 2>&1 &
        sleep 0.3
    fi
fi

# 2. Attendre tant que l'écran est verrouillé (Quickshell lock ou hyprlock fallback)
while true; do
    qs_locked="$(qs -c "${QS_CONFIG}" ipc call lock isLocked 2>/dev/null || true)"
    if [[ "${qs_locked}" == "true" ]] || pgrep -x hyprlock >/dev/null 2>&1; then
        sleep 0.3
        continue
    fi
    break
done

# 3. Attendre le déverrouillage de login.keyring avant toute application réseau/utilisateur
keyring_unlocked=0
for _ in $(seq 1 75); do
    if "${KEYRING_CHECK}" >/dev/null 2>&1; then
        keyring_unlocked=1
        break
    fi
    sleep 0.2
done

if [[ ${keyring_unlocked} -eq 0 ]]; then
    command -v notify-send >/dev/null 2>&1 && notify-send -u critical \
        "Trousseau login verrouillé" \
        "Le lancement différé des applications a été annulé pour éviter les popups gcr-prompter."
    exit 1
fi

# 4. Forcer le workspace 2 affiché sur l'écran de droite et garder le focus sur le workspace 1
MON_RIGHT="desc:Samsung Electric Company Odyssey G5 HK7X700216"
if command -v hyprctl >/dev/null 2>&1; then
    hyprctl dispatch moveworkspacetomonitor 2 "${MON_RIGHT}" >/dev/null 2>&1 || true
    hyprctl dispatch workspace 2 >/dev/null 2>&1 || true
    hyprctl dispatch workspace 1 >/dev/null 2>&1 || true
fi

# 5. Lancer les applications utilisateur une fois écran + trousseau déverrouillés
launch_app discord
launch_app spotify
launch_app firefox

# Steam : attendre la stabilisation session/HDR/réseau + pré-chauffer Xwayland (:1)
# pour éviter la race condition SteamRT3 (-child-update-ui bloqué sur SDL/X11)
(
    sleep 3
    xprop -root >/dev/null 2>&1 || true
    if command -v uwsm >/dev/null 2>&1 && uwsm check is-active >/dev/null 2>&1; then
        exec uwsm app -- steam
    else
        exec steam
    fi
) >/dev/null 2>&1 &
