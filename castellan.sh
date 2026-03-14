#!/usr/bin/env bash
set -ueo pipefail

# handle notty `ssh host -T`
if [ ! -t 0 ]; then
  exec "${SHELL:-/bin/bash}"
fi

# Available shell
USER_SHELL=$(getent passwd "$USER" | cut -d: -f7)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ─────────────────────────────────────────
# Styles
# ─────────────────────────────────────────
BOLD=$(tput bold)
RESET=$(tput sgr0)
SELECTED=$(tput setab 4)$(tput setaf 7)   # white on blue
DIM=$(tput dim 2>/dev/null || echo "")
COLS=$(tput cols)
 
# ─────────────────────────────────────────
# Helpers
# ─────────────────────────────────────────
print_center() {
  local text="$1"
  local padding=$(( (COLS - ${#text}) / 2 ))
  printf "%${padding}s%s\n" "" "$text" >/dev/tty
}
 
print_divider() {
  printf '%*s\n' "$COLS" '' | tr ' ' '-' >/dev/tty
} 

# ─────────────────────────────────────────
# Cleanup on exit (Ctrl+C etc.)
# ─────────────────────────────────────────
cleanup() {
  tput cnorm >/dev/tty
  tput clear >/dev/tty
}
trap cleanup EXIT
 
# ─────────────────────────────────────────
# menu <title> <option1> <option2> ...
# Prints selected option to stdout.
# All rendering goes to /dev/tty.
# ─────────────────────────────────────────
menu() {
  local title="$1"
  shift
  local options=("$@")
  local current=0
  local key
 
  tput civis >/dev/tty
 
  while true; do
    tput clear >/dev/tty
    echo "" >/dev/tty
    print_center "${BOLD}${title}${RESET}"
    print_divider
    echo "" >/dev/tty
 
    for i in "${!options[@]}"; do
      if [ "$i" -eq "$current" ]; then
        echo "  ${SELECTED} › ${options[$i]} ${RESET}" >/dev/tty
      else
        echo "    ${DIM}  ${options[$i]}${RESET}" >/dev/tty
      fi
    done
 
    echo "" >/dev/tty
    print_divider
    echo "  ${DIM}↑↓ navigate   enter select   q quit to shell${RESET}" >/dev/tty
 
    IFS= read -rsn1 key </dev/tty
 
    if [[ "$key" == $'\x1b' ]]; then
      IFS= read -rsn2 -t 0.1 key </dev/tty
      case "$key" in
        '[A') (( current > 0 )) && (( current-- )) ;;
        '[B') (( current < ${#options[@]} - 1 )) && (( current++ )) ;;
      esac
    elif [[ "$key" == '' ]]; then   # Enter
      break
    elif [[ "$key" == 'q' || "$key" == 'Q' ]]; then
        cleanup
        echo "__QUIT__"
      return 0
    fi
  done
 
  tput cnorm >/dev/tty
  echo "${options[$current]}"
}
 
# ─────────────────────────────────────────
# confirm <message>
# Returns 0 for yes, 1 for no.
# ─────────────────────────────────────────
confirm() {
  local message="$1"
  local key
 
  tput clear >/dev/tty
  echo "" >/dev/tty
  print_center "${BOLD}${message}${RESET}"
  echo "" >/dev/tty
  print_center "${SELECTED} y ${RESET}  yes      n  no" >/dev/tty
 
  while true; do
    IFS= read -rsn1 key </dev/tty
    case "$key" in
      y|Y) return 0 ;;
      n|N) return 1 ;;
    esac
  done
}
 
# ─────────────────────────────────────────
# Main loop
# ─────────────────────────────────────────

# execute script to get all ip addresses and store into /tmp/servers
bash "$SCRIPT_DIR/get_hosts.sh" || {
  echo "Failed to load hosts" >/dev/tty
  exec "$USER_SHELL"
}

file="/tmp/servers"
mapfile -t HOSTS < <(grep -v '^\s*#' "$file" | grep -v '^\s*$')

if [[ ${#HOSTS[@]} -eq 0 ]]; then
  tput clear >/dev/tty
  echo "" >/dev/tty
  print_center "${BOLD}No hosts available${RESET}" 
  echo "" >/dev/tty
  print_center "Press any key to exit to shell..."
  IFS= read -rsn1 </dev/tty
  exec "$USER_SHELL"
fi

while true; do
  CHOICE=$(menu "Select available host" "${HOSTS[@]}")

  case "$CHOICE" in
    "__QUIT__")
        exec "$USER_SHELL"
        ;;
    *)
        exec ssh "$CHOICE"
        ;;
  esac
done

