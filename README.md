# Arch Linux Dotfiles & System Configuration

Personal Arch Linux desktop and system configuration maintained by **Thomas Lableigne** (`TLableigne`). Built around a Wayland tiling workflow (Hyprland), custom shell tooling, and multi-identity Git governance.

## Architecture & Stack

### Window Manager & Desktop
* **Hyprland (Wayland):** Modular configuration in `profiles/end4/config/hypr/hyprland/` (based on the `end4` / illogical-impulse ecosystem, with legacy `custom/` merged in) featuring 10-bit HDR dual-monitor setup, UWSM session/lock startup, window/workspace rules, and OpenRGB Material You sync.
* **Quickshell & Wlogout:** Interactive status bar, widgets, lockscreen IPC (`isLocked()`), Wallpaper Engine (`.wpe`) support, cleaner keyring unlock, and graphical session menu.
* **Dynamic Profiles (`hyprprofile`):** Custom switcher managing wallpaper sets, color schemes (`looks/`), rofi grid theme, `video-stop` guard (`hypr-mpvpaper-guard`), and Wallpaper Engine sync (`hypr-wpe-sync`).

### Terminal, Shell & Apps
* **Kitty, MPV, Chrome & Fontconfig:** GPU-accelerated terminal (`JetBrainsMono Nerd Font`), Vulkan Wayland HDR for MPV, `WaylandWpColorManagerV1` for Chrome, and CJK/Twemoji fontconfig fallbacks.
* **Fish Shell:** Primary interactive shell enhanced with custom utility functions (`create-dual-repo`, `power`, `info`, `findall`), improved TTY1 autologin guard, and `conf.d/10-xdg.fish`.
* **Starship:** Minimalist, fast cross-shell prompt.
* **XDG Cleanup & Services (`config/`):** `environment.d/10-xdg.conf`, `user-tmpfiles.d/clean-home.conf`, `vim/vimrc`, `wget/wgetrc`, `npm/npmrc`, `systemd/user/openrgb.service`, `wireplumber/wireplumber.conf.d/51-disable-suspension.conf`, `btop/btop.conf`, `yay/config.json`, and `spotify-flags.conf`.

### Bootloader & System
* **GRUB:** Custom 1440p Cyberpunk 2077 HUD bootloader theme (`cyberpunk-custom`) with compiled `.pf2` fonts, vector icons, and tuned kernel parameters (`amdgpu.gfxoff=0`, `zswap.enabled=0`).
* **Pacman:** Custom package manager configuration (`/etc/pacman.conf`).
* **Local Binaries (`~/.local/bin`):** Utility and gaming scripts including `hyprprofile`, `hypr-mpvpaper-guard`, `hypr-wpe-sync`, `bitwarden-sudo`, `rl-picker.sh`, `gta6-picker.sh`, `steam-hdr`, `osu-launch`, `tlou2-dualsense-audio.sh`, `arrpc-gamefix`, `arrpc-check`, `game-rpc-watcher`, `ghub4linux`, `save-garage`, `horizon-client`, `parsecd`, `librelions`, and `nano68`.

### Multi-Identity Git Workflow
* XDG-compliant configuration (`~/.config/git/{config,config-work,config-iut}`) with `includeIf` conditional directives and dedicated SSH host aliases across three contexts: Personal (`NightGx`), Professional (`TLableigne`), and University (`gitlab-iut`).

## Repository Structure

```text
.
├── bin/          # Custom utility & gaming scripts (~/.local/bin)
├── config/       # XDG cleanup, systemd, wireplumber & app configs (~/.config)
├── fish/         # Fish shell configuration and conf.d (~/.config/fish)
├── git/          # Multi-account XDG Git configuration (~/.config/git)
├── grub/         # /etc/default/grub and 1440p Cyberpunk GRUB theme
├── lib/          # Shared hyprprofile shell libraries
├── looks/        # Theme look definitions and color patches
├── profiles/     # Hyprland & Quickshell profile modules
├── system/       # System-level configurations (pacman.conf)
├── themes/       # Picker themes (fuzzel & rofi grid)
├── wallpapers/   # Desktop backgrounds and thumbnails
└── install.sh    # Full user configuration deployment script
```

## Deployment

1. **Clone the repository:**
   ```bash
   git clone git@github.com:TLableigne/arch-dotfiles.git ~/Projects/config_arch
   cd ~/Projects/config_arch
   ```

2. **Deploy all user configurations (`hypr-profiles`, `fish/`, `git/`, `config/`, `bin/`):**
   ```bash
   ./install.sh
   ```

3. **Apply system-level configurations (GRUB & Pacman):**
   ```bash
   sudo cp grub/grub /etc/default/grub
   sudo cp -r grub/cyberpunk-custom /boot/grub/themes/
   sudo grub-mkconfig -o /boot/grub/grub.cfg
   sudo cp system/pacman.conf /etc/pacman.conf
   ```