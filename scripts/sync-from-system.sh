#!/usr/bin/env bash
# Copy the live configs from this machine back into the repo.
# Run after changing anything, then review `git diff` and commit.
#   ./scripts/sync-from-system.sh && git diff --stat
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
H="$REPO/home"; S="$REPO/system"
# shellcheck source=machine.sh
source "$REPO/scripts/machine.sh"
MACHINE="$(detect_machine)"; MDIR="$REPO/machines/$MACHINE"
echo "Machine: $MACHINE"
# Repo paths this machine doesn't use (machines/<name>/skip)
skipped() { [[ -f "$MDIR/skip" ]] && grep -v '^\s*#' "$MDIR/skip" | grep -xF "$1" >/dev/null; }

# On a machine with its own profile, the shared files it skips or overrides keep the HP versions.
# Snapshot them exactly as they are now (uncommitted edits included) and put them back at the end.
SNAP=""
if [[ -d "$MDIR" ]]; then
  SNAP="$(mktemp -d)"
  { grep -v -e '^\s*#' -e '^\s*$' "$MDIR/skip" 2>/dev/null || true
    for t in home system; do
      [[ -d "$MDIR/$t" ]] && (cd "$MDIR/$t" && find . -type f | sed "s|^\./|$t/|")
    done
  } | sort -u > "$SNAP/.list"
  while read -r f; do
    [[ -e "$REPO/$f" ]] && install -D -m "$(stat -c %a "$REPO/$f")" "$REPO/$f" "$SNAP/$f"
  done < "$SNAP/.list"
fi
# Put the shared (HP) versions back exactly as they were. Also runs if the sync stops early.
restore_snapshot() {
  [[ -n $SNAP && -f "$SNAP/.list" ]] || return 0
  local f
  while read -r f; do
    if [[ -e "$SNAP/$f" ]]; then install -D -m "$(stat -c %a "$SNAP/$f")" "$SNAP/$f" "$REPO/$f"
    else rm -f "$REPO/$f"; fi
  done < "$SNAP/.list"
}
[[ -n $SNAP ]] && trap 'restore_snapshot; rm -rf "$SNAP"' EXIT

# --- home -------------------------------------------------------------
mkdir -p "$H/.config/hypr" "$H/.config/caelestia" "$H/.config/fish/conf.d" \
         "$H/.config/fish/functions" "$H/.config/autostart" "$H/.local/bin" \
         "$H/.config/pipewire/pipewire.conf.d" "$H/.local/share/applications"
rsync -a --delete --exclude 'scheme/current.lua' "$HOME/.config/hypr/" "$H/.config/hypr/"
cp "$HOME/.config/hypr/scheme/current.lua" "$H/.config/hypr/scheme/current.lua" 2>/dev/null || true
for f in hypr-user.lua hypr-machine.lua hypr-vars.lua shell.json user-config.fish; do
  if [[ -f "$HOME/.config/caelestia/$f" ]]; then cp "$HOME/.config/caelestia/$f" "$H/.config/caelestia/$f"; fi
done
cp "$HOME/.config/fish/config.fish" "$H/.config/fish/"
mkdir -p "$H/.config/kitty" && cp "$HOME/.config/kitty/kitty.conf" "$H/.config/kitty/"
cp "$HOME/.config/fish/conf.d/flutter-android.fish" "$H/.config/fish/conf.d/"
cp "$HOME/.config/fish/functions/"*.fish "$H/.config/fish/functions/"
# only the "Hidden=true" autostart blockers
for f in "$HOME/.config/autostart/"*.desktop; do
  grep -qx 'Hidden=true' "$f" && install -m644 "$f" "$H/.config/autostart/"
done
for b in nvidia-run hotspot router-panel look-panel theme theme-sync wallpapers-import fanctl minimize display-mode face-panel task-panel; do cp "$HOME/.local/bin/$b" "$H/.local/bin/"; done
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
  /usr/local/libexec/face-unlock-helper
  /usr/share/polkit-1/actions/io.github.mithun50.faceunlock.policy
)
# never synced: /etc/hotspot/hotspot.conf (holds the hotspot password)
for f in "${sys_files[@]}"; do
  if skipped "system$f"; then continue; fi
  mkdir -p "$S$(dirname "$f")"
  if [[ -r "$f" ]]; then cp "$f" "$S$f"
  elif sudo -n true 2>/dev/null; then sudo cat "$f" > "$S$f"
  else echo "skip (root-only, run 'sudo -v' first to include): $f" >&2; fi
done
# autologin: keep the username templated
AL=/etc/plasmalogin.conf.d/10-autologin.conf
if ! skipped "system$AL"; then
  mkdir -p "$S/etc/plasmalogin.conf.d"
  { if [[ -r "$AL" ]]; then cat "$AL"; else sudo cat "$AL"; fi; } | sed 's/^User=.*/User=@USER@/' \
    > "$S/etc/plasmalogin.conf.d/10-autologin.conf"
fi
chmod +x "$S/usr/local/bin/power-profile-auto" "$S/usr/lib/systemd/system-sleep/50-hyprland-wake-screen" \
  "$S/usr/local/libexec/hotspot-ap" "$S/usr/local/libexec/sharing-firewall" \
  "$S/usr/local/libexec/face-unlock-helper" \
  "$S/etc/NetworkManager/dispatcher.d/50-hotspot-follow"

# --- machine profile (not hp): its own files go to machines/<name>/ ------
# The shared home/ and system/ keep the HP versions: files this machine overrides or
# skips are put back from the snapshot, and the live copies of its own files go to machines/<name>/.
if [[ -n $SNAP ]]; then
  restore_snapshot
  for t in home system; do
    [[ -d "$MDIR/$t" ]] || continue
    while read -r f; do
      f="${f#./}"; [[ $t == home ]] && live="$HOME/$f" || live="/$f"
      if [[ -r "$live" ]]; then cp "$live" "$MDIR/$t/$f"
      elif sudo -n true 2>/dev/null; then sudo cat "$live" > "$MDIR/$t/$f"
      else echo "skip (not readable): $live" >&2; fi
    done < <(cd "$MDIR/$t" && find . -type f)
  done
fi

# --- safety: refuse to leave secrets in the repo -----------------------
if grep -rnE 'gho_|ghp_|github_pat_|-----BEGIN [A-Z ]*PRIVATE KEY|^psk=|^PASS=' "$REPO/home" "$REPO/system" "$REPO/machines"; then
  echo "!! Possible secret found above — remove it before committing." >&2; exit 1
fi
echo "Synced. Review with: git -C \"$REPO\" diff --stat"
