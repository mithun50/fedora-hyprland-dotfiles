#!/usr/bin/env bash
# Copy the live configs from this machine back into the repo.
# Run after changing anything, then review `git diff` and commit.
#   ./scripts/sync-from-system.sh && git diff --stat
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
H="$REPO/home"; S="$REPO/system"

# --- home -------------------------------------------------------------
mkdir -p "$H/.config/hypr" "$H/.config/caelestia" "$H/.config/fish/conf.d" \
         "$H/.config/fish/functions" "$H/.config/autostart" "$H/.local/bin" \
         "$H/.config/pipewire/pipewire.conf.d" "$H/.local/share/applications"
rsync -a --delete --exclude 'scheme/current.lua' "$HOME/.config/hypr/" "$H/.config/hypr/"
cp "$HOME/.config/hypr/scheme/current.lua" "$H/.config/hypr/scheme/current.lua" 2>/dev/null || true
for f in hypr-user.lua hypr-vars.lua shell.json user-config.fish; do
  cp "$HOME/.config/caelestia/$f" "$H/.config/caelestia/$f"
done
cp "$HOME/.config/fish/config.fish" "$H/.config/fish/"
mkdir -p "$H/.config/kitty" && cp "$HOME/.config/kitty/kitty.conf" "$H/.config/kitty/"
cp "$HOME/.config/fish/conf.d/flutter-android.fish" "$H/.config/fish/conf.d/"
cp "$HOME/.config/fish/functions/"*.fish "$H/.config/fish/functions/"
# only the "Hidden=true" autostart blockers
for f in "$HOME/.config/autostart/"*.desktop; do
  grep -qx 'Hidden=true' "$f" && install -m644 "$f" "$H/.config/autostart/"
done
for b in nvidia-run hotspot router-panel look-panel theme theme-sync wallpapers-import fanctl minimize display-mode; do cp "$HOME/.local/bin/$b" "$H/.local/bin/"; done
mkdir -p "$H/.config/systemd/user"
cp "$HOME/.config/systemd/user/wallpaper-rotate."{service,timer} "$H/.config/systemd/user/"
cp "$HOME/.config/caelestia/cli.json" "$H/.config/caelestia/"
cp "$HOME/.config/pipewire/pipewire.conf.d/50-bt-combined.conf" "$H/.config/pipewire/pipewire.conf.d/"
cp "$HOME/.local/share/applications/"{hotspot,router,appearance}.desktop "$H/.local/share/applications/"
sed -n '/# --- Flutter \/ Android ---/,$p' "$HOME/.bashrc" | grep -v '.cargo/env' > "$H/.bashrc.flutter-android"

# --- system (readable without sudo, except where noted) ----------------
sys_files=(
  /etc/systemd/zram-generator.conf
  /etc/sysctl.d/99-zram-perf.conf
  /etc/systemd/logind.conf.d/10-lid-lock.conf
  /etc/firefox/policies/policies.json
  /etc/tmpfiles.d/mglru-min-ttl.conf
  /etc/udev/rules.d/99-power-profile-auto.rules
  /etc/systemd/system/power-profile-auto.service
  /usr/local/bin/power-profile-auto
  /usr/lib/systemd/system-sleep/50-hyprland-wake-screen
  /etc/yum.repos.d/vscode.repo
  /usr/local/libexec/hotspot-ap
  /etc/systemd/system/hotspot.service
  /etc/polkit-1/rules.d/50-hotspot.rules
  /etc/NetworkManager/conf.d/50-hotspot-ap0.conf
  /usr/local/libexec/sharing-firewall
  /etc/modprobe.d/rtw89.conf
  /etc/udev/rules.d/99-hp-fan-control.rules
  /etc/NetworkManager/conf.d/20-wifi-powersave-off.conf
  /etc/NetworkManager/dispatcher.d/50-hotspot-follow
  /etc/systemd/system/sharing-firewall.service
)
# never synced: /etc/hotspot/hotspot.conf (holds the hotspot password)
for f in "${sys_files[@]}"; do
  mkdir -p "$S$(dirname "$f")"
  if [[ -r "$f" ]]; then cp "$f" "$S$f"
  elif sudo -n true 2>/dev/null; then sudo cat "$f" > "$S$f"
  else echo "skip (root-only, run 'sudo -v' first to include): $f" >&2; fi
done
# autologin: keep the username templated
mkdir -p "$S/etc/plasmalogin.conf.d"
AL=/etc/plasmalogin.conf.d/10-autologin.conf
{ if [[ -r "$AL" ]]; then cat "$AL"; else sudo cat "$AL"; fi; } | sed 's/^User=.*/User=@USER@/' \
  > "$S/etc/plasmalogin.conf.d/10-autologin.conf"
chmod +x "$S/usr/local/bin/power-profile-auto" "$S/usr/lib/systemd/system-sleep/50-hyprland-wake-screen" \
  "$S/usr/local/libexec/hotspot-ap" "$S/usr/local/libexec/sharing-firewall" \
  "$S/etc/NetworkManager/dispatcher.d/50-hotspot-follow"

# --- safety: refuse to leave secrets in the repo -----------------------
if grep -rnE 'gho_|ghp_|github_pat_|-----BEGIN [A-Z ]*PRIVATE KEY|^psk=|^PASS=' "$REPO/home" "$REPO/system"; then
  echo "!! Possible secret found above — remove it before committing." >&2; exit 1
fi
echo "Synced. Review with: git -C \"$REPO\" diff --stat"
