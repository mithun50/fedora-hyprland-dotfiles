# Troubleshooting & fixes

Every problem hit while setting up this laptop: the symptom, the evidence from the logs, and the fix that's in this repo.

---

## 1. NVIDIA driver installed but GPU unused

**Symptom:** `nvidia-smi` → *"couldn't communicate with the NVIDIA driver"*. `modinfo nvidia` → *module not found*.

**Cause:** `akmod-nvidia` was installed, but its kernel module had never been built for the running kernel. `kernel-devel` existed only for a newer, half-installed kernel.

**Fix** (`install.sh nvidia`):
```bash
sudo akmods --force                 # build the module for every installed kernel
sudo dracut -f --kver <version>     # rebuild that kernel's boot image (initramfs)
```
Check: `nvidia-smi` lists the RTX 4050.

---

## 2. `dracut` fails: *"incorrect library version (expecting 1.5.7; actual 1.6.0)"*

**Cause:** an interrupted earlier update left `zstd` 1.5.7 alongside `libzstd` 1.6.0, with about 850 packages out of date. The newer kernel had **no initramfs**, so booting it would have failed (LUKS needs the initramfs to unlock).

**Fix:** keep the default boot entry on the working kernel, run `sudo dnf upgrade --refresh`, rebuild the initramfs, and only then make the new kernel the default. `install.sh repos` always does the full upgrade first.

> Never set a kernel as default until `/boot/initramfs-<version>.img` exists.

---

## 3. zram service fails to restart after changing its config

**Symptom:** `systemd-zram-setup@zram0` fails, and `/dev/zram0` disappears after `zramctl --reset`.

**Fix:**
```bash
sudo swapoff /dev/zram0
sudo zramctl --reset /dev/zram0
sudo cat /sys/class/zram-control/hot_add     # recreates /dev/zram0
sudo systemctl restart systemd-zram-setup@zram0
```
It always comes up cleanly on the next boot.

---

## 4. Black screen after waking from sleep / opening the lid

**Symptom:** the laptop wakes up (the logs show a resume in under a second) but the panel stays black. Only the power button helps.

**Evidence:**
```
i915 … [CONNECTOR:eDP-1] … Failed to enable link training
i915 … [transcoder A] PSR aux error
```

**Cause:** after `s2idle` (the only sleep mode this HP's firmware offers, see `/sys/power/mem_sleep`), the Intel driver can't re-establish the eDP link to the panel. Panel Self Refresh (PSR) makes it worse.

**Fixes (layered):**
1. `i915.enable_psr=0` kernel arg (`install.sh nvidia`). This removes the PSR errors.
2. `/usr/lib/systemd/system-sleep/50-hyprland-wake-screen`: after every resume, turns the display off and on again (DPMS) to force a fresh link.
3. Link training still failed on this panel, so **suspend is avoided entirely**:
   - lid closed → logind `lock` (Caelestia lock) plus a Hyprland lid bind that turns the screen off (`/etc/systemd/logind.conf.d/10-lid-lock.conf`, `hypr-user.lua`)
   - idle auto-suspend disabled (`shell.json`)
   - `SUPER+SHIFT+L` = lock + screen off

> Don't use **Suspend** in the power menu on this machine.

**If the screen is ever stuck black:** don't hold the power button. Press `Ctrl+Alt+F3`, then `Ctrl+Alt+F1`/`F2` to switch to a text console and back, which forces a modeset. Or log in on the text console and run `reboot`.

---

## 5. `suspend-then-hibernate` / "hibernation" problems

Caelestia's defaults call `suspendThenHibernate`. Hibernation needs a disk swap at least as big as RAM, but this machine only has **zram** (compressed swap in RAM), which can't hold a hibernation image. Everything is switched to lock + screen off instead (see #4).

---

## 6. Hyprland config errors after edits

| Error | Fix |
|---|---|
| `unknown config key misc.vfr` | Removed in Hyprland 0.57 (low frame rate when idle is now the default). Delete the line |
| "hyprland-guiutils is not installed" popup | `sudo dnf install hyprland-guiutils` |

Check with `hyprctl configerrors` (no output = fine).

---

## 7. Wi-Fi: phone hotspot seen but never connects

**Evidence:**
```
CTRL-EVENT-AUTH-REJECT … auth_type=3 status_code=15
SAE password mismatch reported by supplicant
no secrets: No agents were available for this request
```

**Causes:**
1. **Wrong saved password** (the phone's hotspot password had changed).
2. Hyprland has no NetworkManager *secret agent*, so it can't pop up a "re-enter password" dialog and just fails silently.
3. The hotspot's WPA2/WPA3 mixed mode: Linux tries WPA3 (SAE) first, and some phones reject it.

**Fix:**
```bash
nmcli connection delete "<SSID>"
nmcli connection add type wifi ifname wlo1 con-name "<SSID>" ssid "<SSID>" \
  wifi-sec.key-mgmt wpa-psk wifi-sec.psk "<password>" wifi-sec.pmf disable
nmcli connection up "<SSID>"
```
Or click the network in Caelestia's bar. Caelestia asks for a password only for networks it doesn't know yet, so delete a stale saved profile first.

---

## 8. Discord / WhatsApp keep running after `SUPER+Q`

Both minimize to the tray by default. Fixed by `install.sh apps`:
- Discord: `~/.config/discord/settings.json` → `MINIMIZE_TO_TRAY=false`, `OPEN_ON_STARTUP=false`
- ZapZap: `~/.var/app/com.rtosta.zapzap/config/ZapZap/ZapZap.conf` → `[system] quit_in_close=true`

**Discord quirk:** when it self-updates (into `~/.config/discord/app-<ver>/`), it rewrites `~/.config/autostart/discord.desktop` with `Hidden=false`, ignoring its own setting. The repo replaces that file with a `Hidden=true` version and makes it read-only (`chmod 444`). This Hyprland session doesn't run XDG autostart entries anyway (`xdg-desktop-autostart.target` is inactive).

---

## 9. Duplicate `adb` warning in `flutter doctor`

Fedora's `android-tools` and the SDK's `platform-tools` both ship `adb`, and two versions fight over devices. Fedora's copy was removed; the SDK's `adb`/`fastboot` are on PATH.

---

## 10. Java 21 not available

Fedora 45 only ships `java-25-openjdk`. Current Gradle and the Android Gradle Plugin work with it, so Flutter is pointed at it with `flutter config --jdk-dir /usr/lib/jvm/java-25-openjdk`.

---

## 11. Building Caelestia on Fedora

There are no Fedora packages for Caelestia, `libcava` or `m3shapes`, and the `gmanka/caelestia` COPR has no Fedora 45 builds. `scripts/install-caelestia.sh` builds them:
- **libcava**: the `LukashonakV/cava` fork (same source as Arch's `libcava`), SHA-256 pinned
- **m3shapes**: `soramanew/m3shapes`
- **caelestia-shell**: installed with `INSTALL_LIBDIR=lib/caelestia` to match the shell's hard-coded `/usr/lib/caelestia`
- **caelestia-cli**: wheel built with `python -m build`, plus `materialyoucolor` from pip

Fedora path fixes in `execs.lua`: polkit agent → `hyprpolkitagent`; geoclue agent → `/usr/libexec/geoclue-2.0/demos/agent`.

## 12. Hotspot while connected to Wi-Fi (Realtek rtw89)

**Goal:** share the laptop's internet over Wi-Fi without disconnecting from Wi-Fi.

**What didn't work:** NetworkManager's built-in hotspot on a second interface. When NM takes `ap0`, wpa_supplicant switches it to station mode, and the card allows only one station interface (`#{ managed } <= 1`). Bringing it up fails with `Device or resource busy`.

**Fix:** `hotspot.service` runs `/usr/local/libexec/hotspot-ap`, which creates `ap0` (type AP, same channel as `wlo1`) and runs hostapd, dnsmasq (DHCP/DNS) and an nftables masquerade table. `ap0` is unmanaged in NM (`/etc/NetworkManager/conf.d/50-hotspot-ap0.conf`) and goes in firewalld's `nm-shared` zone.

**Driver quirk:** deleting `ap0` made rtw89 log `timed out to flush queues` and stalled the Wi-Fi link until it reconnected. So `hotspot off` keeps `ap0` and only takes it down. If Wi-Fi ever gets stuck after using the hotspot: `nmcli dev up wlo1`.

**Devices connect but have no internet → Docker.** Docker sets the iptables `FORWARD` policy to **DROP**, and the hotspot's forwarded packets were silently dropped (the counter on `iptables -L FORWARD -v` keeps climbing). Docker's `"ip-forward-no-drop"` option did **not** stop this. Fix: `sharing-firewall.service` (boot, before Docker) and `hotspot-ap` both run `/usr/local/libexec/sharing-firewall`. It adds ACCEPT rules for `10.42.0.0/15` (NM cable sharing 10.42.x + hotspot 10.43.0.x) to `DOCKER-USER`, the chain Docker reserves for user rules and keeps across restarts. Check: `sudo iptables -L DOCKER-USER -v -n`. The counters should grow while a device browses.

## 13. Hotspot toggle/icon missing after a Caelestia update

The quick toggle and bar icon come from `patches/caelestia-shell/0001-hotspot-router.patch`. `scripts/install-caelestia.sh` reapplies it after `git pull`. If it prints `no longer applies`, upstream changed those files. Fix the patch: apply it by hand in `~/.local/src/caelestia-shell`, resolve, then run `git add -N . && git diff > …/0001-hotspot-router.patch`. The entries are enabled in `shell.json` (`bar.statusIcons` and `utilities.quickToggles`, id `hotspot`).

## 14. Wi-Fi sometimes struggles to connect to the phone hotspot

What the logs showed and what was done:

| Cause | Evidence | Fix |
|---|---|---|
| rtw89 firmware crashes from power saving | `SER catches error: 0x1002`, `[ERR]fw PC = …`, laptop-side `reason=4` (inactivity) drops | `/etc/modprobe.d/rtw89.conf`: `disable_ps_mode`, `disable_aspm_l1/l1ss`, `disable_clkreq`. `/etc/NetworkManager/conf.d/20-wifi-powersave-off.conf`: `wifi.powersave = 2` |
| Laptop hotspot holding the radio | With `ap0` up, each reconnect failed instantly (`CTRL-EVENT-SSID-TEMP-DISABLED … CONN_FAILED`), and scans returned `Device or resource busy` | `50-hotspot-follow` dispatcher: Wi-Fi down → pause the hotspot and remove `ap0`; Wi-Fi up → restart the hotspot on the new channel. `hotspot off` removes `ap0` when Wi-Fi isn't connected |
| NetworkManager giving up | Default 4 autoconnect retries, then it stops trying | Per-machine: `nmcli con modify "<phone hotspot>" connection.autoconnect-retries 0` |
| Phone hotspot not broadcasting | `ssid-not-found` and an empty scan, even with default driver settings | Phone side: turn off *"Turn off hotspot automatically"* / hotspot timeout, keep the phone screen-on while connecting, and prefer 2.4 GHz or "extend compatibility" |

**Trade-off:** while the laptop's own hotspot is on and the laptop isn't connected to any Wi-Fi (for example it gets internet over USB), the single radio is busy as an access point and won't find other networks. Turn the hotspot off to join a Wi-Fi network; once joined, turning the hotspot on again works alongside it.

Check quickly: `nmcli dev wifi list --rescan yes` (empty = nothing visible or the radio is busy), `journalctl -t hotspot`, `journalctl -k | grep rtw89`.

## 15. The RTX 4050 never sleeps (battery)

`cat /sys/bus/pci/devices/0000:01:00.0/power/runtime_status` shows `active` even when nothing runs on the RTX. Runtime power management is set up right (`power/control = auto`, `DynamicPowerManagement = 3`), but Hyprland, Xwayland, the Caelestia shell and hyprpolkitagent all hold the NVIDIA device open (`sudo fuser -v /dev/nvidia* /dev/dri/card0`), so it can't drop into D3cold.

The usual fix is to give Hyprland only the Intel GPU (`AQ_DRM_DEVICES`) and force Mesa EGL for desktop apps. **But on this laptop the HDMI port is wired to the NVIDIA GPU** (`card0-HDMI-A-1`), so Intel-only Hyprland would make external monitors stop working. Not applied. A possible middle ground is a "battery mode" that drops the NVIDIA GPU from Hyprland only while no HDMI monitor is plugged in.

## 16. Lenovo LOQ 15ARP9: suspend doesn't come back

**Seen once:** the journal ends at `PM: suspend entry (s2idle)` with no `suspend exit`, and the laptop had to be powered off. That was under KDE, before Hyprland was set up.

**Likely cause:** the RTX 3050 drives the panel (no iGPU), so the NVIDIA driver has to save and restore all display state. `NVreg_PreserveVideoMemoryAllocations=1` is set (from gpu-screen-recorder's `/usr/lib/modprobe.d/gsr-nvidia.conf`), but `NVreg_EnableS0ixPowerManagement` is `0`, and NVIDIA recommends `1` on laptops that only offer s2idle.

**Seen again:** closing the lid suspended the laptop (logind's default, because `10-lid-lock.conf` wasn't installed yet) and it never woke up: a black screen until a forced power-off. It looks like hibernation, but hibernation can't happen here (the only swap is zram).

**Current setting:** the lid locks instead of suspending (`10-lid-lock.conf`, same as the HP), and `/etc/systemd/sleep.conf.d/10-no-sleep.conf` turns off suspend, hibernate, suspend-then-hibernate and hybrid sleep, so a key, the power menu or an idle timer can't suspend by accident either. To try suspend again, remove that file first.

**To try:** create `/etc/modprobe.d/nvidia-s0ix.conf` with `options nvidia NVreg_EnableS0ixPowerManagement=1 NVreg_TemporaryFilePath=/var/tmp`, run `sudo dracut -f`, reboot, then test with `systemctl suspend` while nothing important is open. Afterwards check `journalctl -b -1 | grep -E "PM: suspend (entry|exit)"`.

**Dual boot clock:** Windows keeps the hardware clock in local time, so Fedora is set to `RTC in local TZ: yes` (`timedatectl`). Early boot log lines can show times 5:30 ahead because of it; that's cosmetic.

## 17. Face unlock

**The Howdy COPR doesn't install** (`principis/howdy-beta`: *nothing provides python(abi) = 3.14*, or a missing `dlib` package): that package doesn't fit Fedora 45. Don't use it. `scripts/install-face-unlock.sh` builds Howdy from source against its own Python 3.12 and removes the COPR repo if an earlier attempt added it.

**The test says "no match" / the lock screen never unlocks:**
1. Face unlock app → **Measure match quality** (or `sudo scripts/face-unlock-manage.sh` → **7b**). It prints your best distance and the cut-off (`certainty / 10`, 0.35 by default). Under the cut-off = it unlocks.
2. A little over: add another face in the current light (**2**, smart), or re-scan the old one (**3**). Raising strictness in Settings (`certainty` 3.5 → 4) also helps but makes other faces more likely to pass.
3. Way over on every scan: check `max_height = 480` in `/etc/howdy/config.ini`. Howdy enrolls at the camera's 480p but compares at `max_height` (upstream default 320), so with 320 nothing matches. The repo's config already has 480.

**"Too dark" / dark frames:** the webcam has no IR light, so it needs some light on your face. Turn on a lamp or raise screen brightness. Frames darker than `dark_threshold` (60 % of pixels in the darkest band) are skipped; raising it in Settings lets darker frames through, but they match worse.

**Wrong camera:** `ls /dev/video*`, then the app's Settings tab → Camera (or the manager's Settings → Camera device) (the main webcam is usually `/dev/video0`).

**The app doesn't ask for a password / says "Cancelled" straight away:** pkexec needs a polkit agent. `pgrep -a hyprpolkitagent` should show one (it's started with the session). If the action is missing, `pkaction --action-id io.github.mithun50.faceunlock.manage` prints nothing: re-run `./install.sh face` (or `./install.sh system`).

**The quick toggle opens the app instead of switching:** it does that until face unlock is installed and at least one face is saved. After that it turns face unlock on and off.
