#!/usr/bin/env bash
# Face unlock for the Caelestia lock screen: Howdy 3 built from source for Fedora 45.
# (The principis/howdy-beta COPR is broken on F45: it wants python(abi) 3.14 + a dlib RPM
#  that doesn't exist. This builds Howdy against a private Python 3.12 with pip wheels.)
#
#   sudo scripts/install-face-unlock.sh               build + install, then enroll you
#   sudo scripts/install-face-unlock.sh add <user>    enroll another user (multi-user)
#   sudo scripts/install-face-unlock.sh test <user>   one live scan, exactly like the lock screen
#   sudo scripts/install-face-unlock.sh uninstall     remove it (asks before deleting faces)
#   sudo scripts/install-face-unlock.sh build <dir>   dry run: build everything into <dir>, install nothing
#   FACE_NO_ENROLL=1 ...install                       install only (install.sh's `face` step)
#
# Layout:  /opt/howdy/{python,venv,bin,lib/howdy,lib/facetool.py,share/dlib-data}
#          /usr/lib64/security/pam_howdy.so, /usr/local/bin/howdy -> /opt/howdy/bin/howdy
#          /etc/howdy/config.ini (from system/etc/howdy, only if missing), /etc/howdy/models/<user>.dat
# Safety:  never edits /etc/pam.d (sha256 guard). Only Caelestia's own lock-screen PAM file
#          (assets/pam.d/howdy) uses pam_howdy, so login, sudo and the login manager stay
#          password-only. Building, downloads and git run as you, not root.
# Idempotent: re-running rebuilds /opt/howdy and keeps /etc/howdy (config + faces).
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOWDY_REPO=https://github.com/boltgolt/howdy
HOWDY_COMMIT=15329d6817cd3cfa954a83807917339a3ff9e8c4   # v3.0.2 + fixes (master, 2026-12-13)
PY_VERSION=3.12
WHEELS=(dlib-bin==20.0.1.post1 numpy==2.5.5 opencv-python-headless==5.1.0.95)
MODELS_URL=https://github.com/davisking/dlib-models/raw/master
MODELS=(
  "55533b28a95800a551ba546ba62fe69625c7e95a7061c338adffead08719da30  dlib_face_recognition_resnet_model_v1.dat"
  "be467b1a76f482693de3b0f6a1ff91d092319be71523d4d4b0628f6a53fcb87a  mmod_human_face_detector.dat"
  "c4b1e9804792707d3a405c2c16a80a20269e6675021f64a41d30fffafbc41888  shape_predictor_5_face_landmarks.dat"
)
BUILD_DEPS=(git meson ninja-build gcc-c++ pkgconf-pkg-config pam-devel inih-devel libevdev-devel
            bzip2 curl uv acl policycoreutils)
VENV_PY=/opt/howdy/venv/bin/python3

log() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
die() { printf '\033[1;31mERROR: %s\033[0m\n' "$*" >&2; exit 1; }
[[ $EUID -eq 0 ]] || die "run with: sudo $0 ${*:-}"
REAL_USER="${SUDO_USER:-}"
as_user() { runuser -u "$REAL_USER" -- env HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)" "$@"; }

model_perms() {   # face data: root-owned 0600 + read ACL for that user only (lock screen runs PAM as the user)
  local u=$1 f=/etc/howdy/models/$1.dat
  [[ -f $f ]] || return 0
  chown root:root "$f"; chmod 600 "$f"; setfacl -m "u:$u:r" "$f"
}

enroll() {
  local u=$1 label
  id "$u" >/dev/null 2>&1 || die "no such user: $u"
  [[ -x $VENV_PY ]] || die "face unlock isn't installed yet: sudo $0"
  log "Enrolling '$u' (smart scan: ~12 s, several angles, saved as one face)"
  read -rp "  Label (e.g. 'me', 'glasses') [me]: " label
  "$VENV_PY" -I /opt/howdy/lib/facetool.py enroll "$u" "${label:-me}"
  model_perms "$u"
}

live_test() {   # runs exactly what pam_howdy runs, as that user
  local u=$1 rc=0
  log "Live test for '$u': look at the camera (up to 3 s)"
  runuser -u "$u" -- "$VENV_PY" -I /opt/howdy/lib/howdy/compare.py "$u" >/dev/null 2>&1 || rc=$?
  case $rc in
    0)  echo "  MATCH - face unlock works for $u." ;;
    10) echo "  No face saved for $u. Run: sudo $0 add $u" ;;
    11) echo "  No match (timed out). Better light, or measure it: sudo scripts/face-unlock-manage.sh -> 7b" ;;
    13) echo "  Too dark for the camera." ;;
    *)  echo "  Failed (code $rc)." ;;
  esac
}

pam_sum() { find /etc/pam.d -type f -exec sha256sum {} + | sort | sha256sum; }

# --- build (as the user, in $1) ----------------------------------------------------------
build() {
  local B=$1
  log "Build dependencies"
  rpm -q "${BUILD_DEPS[@]}" >/dev/null 2>&1 || dnf -y -q install "${BUILD_DEPS[@]}" >/dev/null
  install -d -o "$REAL_USER" "$B"

  log "Howdy @ ${HOWDY_COMMIT:0:7}"
  as_user git clone -q --filter=blob:none "$HOWDY_REPO" "$B/src"
  as_user git -C "$B/src" -c advice.detachedHead=false checkout -q "$HOWDY_COMMIT"
  # Meson checks python_path exists at configure time, so configure with the system python
  # and point the two generated files at /opt/howdy/venv afterwards.
  as_user meson setup "$B/build" "$B/src/howdy" --prefix=/opt/howdy --libdir=lib \
    -Dpython_path=/usr/bin/python3 -Dconfig_dir=/etc/howdy -Duser_models_dir=/etc/howdy/models \
    -Ddlib_data_dir=/opt/howdy/share/dlib-data -Dpam_dir=/usr/lib64/security >/dev/null
  local f n=0
  for f in "$B/build/src/pam/paths.hh" "$B/build/src/howdy"; do
    [[ -f $f ]] && grep -q /usr/bin/python3 "$f" || die "meson output changed: $f has no python path to patch"
    sed -i "s#/usr/bin/python3#$VENV_PY#g" "$f"; n=$((n + 1))
  done
  as_user ninja -C "$B/build" >/dev/null
  as_user env DESTDIR="$B/stage" meson install -C "$B/build" --quiet >/dev/null
  grep -aq "$VENV_PY" "$B/stage/usr/lib64/security/pam_howdy.so" || die "pam_howdy.so doesn't point at $VENV_PY"

  log "dlib models (sha256-verified)"
  local d="$B/stage/opt/howdy/share/dlib-data" line
  install -d -o "$REAL_USER" "$d"
  for line in "${MODELS[@]}"; do
    as_user curl -fsSL --retry 5 -o "$d/${line##* }.bz2" "$MODELS_URL/${line##* }.bz2"
    as_user bzip2 -df "$d/${line##* }.bz2"
  done
  ( cd "$d" && printf '%s\n' "${MODELS[@]}" | sha256sum -c --quiet ) || die "dlib model checksum mismatch"

  log "Python $PY_VERSION (python-build-standalone via uv)"
  as_user env UV_NO_CACHE=1 uv python install -q --install-dir "$B/py" "$PY_VERSION"
  local py; py="$(find "$B/py" -maxdepth 3 -path '*/bin/python3' | head -1)"
  [[ -x $py ]] || die "uv didn't install Python $PY_VERSION"
  mv "$(dirname "$(dirname "$py")")" "$B/python"
}

# --- install (root) ------------------------------------------------------------------------
install_all() {
  local B=$1 before
  before="$(pam_sum)"

  # Leftover from an attempt with the broken COPR
  dnf -y -q copr remove principis/howdy-beta >/dev/null 2>&1 \
    || rm -f /etc/yum.repos.d/_copr:copr.fedorainfracloud.org:principis:howdy-beta.repo

  log "Installing to /opt/howdy"
  rm -rf /opt/howdy
  install -d -m 755 /opt/howdy
  cp -a "$B/python" /opt/howdy/python
  cp -a "$B/stage/opt/howdy/." /opt/howdy/
  UV_NO_CACHE=1 uv venv -q --python /opt/howdy/python/bin/python3 /opt/howdy/venv
  UV_NO_CACHE=1 uv pip install -q --python "$VENV_PY" --only-binary=:all: "${WHEELS[@]}"
  "$VENV_PY" -I -c "import dlib, cv2, numpy" || die "python runtime check failed"
  install -m 644 "$REPO/scripts/facetool.py" /opt/howdy/lib/facetool.py   # root-owned, never run from ~
  chown -R root:root /opt/howdy; chmod -R go-w /opt/howdy
  install -m 755 "$B/stage/usr/lib64/security/pam_howdy.so" /usr/lib64/security/pam_howdy.so
  ln -sfn /opt/howdy/bin/howdy /usr/local/bin/howdy   # Caelestia's lock screen checks `command -v howdy`
  # Root side of the Face unlock app (face-panel), allowed through pkexec with an admin password
  install -Dm755 "$REPO/system/usr/local/libexec/face-unlock-helper" /usr/local/libexec/face-unlock-helper
  install -Dm644 "$REPO/system/usr/share/polkit-1/actions/io.github.mithun50.faceunlock.policy" \
    /usr/share/polkit-1/actions/io.github.mithun50.faceunlock.policy

  install -d -m 755 /etc/howdy /etc/howdy/models
  [[ -f /etc/howdy/config.ini ]] || install -m 644 "$REPO/system/etc/howdy/config.ini" /etc/howdy/config.ini
  local u; for u in /etc/howdy/models/*.dat; do [[ -f $u ]] && model_perms "$(basename "$u" .dat)"; done
  restorecon -R /opt/howdy /etc/howdy /usr/lib64/security/pam_howdy.so /usr/local/bin/howdy \
    /usr/local/libexec/face-unlock-helper /usr/share/polkit-1/actions/io.github.mithun50.faceunlock.policy 2>/dev/null || true

  [[ "$(pam_sum)" == "$before" ]] || die "/etc/pam.d changed unexpectedly - stopping (this script never touches it)"
  echo "  /etc/pam.d untouched: login, sudo and the login manager stay password-only."
}

cmd="${1:-install}"
case "$cmd" in
  add)  [[ -n "${2:-}" ]] || die "usage: $0 add <user>"; enroll "$2"; live_test "$2"; exit 0 ;;
  test) live_test "${2:-${REAL_USER:?usage: $0 test <user>}}"; exit 0 ;;
  uninstall)
    rm -f /usr/local/bin/howdy /usr/lib64/security/pam_howdy.so /usr/local/libexec/face-unlock-helper \
      /usr/share/polkit-1/actions/io.github.mithun50.faceunlock.policy
    rm -rf /opt/howdy
    read -rp "Also delete saved faces and config in /etc/howdy? [y/N] " a
    [[ "${a,,}" == y ]] && rm -rf /etc/howdy
    echo "Uninstalled. The lock screen falls back to password only."; exit 0 ;;
  build|install) ;;
  *) die "unknown command: $cmd (install | add <user> | test <user> | uninstall | build <dir>)" ;;
esac

[[ -n $REAL_USER && $REAL_USER != root ]] || die "run via sudo from your normal account"

if [[ $cmd == build ]]; then
  out="${2:?usage: $0 build <dir>}"
  [[ ! -e $out ]] || die "$out already exists"
  build "$out"
  echo "Built into $out (nothing installed):"; find "$out/stage" "$out/python/bin/python3" -maxdepth 0
  exit 0
fi

B="$(mktemp -d /tmp/face-unlock-build.XXXXXX)"
trap 'rm -rf "$B"' EXIT
chown "$REAL_USER" "$B"
build "$B/b"
install_all "$B/b"

if [[ ${FACE_NO_ENROLL:-0} == 1 ]]; then
  echo; echo "Installed. Add your face in the Face unlock app (face-panel), or: sudo $REPO/scripts/face-unlock-manage.sh"
  exit 0
fi
if [[ -s /etc/howdy/models/$REAL_USER.dat ]]; then
  echo "  $REAL_USER already has saved faces (manage them: sudo $REPO/scripts/face-unlock-manage.sh)"
else
  enroll "$REAL_USER"
fi
live_test "$REAL_USER"
cat <<EOF

Done. Lock with SUPER+L, then:
  - press Enter on the empty password field -> scans (max 3 s); typing cancels it
  - waking from suspend also scans
  - or just type your password; after 3 misses it's password only
Manage faces and settings: the Face unlock app (face-panel, launcher ">Face unlock",
the face quick toggle, Settings -> Face unlock), or in a terminal: sudo $REPO/scripts/face-unlock-manage.sh
EOF
