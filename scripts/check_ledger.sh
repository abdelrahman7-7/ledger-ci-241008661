#!/usr/bin/env bash
set -u

failures=0

check_structure() {
  local d
  for d in batches scripts tests/sample_batches; do
    [[ -d "$d" ]] || { echo "[FAIL] Missing dir: $d" >&2; failures=$((failures + 1)); }
  done
  [[ -f "tests/expected_output.txt" ]] || { echo "[FAIL] Missing tests/expected_output.txt" >&2; failures=$((failures + 1)); }
}

check_scripts() {
  local s first
  for s in scripts/*.sh; do
    [[ -e "$s" ]] || continue
    first=$(head -n 1 "$s" 2>/dev/null || true)
    [[ "$first" == "#!/usr/bin/env bash" || "$first" == "#!/bin/bash" ]] || { echo "[FAIL] Bad shebang in $s" >&2; failures=$((failures + 1)); }
    [[ -x "$s" ]] || { echo "[FAIL] Not executable: $s" >&2; failures=$((failures + 1)); }
    bash -n "$s" 2>/dev/null || { echo "[FAIL] Syntax error in $s" >&2; failures=$((failures + 1)); }
  done
}

check_secrets() {
  local hits
  hits=$(grep -rnE --exclude="check_ledger.sh" "CARD_NUMBER=|CVV=|SECRET_KEY=" batches/ scripts/ 2>/dev/null || true)
  [[ -z "$hits" ]] || { echo "[FAIL] Secret found:" >&2; echo "$hits" >&2; failures=$((failures + 1)); }
}

check_batches() {
  local f tx cat st amt extra ln
  for f in batches/*.csv; do
    [[ -e "$f" ]] || continue
    [[ -s "$f" ]] || { echo "[FAIL] Empty CSV: $f" >&2; failures=$((failures + 1)); continue; }
    ln=0
    while IFS=, read -r tx cat st amt extra; do
      ln=$((ln + 1))
      tx="${tx%$'\r'}"; cat="${cat%$'\r'}"; st="${st%$'\r'}"; amt="${amt%$'\r'}"; extra="${extra%$'\r'}"
      [[ -z "${tx// }" && -z "${cat// }" && -z "${st// }" && -z "${amt// }" && -z "$extra" ]] && continue
      if [[ -z "$tx" || -z "$cat" || -n "$extra" ]]; then
        echo "[FAIL] Bad columns in $f:$ln" >&2; failures=$((failures + 1)); continue
      fi
      [[ "$st" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]] || { echo "[FAIL] Bad status '$st' in $f:$ln" >&2; failures=$((failures + 1)); }
      [[ "$amt" =~ ^[0-9]+$ ]] || { echo "[FAIL] Bad amount '$amt' in $f:$ln" >&2; failures=$((failures + 1)); }
    done < "$f"
  done
}

check_functional_test() {
  diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt || {
    echo "[FAIL] Functional test mismatch" >&2; failures=$((failures + 1));
  }
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test

if (( failures == 0 )); then
  echo "RESULT: ALL CHECKS PASSED!"
  exit 0
else
  echo "RESULT: $failures CHECK(S) FAILED!" >&2
  exit 1
fi
