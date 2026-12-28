-- put former exec-once commands inside the func and former exec commands outside
hl.on("hyprland.start", function ()

    -- Finalize UWSM session (or fallback to dbus-update-activation-environment outside UWSM)
    hl.exec_cmd(
        "bash -c 'if [ -S \"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/keyring/control\" ]; then "
        .. "export GNOME_KEYRING_CONTROL=\"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/keyring\"; fi; "
        .. "if command -v uwsm >/dev/null && uwsm check is-active >/dev/null 2>&1; then "
        .. "uwsm finalize ELECTRON_OZONE_PLATFORM_HINT XDG_DATA_DIRS QT_QPA_PLATFORM QT_QPA_PLATFORMTHEME "
        .. "XDG_MENU_PREFIX ILLOGICAL_IMPULSE_VIRTUAL_ENV PROTON_ENABLE_WAYLAND PROTON_ENABLE_HDR DXVK_HDR qsConfig GNOME_KEYRING_CONTROL; "
        .. "else dbus-update-activation-environment --systemd --all; fi'"
    )

    -- Bar, wallpaper (GeoClue is already started by xdg-desktop-autostart.target under UWSM)
    hl.exec_cmd("bash -c 'uwsm check is-active >/dev/null 2>&1 || exec \"$HOME/.config/hypr/hyprland/scripts/start_geoclue_agent.sh\"'")
    hl.exec_cmd("qs -c $qsConfig")
    hl.exec_cmd("$HOME/.config/hypr/hyprland/scripts/__restore_video_wallpaper.sh")

    -- Core components (idle daemon; keyring unlocked via TTY1 PAM/Quickshell lockscreen + gnome-keyring-daemon.socket)
    hl.exec_cmd("hypridle")

    -- Verrouillage immédiat au démarrage et lancement différé des apps après déverrouillage écran + login.keyring
    hl.exec_cmd("$HOME/.config/hypr/hyprland/scripts/startup_lock_and_launch.sh")

    -- Audio
    hl.exec_cmd("easyeffects --hide-window --service-mode")

    -- Clipboard: history
    --hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd("wl-paste --type text --watch bash -c 'cliphist store && qs -c $qsConfig ipc call cliphistService update'")
    hl.exec_cmd("wl-paste --type image --watch bash -c 'cliphist store && qs -c $qsConfig ipc call cliphistService update'")

-- Cursor
    hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")

    -- OpenRGB SDK server (fallback if systemd openrgb.service is not running) & Material You sync
    hl.exec_cmd("bash -c 'pgrep -u \"$UID\" -f \"openrgb.*--server\" >/dev/null || exec openrgb --server'")
    hl.exec_cmd("sleep 3 && $HOME/.config/hypr/hyprland/scripts/openrgb/sync-openrgb.sh")
end)
