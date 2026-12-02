#!/usr/bin/env bash
set -uo pipefail
if [[ $# -lt 1 ]]; then echo "Usage: $0 <target-directory> [output-directory]"; exit 2; fi
TARGET="$(cd "$1" && pwd)"
OUT="${2:-"$(cd "$(dirname "$0")/.." && pwd)/reports"}"
mkdir -p "$OUT"
STAMP="$(date +%Y%m%d-%H%M%S)"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
printf '{"schema_version":"1.0","project":"%s","generated_at":"%s","scanners":[],"findings":[]}\n' \
  "$(basename "$TARGET")" "$(date -Iseconds)" > "$TMP"
run() {
  local name="$1"; shift
  if command -v "$1" >/dev/null 2>&1; then
    echo "== $name =="
    (cd "$TARGET" && "$@") || echo "WARN: $name returned non-zero"
  else
    echo "SKIPPED: $name (tool not installed)"
  fi
}
run semgrep semgrep scan --config auto --json --quiet
run gitleaks gitleaks detect --source "$TARGET" --no-git --redact
run trivy trivy fs --scanners vuln,misconfig,secret "$TARGET"
if find "$TARGET" -type f -name '*.csproj' -print -quit | grep -q .; then
  while IFS= read -r p; do (cd "$(dirname "$p")" && dotnet list "$(basename "$p")" package --vulnerable --include-transitive) || true; done < <(find "$TARGET" -type f -name '*.csproj' -not -path '*/obj/*' -not -path '*/bin/*')
fi
if [[ -f "$TARGET/package-lock.json" ]] && command -v npm >/dev/null 2>&1; then (cd "$TARGET" && npm audit) || true; fi
cp "$TMP" "$OUT/audit-$STAMP.json"
cat > "$OUT/audit-$STAMP.md" <<EOF
# Security Audit Report

- Target: $TARGET
- Generated: $(date -Iseconds)
- Mode: read-only

This portable shell entry point runs available scanners and prints their output.
For structured scanner findings and richer summaries, use the PowerShell runner on Windows.
No exploit execution or external target scanning is performed.
EOF
echo "Reports written to $OUT"
