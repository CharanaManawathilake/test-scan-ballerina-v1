# shellcheck shell=bash
# BASH_ENV for one step: the SonarScanner zip arrives with bytes added, as a download damaged on the way would.
curl() {
  local arg out="" prev=""
  for arg in "$@"; do [ "$prev" != -o ] || out="$arg"; prev="$arg"; done
  command curl "$@" || return
  case " $* " in
    *"binaries.sonarsource.com"*"sonar-scanner-cli"*) echo "INJECTED: damaged $out" >&2; printf 'damaged' >> "$out" ;;
  esac
}
