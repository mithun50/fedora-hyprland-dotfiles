# Usage guide

Day-to-day reference for this setup.

## Desktop

| Want to… | Do |
|---|---|
| Open an app | Tap `SUPER`, type its name |
| Change wallpaper (recolours the whole desktop) | Launcher → `>wallpaper`, or `SUPER+SHIFT+W` (see below) |
| Change Hyprland settings with a GUI | Launcher → **HyprMod** (saves to `~/.config/hypr/hyprland-gui.lua`) |
| Change apps for the keybinds | `~/.config/caelestia/hypr-vars.lua` |
| Add your own Hyprland settings | `~/.config/caelestia/hypr-user.lua` |
| Change idle / lock behaviour | `~/.config/caelestia/shell.json` |
| Restart the shell if it glitches | `CTRL+SUPER+ALT+R` |
| Check config errors | `hyprctl configerrors` |

### Themes & wallpapers

**Easiest: the Appearance app**, `SUPER+SHIFT+A` (or launcher → **Appearance**). `look-panel themes` / `look-panel settings` opens it on that tab.
- *Wallpapers* tab: click a thumbnail to set it; filter by folder or search; **Add images…** copies your own pictures into `~/Pictures/Wallpapers/Custom`
- *Themes* tab: click a card. **Dynamic** follows the wallpaper; the rest are fixed themes. Dark mode switch and colour style at the top
- *Settings* tab: auto-change wallpaper (and how often), which apps follow the theme, shell transparency

Everything below also works from keys / terminal:

| Want to… | Do |
|---|---|
| Next wallpaper | `SUPER+SHIFT+W`, the **Next wallpaper** quick toggle, or `theme wall next` (`theme wall next GNOME` for one folder) |
| Pick a wallpaper | Launcher → `>wallpaper` (lists all folders), or `theme wall set <file>` |
| Light / dark | `SUPER+ALT+W`, the **Dark mode** quick toggle, or `theme mode toggle` |
| Colours from the wallpaper | `theme scheme dynamic` (default) |
| A fixed theme | `theme scheme catppuccin mocha`, `theme scheme tokyonight`, `theme scheme gruvbox hard`… `theme schemes` lists them all. Or launcher `>scheme` |
| Change wallpaper automatically | **Auto wallpaper** quick toggle, or `theme rotate on 15` (minutes) / `theme rotate off` |
| More wallpapers | Put images in `~/Pictures/Wallpapers` (any subfolder). `theme import` re-collects the Fedora/KDE/GNOME ones |
| See current look | `theme status` |

Qt/KDE apps (Dolphin…) pick up new colours when reopened. VS Code updates live. To stop `theme-sync` touching an app, create `~/.config/caelestia/theme-sync.json`, e.g. `{"vscode": false}`.

### Minimise and tabs

| Want to… | Do |
|---|---|
| Minimise the current window | `SUPER+H` |
| Bring back the last one | `SUPER+CTRL+H` |
| Choose which to bring back | `SUPER+ALT+H` (picker), or hover the minimised icon in the left bar and click |
| Bring everything back | Bar popout → **Restore all**, or `minimize all` |
| Turn windows into tabs | `SUPER+,` on a window makes it a tab group; move other windows into it (`SUPER+Z` + drag, or move into it) and they become tabs. `CTRL+ALT+TAB` cycles tabs, `SUPER+U` takes a window out |

Restored windows come back to the workspace you're on.

### External screen (HDMI): mirror or extend

By default Hyprland *extends* the desktop, so a projector or TV shows only an empty workspace with the wallpaper. To show the same picture as the laptop (screen sharing, presentations):

| Want to… | Do |
|---|---|
| Show the laptop screen on HDMI | Sidebar → Quick toggles → **screen icon** (lit = mirroring), or `SUPER+SHIFT+P`, or `display-mode mirror` |
| Use it as a second desktop again | Same toggle, or `display-mode extend` |
| Check the mode | `display-mode status` |

The choice is remembered, survives config reloads, and applies to screens you plug in later. The external screen shows the laptop picture scaled to fit, so the laptop's 1920x1080 at 144 Hz still works next to a 60 Hz TV.

### Scaling
125% is set in `hypr-user.lua` (`hl.monitor({ output = "eDP-1", …, scale = 1.25 })`). Use `1.5` for bigger, `1` for native.

### Lid & sleep
- Close the lid: locks and turns the screen off (the laptop stays awake)
- `SUPER+SHIFT+L`: the same, without closing the lid
- For long trips in a bag, **shut down**. Suspend isn't used (see [TROUBLESHOOTING](TROUBLESHOOTING.md#4-black-screen-after-waking-from-sleep--opening-the-lid))

## Face unlock (optional)

The lock screen can unlock with your face through [Howdy](https://github.com/boltgolt/howdy) and the laptop's webcam. It isn't part of the default install.

**Install** (builds Howdy from source; about a minute):
```
./install.sh face                          # or: sudo scripts/install-face-unlock.sh  (installs and enrolls you)
```
Then add your face in the **Face unlock app**.

### Face unlock app

Open it from any of these:

| Where | How |
|---|---|
| Quick toggles (right sidebar) | **Face** toggle: lit = face unlock is on. Click to turn it on/off. Before anything is set up (not installed, or no faces saved) it opens the app instead |
| Settings | Caelestia Settings → **Face unlock** (status, lock screen options, buttons into the app). From a terminal: `caelestia shell nexus openPage "Face unlock"` |
| Launcher | `>Face unlock` |
| Terminal | `face-panel` (faces) or `face-panel settings` |

**Faces tab:** the on/off switch, your saved faces (re-scan, rename, delete each, or delete all), **+** to add one (a guided ~12 s scan with a progress bar: look straight, turn left/right, tilt up/down, relax), **Test recognition** and **Measure match quality**. With more than one login user there's a user picker.

**Settings tab:**
- *Lock screen* (saved in your `shell.json`, no password): use face unlock, scan when waking, tries before password only. These are the same settings as on the Settings → Face unlock page.
- *Camera & recognition* (system-wide `/etc/howdy/config.ini`): scan time, strictness, camera, darkness cut-off, recognition on/off for everyone. **Apply** asks for your admin password.

Adding, re-scanning, renaming or deleting faces and applying camera settings go through `pkexec /usr/local/libexec/face-unlock-helper` (polkit action `io.github.mithun50.faceunlock.manage`). That asks for your admin password, remembered for a few minutes. The helper only runs fixed commands and checks every argument. Viewing your own faces, testing and measuring run as you without a password.

**Terminal alternative:** `sudo scripts/face-unlock-manage.sh [user]` has the same features as a text menu:

| Option | What it does |
|---|---|
| 1 | List saved faces |
| 2 | Add a face, **smart** (recommended): guided ~12 s scan (straight, left/right, up/down, relaxed); keeps 15–20 different frames as one face |
| 2b | Add a face, classic: one frame (`howdy add`) |
| 3 | Re-scan (edit) a face: replaces one saved face with a fresh smart scan, keeping its label |
| 4 / 5 / 6 | Rename / delete one / delete all faces |
| 7 | Test: one scan exactly like the lock screen does it |
| 7b | **Measure**: your best match distance vs the cut-off, plus how far apart your saved faces are |
| 8 | Settings: scan time, strictness (`certainty`, lower = stricter), camera, darkness cut-off, on/off, lock screen options |
| 9 | Switch user |

Add one face per look that differs a lot (glasses, beard, night light). **Several users**: each one enrolls separately (`sudo scripts/install-face-unlock.sh add <user>`, or option 9); a user's faces only unlock that user's session.

**How the lock screen uses it** (`shell.json` → `lock`: `enableFaceAuth`, `triggerFaceAuthOnWake`, `maxFaceAuthTries: 3`):

| When | What happens |
|---|---|
| You lock (`SUPER+L`, lid, idle) | No scan (it would unlock again straight away) |
| Enter on the empty password field | Scans for up to 3 s. **This is the main trigger** |
| Waking from suspend | Scans automatically. Suspend is off on these laptops, so this rarely happens |
| You start typing | The scan stops; your password works as always |
| 3 scans without a match | Password only until the next unlock |
| Lid closed | No scan (Howdy skips it) |

Cost: about 1.5 CPU cores for up to 3 s and ~95 MB during a scan, nothing when idle (Howdy has no daemon).

**Security:** this webcam is a plain RGB camera without IR or depth, so a good photo of you can probably unlock it. Use it for convenience, not as strong protection. By design only Caelestia's lock screen uses it: **login, `sudo` and the Plasma Login screen stay password-only**, and the installer refuses to continue if anything in `/etc/pam.d` changes. Face data is in `/etc/howdy/models/<user>.dat`, readable only by root and that user, and never goes into git.

**Remove:** `sudo scripts/install-face-unlock.sh uninstall` (asks before deleting saved faces).

## Router mode / hotspot

**Quickest:** hover the **hotspot icon** in the left bar (below Bluetooth) for an on/off switch and status, or use the **Hotspot** button in Quick toggles (utilities panel). The bar icon is filled when you're sharing.

**Full control:** press `SUPER+SHIFT+H` (or launcher → **Router**, or type `>router`, or **Open Router** in the bar popout).

| In the Router app | |
|---|---|
| Internet source | Shows Wi-Fi / LAN / USB tethering / Bluetooth tethering; "In use" = what gets shared. Connect a phone over Bluetooth tethering with **Connect** |
| Share over Wi-Fi hotspot | Switch it on; edit name/password and press ✓ to apply; open **QR code** and scan it with a phone |
| Share over cable | Switch on a port to give internet to a device plugged into it |
| Connected devices | Who's on the hotspot / cable right now |
| Bluetooth audio | Play on all connected Bluetooth speakers at once |

Which source is used: the laptop prefers cable/USB over Wi-Fi automatically. To change it, disconnect the one you don't want (or plug in the one you do).

From the terminal:

```bash
hotspot on                          # start (keeps your own Wi-Fi connected); prints name, password, QR
hotspot on "MyNet" "secret123"      # change name/password (8+ chars) and start
hotspot                             # show name, password, QR code
hotspot clients                     # connected devices with IP and name
hotspot off
hotspot eth on | off [device]       # share internet to a device on the Ethernet port (default eno1)
hotspot sources                     # where the internet comes from right now
```
Or use **Hotspot (toggle)** in the launcher.
- The hotspot uses the **same channel** as your Wi-Fi connection (the card has one radio). On a 5 GHz radar (DFS) channel or 6 GHz it may refuse to start. Connect to a 2.4 GHz network and retry
- If you switch Wi-Fi networks while it's on, run `hotspot on` again to follow the new channel
- Devices get `10.43.0.x` addresses; logs: `journalctl -u hotspot`

## Bluetooth: several devices at once
- Connect each device from the Bluetooth panel (or `bluetoothctl connect <MAC>`). Several can stay connected together (headphones + mouse + keyboard, two headsets…)
- To play audio on **all Bluetooth speakers/headsets at once**, choose the output **All Bluetooth speakers** in the volume menu or `pavucontrol`. Devices that connect later join it automatically
- Battery levels of supported devices show up in the Bluetooth panel

## NVIDIA

```bash
nvidia-smi                 # GPU status
nvidia-run <app>           # run an app on the RTX 4050 (PRIME offload)
nvidia-run vkcube          # quick test
```
Steam: set launch options to `nvidia-run %command%`.

## Power

The profile follows the charger automatically (performance when plugged in, balanced on battery). Check or override:
```bash
tuned-adm active
journalctl -t power-profile-auto -n 5      # recent automatic switches
```
A manual change from Caelestia's toggle holds until the next plug/unplug.

## Lenovo LOQ 15ARP9

Detected automatically (`scripts/machine.sh` prints `lenovo-loq`). Things that only exist there:

```bash
battery-care              # conservation mode on/off and battery level
battery-care off          # charge to 100% (before a trip)
battery-care on           # stop at ~80% (better for the battery when mostly plugged in)
power-display apply       # set the panel rate for the charger state now (60 Hz on battery, 144 Hz on AC)
journalctl --user -t power-display              # what it changed and when
systemctl --user disable --now power-display && POWER_DISPLAY_BATTERY_HZ=144 power-display apply   # keep 144 Hz on battery
```

Fn+Q cycles the power profile (quiet / balanced / performance), and the fan follows it. The RTX 3050 can't power off on this laptop (no iGPU), so on battery: lower the brightness, let it drop to 60 Hz (automatic), and close GPU-heavy apps like Discord when you're not using them.

## Cooling / fans

Open the dashboard (top drawer) → **Cooling** tab: fan RPM, temperatures, **Auto / Max** fan mode and **Quiet / Balanced / Performance** profile.

```bash
fanctl                      # fan speeds, mode, profile, temps
fanctl mode max             # full speed (loud), e.g. for gaming or long builds
fanctl mode auto            # back to the firmware curve
fanctl profile balanced     # power-saver | balanced | performance
```
Max mode lasts until you switch back or reboot. HP doesn't expose a custom fan curve to Linux on this model, only Auto or Max.

## Tasks: what's running in the background

The **Tasks** app shows what's using memory, CPU and ports, and stops what you don't need. Open it with `SUPER+Escape`, the **Tasks** quick toggle (heartbeat icon), the launcher (`>Tasks`) or `task-panel [processes|ports|services|containers]`. (`CTRL+SHIFT+Escape` still opens btop.)

| Tab | Shows | You can |
|---|---|---|
| Processes | Programs grouped by name: memory, CPU, how long they've run, the project folder they were started in. Expand a group for each process and its full command. Search, sort by memory / CPU / name / count, **All users** adds root and system processes | **End** (asks it to quit, SIGTERM). If it's still running 4 s later, a **Force kill** button appears (SIGKILL). Other users' processes ask for your admin password |
| Ports | Listening TCP ports, which program owns them and its folder. **network** (orange) = other devices on your Wi-Fi or hotspot can connect; **local** = only this laptop | End the program behind a port |
| Services | Running user and system services | Stop / Restart. System services ask for your password (polkit). Services the desktop needs (D-Bus, PipeWire, portals, polkit, NetworkManager, logind…) have a lock and no buttons |
| Containers | Docker and its containers | Start / stop each container, **Stop all containers**, start or stop Docker itself |

The header shows memory used and available, swap and load, refreshed every 2 seconds.

Notes:
- Desktop pieces (Hyprland, Caelestia `qs`, PipeWire, kitty, the portals…) are marked *system*, and ending them asks first: it can close windows, cut sound or log you out.
- Stopping Docker also stops `docker.socket`, so a stray `docker` command doesn't start it again. After a reboot it's back to starting on demand. The Containers tab never runs `docker` while Docker is stopped, so opening it doesn't wake Docker.
- Stopped containers keep their data. Start them in the app or with `docker compose up -d`.
- Typical memory hogs: a Gradle daemon from an Android/Flutter build (Java, ~3 GB; `./gradlew --stop`), `next dev` servers (2–3 GB), Chrome.

## Memory

```bash
free -h            # overview
zramctl            # compressed swap usage
btop               # live per-process view
```
zram is the swap; under memory pressure the kernel compresses pages instead of freezing. Firefox unloads idle tabs automatically.

## Terminal (fish)

| Keys / command | Does |
|---|---|
| `→` / `Ctrl+F` | Accept the grey suggestion |
| `Ctrl+R` | Fuzzy search history |
| `Ctrl+T` | Fuzzy-pick a file (with preview) |
| `Alt+C` | Fuzzy-jump into a subfolder |
| `cd <name>` | zoxide: jump to your most-used matching folder |
| `cdi` | zoxide: interactive fuzzy folder picker |
| `cat` → `bat`, `df` → `duf`, `du` → `ncdu` | Nicer replacements (abbreviations) |
| `rg`, `fd`, `tldr <cmd>` | Fast grep, fast find, short examples |
| `gs ga gc gp gl lg` | git status / add / commit / push / log / lazygit |

Personal aliases go in `~/.config/caelestia/user-config.fish`.

## Development

```bash
flutter doctor                              # should be all ✓
flutter create app && cd app && flutter run
flutter emulators --launch Pixel_API36
adb devices
kiro-cli                                    # AWS Kiro AI assistant (log in on first run)
ngrok http 3000                             # public URL for a local server (run `ngrok config add-authtoken` once)
docker run --rm hello-world                 # Docker starts on demand
```

### Claude Code voice: hold the right mouse button
With voice on in Claude Code (`/voice`), **holding the right mouse button** in a kitty window running `claude` works like holding `Space`: talk while it's held, let go to stop.
- A quick right-click (under 250 ms) does nothing in Claude Code. Claude Code's own right-click paste is turned off in `~/.config/kitty/kitty.conf` (right-button events aren't passed to apps that capture the mouse), so holding the button doesn't paste. Paste with `Ctrl+Shift+V`
- Only kitty windows whose foreground program is `claude` are affected; everywhere else the right button is untouched. Left-click and text selection work normally
- Configured at the end of `~/.config/caelestia/hypr-user.lua` (change `timeout = 250` to adjust the delay)

## Apps
- **Discord / WhatsApp (ZapZap):** `SUPER+Q` really quits them; they never start at login
- **WhatsApp downloads:** `~/Downloads` (change in ZapZap → Settings → Downloads)
- **More apps:** `flatpak install flathub <app-id>` or `sudo dnf install <pkg>`

## Updating the system

```bash
sudo dnf upgrade --refresh      # packages + kernel (NVIDIA module rebuilds automatically)
flatpak update                  # ZapZap and other Flatpaks
cd ~/.local/src/caelestia-shell && git pull   # then re-run scripts/install-caelestia.sh
```
After a kernel update, check that `nvidia-smi` still works after the reboot. If it doesn't: `sudo akmods --force && sudo dracut -f`.
