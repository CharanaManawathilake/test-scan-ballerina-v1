#!/usr/bin/env bash
# Starts SonarQube on port 9000 and the https proxy on port 9443. See action.yml.
set -euo pipefail

native() { if command -v cygpath > /dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
unix() { if command -v cygpath > /dev/null 2>&1; then cygpath -u "$1"; else printf '%s' "$1"; fi; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB="$(unix "$RUNNER_TEMP")/sonarqube-lab"
JAVA_DIR="$(unix "${JAVA_HOME_21_X64:-${JAVA_HOME_21_arm64:-${JAVA_HOME_21_ARM64:-$JAVA_HOME}}}")"
mkdir -p "$LAB/files"
cd "$LAB"

echo "::group::Download SonarQube $SONARQUBE_VERSION and the plugins $PLUGIN_VERSION"
curl -fsSL --retry 3 -o sonarqube.zip "https://binaries.sonarsource.com/Distribution/sonarqube/sonarqube-$SONARQUBE_VERSION.zip"
# Git Bash on the Windows runner has no unzip. The tar of Windows reads zip files.
if [ "$RUNNER_OS" = Windows ]; then /c/Windows/System32/tar.exe -xf sonarqube.zip; else unzip -q sonarqube.zip; fi
rm sonarqube.zip
HOME_DIR="$LAB/sonarqube-$SONARQUBE_VERSION"
maven() {
  curl -fsSL --retry 3 -H "Authorization: Bearer $GITHUB_TOKEN" -o "$2" \
    "https://maven.pkg.github.com/ballerina-platform/sonar-ballerina/io/ballerina/sonar/$1/$PLUGIN_VERSION/$1-$PLUGIN_VERSION.jar"
}
if [ -n "${PLUGIN_DIR:-}" ]; then
  cp "$PLUGIN_DIR/sonar-ballerina-plugin.jar" "$HOME_DIR/extensions/plugins/sonar-ballerina-plugin.jar"
  cp "$PLUGIN_DIR/sonar-platform-plugin.jar" files/sonar-platform-plugin.jar
else
  maven sonar-ballerina-plugin "$HOME_DIR/extensions/plugins/sonar-ballerina-plugin.jar"
  maven sonar-platform-plugin files/sonar-platform-plugin.jar
fi
echo "::endgroup::"

echo "::group::Create and trust the proxy's certificate"
cat > cert.cnf << 'CNF'
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = localhost
[ext]
subjectAltName = DNS:localhost,IP:127.0.0.1
basicConstraints = CA:TRUE
CNF
openssl req -x509 -newkey rsa:2048 -nodes -days 2 -config cert.cnf -keyout key.pem -out cert.pem
cp "$JAVA_DIR/lib/security/cacerts" bal-truststore && chmod u+w bal-truststore
import_cert() {
  "$JAVA_DIR/bin/keytool" -importcert -noprompt -alias sonarqube-lab -file "$(native "$LAB/cert.pem")" \
    -keystore "$(native "$1")" -storepass changeit "${@:2}"
}
import_cert "$LAB/bal-truststore"
echo "JAVA_OPTS=-Djavax.net.ssl.trustStore=$(native "$LAB/bal-truststore") -Djavax.net.ssl.trustStorePassword=changeit" >> "$GITHUB_ENV"
mkdir -p "$HOME/.sonar/ssl"
import_cert "$HOME/.sonar/ssl/truststore.p12" -storetype PKCS12
if [ "$RUNNER_OS" = Linux ]; then
  sudo cp cert.pem /usr/local/share/ca-certificates/sonarqube-lab.crt
  sudo update-ca-certificates
fi
echo "::endgroup::"

cat >> "$HOME_DIR/conf/sonar.properties" << 'PROPS'

sonar.web.host=127.0.0.1
sonar.web.port=9000
sonar.telemetry.enable=false
sonar.search.javaOpts=-Xmx512m -Xms512m -XX:MaxDirectMemorySize=256m -XX:+HeapDumpOnOutOfMemoryError
PROPS
cd "$HOME_DIR"
OPENS=()
for m in java.base/java.lang java.base/sun.nio.ch java.management/sun.management jdk.management/com.sun.management.internal; do
  OPENS+=("--add-opens=$m=ALL-UNNAMED")
done
nohup "$JAVA_DIR/bin/java" -Xmx128m -Djava.awt.headless=true --add-exports=java.base/jdk.internal.ref=ALL-UNNAMED "${OPENS[@]}" \
  -cp "$(native "$(ls "$PWD"/lib/sonar-application-*.jar)")" org.sonar.application.App > "$LAB/console.log" 2>&1 &
nohup node "$(native "$HERE/proxy.mjs")" "$(native "$LAB")" > "$LAB/proxy.log" 2>&1 &

status() { curl -fsS "http://127.0.0.1:9000/api/system/status" 2> /dev/null | jq -r .status || true; }
for _ in $(seq 1 150); do
  [ "$(status)" = UP ] && break
  sleep 3
done
if [ "$(status)" != UP ]; then
  tail -n 60 "$LAB/console.log" logs/web.log || true
  echo "::error::SonarQube did not start"
  exit 1
fi
grep -i ballerina logs/web.log || true

token() {
  curl -fsS -u admin:admin -X POST "http://127.0.0.1:9000/api/user_tokens/generate" \
    -d "name=$1" -d type=GLOBAL_ANALYSIS_TOKEN | jq -r .token | tr -d '\r\n'
}
for name in a b; do
  value="$(token "token-$name")"
  [ -n "$value" ] || { echo "::error::No token"; exit 1; }
  echo "token-$name=$value" >> "$GITHUB_OUTPUT"
  # The proxy log names a token by its hash.
  echo "TOKEN_HASH_$(tr '[:lower:]' '[:upper:]' <<< "$name")=$(printf '%s' "$value" | openssl dgst -sha256 -r | cut -c1-12)" >> "$GITHUB_ENV"
done
# The platform plugin only sets sonar.tests, so without this, or a properties file, the sources are not analysed.
echo 'SONAR_SCANNER_JSON_PARAMS={"sonar.sources": "."}' >> "$GITHUB_ENV"
echo "SonarQube is up"
