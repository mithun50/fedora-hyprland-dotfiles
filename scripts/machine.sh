#!/usr/bin/env bash
# Which laptop is this? Prints the name of a folder in machines/, or "hp" (the default:
# home/ and system/ as they are). Override with MACHINE=<name>; an unknown name is an error.
#   scripts/machine.sh            -> hp | lenovo-loq
detect_machine() {
  local root; root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  if [[ -n ${MACHINE:-} ]]; then
    if [[ $MACHINE == hp ]] || [[ $MACHINE =~ ^[a-z0-9-]+$ && -f "$root/machines/$MACHINE/machine.conf" ]]; then
      echo "$MACHINE"; return 0
    fi
    echo "machine.sh: unknown MACHINE='$MACHINE' (valid: hp $(cd "$root/machines" 2>/dev/null && ls -d -- */ | tr -d / | tr '\n' ' '))" >&2
    return 1
  fi
  local vendor family
  vendor="$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)"
  family="$(cat /sys/class/dmi/id/product_family 2>/dev/null)"
  case "$vendor/$family" in
    LENOVO/LOQ\ 15ARP9*) echo lenovo-loq ;;
    HP/*|Hewlett-Packard/*) echo hp ;;
    *) echo "machine.sh: no profile for '$vendor $family', using the default (hp); set MACHINE= to choose" >&2
       echo hp ;;
  esac
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then detect_machine; fi
