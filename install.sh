#!/usr/bin/env bash
# Fedora + Hyprland + Caelestia — end-to-end setup
# Target: Fedora 45 on an NVIDIA RTX laptop. The machine is detected (scripts/machine.sh):
#   hp          HP, Intel iGPU + RTX 4050 (hybrid), LUKS + btrfs   -> home/ + system/ as they are
#   lenovo-loq  Lenovo LOQ 15ARP9, Ryzen (no iGPU) + RTX 3050      -> plus machines/lenovo-loq/
# Force one with MACHINE=<name> ./install.sh
#
# Usage:
#   ./install.sh            # everything, in order
#   ./install.sh <step>...  # run only some steps, e.g. ./install.sh system home
#
# Steps: repos packages nvidia fonts caelestia system home dev apps wallpapers git
# Optional (not in the default run): face   (face unlock for the lock screen, see docs/USAGE.md)
#
# Safe to re-run: every step is idempotent. Run as your normal user (it uses sudo).
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FEDORA="$(rpm -E %fedora)"

# Machine profile: machines/<name>/{machine.conf,skip,home/,system/}. "hp" uses the defaults.
source "$REPO/scripts/machine.sh"
MACHINE="$(detect_machine)"
MDIR="$REPO/machines/$MACHINE"
INTEL_GPU=1; AUTOLOGIN=1; USER_SERVICES=""; DESCRIPTION="HP, Intel iGPU + NVIDIA RTX 4050"
# shellcheck source=/dev/null
[[ -f "$MDIR/machine.conf" ]] && source "$MDIR/machine.conf"
ALL_STEPS=(repos packages nvidia fonts caelestia system home dev apps wallpapers git)
OPTIONAL_STEPS=(face)   # only when named: ./install.sh face

log()  { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!! %s\033[0m\n' "$*"; }

[[ $EUID -ne 0 ]] || { echo "Run as your normal user, not root."; exit 1; }
grep -q '^ID=fedora' /etc/os-release || { echo "This script targets Fedora."; exit 1; }
sudo -v
printf '\033[1;36m==> Machine: %s (%s)\033[0m\n' "$MACHINE" "$DESCRIPTION"

# Paths (relative to the repo) that this machine doesn't install
skipped() { [[ -f "$MDIR/skip" ]] && grep -v '^\s*#' "$MDIR/skip" | grep -xF "$1" >/dev/null; }
# Files of one tree (home or system): the shared ones minus skipped, then the machine's own on top.
# Prints "<source path><TAB><relative path>".
tree_files() {
  local t="$1" f
  ( cd "$REPO/$t" && find . -type f ) | while read -r f; do
    f="${f#./}"; skipped "$t/$f" || [[ -f "$MDIR/$t/$f" ]] || printf '%s\t%s\n' "$REPO/$t/$f" "$f"
  done
  [[ -d "$MDIR/$t" ]] && ( cd "$MDIR/$t" && find . -type f ) | while read -r f; do
    f="${f#./}"; printf '%s\t%s\n' "$MDIR/$t/$f" "$f"
  done
  return 0
}

# ---------------------------------------------------------------------------
step_repos() {
  log "dnf: parallel downloads"
  grep -q '^max_parallel_downloads' /etc/dnf/dnf.conf || echo 'max_parallel_downloads=10' | sudo tee -a /etc/dnf/dnf.conf >/dev/null

  log "Repos: RPM Fusion, COPRs, VS Code, Docker"
  sudo dnf install -y \
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA}.noarch.rpm" \
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA}.noarch.rpm" || true
  sudo dnf copr enable -y errornointernet/quickshell   # quickshell-git (Caelestia needs the git build)
  sudo dnf copr enable -y lionheartp/Hyprland          # hyprland, hyprpolkitagent, hyprmod, guiutils
  sudo dnf copr enable -y atim/starship                # starship prompt
  sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
  sudo install -Dm644 "$REPO/system/etc/yum.repos.d/vscode.repo" /etc/yum.repos.d/vscode.repo
  sudo dnf config-manager addrepo --overwrite --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo

  log "Full system upgrade (a half-applied upgrade breaks dracut/zstd)"
  sudo dnf upgrade -y --refresh
}

# ---------------------------------------------------------------------------
PKGS_DESKTOP=(
  hyprland hyprland-guiutils hyprpolkitagent hyprpicker hyprmod
  xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
  kitty foot fuzzel dolphin firefox pavucontrol qt6ct plasma-integration gnome-keyring
  grim slurp swappy wl-clipboard cliphist gpu-screen-recorder gammastep trash-cli
  ddcutil brightnessctl lm_sensors NetworkManager libnotify glib2
  plasma-workspace-wallpapers discord flatpak
)
PKGS_CAELESTIA_BUILD=(
  quickshell-git cmake ninja-build meson gcc-c++ git
  qt6-qtbase-devel qt6-qtbase-private-devel qt6-qtdeclarative-devel qt6-qtshadertools-devel
  qt6-qtmultimedia-devel qt6-qtimageformats qt6-qtmultimedia qt6-qtsvg
  libqalculate-devel pipewire-devel aubio-devel lm_sensors-devel cava
  fftw-devel iniparser-devel pulseaudio-libs-devel alsa-lib-devel ncurses-devel autoconf-archive
  python3-build python3-installer python3-hatchling python3-hatch-vcs python3-pillow python3-pip
)
PKGS_SYSTEM=(
  hostapd dnsmasq qrencode iw python3-gobject gtk4 libadwaita socat upower
  papirus-icon-theme adw-gtk3-theme ImageMagick gnome-backgrounds
  f40-backgrounds-base f41-backgrounds-base f42-backgrounds-base f43-backgrounds-base f44-backgrounds-base f45-backgrounds-base
  tuned tuned-ppd thermald
  ffmpeg libva-nvidia-driver libva-utils vulkan-tools mesa-demos
)
[[ $INTEL_GPU == 1 ]] && PKGS_SYSTEM+=(intel-media-driver)
PKGS_SHELL=(
  fish starship eza zoxide direnv fzf lazygit bat ripgrep fd-find tldr duf ncdu btop fastfetch
)
PKGS_DEV=(
  code java-25-openjdk-devel clang cmake ninja-build pkgconf-pkg-config gtk3-devel xz-devel
  libstdc++-devel unzip which file curl gh
  docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
)

step_packages() {
  log "Packages"
  # --allowerasing: RPM Fusion ffmpeg replaces Fedora's ffmpeg-free
  sudo dnf install -y --allowerasing \
    "${PKGS_DESKTOP[@]}" "${PKGS_CAELESTIA_BUILD[@]}" "${PKGS_SYSTEM[@]}" "${PKGS_SHELL[@]}" "${PKGS_DEV[@]}"

  log "Flathub + Flatpak apps (WhatsApp via ZapZap)"
  sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  sudo flatpak install -y --noninteractive flathub com.rtosta.zapzap
}

# ---------------------------------------------------------------------------
step_nvidia() {
  log "NVIDIA driver (akmod) for every installed kernel"
  sudo dnf install -y akmod-nvidia xorg-x11-drv-nvidia-cuda xorg-x11-drv-nvidia-power
  sudo akmods --force
  for k in /lib/modules/*; do
    kv="$(basename "$k")"
    [[ -f "/boot/vmlinuz-$kv" ]] && sudo dracut -f --kver "$kv"
  done
  sudo systemctl enable nvidia-suspend.service nvidia-hibernate.service nvidia-resume.service nvidia-powerd.service

  if [[ $INTEL_GPU == 1 ]]; then
    log "Kernel args: disable Intel Panel Self Refresh (black screen after resume)"
    sudo grubby --update-kernel=ALL --args="i915.enable_psr=0"
  fi
}

# ---------------------------------------------------------------------------
step_fonts() {
  log "Fonts: Material Symbols, Rubik, Caskaydia Cove NF, JetBrains Mono NF"
  local F="$HOME/.local/share/fonts/caelestia" T
  T="$(mktemp -d)"; mkdir -p "$F"
  curl -fsSL -o "$F/MaterialSymbolsRounded.ttf"  "https://github.com/google/material-design-icons/raw/master/variablefont/MaterialSymbolsRounded%5BFILL,GRAD,opsz,wght%5D.ttf"
  curl -fsSL -o "$F/MaterialSymbolsOutlined.ttf" "https://github.com/google/material-design-icons/raw/master/variablefont/MaterialSymbolsOutlined%5BFILL,GRAD,opsz,wght%5D.ttf"
  curl -fsSL -o "$F/Rubik.ttf"        "https://github.com/google/fonts/raw/main/ofl/rubik/Rubik%5Bwght%5D.ttf"
  curl -fsSL -o "$F/Rubik-Italic.ttf" "https://github.com/google/fonts/raw/main/ofl/rubik/Rubik-Italic%5Bwght%5D.ttf"
  for n in CascadiaCode JetBrainsMono; do
    curl -fsSL -o "$T/$n.tar.xz" "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$n.tar.xz"
    mkdir -p "$F/$n"; tar -xJf "$T/$n.tar.xz" -C "$F/$n" --wildcards '*.ttf'
  done
  rm -rf "$T"; fc-cache -f >/dev/null
}

# ---------------------------------------------------------------------------
step_caelestia() {
  log "Caelestia shell (libcava, m3shapes, shell, cli) from source"
  local SRC="$HOME/.local/src"; mkdir -p "$SRC"
  [[ -d "$SRC/caelestia-shell" ]] || git clone https://github.com/caelestia-dots/shell.git "$SRC/caelestia-shell"
  [[ -d "$SRC/caelestia-cli"   ]] || git clone https://github.com/caelestia-dots/cli.git   "$SRC/caelestia-cli"
  [[ -d "$SRC/caelestia-dots"  ]] || git clone --depth 1 https://github.com/caelestia-dots/caelestia.git "$SRC/caelestia-dots"
  [[ -d "$SRC/m3shapes"        ]] || git clone https://github.com/soramanew/m3shapes.git  "$SRC/m3shapes"
  bash "$REPO/scripts/install-caelestia.sh"
}

# ---------------------------------------------------------------------------
step_system() {
  log "System config files -> / ($MACHINE)"
  tree_files system | while IFS=$'\t' read -r src f; do
    mode=644; [[ -x "$src" ]] && mode=755
    [[ $f == etc/howdy/* ]] && continue   # face unlock config: installed by step_face, only if missing
    sudo install -Dm"$mode" "$src" "/$f"
  done
  [[ $AUTOLOGIN == 1 ]] && sudo sed -i "s/@USER@/$USER/" /etc/plasmalogin.conf.d/10-autologin.conf
  # Files this machine skips but an earlier install (e.g. as the HP profile) put in place:
  # remove them, but only when they're still the repo's copy (never a file you changed).
  if [[ -f "$MDIR/skip" ]]; then
    grep -v -e '^\s*#' -e '^\s*$' "$MDIR/skip" | grep '^system/' | while read -r f; do
      dst="/${f#system/}"
      [[ -f $dst ]] || continue
      if [[ $f == system/etc/plasmalogin.conf.d/10-autologin.conf ]] \
         || sudo cmp -s "$REPO/$f" "$dst"; then
        warn "Removing $dst (not used on $MACHINE)"; sudo rm -f "$dst"
      fi
    done || true
  fi
  sudo restorecon -R /etc /usr/local/bin /usr/lib/systemd/system-sleep >/dev/null 2>&1 || true

  log "Apply: sysctl, zram, udev, tmpfiles, logind"
  sudo systemctl daemon-reload
  sudo sysctl -q --system
  sudo udevadm control --reload-rules
  sudo systemd-tmpfiles --create /etc/tmpfiles.d/mglru-min-ttl.conf
  sudo systemctl kill -s HUP systemd-logind || true

  log "Router: Wi-Fi hotspot (hostapd on ap0), Bluetooth multi-device tweaks"
  if [[ ! -f /etc/hotspot/hotspot.conf ]]; then
    local P; P="$(set +o pipefail; LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 12)"
    local W; W="$(iw dev | awk '/Interface/ && $2 !~ /^(ap|p2p)/ {print $2; exit}')"
    sudo install -d -m 0770 -o root -g wheel /etc/hotspot
    printf 'SSID=%s-hotspot\nPASS=%s\nCOUNTRY=IN\nWIFI=%s\n' "$(hostname -s)" "$P" "${W:-wlo1}" \
      | sudo tee /etc/hotspot/hotspot.conf >/dev/null
    sudo chown root:wheel /etc/hotspot/hotspot.conf && sudo chmod 0660 /etc/hotspot/hotspot.conf
  fi
  sudo sed -i -e 's/^#FastConnectable = false/FastConnectable = true/' \
              -e 's/^#Experimental = false/Experimental = true/' /etc/bluetooth/main.conf
  sudo nmcli general reload 2>/dev/null || true

  log "Services: enable performance/power, disable unneeded"
  sudo systemctl enable --now tuned tuned-ppd thermald fstrim.timer
  sudo systemctl enable power-profile-auto.service
  sudo systemctl enable --now sharing-firewall.service
  sudo systemctl disable NetworkManager-wait-online.service 2>/dev/null || true
  for s in abrtd abrt-journal-core abrt-oops abrt-xorg ModemManager stratisd rsyslog gssproxy; do
    sudo systemctl disable --now "$s.service" 2>/dev/null || true
  done
  # on-demand via socket activation
  for s in cups pcscd avahi-daemon; do
    sudo systemctl disable --now "$s.service" 2>/dev/null || true
    sudo systemctl enable "$s.socket" 2>/dev/null || true
  done
  sudo systemctl disable --now docker.service containerd.service 2>/dev/null || true
  sudo systemctl enable --now docker.socket
  sudo usermod -aG docker "$USER"
}

# ---------------------------------------------------------------------------
step_home() {
  log "Home config files -> ~ ($MACHINE, existing files backed up)"
  local BK="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
  tree_files home | while IFS=$'\t' read -r src f; do
    [[ $f == .bashrc.flutter-android ]] && continue
    dst="$HOME/$f"
    if [[ -e "$dst" ]] && ! cmp -s "$src" "$dst"; then
      mkdir -p "$BK/$(dirname "$f")"; cp -a "$dst" "$BK/$f"
    fi
    install -Dm"$([[ -x "$src" ]] && echo 755 || echo 644)" "$src" "$dst"
  done
  [[ -d "$BK" ]] && warn "Backed up replaced files to $BK"

  grep -q 'Flutter / Android' "$HOME/.bashrc" 2>/dev/null || cat "$REPO/home/.bashrc.flutter-android" >> "$HOME/.bashrc"

  log "Default shell: fish"
  [[ "$(getent passwd "$USER" | cut -d: -f7)" == /usr/bin/fish ]] || sudo usermod -s /usr/bin/fish "$USER"

  systemctl --user mask kunifiedpush-distributor.service 2>/dev/null || true
  if [[ -n $USER_SERVICES ]]; then
    systemctl --user daemon-reload 2>/dev/null || true
    # shellcheck disable=SC2086
    systemctl --user enable $USER_SERVICES 2>/dev/null || true
  fi
  command -v hyprctl >/dev/null && hyprctl reload >/dev/null 2>&1 || true
}

# ---------------------------------------------------------------------------
step_dev() {
  log "Flutter (stable)"
  mkdir -p "$HOME/development"
  [[ -d "$HOME/development/flutter" ]] || git clone --depth 1 -b stable https://github.com/flutter/flutter.git "$HOME/development/flutter"

  log "Android SDK (cmdline-tools, platform-tools, latest platform/build-tools, emulator)"
  export ANDROID_HOME="$HOME/Android/Sdk" JAVA_HOME=/usr/lib/jvm/java-25-openjdk
  if [[ ! -x "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" ]]; then
    local build T
    build="$(curl -fsSL https://dl.google.com/android/repository/repository2-3.xml | grep -oE 'commandlinetools-linux-[0-9]+_latest\.zip' | grep -oE '[0-9]+' | sort -n | tail -1)"
    T="$(mktemp -d)"
    curl -fsSL -o "$T/clt.zip" "https://dl.google.com/android/repository/commandlinetools-linux-${build}_latest.zip"
    unzip -q "$T/clt.zip" -d "$T" && mkdir -p "$ANDROID_HOME/cmdline-tools"
    rm -rf "$ANDROID_HOME/cmdline-tools/latest" && mv "$T/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"; rm -rf "$T"
  fi
  local SM="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" L PLAT BT
  yes | "$SM" --licenses >/dev/null 2>&1 || true
  L="$("$SM" --list 2>/dev/null)"
  PLAT="$(grep -oE '^ *platforms[/;]android-[0-9]+ ' <<<"$L" | grep -oE '[0-9]+' | sort -n | tail -1)"
  BT="$(grep -oE '^ *build-tools[/;][0-9.]+ ' <<<"$L" | sed -E 's/.*[\/;]//' | tr -d ' ' | sort -V | tail -1)"
  "$SM" --install platform-tools "platforms;android-$PLAT" "build-tools;$BT" emulator \
    "system-images;android-$PLAT;google_apis;x86_64" >/dev/null
  echo no | "$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager" create avd -n "Pixel_API$PLAT" \
    -k "system-images;android-$PLAT;google_apis;x86_64" -d pixel_7 2>/dev/null || true

  local FL="$HOME/development/flutter/bin/flutter"
  "$FL" --disable-analytics >/dev/null 2>&1 || true
  "$FL" config --android-sdk "$ANDROID_HOME" --jdk-dir "$JAVA_HOME" >/dev/null
  yes | "$FL" doctor --android-licenses >/dev/null 2>&1 || true

  log "VS Code extensions"
  code --install-extension Dart-Code.flutter --install-extension Dart-Code.dart-code >/dev/null || true

  log "Kiro CLI (official installer, checksum-verified, installs to ~/.local/bin)"
  if ! command -v kiro-cli >/dev/null; then
    local K; K="$(mktemp -d)"
    curl -fsSL https://cli.kiro.dev/install -o "$K/install.sh"
    bash "$K/install.sh" --no-modify-path   # ~/.local/bin is already on PATH (bash + fish)
    rm -rf "$K"
  fi

  log "ngrok (official static binary) -> ~/.local/bin"
  if ! command -v ngrok >/dev/null; then
    local N; N="$(mktemp -d)"
    curl -fsSL -o "$N/ngrok.tgz" https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-amd64.tgz
    tar -xzf "$N/ngrok.tgz" -C "$N" && install -Dm755 "$N/ngrok" "$HOME/.local/bin/ngrok"
    rm -rf "$N"
    echo "  -> run: ngrok config add-authtoken <token from dashboard.ngrok.com>"
  fi
}

# ---------------------------------------------------------------------------
step_apps() {
  log "Discord: no autostart, closing really quits (no tray)"
  local DS="$HOME/.config/discord/settings.json"
  mkdir -p "$(dirname "$DS")"; [[ -f "$DS" ]] || echo '{}' > "$DS"
  python3 -I - "$DS" <<'PY'
import json, sys, pathlib
p = pathlib.Path(sys.argv[1]); d = json.loads(p.read_text() or "{}")
d.update({"OPEN_ON_STARTUP": False, "MINIMIZE_TO_TRAY": False, "START_MINIMIZED": False})
p.write_text(json.dumps(d, indent=2))
PY
  # Discord rewrites its autostart entry on self-update even with OPEN_ON_STARTUP=false
  local DA="$HOME/.config/autostart/discord.desktop"; mkdir -p "$(dirname "$DA")"
  [[ -f "$DA" ]] && chmod u+w "$DA"
  printf '[Desktop Entry]\nType=Application\nName=Discord\nHidden=true\nX-GNOME-Autostart-enabled=false\n' > "$DA"
  chmod 444 "$DA"

  log "WhatsApp (ZapZap): closing really quits, no autostart"
  local ZC="$HOME/.var/app/com.rtosta.zapzap/config/ZapZap/ZapZap.conf"
  mkdir -p "$(dirname "$ZC")"; touch "$ZC"
  python3 -I - "$ZC" <<'PY'
import configparser, sys
path = sys.argv[1]
c = configparser.ConfigParser(interpolation=None); c.optionxform = str
c.read(path)
c.setdefault("system", {})
c["system"].update({"quit_in_close": "true", "start_system": "false", "start_background": "false"})
with open(path, "w") as f: c.write(f, space_around_delimiters=False)
PY
}

# ---------------------------------------------------------------------------
step_wallpapers() {
  log "Wallpapers (KDE + GNOME + Fedora) -> ~/Pictures/Wallpapers/{KDE,GNOME,Fedora}"
  "$REPO/home/.local/bin/wallpapers-import"
  log "Theme: dynamic colours from the wallpaper; theme-sync for Qt/KDE/VS Code"
  systemctl --user daemon-reload
  if command -v caelestia >/dev/null; then
    caelestia scheme set -n dynamic >/dev/null 2>&1 || true
    [[ -f "$HOME/Pictures/Wallpapers/GNOME/amber-dark.jpg" ]] \
      && caelestia wallpaper -f "$HOME/Pictures/Wallpapers/GNOME/amber-dark.jpg" >/dev/null 2>&1 || true
  fi
  "$HOME/.local/bin/theme-sync" 2>/dev/null || true
}

# ---------------------------------------------------------------------------
step_git() {
  log "git identity"
  if [[ -z "$(git config --global user.name || true)" ]]; then
    read -rp "git user.name: " n;  git config --global user.name "$n"
    read -rp "git user.email: " e; git config --global user.email "$e"
  fi
  git config --global init.defaultBranch main
  git config --global pull.rebase false
  git config --global core.editor "code --wait"
}

# ---------------------------------------------------------------------------
step_face() {
  log "Face unlock for the lock screen (Howdy built from source; opt-in)"
  sudo FACE_NO_ENROLL=1 "$REPO/scripts/install-face-unlock.sh" install
  warn "Add your face (needs the camera): open the Face unlock app (face-panel, or the face quick toggle)"
}

# ---------------------------------------------------------------------------
steps=("$@"); [[ ${#steps[@]} -gt 0 ]] || steps=("${ALL_STEPS[@]}")
for s in "${steps[@]}"; do
  declare -F "step_$s" >/dev/null || { echo "Unknown step: $s (valid: ${ALL_STEPS[*]} ${OPTIONAL_STEPS[*]})"; exit 1; }
  "step_$s"
done

log "Done ($MACHINE). Reboot to load the NVIDIA driver, kernel args, autologin and lid settings."
