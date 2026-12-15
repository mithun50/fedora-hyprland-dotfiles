#!/usr/bin/env bash
# Which laptop is this? Prints the name of a folder in machines/, or "hp" (the default:
# home/ and system/ as they are). Override with MACHINE=<name>.
#   scripts/machine.sh            -> hp | lenovo-loq
detect_machine() {
  if [[ -n ${MACHINE:-} ]]; then echo "$MACHINE"; return; fi
  local vendor family
  vendor="$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)"
  family="$(cat /sys/class/dmi/id/product_family 2>/dev/null)"
  case "$vendor/$family" in
    LENOVO/LOQ\ 15ARP9*) echo lenovo-loq ;;
    *)                   echo hp ;;
  esac
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then detect_machine; fi
