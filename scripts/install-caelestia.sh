#!/usr/bin/env bash
# Build & install Caelestia shell on Fedora 45 (Hyprland).
# All Fedora-packaged deps are already installed; this builds the 4 pieces
# that are not packaged: libcava, m3shapes, caelestia-shell, caelestia-cli.
# Run as your normal user:  bash ~/.local/src/install-caelestia.sh
set -euo pipefail
SRC=~/.local/src
cd "$SRC"

echo "==> Extra build deps"
sudo dnf install -y meson fftw-devel iniparser-devel pulseaudio-libs-devel \
  alsa-lib-devel ncurses-devel autoconf-archive

echo "==> 1/4 libcava (cava as a shared library, same source Arch uses)"
curl -fL -o libcava-1.0.0.tar.gz https://github.com/LukashonakV/cava/archive/1.0.0.tar.gz
echo "437df0a29e52e555357a06238f4c5cbe6d51b5dd4225700cb7adbb19d8bb9474  libcava-1.0.0.tar.gz" | sha256sum -c
rm -rf cava-1.0.0 && tar xzf libcava-1.0.0.tar.gz
(cd cava-1.0.0 && meson setup -Dcava_font=false --prefix=/usr --libdir=lib64 build \
  && meson compile -C build && sudo meson install -C build)
sudo ldconfig

echo "==> 2/4 m3shapes (Material 3 shapes QML module)"
(cd m3shapes && git pull -q && cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr \
  && cmake --build build && sudo cmake --install build)

echo "==> 3/4 caelestia-shell"
# Local patches (hotspot/router + theme quick toggles, bar icon and popout) from the dotfiles repo:
# taken off before pulling, put back after, so updates don't conflict.
PATCHES="${CAELESTIA_PATCHES:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../patches/caelestia-shell}"
(cd caelestia-shell \
  && for p in $(ls -r "$PATCHES"/*.patch 2>/dev/null); do git apply -R --check "$p" 2>/dev/null && git apply -R "$p"; done; \
  git pull -q \
  && for p in "$PATCHES"/*.patch; do [ -f "$p" ] || continue; git apply "$p" || echo "!! $(basename "$p") no longer applies; skipping"; done; \
  cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX=/usr -DINSTALL_LIBDIR=lib/caelestia \
  -DINSTALL_QSCONFDIR=/etc/xdg/quickshell/caelestia -DDISTRIBUTOR=fedora-manual \
  && cmake --build build && sudo cmake --install build)

echo "==> 4/4 caelestia-cli"
pip install --user materialyoucolor
(cd caelestia-cli && git pull -q && rm -rf dist && python3 -m build --wheel --no-isolation \
  && sudo python3 -m installer --overwrite-existing dist/*.whl \
  && sudo install -Dm644 completions/caelestia.fish /usr/share/fish/vendor_completions.d/caelestia.fish)

echo "==> Initial colour scheme"
caelestia scheme set -n caelestia || true

echo
echo "Done. Reboot (to load the NVIDIA driver on kernel 7.3.8), log into Hyprland,"
echo "and Caelestia starts automatically. Manual start: caelestia shell -d"
