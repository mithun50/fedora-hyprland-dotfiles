# Changelog

## 2026-12-13
### Added
- Claude Code push-to-talk on the **right** mouse button (hold > 250 ms in a kitty window running `claude` = hold Space). It was on the left button at first, which got in the way of selecting text. kitty discards right-button events for apps that capture the mouse, so Claude Code's right-click paste no longer fires
- Discord autostart blocker file in `home/.config/autostart/`
- **Router mode**: `hotspot` CLI + launcher toggle. Wi-Fi hotspot on a virtual `ap0` while staying on Wi-Fi (hostapd + dnsmasq + NAT), QR code, client list, Ethernet sharing (see TROUBLESHOOTING #12)
- **Bluetooth multi-device**: "All Bluetooth speakers" combined output (PipeWire), BlueZ FastConnectable + battery reporting
- **Router app** (`router-panel`, GTK4/libadwaita): internet source (Wi-Fi, LAN, USB/Bluetooth tethering), hotspot switch + name/password + QR, per-port cable sharing, live connected-devices list, Bluetooth "all speakers" switch. `SUPER+SHIFT+H`, launcher entry, and Caelestia launcher actions (`>router`, `>hotspot`, `>share to ethernet`, `>stop sharing`)
- **Caelestia integration** (patch in `patches/caelestia-shell/`): Hotspot quick toggle, hotspot status icon in the left bar with a hover popout (switch, name, devices, source, Open Router). `install-caelestia.sh` removes and reapplies local patches around `git pull`
- `hotspot json` (status for the shell)
- `hotspot sources`, `hotspot eth on|off [device]` (any Ethernet/USB-Ethernet port)
- Launcher **Sleep** action removed (suspend breaks the display on this laptop)

### Fixed
- **Wi-Fi struggling to connect to the phone** (TROUBLESHOOTING #14): rtw89 power saving off (module options + NM `wifi.powersave=2`). Hotspot pauses when Wi-Fi drops and follows the new channel when it's back (NM dispatcher). `ap0` removed when Wi-Fi isn't connected (it blocked scans)
- **Hotspot/cable clients had no internet**: Docker's iptables `FORWARD DROP` dropped forwarded traffic. New `sharing-firewall.service` adds ACCEPT rules to `DOCKER-USER` (survives Docker restarts). Replaces the ineffective `ip-forward-no-drop` daemon.json
- `sync-from-system.sh`: copes with read-only autostart files and root-only files; drops the rustup `.cargo/env` line

## 2026-12-12
### Added
- **ngrok** in the `dev` step
- **Kiro CLI** (official installer, checksum-verified) in the `dev` step
- **Discord** (RPM Fusion) and **WhatsApp via ZapZap** (Flathub); Flathub enabled
- New `apps` step: Discord and ZapZap don't autostart and quit on close (no tray); Discord's autostart file kept read-only
- `scripts/sync-from-system.sh`: copies live configs back into the repo, with a secret scan
- CI workflow: shellcheck, syntax checks, JSON validation, secret scan
- Docs: troubleshooting, usage guide, changelog
- Memory optimisation: Firefox memory policy, MGLRU `min_ttl_ms=1000`, unneeded services disabled, cups/pcscd/avahi/Docker socket-activated
- Automatic power profile: performance on AC, balanced on battery (udev + service)
- Modern CLI tools: bat, ripgrep, fd, tldr, duf, ncdu; fzf previews

### Changed
- Lid close → lock + screen off instead of suspend (eDP link training fails after s2idle)
- Idle auto-suspend disabled; `SUPER+SHIFT+L` = lock + screen off
- Display scale 100% → **125%**

### Fixed
- Black screen on resume: `i915.enable_psr=0` and a wake hook that turns the display off and on (see TROUBLESHOOTING #4)
- Hotspot Wi-Fi failing (stale password, WPA3/SAE) (see #7)

## 2026-12-11
### Added
- Login: auto-login into Hyprland, then Caelestia lock; lock screen uses the wallpaper
- fish + starship + zoxide/fzf/eza as the default shell
- Flutter, Android SDK + emulator, Java 25, VS Code + extensions, Docker CE, git defaults
- Google as Firefox's default search engine
- hyprmod settings GUI

### Fixed
- `misc.vfr` config error (removed in Hyprland 0.57); `hyprland-guiutils` installed
- Duplicate `adb` (Fedora `android-tools` removed in favour of SDK platform-tools)

## 2026-12-10
### Added
- Initial setup: full system upgrade, NVIDIA akmod for kernel 7.3.8 + initramfs
- zram 100% RAM, zstd, zram sysctl tuning
- tuned + tuned-ppd + thermald, fstrim timer, faster boot
- Caelestia shell built from source (libcava, m3shapes, shell, cli), fonts, Caelestia Hyprland dots
