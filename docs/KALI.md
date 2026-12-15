# Kali Linux (ASUS V16) setup

The same desktop on **Kali Linux Rolling**, installed on a USB stick (128 GB SanDisk) for an
**ASUS V16**: Intel Core 5 (14th gen) + **RTX 5050** (Blackwell, 8 GB) + 16 GB RAM.
Set up from the Fedora laptop through a chroot; `scripts/install-kali.sh` repeats it on any Kali machine.

```bash
sudo ./scripts/install-kali.sh --user kali            # everything
sudo ./scripts/install-kali.sh --user kali home       # or single phases
```
Phases: `nvidia packages caelestia fonts system home optimize boot`.

## What's different from Fedora

| | Fedora (HP) | Kali (ASUS) |
|---|---|---|
| Hyprland / Quickshell | COPR | Kali repo (same Hyprland 0.57.2) |
| NVIDIA | RPM Fusion akmod | **NVIDIA's Debian 13 repo, `nvidia-open` 620** (Kali's 550 can't drive RTX 50xx), pinned so only `*nvidia*` packages come from there; DKMS built per kernel |
| Suspend (NVIDIA) | nvidia-suspend services | `NVreg_UseKernelSuspendNotifiers=1` (driver handles VRAM across suspend) |
| Power profiles | tuned-ppd | power-profiles-daemon (same D-Bus API, so `power-profile-auto` works) + thermald |
| Admin group | wheel | sudo (polkit rule, hotspot, fan udev rule) |
| Login | auto-login + lock | SDDM, session **Hyprland (Caelestia)**; no auto-login (USB isn't encrypted) |
| HP fixes | rtw89, lid/resume, PSR | not used |

Overrides live in `kali/` (copied after the shared `home/` and `system/`).

## Hybrid graphics (battery)
`/usr/local/bin/hyprland-session` (the login session) sets, before Hyprland starts:
- `AQ_DRM_DEVICES=/dev/dri/igpu:/dev/dri/dgpu` (names from `61-gpu-names.rules`): Intel renders the desktop; NVIDIA is still listed for outputs wired to it (often HDMI)
- Mesa EGL for desktop apps, so they don't keep the RTX awake; `nvidia-run <app>` uses the RTX
- falls back to Intel-only if the NVIDIA driver isn't loaded

RTX idle power-off: `NVreg_DynamicPowerManagement=0x02`. Check: `cat /sys/bus/pci/devices/*/power/runtime_status` for the NVIDIA device (`suspended` = asleep).

## If the NVIDIA driver misbehaves: Intel fallbacks
| Situation | What happens / what to do |
|---|---|
| NVIDIA driver didn't load | Automatic: the session starts Hyprland on Intel only |
| Hyprland crashes within 20 s with NVIDIA | Automatic: retried on Intel only (logged in `journalctl -t hyprland-session` and `~/.local/state/hyprland-gpu-fallback.log`) |
| Desktop works but the RTX causes trouble | At login pick **Hyprland (Intel only)** |
| Black screen / boot problems | Boot menu → **Kali GNU/Linux (Intel graphics only, NVIDIA off)** (`/etc/grub.d/42_intel_graphics_only`, blacklists the NVIDIA modules) |
| Anything else | Older kernels in *Advanced options* have no NVIDIA module and boot on Intel |

## Optimisations
- **RAM**: zram (100% RAM, zstd), swappiness 180, page-cluster 0, MGLRU, Firefox memory policy; the 4 GB swap partition on the USB is disabled (slow, wears flash)
- **Animations/GPU** (`kali/home/.config/caelestia/hypr-*.lua`): opaque windows, 1 blur pass, no shadows, no colour-management pass, unfocused windows at 10 fps, VRR for fullscreen, faster animations (border/dim animations off), `direct_scanout`
- **Battery**: Intel-first graphics, RTX sleeps, power-profiles-daemon + thermald, performance on AC / balanced on battery
- **USB stick**: `noatime,commit=60`, journal capped at 200 MB
- **Services**: ModemManager, CUPS, Avahi, rsyslog, smartmontools, apt timers… disabled (CUPS/Avahi on demand)

## Kernels
Kali rolling only keeps headers for the newest kernel, so NVIDIA is built for **7.2.15**. Older kernels in the boot menu still boot on Intel graphics.

## First boot on the ASUS
1. Boot the USB → choose **Kali GNU/Linux** (7.2.15)
2. SDDM → session **Hyprland (Caelestia)** is preselected → log in as `kali`
3. Check: `nvidia-smi`, `fanctl`, `theme status`. If the panel is 2560x1600, change `scale = 1.25` to `1.6` in `~/.config/caelestia/hypr-user.lua`
4. If Hyprland doesn't start, pick **Plasma** in SDDM and check `~/.local/share/hyprland/` / `journalctl -b`
