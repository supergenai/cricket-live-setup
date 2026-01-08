#!/bin/bash
# =============================================================================
# Run All Workers - Process all unassigned issues in parallel
# Usage: ./run-all-workers.sh [--max-parallel 3]
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LOG_DIR="$SCRIPT_DIR/logs"
LOG_FILE="$LOG_DIR/run-all.log"
REPO="${CRICKET_GITHUB_REPO:-}"
MAX_PARALLEL="${1:-3}"

mkdir -p "$LOG_DIR"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [RUN-ALL] $1" | tee -a "$LOG_FILE"
}

if [ -z "$REPO" ]; then
    log "ERROR: CRICKET_GITHUB_REPO not set"
    exit 1
fi

log "Starting run-all-workers (max parallel: $MAX_PARALLEL)..."

# Get all open P0 issues that aren't in progress
ISSUES=$(gh issue list --repo "$REPO" --state open --label "prio:P0" \
    --json number,labels \
    --jq '[.[] | select(.labels | map(.name) | index("status:in-progress") | not)]')

ISSUE_COUNT=$(echo "$ISSUES" | jq 'length')
log "Found $ISSUE_COUNT issues to process"

if [ "$ISSUE_COUNT" -eq 0 ]; then
    log "No issues to process"
    exit 0
fi

# Process issues in batches
RUNNING=0
PIDS=()

for ISSUE in $(echo "$ISSUES" | jq -c '.[]'); do
    ISSUE_NUM=$(echo "$ISSUE" | jq -r '.number')
    LABELS=$(echo "$ISSUE" | jq -r '.labels[].name' | tr '\n' ' ')

    # Determine agent
    AGENT=""
    if echo "$LABELS" | grep -q "agent:data"; then
        AGENT="data"
    elif echo "$LABELS" | grep -q "agent:realtime"; then
        AGENT="realtime"
    elif echo "$LABELS" | grep -q "agent:ai"; then
        AGENT="ai"
    elif echo "$LABELS" | grep -q "agent:frontend"; then
        AGENT="frontend"
    elif echo "$LABELS" | grep -q "agent:devops"; then
        AGENT="devops"
    fi

    if [ -z "$AGENT" ]; then
        log "Skipping issue #$ISSUE_NUM (no agent label)"
        continue
    fi

    # Wait if at max parallel
    while [ "$RUNNING" -ge "$MAX_PARALLEL" ]; do
        # Wait for any job to finish
        wait -n 2>/dev/null || true
        RUNNING=$((RUNNING - 1))
    done

    log "Dispatching issue #$ISSUE_NUM to $AGENT agent"
    "$SCRIPT_DIR/dispatch-worker.sh" --agent "$AGENT" --issue "$ISSUE_NUM" &
    PIDS+=($!)
    RUNNING=$((RUNNING + 1))

    # Small delay to avoid rate limits
    sleep 5
done

# Wait for all remaining jobs
log "Waiting for all workers to complete..."
for PID in "${PIDS[@]}"; do
    wait "$PID" 2>/dev/null || true
done

log "All workers complete."
