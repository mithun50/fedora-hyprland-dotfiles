#!/usr/bin/env bash
# Face unlock manager (Howdy, see scripts/install-face-unlock.sh):
#   sudo scripts/face-unlock-manage.sh [user]
# List / add (smart or classic) / re-scan / rename / delete faces, test, measure match
# quality, settings (/etc/howdy/config.ini + lock screen options), switch user.
set -uo pipefail
[[ $EUID -eq 0 ]] || { echo "run with: sudo $0 ${*:-}"; exit 1; }
[[ -x /opt/howdy/venv/bin/python3 ]] || { echo "face unlock isn't installed: sudo $(dirname "$0")/install-face-unlock.sh"; exit 1; }

H=/opt/howdy/bin/howdy
PY=/opt/howdy/venv/bin/python3
CFG=/etc/howdy/config.ini
SHELLCFG_USER="${SUDO_USER:-}"
U="${1:-${SUDO_USER:-}}"
[[ -n "$U" ]] && id "$U" >/dev/null 2>&1 || { echo "usage: sudo bash $0 <user>"; exit 1; }

fix_perms() {   # face data readable only by root + that user
    local f=/etc/howdy/models/$U.dat
    [[ -f $f ]] || return 0
    chown root:root "$f"; chmod 600 "$f"; setfacl -m "u:$U:r" "$f"
}
get()  { sed -nE "s/^$1 *= *(.*)/\1/p" "$CFG" | head -1; }
setc() { sed -i -E "s|^$1 *=.*|$1 = $2|" "$CFG"; echo "  $1 = $2"; }
pause(){ read -rp "  [Enter] to continue " _; }
TOOL=/opt/howdy/lib/facetool.py   # root-owned copy; refreshed from the repo if it changed
cmp -s "$(dirname "$0")/facetool.py" "$TOOL" || install -m 644 -o root -g root "$(dirname "$0")/facetool.py" "$TOOL"
# One-time fix: unlock used 320px frames but `howdy add` enrolls at 480px -> mismatch
if [[ "$(get max_height)" != 480 ]]; then
    setc max_height 480; echo "  (fixed: unlock now uses the same resolution as enrollment)"
fi
smart_add() {
    read -rp "  Label (e.g. 'me', 'me glasses'): " label; label=${label:-me}
    echo "  ~12s guided scan. Keep only your face in view."
    "$PY" -I "$TOOL" enroll "$U" "$label"; fix_perms
}
measure() { runuser -u "$U" -- "$PY" -I "$TOOL" measure "$U"; }

rename_face() {
    $H -U "$U" list || return
    read -rp "  ID to rename: " id; read -rp "  New label: " label
    "$PY" -I - "/etc/howdy/models/$U.dat" "$id" "$label" <<'EOF'
import json, sys
p, i, label = sys.argv[1], int(sys.argv[2]), sys.argv[3]
m = json.load(open(p))
for e in m:
    if e["id"] == i:
        e["label"] = label[:24]; break
else:
    sys.exit("  no such ID")
json.dump(m, open(p, "w")); print("  renamed")
EOF
    fix_perms
}

rescan_face() {   # "edit" = replace one face with a fresh scan
    $H -U "$U" list || return
    read -rp "  ID to re-scan: " id
    echo "  Look at the camera..."
    local label; label=$("$PY" -I -c "import json,sys;print(next(m['label'] for m in json.load(open('/etc/howdy/models/$U.dat')) if m['id']==int(sys.argv[1])))" "$id") || { echo "  no such ID"; return; }
    "$PY" -I "$TOOL" enroll "$U" "$label" && $H -U "$U" -y remove "$id" && echo "  replaced face $id ('$label') with a smart scan"
    fix_perms
}

test_face() {
    local rc=0
    echo "  Look at the camera (up to $(get timeout)s)..."
    runuser -u "$U" -- "$PY" -I /opt/howdy/lib/howdy/compare.py "$U" >/dev/null 2>&1 || rc=$?
    case $rc in 0) echo "  MATCH";; 10) echo "  no faces saved";; 11) echo "  no match (timed out)";;
                13) echo "  too dark";; *) echo "  failed (code $rc)";; esac
}

settings() {
    while :; do
        local lock; lock="$(getent passwd "$SHELLCFG_USER" | cut -d: -f6)/.config/caelestia/shell.json"
        cat <<EOF

  --- Settings ---
  1) Scan duration (seconds)      : $(get timeout)
  2) Strictness (lower = stricter): $(get certainty)   [default 3.5, range ~2.5-5]
  3) Camera device                : $(get device_path)
  4) Darkness cut-off (0-100)     : $(get dark_threshold)
  5) Face unlock on/off (global)  : $( [[ $(get disabled) == true ]] && echo OFF || echo ON )
  6) Lock screen options (auto-scan on wake, max tries) -> edit shell.json
  7) Open full Howdy config in editor
  0) Back
EOF
        read -rp "  > " c
        case $c in
            1) read -rp "  seconds (1-10): " v; [[ $v =~ ^[0-9]+$ ]] && setc timeout "$v" ;;
            2) read -rp "  value: " v; [[ $v =~ ^[0-9]+(\.[0-9]+)?$ ]] && setc certainty "$v" ;;
            3) ls /dev/video* 2>/dev/null; read -rp "  device: " v; [[ -c $v ]] && setc device_path "$v" ;;
            4) read -rp "  value: " v; [[ $v =~ ^[0-9]+$ ]] && setc dark_threshold "$v" ;;
            5) [[ $(get disabled) == true ]] && setc disabled false || setc disabled true ;;
            6) [[ -f $lock ]] && runuser -u "$SHELLCFG_USER" -- "${EDITOR:-nano}" "$lock" ;;
            7) "${EDITOR:-nano}" "$CFG" ;;
            0) return ;;
        esac
    done
}

while :; do
    cat <<EOF

=== Face unlock: user '$U' ===
  1) List saved faces
  2) Add a new face  [SMART]   (guided 12s scan, many angles - recommended)
  2b) Add a new face  [classic] (single frame, howdy add)
  3) Re-scan (edit) a face     (replace one with a fresh scan)
  4) Rename a face
  5) Delete a face
  6) Delete ALL faces for $U
  7) Test recognition now
  7b) Measure match quality     (numbers + advice)
  8) Settings
  9) Switch user               (multi-user)
  0) Quit
EOF
    read -rp "> " c
    case $c in
        1) $H -U "$U" list; pause ;;
        2) smart_add; pause ;;
        2b) read -rp "  Look at the camera, then press Enter" _; $H -U "$U" add; fix_perms; pause ;;
        3) rescan_face; pause ;;
        4) rename_face; pause ;;
        5) $H -U "$U" list && { read -rp "  ID to delete: " id; $H -U "$U" -y remove "$id"; }; pause ;;
        6) read -rp "  Type YES to delete all faces for $U: " a; [[ $a == YES ]] && $H -U "$U" -y clear; pause ;;
        7) test_face; pause ;;
        7b) measure; pause ;;
        8) settings ;;
        9) read -rp "  username: " n; id "$n" >/dev/null 2>&1 && U=$n || echo "  no such user" ;;
        0) exit 0 ;;
    esac
done
