#!/usr/bin/env bash
# Inject resilience4j patterns into a Spring Boot service (idempotent).
set -euo pipefail

usage() {
  cat <<EOF
Usage: $0 --service-dir <dir> [--patterns circuit-breaker,retry,bulkhead]
EOF
  exit "${1:-0}"
}

SVC_DIR="" PATTERNS="circuit-breaker,retry,bulkhead"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --service-dir) SVC_DIR="$2"; shift 2 ;;
    --patterns) PATTERNS="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$SVC_DIR" ]] && usage 1
[[ -d "$SVC_DIR" ]] || { echo "service-dir not found: $SVC_DIR" >&2; exit 1; }

POM="${SVC_DIR}/pom.xml"
APP_YML="${SVC_DIR}/src/main/resources/application.yml"

# --- (a) pom.xml: add resilience4j-spring-boot3 dep if absent -------------
if ! grep -q 'resilience4j-spring-boot3' "$POM"; then
  xmlstarlet ed -L \
    -N p="http://maven.apache.org/POM/4.0.0" \
    -s "/p:project/p:dependencies" -t elem -n "dependency" \
    -s "/p:project/p:dependencies/dependency[last()]" -t elem -n "groupId" -v "io.github.resilience4j" \
    -s "/p:project/p:dependencies/dependency[last()]" -t elem -n "artifactId" -v "resilience4j-spring-boot3" \
    -s "/p:project/p:dependencies/dependency[last()]" -t elem -n "version" -v "2.2.0" \
    "$POM"
fi

# --- (b) application.yml: merge resilience4j block ------------------------
if ! yq eval '.resilience4j' "$APP_YML" | grep -q -v '^null$'; then
  yq eval -i '
    .resilience4j.circuitbreaker.instances.default.slidingWindowSize = 10 |
    .resilience4j.circuitbreaker.instances.default.failureRateThreshold = 50 |
    .resilience4j.retry.instances.default.maxAttempts = 3 |
    .resilience4j.retry.instances.default.waitDuration = "500ms" |
    .resilience4j.bulkhead.instances.default.maxConcurrentCalls = 25
  ' "$APP_YML"
fi

# --- (c) controllers: annotate if not present -----------------------------
annotated=0
while IFS= read -r f; do
  if ! grep -q '@CircuitBreaker' "$f"; then
    # add import if missing
    grep -q 'io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker' "$f" \
      || sed -i.bak '/^package /a\
import io.github.resilience4j.circuitbreaker.annotation.CircuitBreaker;
' "$f"
    # annotate class
    sed -i.bak 's/@RestController/@RestController\
@CircuitBreaker(name = "default")/' "$f"
    rm -f "${f}.bak"
    annotated=$(( annotated + 1 ))
  fi
done < <(grep -rl '@RestController' "${SVC_DIR}/src/main/java" 2>/dev/null || true)

# --- verify compile --------------------------------------------------------
compile_status="ok"
if ! mvn -f "$POM" -q -DskipTests compile >/tmp/r4j-compile.log 2>&1; then
  compile_status="failed"
fi

IFS=',' read -r -a arr <<<"$PATTERNS"
jq -n --arg ts "$(date -u +%FT%TZ)" \
      --argjson injected "$(printf '%s\n' "${arr[@]}" | jq -R . | jq -s .)" \
      --argjson annotated "$annotated" \
      --arg compile "$compile_status" \
  '{ts:$ts, skill:"resilience4j-codemod", op:"inject_patterns",
    injected:$injected, controllers_annotated:$annotated, compile:$compile}'

[[ "$compile_status" == "ok" ]]
