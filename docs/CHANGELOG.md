# Changelog

## 2026-12-18
### Added
- **Tasks app** (`task-panel`, GTK4/libadwaita, `SUPER+Escape`, a *Tasks* quick toggle, `>Tasks` launcher action). It has four tabs:
  - **Processes:** grouped by program, with memory, CPU, uptime and project folder; search and sort. End sends SIGTERM, with a Force kill (SIGKILL) offer if the program is still running after 4 s. Desktop-critical programs ask first, and other users' processes go through pkexec.
  - **Ports:** listening TCP ports with their owner, and ports open to the network flagged.
  - **Services:** user and system services with stop and restart; core desktop units are protected.
  - **Containers:** Docker containers with start, stop and stop all, plus Docker on/off. Docker is never woken through `docker.socket`.

## 2026-12-17
### Added
- **Face unlock app** (`face-panel`, GTK4/libadwaita): saved faces with re-scan / rename / delete / delete all, guided add with a progress bar, test and measure, user picker, lock screen options (shell.json) and camera settings (scan time, strictness, camera, darkness cut-off, on/off). Changes go through `face-unlock-helper` via pkexec (polkit `io.github.mithun50.faceunlock.manage`, admin password kept for a few minutes; fixed commands, validated arguments). Also: a **face** quick toggle (on/off; opens the app until set up), a **Face unlock** page in Caelestia's Settings, `caelestia shell nexus openPage <label>`, a `>Face unlock` launcher action and a window rule
- **Face unlock for the lock screen** (opt-in: `./install.sh face`): `scripts/install-face-unlock.sh` builds Howdy (pinned `15329d6`) from source with a private Python 3.12 + pinned pip wheels, sha256-checked dlib models, and installs to `/opt/howdy`; it never touches `/etc/pam.d` (checked), so login, sudo and Plasma Login stay password-only. `scripts/face-unlock-manage.sh` + `facetool.py`: smart multi-angle enrollment, re-scan, rename, delete, test, match measurement, settings, multi-user. Tuned `/etc/howdy/config.ini` (`max_height = 480` fixes Howdy's enroll/compare resolution mismatch). Lock screen: face scan on Enter with an empty field and on wake, 3 tries

## 2026-12-15 (Lenovo LOQ)
### Added
- **Machine profiles**: `scripts/machine.sh` detects the laptop from DMI (`hp` by default, `lenovo-loq` for the Lenovo LOQ 15ARP9). `install.sh` installs `home/` + `system/` minus `machines/<name>/skip`, with `machines/<name>/home` and `machines/<name>/system` on top; `INTEL_GPU`, `AUTOLOGIN` and `USER_SERVICES` come from `machines/<name>/machine.conf`. `sync-from-system.sh` keeps a machine's own files in its folder
- `hypr-machine.lua`: per-laptop Hyprland settings (GPU env, lock at startup), loaded by `hypr-user.lua`. The HP's settings moved there unchanged
- **Lenovo LOQ 15ARP9**: NVIDIA-only VA-API/GLX env, no auto-login, `power-display` (60 Hz on battery), `battery-care` (conservation mode) + udev rule; skips the rtw89, i915 and HP fan files
- **Dolphin / KDE apps follow light/dark live**: Qt platform theme switched from qt6ct to `kde` (plasma-integration), which reads the `kdeglobals` colours theme-sync writes; theme-sync now sends the KGlobalSettings change signal so open windows repaint. Before, KDE apps stayed on light Breeze in dark mode
- **Performance tab**: the Intel iGPU card only loads when an i915 GPU exists (checked once), so machines without one show and poll nothing
- **Cooling tab**: one "Fan" card when the laptop reports a single fan (`fanctl json` gives `fans`); fan mode buttons hidden where the firmware owns the fan (Lenovo LOQ ignores `fan_mode`)
- **VS Code keeps its menu in fullscreen**: window rule `sync_fullscreen = false` (VS Code hides the title bar and menu, Terminal included, when it's told it is fullscreen)
- **Lenovo LOQ: no sleep modes**: `sleep.conf.d/10-no-sleep.conf` turns off suspend and hibernate (s2idle leaves a black screen until a forced power-off; the lid locks instead)
- `fanctl`: Ryzen CPU temperature (`k10temp` Tctl), read-only fan RPM from `acpi_fan`, `fanControl` in the JSON. The Cooling tab explains firmware-run fans when there's no HP fan control
- CI: syntax + shellcheck for the machine scripts, and a check that every skip-list path exists

## 2026-12-15
### Added
- **Mirror the screen over HDMI**: `display-mode mirror|extend|toggle`, a *screen* quick toggle in the sidebar and `SUPER+SHIFT+P`. The mode is saved in `~/.local/state/caelestia/display` and read by `hypr-user.lua`, so it applies to screens plugged in later and survives reloads
- **Kali Linux support** (`scripts/install-kali.sh`, `kali/`, docs/KALI.md): Hyprland 0.57 + Caelestia (patched) on Kali Rolling for an ASUS V16 (RTX 5050): NVIDIA 620 open from NVIDIA's repo (pinned), Intel-first hybrid session, battery/animation/RAM tuning, USB-stick friendly (no disk swap, noatime, journal cap)
- Kali: Intel fallbacks when NVIDIA misbehaves: automatic (driver missing, or Hyprland crashes within 20 s), a "Hyprland (Intel only)" login session, and a GRUB "Intel graphics only" entry that blacklists the NVIDIA modules
- `fanctl` supports ASUS (`asus-wmi`) and finds the NVIDIA GPU by vendor; `wallpapers-import` adds a Kali folder and decodes JPEG XL with `djxl` when ImageMagick can't; hotspot auto-detects the Wi-Fi interface; `nvidia-run` selects NVIDIA EGL
- **Minimise**: `minimize` script (hidden `special:minimized` workspace), `SUPER+H` / `SUPER+CTRL+H` / `SUPER+ALT+H`, left-bar icon with count (hidden when empty) and a popout to restore windows or *Restore all*

## 2026-12-14
### Fixed
- **Auto wallpaper quick toggle showing the opposite state**: it used `theme rotate toggle` plus a 10 s poll, so a stale state (e.g. after changing it in the Appearance app) made the button and the real timer disagree. Now the button sends an explicit on/off, and the shell watches `~/.local/state/caelestia/rotate` (written by `theme rotate`) instead of polling
- `trash-empty 30` at login hung forever on a y/N prompt (newer trash-cli); now `trash-empty -f 30`

### Memory
- kitty: `auto_reload_config -1` (no ~30 MB config-watcher process per window)
- Shell: no polling for wallpaper rotation (file watch); hotspot status every 15 s when off / 5 s when sharing (was 4 s)

### Added
- **Intel iGPU card** in the dashboard's Performance tab (usage from RC6 residency, clock, temperature); the NVIDIA card is now labelled "NVIDIA"
- **Cooling tab** in the Caelestia dashboard: CPU/GPU fan RPM (animated), CPU/GPU/SSD temperatures, fan mode Auto/Max, power profile Quiet/Balanced/Performance. Polls only while visible
- `fanctl` CLI and `99-hp-fan-control.rules` (wheel can set `pwm1_enable` without sudo)
- **Appearance** quick toggle (opens the app)
- **Appearance app** (`look-panel`, GTK4/libadwaita, `SUPER+SHIFT+A`): wallpaper thumbnail grid with folders/search/add images, theme cards with colour swatches, dark mode, colour style, rotation interval, per-app theme-sync switches, shell transparency
- **Wallpapers**: `wallpapers-import` collects KDE, GNOME (light/dark) and Fedora 40–45 wallpapers (85) into `~/Pictures/Wallpapers/{KDE,GNOME,Fedora}`, converting JPEG XL/SVG
- **Theme switching**: `theme` CLI (mode / scheme / wallpaper / rotation), `dynamic` scheme by default, wallpaper rotation timer (`wallpaper-rotate.timer`, off by default)
- **`theme-sync`** (Caelestia theme postHook): Qt via qt6ct, KDE apps via `kdeglobals`, VS Code colours + light/dark theme. Papirus icons and adw-gtk3 installed
- Quick toggles: Dark mode, Next wallpaper, Auto wallpaper (patch `0001-local-features.patch`, replaces `0001-hotspot-router.patch`). Keybinds `SUPER+SHIFT+W` / `SUPER+ALT+W`, launcher actions
- From PR #1 (yashasl): fish adds `~/.local/bin` to PATH; wallpaper docs. From PR #2: hide `nvidia-settings -l` autostart on Wayland

### Changed
- Caelestia's Discord theming turned off (needs `sass` and Vesktop; the official client can't be themed)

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
