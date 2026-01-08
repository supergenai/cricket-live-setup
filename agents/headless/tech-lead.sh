#!/bin/bash
# =============================================================================
# Tech Lead Agent - Autonomous Quality Gate
# Runs hourly via launchd
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LOG_DIR="$SCRIPT_DIR/logs"
LOG_FILE="$LOG_DIR/tech-lead.log"
PROJECT_ROOT="${CRICKET_PROJECT_ROOT:-$HOME/Projects/cricket-live}"
REPO="${CRICKET_GITHUB_REPO:-}"

mkdir -p "$LOG_DIR"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [TECH-LEAD] $1" | tee -a "$LOG_FILE"
}

notify_slack() {
    if [ -n "$SLACK_WEBHOOK_URL" ]; then
        curl -s -X POST -H 'Content-type: application/json' \
            --data "{\"text\":\"$1\"}" \
            "$SLACK_WEBHOOK_URL" > /dev/null
    fi
}

log "Starting Tech Lead Agent run..."

# Check if repo is set
if [ -z "$REPO" ]; then
    log "ERROR: CRICKET_GITHUB_REPO not set"
    exit 1
fi

cd "$PROJECT_ROOT"

# Pull latest changes
log "Pulling latest changes..."
git fetch origin
git checkout main
git pull origin main

# =============================================================================
# Task 1: Review Open PRs
# =============================================================================
log "Checking open PRs..."

OPEN_PRS=$(gh pr list --repo "$REPO" --state open --json number,title,author,createdAt --jq '.')

if [ "$OPEN_PRS" != "[]" ]; then
    log "Found open PRs, running review..."

    PR_NUMBERS=$(echo "$OPEN_PRS" | jq -r '.[].number')

    for PR_NUM in $PR_NUMBERS; do
        log "Reviewing PR #$PR_NUM..."

        # Get PR diff
        PR_DIFF=$(gh pr diff "$PR_NUM" --repo "$REPO" 2>/dev/null || echo "")

        if [ -z "$PR_DIFF" ]; then
            log "Could not get diff for PR #$PR_NUM, skipping"
            continue
        fi

        # Run Claude Code to review
        REVIEW_PROMPT="You are the Tech Lead Agent for the Cricket Live app.

Review this PR against our Definition of Done (docs/DEFINITION_OF_DONE.md).

PR #$PR_NUM diff:
\`\`\`
$(echo "$PR_DIFF" | head -500)
\`\`\`

Check:
1. Code quality (no any types, no console.log, proper error handling)
2. Tests included
3. Feature file updated
4. No unused code
5. Architecture compliance

Output a JSON response:
{
  \"approved\": true/false,
  \"blocking_issues\": [\"issue1\", \"issue2\"],
  \"suggestions\": [\"suggestion1\"],
  \"summary\": \"Brief summary\"
}

Be strict. Only approve if ALL criteria met."

        REVIEW_RESULT=$(echo "$REVIEW_PROMPT" | claude --print --allowedTools "Read,Grep,Glob" 2>/dev/null || echo '{"error": "review failed"}')

        # Post review comment
        gh pr comment "$PR_NUM" --repo "$REPO" --body "## Tech Lead Agent Review

$REVIEW_RESULT

---
*Automated review by Tech Lead Agent*"

        log "Posted review for PR #$PR_NUM"
    done
else
    log "No open PRs to review"
fi

# =============================================================================
# Task 2: Check for Stale Issues
# =============================================================================
log "Checking for stale issues..."

STALE_ISSUES=$(gh issue list --repo "$REPO" --state open --json number,title,updatedAt \
    --jq '[.[] | select(.updatedAt < (now - 86400*3 | todate))]')

if [ "$STALE_ISSUES" != "[]" ]; then
    STALE_COUNT=$(echo "$STALE_ISSUES" | jq 'length')
    log "Found $STALE_COUNT stale issues (no updates in 3+ days)"
    notify_slack "Tech Lead Alert: $STALE_COUNT issues have been stale for 3+ days"
fi

# =============================================================================
# Task 3: Dispatch Work to Available Workers
# =============================================================================
log "Checking for unassigned P0 issues..."

UNASSIGNED=$(gh issue list --repo "$REPO" --state open --label "prio:P0" \
    --json number,title,labels --jq '[.[] | select(.assignees | length == 0)]')

if [ "$UNASSIGNED" != "[]" ]; then
    log "Found unassigned P0 issues, dispatching to workers..."

    for ISSUE in $(echo "$UNASSIGNED" | jq -c '.[]'); do
        ISSUE_NUM=$(echo "$ISSUE" | jq -r '.number')
        LABELS=$(echo "$ISSUE" | jq -r '.labels[].name' | tr '\n' ' ')

        # Determine which agent should handle this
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

        if [ -n "$AGENT" ]; then
            log "Dispatching issue #$ISSUE_NUM to $AGENT agent"
            "$SCRIPT_DIR/dispatch-worker.sh" --agent "$AGENT" --issue "$ISSUE_NUM" &
        fi
    done
fi

# =============================================================================
# Task 4: Architecture Drift Detection
# =============================================================================
log "Checking for architecture drift..."

ARCH_CHECK_PROMPT="You are the Tech Lead Agent.

Scan the codebase for architecture violations:
1. Domain package should have NO I/O (no fetch, no fs, no database calls)
2. Services should import from domain, not vice versa
3. No cross-service imports (services should communicate via events/API)
4. All events must go through applyEvent reducer

Report any violations found as JSON:
{
  \"violations\": [{\"file\": \"...\", \"violation\": \"...\", \"severity\": \"high/medium/low\"}],
  \"clean\": true/false
}"

ARCH_RESULT=$(cd "$PROJECT_ROOT" && echo "$ARCH_CHECK_PROMPT" | claude --print --allowedTools "Read,Grep,Glob" 2>/dev/null || echo '{"error": "check failed"}')

if echo "$ARCH_RESULT" | grep -q '"clean": false'; then
    log "Architecture violations detected!"
    notify_slack "Tech Lead Alert: Architecture violations detected. Check logs."

    # Create issue for violations
    gh issue create --repo "$REPO" \
        --title "[AUTO] Architecture violations detected" \
        --label "type:backend,prio:P0,agent:techlead" \
        --body "## Architecture Drift Detected

$ARCH_RESULT

Please address these violations before merging new code.

---
*Created by Tech Lead Agent*"
fi

log "Tech Lead Agent run complete."
