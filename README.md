# fedora-hyprland-dotfiles

My Fedora 45 + Hyprland + [Caelestia](https://github.com/caelestia-dots/shell) setup for a hybrid **Intel + NVIDIA RTX 4050** laptop (HP, 15.6" 1080p 144 Hz, LUKS + btrfs). The repo includes the configs and an install script that rebuilds the whole machine from a fresh Fedora install.

It also supports a **Lenovo LOQ 15ARP9** (Ryzen 5 7235HS + RTX 3050). `install.sh` detects the laptop and applies the right settings; see [Machines](#machines-hp-and-lenovo-loq).

```bash
git clone https://github.com/mithun50/fedora-hyprland-dotfiles.git
cd fedora-hyprland-dotfiles
./install.sh              # everything
./install.sh system home  # or just some steps
```

Steps (run in this order by default): `repos packages nvidia fonts caelestia system home dev apps wallpapers git`. Each step can be run again safely. Existing home files are backed up to `~/.dotfiles-backup-<date>` before they're replaced. **Reboot when it finishes.**

📚 **Docs:** [Troubleshooting & fixes](docs/TROUBLESHOOTING.md) · [Usage guide](docs/USAGE.md) · [Changelog](docs/CHANGELOG.md) · [Kali / ASUS setup](docs/KALI.md)

**Also on Kali Linux:** `sudo scripts/install-kali.sh --user <name>` sets up the same desktop on Kali Rolling (tested on an ASUS V16 with RTX 5050). See [docs/KALI.md](docs/KALI.md).

---

## What's inside

### Desktop
| | |
|---|---|
| Compositor | Hyprland 0.57 (Lua config) from the `lionheartp/Hyprland` COPR |
| Shell | Caelestia (Quickshell), built from source along with `libcava` and `m3shapes` |
| Config | Caelestia's Hyprland dots, plus overrides in `~/.config/caelestia/` |
| Scaling | 125%, the same as Windows' default on a 15.6" 1080p panel |
| Login | Plasma Login auto-logs into Hyprland, then Caelestia locks right away (the LUKS passphrase still protects boot) |
| Lock screen | Caelestia lock using the current wallpaper |
| Face unlock | Optional (`./install.sh face`): Howdy built from source, lock screen only; login and sudo stay password-only. **Face unlock app** (`face-panel`), a quick toggle and a Settings page. See [USAGE](docs/USAGE.md#face-unlock-optional) |
| Settings GUI | `hyprmod` (GTK4) writes to `~/.config/hypr/hyprland-gui.lua` |

Personal overrides live in `~/.config/caelestia/` and survive updates to the Caelestia dots:
- `hypr-vars.lua`: apps (kitty, Firefox, VS Code, Dolphin), cursor, sleep key
- `hypr-user.lua`: 125% scale, lid switch, Claude Code mouse push-to-talk, VS Code fullscreen rule
- `hypr-machine.lua`: per-laptop GPU env and lock at startup (from `home/` on the HP, `machines/<name>/home/` elsewhere)
- `cli.json`: theme `postHook` → `theme-sync` (Qt/KDE/VS Code follow the colours)
- `shell.json`: idle timeouts, lock wallpaper and face unlock, quick toggles, launcher actions (Router/Hotspot added, Sleep removed because suspend is broken on this laptop)
- `user-config.fish`: shell aliases, fzf

fish doesn't read `~/.bashrc`, so `~/.config/fish/conf.d/local-bin.fish` adds `~/.local/bin` and `~/bin` to fish's PATH. That's where `claude` and other user-installed tools live.

Wallpapers: Caelestia doesn't ship any. The shell lists whatever is in `~/Pictures/Wallpapers` (`paths.wallpaperDir` in `shell.json`). The `wallpapers` step fills that folder from the KDE Plasma wallpaper package, so drop your own images there to see them in `>wallpaper`.

### Minimise
Hyprland has no minimise, so `minimize` moves windows to a hidden workspace (`special:minimized`). `SUPER+H` minimises, `SUPER+CTRL+H` brings back the last one, `SUPER+ALT+H` opens a picker (fuzzel). A **bar icon with a count** appears while anything is minimised; hover it to see the list, click a window to restore it, or *Restore all*.

### Mirror the screen over HDMI
Hyprland extends the desktop onto an external screen, so a TV or projector only shows an empty workspace. The **screen** quick toggle (or `SUPER+SHIFT+P`, or `display-mode mirror|extend|toggle`) switches HDMI to mirror the laptop panel and back. The mode is saved and applies to screens plugged in later.

### Tasks
Open **Tasks** (`SUPER+Escape`, the heartbeat quick toggle, or `>Tasks`) to see what's running in the background and stop it. Processes are grouped by program with memory, CPU and project folder, and you can End or Force kill them. It also lists listening ports (flagging ones open to the network), running services (stop/restart) and Docker containers (start/stop, or Docker itself).

### Face unlock (optional)
`./install.sh face` builds Howdy and sets up face unlock for the lock screen only. The **Face unlock app** (`face-panel`; launcher `>Face unlock`) adds, re-scans, renames and deletes faces with a guided scan, tests and measures recognition, and changes camera settings (admin password via polkit). The **face** quick toggle turns it on/off, and Caelestia's Settings has a **Face unlock** page.

### Themes & wallpapers
**Appearance app** (`SUPER+SHIFT+A`, launcher **Appearance** or `>appearance`):
- **Wallpapers**: thumbnail grid of every folder, filter (All / KDE / GNOME / Fedora / Custom) and search, click to set, Random, *Add images…* (copied to `Custom/`)
- **Themes**: dark mode switch, Dynamic or any theme/flavour shown as colour-swatch cards, colour style (tonal, vibrant, expressive…)
- **Settings**: automatic wallpaper rotation + interval, which apps follow the theme (Qt / KDE / VS Code), shell transparency, re-import wallpapers

- **85 wallpapers** in `~/Pictures/Wallpapers/{KDE,GNOME,Fedora}`: KDE Plasma, GNOME (light + dark) and Fedora 40–45 artwork, all freely licensed Fedora packages. `wallpapers-import` converts JPEG XL / SVG and caps images at 2560 px. Drop your own images in any folder.
- **Dynamic colours**: the `dynamic` scheme recolours everything from the wallpaper. Or pick a fixed theme: Catppuccin, Tokyo Night, Gruvbox, Nord, Rosé Pine, Dracula, Everforest, One Dark, Solarized…
- **Everything follows the theme**: Caelestia shell, Hyprland borders, GTK (adw-gtk3), terminals, btop, plus Qt/KDE apps (`kdeglobals` via the KDE platform theme, updated live in open windows; qt6ct palette kept as a fallback) and VS Code (`workbench.colorCustomizations`) through **`theme-sync`**, Caelestia's theme `postHook` (`cli.json`). Papirus icons switch light/dark.
- **Controls**: quick toggles **Dark mode**, **Next wallpaper**, **Auto wallpaper** (rotation every 30 min), **Appearance** (opens the app). `SUPER+SHIFT+W` next wallpaper, `SUPER+ALT+W` light/dark, launcher `>wallpaper` (picker), `>scheme`, `>dynamic colours`, `>auto wallpaper`.
- CLI: `theme` (`theme mode toggle`, `theme scheme catppuccin mocha`, `theme wall next GNOME`, `theme rotate on 15`, `theme status`).

### NVIDIA (hybrid)
- RPM Fusion `akmod-nvidia`, built for every installed kernel (`akmods --force` + `dracut`)
- The Intel iGPU drives the panel to save battery. Run apps on the RTX with `nvidia-run <app>` (PRIME offload)
- `nvidia-suspend` / `nvidia-resume` / `nvidia-hibernate` / `nvidia-powerd` services enabled
- NVIDIA + Intel VA-API video decoding, and full ffmpeg from RPM Fusion

### Memory and swap
- **zram** at 100% of RAM with zstd (`/etc/systemd/zram-generator.conf`)
- Kernel tuning for zram (`/etc/sysctl.d/99-zram-perf.conf`): `swappiness=180`, `page-cluster=0`, adjusted watermarks
- **MGLRU thrashing protection** (`min_ttl_ms=1000`) keeps the desktop responsive when memory is low
- Firefox policy: unload tabs when memory is low, load tabs only when clicked, no process prelaunch, GPU video decoding, Google as the default search engine
- kitty doesn't run a config-watcher per window (`auto_reload_config -1`; reload with `Ctrl+Shift+F5`). The shell's quick toggles watch state files instead of polling
- Unneeded services turned off (abrt, ModemManager, stratisd, rsyslog, gssproxy, KDE push daemon). cups, pcscd, avahi and Docker now start only when needed (socket activation)

### Power and performance
- `tuned` + `tuned-ppd` (power-profiles API used by Caelestia's toggle), `thermald`, `fstrim.timer`
- **Automatic profile:** charger plugged in → *performance*; on battery → *balanced*. A udev rule runs `power-profile-auto` on every plug/unplug and at boot
- Hyprland `direct_scanout` for fullscreen games; `NetworkManager-wait-online` disabled for faster boot

### Router mode (share internet)
**In the Caelestia shell:** a **hotspot icon in the left bar** (hover it: on/off switch, network name, connected devices, internet source, *Open Router*) and a **Hotspot quick toggle** in the utilities panel. These are a small patch to Caelestia (`patches/caelestia-shell/`), reapplied by `scripts/install-caelestia.sh` after every update.

**Router app** (`SUPER+SHIFT+H`, or **Router** in the launcher, or `>router`): one window to manage it all.
- **Internet source**: every connection that can supply internet (Wi-Fi, Ethernet/LAN, USB tethering from a phone, Bluetooth tethering, mobile broadband), with the one in use marked. Whatever you share goes out through that one
- **Wi-Fi hotspot**: on/off switch, edit name and password, QR code to join
- **Share over cable**: a switch per free Ethernet / USB-Ethernet port
- **Connected devices**: live list (name, IP, MAC, how they're connected)
- **Bluetooth audio**: one switch to play on every connected Bluetooth speaker at once

So any of these works: phone USB tethering → hotspot, Wi-Fi → Ethernet port, LAN cable → hotspot, Bluetooth tethering → hotspot + cable…

- **Wi-Fi hotspot while staying on Wi-Fi**: `hotspot on`. A virtual interface `ap0` runs on the same Wi-Fi card (hostapd + dnsmasq + NAT), so the laptop keeps its own connection. It shows the name, password and a QR code to scan
- **Share to Ethernet**: `hotspot eth on [device]`. A device plugged into the Ethernet (or a USB-Ethernet) port gets internet from the laptop
- `hotspot sources` shows the internet source, `hotspot clients` lists connected devices. Launcher actions: `>router`, `>hotspot`, `>share to ethernet`, `>stop sharing`. No password is needed (polkit rule for `hotspot.service`)
- The hotspot password lives only in `/etc/hotspot/hotspot.conf` (root:wheel 0660, generated at install, never in the repo)
- `sharing-firewall.service` lets hotspot and cable-sharing clients through Docker's `FORWARD DROP` policy (rules in Docker's `DOCKER-USER` chain, which Docker never flushes). Without it, devices connect but get **no internet**

### Bluetooth: several devices at once
- Connect as many devices as you like (Caelestia's Bluetooth panel or `bluetoothctl`)
- **All Bluetooth speakers** output (PipeWire combine-stream) plays to every connected Bluetooth headset or speaker at the same time. Pick it in the volume menu or `pavucontrol`
- BlueZ `FastConnectable` (quicker reconnects) and `Experimental` (battery levels) enabled

### Performance tab: both GPUs
Caelestia shows only one GPU, and its generic probe reads `gpu_busy_percent` (AMD only), so the Intel iGPU never appeared. The patch adds an **Intel** card next to CPU and **NVIDIA**: usage = time the iGPU is *not* in its RC6 idle state (`gt/gt0/rc6_residency_ms`), live clock (`gt_act_freq_mhz` / `gt_RP0_freq_mhz`) and the CPU package temperature (same die). Reads sysfs only while the tab is open; no root.

### Cooling (fans)
**Dashboard → Cooling tab** (open the top drawer, next to Performance):
- Live **CPU / GPU fan speed** (spinning icons, RPM bars), **CPU / GPU / SSD temperatures** (colour turns amber at 70 °C and red at 85 °C; GPU shows *Sleeping* when the RTX is powered off)
- **Fan mode: Auto / Max**. HP firmware (`hp-wmi`, `pwm1_enable`) owns the fan curve; Linux can pick its curve (Auto) or full speed (Max). There is no per-RPM control on this model
- **Power profile: Quiet / Balanced / Performance**, which also changes how hard the fans work (plugging in still switches to Performance automatically)
- Polls only while the tab is open. `fanctl` gives the same from a terminal (`fanctl`, `fanctl mode max|auto`, `fanctl profile balanced`). A udev rule (`99-hp-fan-control.rules`) lets the `wheel` group switch the fan mode without sudo

### Laptop fixes (HP + Intel eDP)
| Problem | Fix |
|---|---|
| Black screen after resume (`i915 … Failed to enable link training`, `PSR aux error`) | `i915.enable_psr=0` kernel arg, plus `/usr/lib/systemd/system-sleep/50-hyprland-wake-screen`, which turns the display off and on again after resume to force a fresh link |
| The link still fails after s2idle (the only sleep mode the firmware offers) | **Lid closed = lock + screen off, no suspend** (`/etc/systemd/logind.conf.d/10-lid-lock.conf` + lid binds in Hyprland). Auto-suspend is off; `SUPER+SHIFT+L` = lock + screen off |
| Wi-Fi drops / won't reconnect to the phone (rtw89 firmware `SER` errors) | Power saving off: `/etc/modprobe.d/rtw89.conf` + NM `wifi.powersave=2`. The hotspot pauses while Wi-Fi reconnects (see TROUBLESHOOTING #14) |
| `suspend-then-hibernate` can't work, because zram can't hold a hibernation image | Hibernation is never used |

### Terminal
- **fish**, the default shell: suggestions as you type, completions, syntax highlighting
- starship prompt, `eza` (ls), `zoxide` (`cd` / `cdi` fuzzy jump), `fzf` (`Ctrl+R` history, `Ctrl+T` files with preview, `Alt+C` dirs), `bat`, `ripgrep`, `fd`, `tldr`, `duf`, `ncdu`, `lazygit`, `btop`

### Dev
- **Flutter** (stable) in `~/development/flutter`, **Android SDK** in `~/Android/Sdk` (latest platform, build-tools, emulator, `Pixel_API36` AVD), Java 25
- **VS Code** (Microsoft repo) + Flutter/Dart extensions
- **ngrok** (expose local servers, e.g. `ngrok http 3000`), static binary in `~/.local/bin`
- **Kiro CLI** (AWS AI coding assistant), installed with the official checksum-verified installer into `~/.local/bin`
- **Docker CE** + Compose + Buildx (starts when first used; your user is in the `docker` group)
- `gh`, git defaults (`main`, merge on pull, VS Code as editor)

### Apps
| App | Source | Behaviour |
|---|---|---|
| Discord | RPM Fusion | Doesn't start at login; `SUPER+Q` **quits** it (no tray). The autostart file is kept read-only because Discord rewrites it on self-update |
| WhatsApp | [ZapZap](https://flathub.org/apps/com.rtosta.zapzap) (Flathub) | Same: no autostart, closing quits. Downloads go to `~/Downloads` |
| Flathub | — | Enabled, so you can `flatpak install flathub <app>` |

---

## Keybinds (SUPER = Windows key)

| Keys | Action | Keys | Action |
|---|---|---|---|
| `SUPER` | Launcher | `SUPER+T` | Terminal |
| `SUPER+W` | Firefox | `SUPER+C` | VS Code |
| `SUPER+E` | Files | `SUPER+Q` | Close window |
| `SUPER+F` | Fullscreen | `SUPER+ALT+Space` | Float |
| `SUPER+1…0` | Workspace | `SUPER+ALT+1…0` | Move window to workspace |
| `SUPER+Arrows` | Focus | `SUPER+SHIFT+Arrows` | Move window |
| `SUPER+L` | Lock | `SUPER+SHIFT+L` | Lock + screen off |
| `CTRL+ALT+Del` | Power menu | `SUPER+N` | Sidebar |
| `SUPER+V` | Clipboard history | `SUPER+.` | Emoji picker |
| `Print` | Screenshot | `SUPER+SHIFT+S` | Region screenshot |
| `CTRL+ALT+R` | Record screen | `SUPER+SHIFT+C` | Colour picker |
| `SUPER+S` | Scratchpad | `CTRL+SUPER+ALT+R` | Restart shell |
| `SUPER+SHIFT+H` | Router (internet sharing) | `SUPER+SHIFT+W` | Next wallpaper |
| `SUPER+H` | Minimise window | `SUPER+CTRL+H` | Restore last minimised |
| `SUPER+ALT+H` | Pick a minimised window | `SUPER+,` | Tab group (windows as tabs) |
| `SUPER+ALT+W` | Light / dark mode | `SUPER+SHIFT+A` | Appearance (wallpapers & themes) |
| `SUPER+SHIFT+P` | Mirror / extend external screen | `SUPER+Escape` | Tasks (background programs, ports, services, containers) |
| Hold right mouse (in Claude Code) | Push-to-talk, same as holding Space | | |

Full list: `~/.config/hypr/hyprland/keybinds.lua` and `~/.config/hypr/variables.lua`.

---

## Machines: HP and Lenovo LOQ

`install.sh` and `sync-from-system.sh` detect the laptop from DMI (`scripts/machine.sh`, override with `MACHINE=<name>`):

| Machine | Detected as | What gets installed |
|---|---|---|
| HP, Intel iGPU + RTX 4050, LUKS | `hp` (the default) | `home/` and `system/` as they are |
| Lenovo LOQ 15ARP9 (83JC), Ryzen 5 7235HS + RTX 3050 6GB, MT7921 Wi-Fi, no LUKS | `lenovo-loq` | the same, minus the paths in `machines/lenovo-loq/skip`, plus `machines/lenovo-loq/home` and `machines/lenovo-loq/system` on top |

Per-machine Hyprland settings live in `~/.config/caelestia/hypr-machine.lua`, loaded by `hypr-user.lua`.

### Lenovo LOQ 15ARP9: what's different

| | HP | Lenovo LOQ |
|---|---|---|
| GPU | Intel iGPU drives the panel, RTX on demand (`nvidia-run`) | **No iGPU**: the RTX 3050 drives the panel and renders everything, so it can't power off. VA-API and GLX point at NVIDIA (`hypr-machine.lua`); `intel-media-driver` and `i915.enable_psr=0` are skipped |
| Battery | | `power-display.service`: panel at **60 Hz on battery**, 144 Hz on the charger (and again after a Hyprland reload). Fewer frames is the biggest GPU saving when the RTX can't sleep (measured: P5 at 5.7 W to P8 at 4.6 W) |
| Battery health | | `battery-care` (on / off / toggle): Lenovo conservation mode, stops charging at ~80%. A udev rule lets `wheel` switch it without sudo |
| Fans | `hp-wmi`: Auto / Max | The firmware runs the fan from the power profile (Fn+Q, or the Cooling tab's profile buttons). `fanctl` and the Cooling tab show the fan RPM (`acpi_fan`) and the Ryzen temperature (`k10temp`); the fan mode buttons are hidden (the LOQ's firmware ignores `fan_mode`: tested 0/1/4, it always reads back 0) |
| Wi-Fi | Realtek rtw89: power saving off, module options | MediaTek MT7921: works with power saving on, so the rtw89 files are skipped. Hotspot + Wi-Fi at the same time works (AP + managed on one channel) |
| Login | Auto-login, then Caelestia locks (LUKS protects boot) | Normal login screen (no disk encryption), no lock at startup |
| Sleep | Black screen after resume (i915 eDP) | `s2idle` doesn't come back (TROUBLESHOOTING #16): the lid **locks**, and suspend/hibernate are turned off entirely (`sleep.conf.d/10-no-sleep.conf`); the i915 resume hook is skipped |

---

## Layout

```
install.sh                       end-to-end installer (steps above)
scripts/install-caelestia.sh     builds libcava, m3shapes, caelestia-shell, caelestia-cli
scripts/sync-from-system.sh      copies live configs from this machine back into the repo
scripts/install-kali.sh          same desktop on Kali Linux (NVIDIA 620 open, apt, Debian names)
kali/                            Kali/ASUS overrides (hypr-user/vars, GPU udev names, session, fan rule)
patches/caelestia-shell/         Caelestia patch: hotspot + theme quick toggles, hotspot bar icon + popout,
                                 Cooling tab, Intel iGPU card in Performance, minimised-windows icon + popout, mirror-screen toggle
scripts/machine.sh               detects the laptop (hp | lenovo-loq)
machines/lenovo-loq/             Lenovo LOQ profile: machine.conf, skip list, home/ and system/ overlays
home/                            copied into ~   (hypr, caelestia, fish, kitty, autostart blockers, nvidia-run,
                                                  hotspot CLI, PipeWire Bluetooth combine)
system/                          copied into /   (zram, sysctl, logind, autologin, firefox policy,
                                                  udev + service + script for auto power profile,
                                                  resume hook, MGLRU tmpfiles, VS Code repo,
                                                  hotspot service + helper + polkit rule, sharing firewall)
docs/                            troubleshooting, usage guide, changelog
.github/workflows/check.yml      CI: shellcheck + syntax checks + secret scan on every push
```

## Keeping the repo up to date

Changed something on the laptop (for example in hyprmod, `hypr-user.lua` or `shell.json`)? Sync it back:

```bash
cd ~/fedora-hyprland-dotfiles
./scripts/sync-from-system.sh   # copies live configs in and refuses to continue if it spots a secret
                                 # (on the Lenovo, its own files go to machines/lenovo-loq/; home/ and system/ keep the HP versions)
git diff                         # review
git commit -am "update configs" && git push
```

## Notes
- Contains no passwords or Wi-Fi keys. Set those up on each machine (the hotspot gets a random password at install; change it with `hotspot on <name> <password>`).
- `system/etc/plasmalogin.conf.d/10-autologin.conf` uses `@USER@`, which `install.sh` replaces with your username.
- Avoid **Suspend** in the power menu on this laptop, because of the eDP issue above. Lock / Shutdown / Reboot are fine. On the Lenovo LOQ, suspend isn't reliable either yet (TROUBLESHOOTING #16).
