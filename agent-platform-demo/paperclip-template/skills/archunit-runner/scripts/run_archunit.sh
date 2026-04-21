#!/usr/bin/env bash
# Run or seed-then-run ArchUnit tests on a Spring Boot service.
set -euo pipefail

usage() { echo "Usage: $0 --service-dir <dir>"; exit "${1:-0}"; }

SVC_DIR=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --service-dir) SVC_DIR="$2"; shift 2 ;;
    --help|-h) usage 0 ;;
    *) echo "unknown arg: $1" >&2; usage 1 ;;
  esac
done
[[ -z "$SVC_DIR" ]] && usage 1

TEST_DIR="${SVC_DIR}/src/test/java/com/platform/arch"
TEST_FILE="${TEST_DIR}/ArchitectureTest.java"

if ! find "${SVC_DIR}/src/test/java" -name '*ArchitectureTest.java' 2>/dev/null | grep -q .; then
  mkdir -p "$TEST_DIR"
  cat >"$TEST_FILE" <<'JAVA'
package com.platform.arch;

import com.tngtech.archunit.core.importer.ClassFileImporter;
import com.tngtech.archunit.core.domain.JavaClasses;
import org.junit.jupiter.api.Test;

import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.*;
import static com.tngtech.archunit.library.dependencies.SlicesRuleDefinition.slices;
import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.beans.factory.annotation.Autowired;

public class ArchitectureTest {
  private final JavaClasses classes = new ClassFileImporter().importPackages("com.platform");

  @Test void controllersOnlyDependOnServices() {
    classes().that().resideInAPackage("..controller..")
      .should().onlyDependOnClassesThat().resideInAnyPackage(
        "..controller..","..service..","java..","org.springframework..","io.github.resilience4j..")
      .check(classes);
  }

  @Test void noFieldInjection() {
    noFields().should().beAnnotatedWith(Autowired.class).check(classes);
  }

  @Test void controllersAnnotatedRestController() {
    classes().that().resideInAPackage("..controller..")
      .should().beAnnotatedWith(RestController.class).check(classes);
  }

  @Test void packageLayering() {
    slices().matching("com.platform.(*)..").namingSlices("$1")
      .should().beFreeOfCycles().check(classes);
  }
}
JAVA

  # Ensure archunit dep
  if ! grep -q 'archunit-junit5' "${SVC_DIR}/pom.xml"; then
    xmlstarlet ed -L \
      -N p="http://maven.apache.org/POM/4.0.0" \
      -s "/p:project/p:dependencies" -t elem -n "dependency" \
      -s "/p:project/p:dependencies/dependency[last()]" -t elem -n "groupId" -v "com.tngtech.archunit" \
      -s "/p:project/p:dependencies/dependency[last()]" -t elem -n "artifactId" -v "archunit-junit5" \
      -s "/p:project/p:dependencies/dependency[last()]" -t elem -n "version" -v "1.3.0" \
      -s "/p:project/p:dependencies/dependency[last()]" -t elem -n "scope" -v "test" \
      "${SVC_DIR}/pom.xml"
  fi
fi

log=/tmp/archunit.log
if mvn -f "${SVC_DIR}/pom.xml" -q test -Dtest='*ArchitectureTest' >"$log" 2>&1; then
  passed=true
else
  passed=false
fi

mapfile -t violations < <(grep -E '^\[ERROR\]|FAILED|Architecture violation' "$log" | head -20 || true)

jq -n --arg ts "$(date -u +%FT%TZ)" --argjson passed "$passed" \
      --argjson violations "$(printf '%s\n' "${violations[@]:-}" | jq -R . | jq -s .)" \
  '{ts:$ts, skill:"archunit-runner", op:"run_tests", passed:$passed, violations:$violations}'

$passed
