#!/usr/bin/env bash
# install-kali.sh - Hyprland + Caelestia on Kali Linux (Debian testing based), hybrid Intel + NVIDIA.
# Written for an ASUS V16 (Intel Core 5 14th gen, RTX 5050 Blackwell, 16 GB) but generic.
#
# Run as root, either on the machine or inside a chroot of it:
#   ./install-kali.sh [--user NAME] [phase ...]
# Phases (default: all, in this order):
#   nvidia packages caelestia fonts system home optimize boot
# Configs come from this repo (home/, system/) plus the kali/ overrides next to this script.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KALI="$REPO/kali"
TUSER="kali"
if [[ ${1:-} == --user ]]; then TUSER="$2"; shift 2; fi
THOME="$(getent passwd "$TUSER" | cut -d: -f6)"
PHASES=("$@"); [[ ${#PHASES[@]} -gt 0 ]] || PHASES=(nvidia packages caelestia fonts system home optimize boot)
export DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 LC_ALL=C.UTF-8
APT=(apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)
log() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
as_user() { runuser -u "$TUSER" -- env HOME="$THOME" "$@"; }
kernels() { ls /lib/modules; }

# ---------------------------------------------------------------- NVIDIA ---
phase_nvidia() {
  log "NVIDIA 620 open driver from NVIDIA's Debian 13 repo (Kali's 550 can't drive Blackwell / RTX 50xx)"
  if ! dpkg -s cuda-keyring >/dev/null 2>&1; then
    local K; K="$(mktemp -d)"
    curl -fsSL -o "$K/cuda-keyring.deb" https://developer.download.nvidia.com/compute/cuda/repos/debian13/x86_64/cuda-keyring_1.1-1_all.deb
    dpkg -i "$K/cuda-keyring.deb"; rm -rf "$K"
  fi
  # Only take the driver from NVIDIA's repo; everything else stays Kali's.
  # (apt uses the FIRST matching stanza among patterns, so the driver stanza must come first.)
  cat > /etc/apt/preferences.d/nvidia-driver <<'EOF'
Package: *nvidia* libcuda* libnvcuvid* libnvoptix* libxnvctrl*
Pin: origin developer.download.nvidia.com
Pin-Priority: 600

Package: *
Pin: origin developer.download.nvidia.com
Pin-Priority: 100
EOF
  apt-get update -qq
  # Headers for every installed kernel the repo still has (rolling repos drop old ones)
  local hdrs=(); for k in $(kernels); do
    apt-cache show "linux-headers-$k" >/dev/null 2>&1 && hdrs+=("linux-headers-$k") || echo "  (no headers for $k in the repo; NVIDIA won't load on that kernel, Intel still works)"
  done
  "${APT[@]}" install "${hdrs[@]}" dkms
  "${APT[@]}" install nvidia-open   # (nvidia-settings is an X11 tool; not needed on Wayland)
  apt-mark manual nvidia-open >/dev/null
  # The chroot's running kernel isn't Kali's: build the module for every installed kernel
  local ver; ver="$(dkms status | sed -n 's/^nvidia\/\([0-9.]*\).*/\1/p' | head -1)"
  for k in $(kernels); do
    [[ -d /usr/src/linux-headers-$k || -e /lib/modules/$k/build ]] || continue
    dkms install "nvidia/$ver" -k "$k" || echo "!! dkms failed for $k"
  done
  dkms status

  log "NVIDIA power management + Wayland"
  cat > /etc/modprobe.d/nvidia-power.conf <<'EOF'
# RTX powers off when idle (fine-grained runtime D3); keep VRAM across suspend, handled by the
# driver's kernel suspend notifiers (replaces the old nvidia-suspend/resume services); KMS for Wayland
options nvidia NVreg_DynamicPowerManagement=0x02 NVreg_PreserveVideoMemoryAllocations=1 NVreg_UseKernelSuspendNotifiers=1 NVreg_TemporaryFilePath=/var/tmp
options nvidia_drm modeset=1 fbdev=1
EOF
  printf 'blacklist nouveau\noptions nouveau modeset=0\n' > /etc/modprobe.d/blacklist-nouveau.conf
  for s in nvidia-suspend nvidia-resume nvidia-hibernate nvidia-powerd; do   # (older drivers; newer use suspend notifiers)
    systemctl enable "$s.service" 2>/dev/null || true
  done
}

# -------------------------------------------------------------- packages ---
phase_packages() {
  log "Desktop, shell tools and Caelestia build dependencies"
  "${APT[@]}" install \
    hyprland hyprpolkitagent hyprland-qtutils hyprland-guiutils hyprpicker \
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk quickshell \
    kitty fuzzel pavucontrol qt6ct gnome-keyring grim slurp swappy wl-clipboard cliphist \
    gammastep geoclue-2-demo trash-cli ddcutil brightnessctl playerctl lm-sensors libnotify-bin \
    papirus-icon-theme gnome-backgrounds imagemagick libjxl-tools qrencode hostapd dnsmasq-base iw \
    python3-gi gir1.2-gtk-4.0 gir1.2-adw-1 \
    fish starship eza zoxide fzf bat ripgrep fd-find btop duf ncdu tealdeer lazygit fastfetch \
    power-profiles-daemon thermald systemd-zram-generator \
    git curl cmake ninja-build meson g++ pkg-config \
    qt6-base-dev qt6-base-private-dev qt6-declarative-dev qt6-declarative-private-dev qt6-shadertools-dev \
    qt6-multimedia-dev qt6-svg-dev qt6-wayland-dev qt6-image-formats-plugins \
    qml6-module-qtquick-effects qml6-module-qtquick-shapes qml6-module-qt5compat-graphicaleffects \
    qml6-module-qtmultimedia qml6-module-qtquick-controls qml6-module-qtquick-layouts \
    qml6-module-qtquick-window qml6-module-qtquick-dialogs qml6-module-qtqml-workerscript \
    qml6-module-qtquick-templates qml6-module-qt-labs-folderlistmodel qml6-module-qtquick-particles \
    qml6-module-qtwayland-compositor \
    libqalculate-dev libpipewire-0.3-dev libaubio-dev libsensors-dev \
    libfftw3-dev libiniparser-dev libpulse-dev libasound2-dev libncurses-dev autoconf-archive \
    python3-build python3-installer python3-hatchling python3-hatch-vcs python3-pil python3-pip
  # tuned (if present) would fight power-profiles-daemon over the profile
  systemctl disable tuned.service 2>/dev/null || true
}

# ------------------------------------------------------------- caelestia ---
phase_caelestia() {
  log "Build libcava, m3shapes, caelestia-shell (+ dotfiles patch), caelestia-cli"
  local SRC="$THOME/.local/src"
  as_user mkdir -p "$SRC"
  cd "$SRC"
  if [[ ! -f /usr/lib/x86_64-linux-gnu/pkgconfig/libcava.pc && ! -f /usr/lib/pkgconfig/libcava.pc ]]; then
    as_user curl -fL -o libcava-1.0.0.tar.gz https://github.com/LukashonakV/cava/archive/1.0.0.tar.gz
    echo "437df0a29e52e555357a06238f4c5cbe6d51b5dd4225700cb7adbb19d8bb9474  libcava-1.0.0.tar.gz" | sha256sum -c
    rm -rf cava-1.0.0 && as_user tar xzf libcava-1.0.0.tar.gz
    (cd cava-1.0.0 && as_user meson setup -Dcava_font=false --prefix=/usr build && as_user meson compile -C build && meson install -C build)
    ldconfig
  fi
  # Same commits as the Fedora build, so patches/caelestia-shell applies cleanly
  local -A URL=([m3shapes]=https://github.com/soramanew/m3shapes.git
                [caelestia-shell]=https://github.com/caelestia-dots/shell.git
                [caelestia-cli]=https://github.com/caelestia-dots/cli.git)
  local -A REV=([m3shapes]=${M3SHAPES_REV:-8a6fe8961749887d677700b6508e0c9249968b7e}
                [caelestia-shell]=${SHELL_REV:-795e435086ecc938d3d2cdaede42a0dcaf081170}
                [caelestia-cli]=${CLI_REV:-9746c6e75d5f2ef3319edffb79b4b54e39375478})
  for r in m3shapes caelestia-shell caelestia-cli; do
    [[ -d $r ]] || as_user git clone -q "${URL[$r]}" "$r"
    as_user git -C "$r" checkout -q -f "${REV[$r]}" 2>/dev/null || echo "!! $r: commit ${REV[$r]} not found, using default branch"
  done
  (cd m3shapes && as_user cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr \
    && as_user cmake --build build && cmake --install build)
  (cd caelestia-shell \
    && for p in "$REPO"/patches/caelestia-shell/*.patch; do as_user git apply - < "$p" || echo "!! $(basename "$p") doesn't apply"; done \
    && as_user cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr \
       -DINSTALL_LIBDIR=lib/caelestia -DINSTALL_QSCONFDIR=/etc/xdg/quickshell/caelestia -DDISTRIBUTOR=kali-manual \
    && as_user cmake --build build && cmake --install build)
  as_user python3 -m pip install --user --break-system-packages -q materialyoucolor
  (cd caelestia-cli && as_user rm -rf dist && as_user python3 -m build --wheel --no-isolation \
    && python3 -m installer --overwrite-existing dist/*.whl \
    && install -Dm644 completions/caelestia.fish /usr/share/fish/vendor_completions.d/caelestia.fish)

  log "adw-gtk3 theme (not packaged in Kali)"
  if [[ ! -d /usr/share/themes/adw-gtk3-dark ]]; then
    local T; T="$(mktemp -d)"
    local url; url="$(curl -fsSL https://api.github.com/repos/lassekongo83/adw-gtk3/releases/latest | python3 -c 'import json,sys;print([a["browser_download_url"] for a in json.load(sys.stdin)["assets"] if a["name"].endswith(".tar.xz")][0])')"
    curl -fsSL -o "$T/adw.tar.xz" "$url" && tar -xJf "$T/adw.tar.xz" -C /usr/share/themes && rm -rf "$T"
  fi
}

# ----------------------------------------------------------------- fonts ---
phase_fonts() {
  log "Fonts: Material Symbols, Rubik, Caskaydia Cove NF, JetBrains Mono NF"
  local F="$THOME/.local/share/fonts/caelestia" T
  as_user mkdir -p "$F"
  as_user curl -fsSL -o "$F/MaterialSymbolsRounded.ttf"  "https://github.com/google/material-design-icons/raw/master/variablefont/MaterialSymbolsRounded%5BFILL,GRAD,opsz,wght%5D.ttf"
  as_user curl -fsSL -o "$F/MaterialSymbolsOutlined.ttf" "https://github.com/google/material-design-icons/raw/master/variablefont/MaterialSymbolsOutlined%5BFILL,GRAD,opsz,wght%5D.ttf"
  as_user curl -fsSL -o "$F/Rubik.ttf"        "https://github.com/google/fonts/raw/main/ofl/rubik/Rubik%5Bwght%5D.ttf"
  as_user curl -fsSL -o "$F/Rubik-Italic.ttf" "https://github.com/google/fonts/raw/main/ofl/rubik/Rubik-Italic%5Bwght%5D.ttf"
  T="$(mktemp -d)"; chown "$TUSER" "$T"
  for n in CascadiaCode JetBrainsMono; do
    as_user curl -fsSL -o "$T/$n.tar.xz" "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$n.tar.xz"
    as_user tar -xJf "$T/$n.tar.xz" -C "$F" --wildcards '*.ttf'
  done
  rm -rf "$T"; as_user fc-cache -f >/dev/null
}

# ---------------------------------------------------------------- system ---
phase_system() {
  log "System configs: repo system/ minus HP/Fedora-only files, plus kali/ overrides"
  local skip='^\./(etc/modprobe\.d/rtw89\.conf|etc/systemd/logind\.conf\.d/10-lid-lock\.conf|usr/lib/systemd/system-sleep/50-hyprland-wake-screen|etc/plasmalogin\.conf\.d/.*|etc/yum\.repos\.d/.*|etc/NetworkManager/conf\.d/20-wifi-powersave-off\.conf|usr/local/libexec/sharing-firewall|etc/systemd/system/sharing-firewall\.service|etc/udev/rules\.d/99-hp-fan-control\.rules|etc/howdy/.*|usr/local/libexec/face-unlock-helper|usr/share/polkit-1/actions/io\.github\.mithun50\.faceunlock\.policy)$'
  for base in "$REPO/system" "$KALI/system"; do
    [[ -d $base ]] || continue
    ( cd "$base" && find . -type f | grep -Ev "$skip" ) | while read -r f; do
      install -Dm"$([[ -x "$base/$f" ]] && echo 755 || echo 644)" "$base/$f" "/${f#./}"
    done
  done
  # Debian/Kali admin group is "sudo", not "wheel"
  sed -i 's/isInGroup("wheel")/isInGroup("sudo")/' /etc/polkit-1/rules.d/50-hotspot.rules
  if [[ ! -f /etc/hotspot/hotspot.conf ]]; then
    install -d -m 0770 -o root -g sudo /etc/hotspot
    printf 'SSID=%s-hotspot\nPASS=%s\nCOUNTRY=IN\n' "$(hostname -s)" "$(set +o pipefail; LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 12)" > /etc/hotspot/hotspot.conf
    chown root:sudo /etc/hotspot/hotspot.conf; chmod 0660 /etc/hotspot/hotspot.conf
  fi
  systemctl enable power-profile-auto.service power-profiles-daemon.service thermald.service 2>/dev/null || true
}

# ------------------------------------------------------------------ home ---
phase_home() {
  log "Home configs -> $THOME (existing files backed up)"
  local BK="$THOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
  for base in "$REPO/home" "$KALI/home"; do
    [[ -d $base ]] || continue
    ( cd "$base" && find . -type f ! -name '.bashrc.flutter-android' ! -name 'flutter-android.fish' ) | while read -r f; do
      src="$base/$f"; dst="$THOME/${f#./}"
      if [[ -e "$dst" && $base == "$REPO/home" ]] && ! cmp -s "$src" "$dst"; then
        mkdir -p "$BK/$(dirname "${f#./}")"; cp -a "$dst" "$BK/${f#./}"
      fi
      install -Dm"$([[ -x "$src" ]] && echo 755 || echo 644)" "$src" "$dst"
    done
  done
  chown -R "$TUSER:$TUSER" "$THOME/.config" "$THOME/.local" "$BK" 2>/dev/null || true
  usermod -s /usr/bin/fish "$TUSER"
  log "Wallpapers"
  as_user "$THOME/.local/bin/wallpapers-import" || true
}

# -------------------------------------------------------------- optimize ---
phase_optimize() {
  log "RAM: zram only (no swap on the USB stick: slow and wears the flash)"
  sed -i -E 's|^([^#].*\s+none\s+swap\s+.*)$|# \1  # disabled: zram is used instead (USB flash)|' /etc/fstab

  log "Services: start only what a laptop desktop needs"
  for s in ModemManager cups cups-browsed avahi-daemon smartmontools rsyslog apt-daily.timer apt-daily-upgrade.timer \
           postgresql haveged openvpn ssh nmbd smbd tuned; do
    systemctl disable "$s" 2>/dev/null || systemctl disable "$s.service" 2>/dev/null || true
  done
  for s in cups avahi-daemon; do systemctl enable "$s.socket" 2>/dev/null || true; done

  log "Journal size cap (less writing to the USB stick)"
  mkdir -p /etc/systemd/journald.conf.d
  printf '[Journal]\nSystemMaxUse=200M\nRuntimeMaxUse=64M\n' > /etc/systemd/journald.conf.d/10-size.conf
  log "noatime on / (fewer writes to flash)"
  sed -i -E 's|^(UUID=[^ ]+\s+/\s+ext4\s+)errors=remount-ro|\1noatime,commit=60,errors=remount-ro|' /etc/fstab
}

# ------------------------------------------------------------------ boot ---
phase_boot() {
  log "Login screen: Hyprland (Caelestia) session"
  if [[ -d /etc/sddm.conf.d || -f /etc/sddm.conf ]]; then
    mkdir -p /var/lib/sddm
    grep -q '^Session=' /var/lib/sddm/state.conf 2>/dev/null \
      && sed -i 's|^Session=.*|Session=/usr/share/wayland-sessions/hyprland-caelestia.desktop|' /var/lib/sddm/state.conf \
      || printf '[Last]\nSession=/usr/share/wayland-sessions/hyprland-caelestia.desktop\nUser=%s\n' "$TUSER" > /var/lib/sddm/state.conf
  fi
  log "initramfs + GRUB for all kernels (incl. the 'Intel graphics only' rescue entry)"
  update-initramfs -u -k all
  update-grub
}

for p in "${PHASES[@]}"; do "phase_$p"; done
log "Done: ${PHASES[*]}"
