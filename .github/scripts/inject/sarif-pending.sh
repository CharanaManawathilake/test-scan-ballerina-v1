# shellcheck shell=bash
# BASH_ENV for one step: code scanning answers that every upload is still being processed, and sleep only moves the
# clock, so the action reaches its processing timeout in seconds. Every other call goes out as usual.
curl() {
  case " $* " in
    *"/code-scanning/sarifs/"*) echo "INJECTED: pending for $*" >&2; printf '{"processing_status":"pending"}\n200'; return 0 ;;
  esac
  command curl "$@"
}
sleep() { local n="${1%%[!0-9]*}"; SECONDS=$((SECONDS + ${n:-1})); }
