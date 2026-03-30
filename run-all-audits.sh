#!/usr/bin/env bash
# Vestiaire Collective — Full SEO Audit Runner
# Runs all 10 locale domains through /seo audit via the Claude Code CLI
# Usage: bash run-all-audits.sh [--parallel]

set -euo pipefail

OUTDIR="$(cd "$(dirname "$0")" && pwd)/audits"
LOG="$OUTDIR/run.log"
mkdir -p "$OUTDIR"

DOMAINS=(
  "fr|https://fr.vestiairecollective.com"
  "de|https://de.vestiairecollective.com"
  "en-gb|https://www.vestiairecollective.com"
  "en-us|https://us.vestiairecollective.com"
  "es|https://es.vestiairecollective.com"
  "it|https://it.vestiairecollective.com"
  "ko-kr|https://kr.vestiairecollective.com"
  "nl|https://nl.vestiairecollective.com"
  "sv|https://sv.vestiairecollective.com"
  "zh-hk|https://hk.vestiairecollective.com"
)

PARALLEL=false
[[ "${1:-}" == "--parallel" ]] && PARALLEL=true

run_audit() {
  local locale="$1"
  local url="$2"
  local dir="$OUTDIR/$locale"
  mkdir -p "$dir"
  echo "[$(date +%H:%M:%S)] Starting audit: $locale ($url)" | tee -a "$LOG"
  claude --output-format text -p \
    "/seo audit $url" \
    > "$dir/FULL-AUDIT-REPORT.md" 2>&1
  echo "[$(date +%H:%M:%S)] Done: $locale" | tee -a "$LOG"
}

export -f run_audit
export OUTDIR LOG

echo "════════════════════════════════════════════"
echo "  Vestiaire Collective — SEO Audit Runner"
echo "  Domains: ${#DOMAINS[@]}"
echo "  Mode: $( [[ $PARALLEL == true ]] && echo 'parallel' || echo 'sequential' )"
echo "  Output: $OUTDIR"
echo "════════════════════════════════════════════"
echo ""

if [[ "$PARALLEL" == "true" ]]; then
  # Parallel — all 10 at once (may hit rate limits on lower-tier plans)
  pids=()
  for entry in "${DOMAINS[@]}"; do
    locale="${entry%%|*}"
    url="${entry##*|}"
    run_audit "$locale" "$url" &
    pids+=($!)
    sleep 2  # small stagger to avoid burst
  done
  echo "Waiting for all ${#pids[@]} audits to finish..."
  for pid in "${pids[@]}"; do
    wait "$pid" || echo "A background audit failed (pid $pid)" | tee -a "$LOG"
  done
else
  # Sequential — safer for rate limits
  for entry in "${DOMAINS[@]}"; do
    locale="${entry%%|*}"
    url="${entry##*|}"
    run_audit "$locale" "$url"
    echo "  → Report saved: $OUTDIR/$locale/FULL-AUDIT-REPORT.md"
    echo ""
  done
fi

echo ""
echo "════════════════════════════════════════════"
echo "  All audits complete!"
echo "  Reports: $OUTDIR/<locale>/FULL-AUDIT-REPORT.md"
echo "  Log:     $LOG"
echo "════════════════════════════════════════════"
