#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONTROL_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/keyring"

# Skip if already unlocked (e.g. already unlocked cleanly by pam_gnome_keyring.so)
if "${SCRIPT_DIR}/is_unlocked.sh" >/dev/null 2>&1; then
    if [[ -S "${CONTROL_DIR}/control" ]]; then
        export GNOME_KEYRING_CONTROL="${GNOME_KEYRING_CONTROL:-${CONTROL_DIR}}"
        dbus-update-activation-environment --systemd GNOME_KEYRING_CONTROL >/dev/null 2>&1 || true
    fi
    exit 0
fi

# Prompt for password if not provided via environment
if [[ -z "${UNLOCK_PASSWORD:-}" ]]; then
    printf 'Login password: ' >&2
    IFS= read -rs UNLOCK_PASSWORD || exit 1
    printf '\n' >&2
fi

# Clean fallback unlock without killall (preserves D-Bus session and standard control dir)
daemon_output="$(
    printf '%s' "${UNLOCK_PASSWORD}" \
        | gnome-keyring-daemon --replace --daemonize --unlock \
            --components=pkcs11,secrets \
            --control-directory="${CONTROL_DIR}"
)"
status=$?
unset UNLOCK_PASSWORD

if [[ ${status} -ne 0 ]]; then
    echo 'Failed to unlock login keyring via gnome-keyring-daemon' >&2
    exit "${status}"
fi

# Parse daemon environment variables safely without eval
while IFS='=' read -r key val; do
    case "${key}" in
        GNOME_KEYRING_CONTROL|SSH_AUTH_SOCK)
            export "${key}=${val}"
            ;;
    esac
done <<< "${daemon_output}"

export GNOME_KEYRING_CONTROL="${GNOME_KEYRING_CONTROL:-${CONTROL_DIR}}"
if [[ -n "${SSH_AUTH_SOCK:-}" ]]; then
    dbus-update-activation-environment --systemd GNOME_KEYRING_CONTROL SSH_AUTH_SOCK >/dev/null 2>&1 || true
else
    dbus-update-activation-environment --systemd GNOME_KEYRING_CONTROL >/dev/null 2>&1 || true
fi

"${SCRIPT_DIR}/is_unlocked.sh"
