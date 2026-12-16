# shellcheck shell=bash
# Sourced after checks.sh in the jobs that run .github/actions/sonarqube.
LAB="$TEMP_DIR/sonarqube-lab"

sonar_api() { curl -fsS -u admin:admin "http://127.0.0.1:9000$1"; }
# Waits for the analysis of a project, then prints its open issues as "rule file:line". The server puts its repository, ballerina:, before each rule ID.
issues() {
  local i
  for i in $(seq 1 60); do
    [ "$(sonar_api "/api/ce/component?component=$1" | jq '.queue | length')" = 0 ] && break
    sleep 2
  done
  sonar_api "/api/issues/search?components=$1&resolved=false&ps=500" \
    | jq -r --arg p "$1:" '.issues[] | "\(.rule | ltrimstr("ballerina:")) \(.component | ltrimstr($p)):\(.line)"' | sort
}
expect_issues() { same "$1: SonarQube issues" "$(issues "$1" | paste -sd, -)" "$2"; }
upload() { jq -r --arg p "$2" --arg f "$3" '.sonarqube[]? | select(.package == $p) | .[$f]' <<< "$(out "$1" uploads)"; }
# The tokens that submitted an analysis to a host, by their hashes.
submitters() { grep -E "^$1 POST /api/ce/submit " "$LAB/requests.log" | sed 's/.*token=//' | sort -u | paste -sd, -; }
setting() { jq -r --arg p "$2" --arg f "$3" '.[] | select(.package == $p) | .[$f] | if type == "object" then "\(.kind) \(.value)" else . end' "$(work "$1")/sonarqube.json"; }
