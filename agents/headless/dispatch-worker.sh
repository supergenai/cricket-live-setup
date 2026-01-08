#!/bin/bash
# =============================================================================
# Worker Agent Dispatcher - Implements Features via Claude Code
# Usage: ./dispatch-worker.sh --agent data --issue 5
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LOG_DIR="$SCRIPT_DIR/logs"
LOG_FILE="$LOG_DIR/workers.log"
PROJECT_ROOT="${CRICKET_PROJECT_ROOT:-$HOME/Projects/cricket-live}"
REPO="${CRICKET_GITHUB_REPO:-}"

mkdir -p "$LOG_DIR"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] [WORKER] $1" | tee -a "$LOG_FILE"
}

notify_slack() {
    if [ -n "$SLACK_WEBHOOK_URL" ]; then
        curl -s -X POST -H 'Content-type: application/json' \
            --data "{\"text\":\"$1\"}" \
            "$SLACK_WEBHOOK_URL" > /dev/null
    fi
}

# Parse arguments
AGENT=""
ISSUE_NUM=""
DRY_RUN=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --agent)
            AGENT="$2"
            shift 2
            ;;
        --issue)
            ISSUE_NUM="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

if [ -z "$AGENT" ] || [ -z "$ISSUE_NUM" ]; then
    echo "Usage: $0 --agent <agent-type> --issue <issue-number>"
    echo "Agent types: data, realtime, ai, frontend, devops"
    exit 1
fi

log "Dispatching issue #$ISSUE_NUM to $AGENT agent..."

# =============================================================================
# Fetch Issue Details
# =============================================================================

ISSUE_JSON=$(gh issue view "$ISSUE_NUM" --repo "$REPO" --json title,body,labels,milestone)
ISSUE_TITLE=$(echo "$ISSUE_JSON" | jq -r '.title')
ISSUE_BODY=$(echo "$ISSUE_JSON" | jq -r '.body')
MILESTONE=$(echo "$ISSUE_JSON" | jq -r '.milestone.title // "none"')

log "Issue: $ISSUE_TITLE"
log "Milestone: $MILESTONE"

# =============================================================================
# Find Feature File
# =============================================================================

# Extract feature file path from issue body
FEATURE_FILE=$(echo "$ISSUE_BODY" | grep -oE 'features/[^`\s]+\.md' | head -1)

if [ -z "$FEATURE_FILE" ]; then
    log "No feature file found in issue body"
    FEATURE_CONTENT=""
else
    log "Feature file: $FEATURE_FILE"
    FEATURE_CONTENT=$(cat "$PROJECT_ROOT/$FEATURE_FILE" 2>/dev/null || echo "Feature file not found")
fi

# =============================================================================
# Build Agent Prompt
# =============================================================================

AGENT_CONTEXT=""
case "$AGENT" in
    data)
        AGENT_CONTEXT="You are the Data Ingestion Agent for Cricket Live.
Your expertise: Provider APIs, data normalization, event processing, Firestore writes.
Key files: services/score-ingestor/, services/event-processor/, packages/domain/
Follow: Functional core (pure reducers), strict validation, idempotency."
        ;;
    realtime)
        AGENT_CONTEXT="You are the Realtime Agent for Cricket Live.
Your expertise: SSE/WebSocket, Firestore subscriptions, connection management, chat systems.
Key files: services/realtime-gateway/, packages/domain/
Follow: Backpressure handling, graceful reconnection, rate limiting."
        ;;
    ai)
        AGENT_CONTEXT="You are the AI Agent for Cricket Live.
Your expertise: LLM prompts, JSON output parsing, safety constraints, throttling.
Key files: services/ai-orchestrator/, docs/AI_PROMPTS.md
Follow: Strict JSON output, no LangChain, style presets, token budgets."
        ;;
    frontend)
        AGENT_CONTEXT="You are the Frontend Agent for Cricket Live.
Your expertise: React, Vite, TailwindCSS, PWA, Capacitor, mobile-first design.
Key files: apps/web/, packages/ui-kit/
Follow: Mobile-first, SSE subscriptions, offline handling, smooth animations."
        ;;
    devops)
        AGENT_CONTEXT="You are the DevOps Agent for Cricket Live.
Your expertise: GCP Cloud Run, Firestore, Terraform, CI/CD, monitoring.
Key files: infra/gcp/, .github/workflows/
Follow: Scale-to-zero, cost optimization, security rules, observability."
        ;;
esac

FULL_PROMPT="$AGENT_CONTEXT

## Your Task
Implement GitHub Issue #$ISSUE_NUM: $ISSUE_TITLE

## Issue Description
$ISSUE_BODY

## Feature File Context
$FEATURE_CONTENT

## Instructions
1. Read the relevant files to understand current state
2. Implement the required changes following TDD (write tests first)
3. Update the feature file to mark completed tasks
4. Ensure all tests pass
5. Create atomic commits with clear messages

## Constraints
- Follow the Definition of Done (docs/DEFINITION_OF_DONE.md)
- No speculative abstractions - only implement what's needed
- Keep domain logic pure (no I/O in packages/domain)
- All external I/O behind interfaces
- Include error handling and logging

## Output
When done, provide a summary of:
1. Files created/modified
2. Tests added
3. Any blockers or questions

Start by reading the relevant files, then implement."

# =============================================================================
# Create Branch and Run Claude
# =============================================================================

cd "$PROJECT_ROOT"

# Create branch
BRANCH_NAME="agent/$AGENT/issue-$ISSUE_NUM"
log "Creating branch: $BRANCH_NAME"

git fetch origin
git checkout main
git pull origin main
git checkout -b "$BRANCH_NAME" 2>/dev/null || git checkout "$BRANCH_NAME"

# Mark issue as in-progress
gh issue edit "$ISSUE_NUM" --repo "$REPO" --add-label "status:in-progress" 2>/dev/null || true

# Post starting comment
gh issue comment "$ISSUE_NUM" --repo "$REPO" --body "🤖 **$AGENT Agent** starting work on this issue.

Branch: \`$BRANCH_NAME\`
Time: $(date '+%Y-%m-%d %H:%M:%S')

---
*Automated by Worker Dispatcher*"

if [ "$DRY_RUN" = true ]; then
    log "DRY RUN - Would execute Claude with prompt:"
    echo "$FULL_PROMPT"
    exit 0
fi

# Run Claude Code
log "Running Claude Code..."
CLAUDE_OUTPUT=$(echo "$FULL_PROMPT" | claude \
    --print \
    --allowedTools "Read,Write,Edit,Glob,Grep,Bash" \
    --max-turns 50 \
    2>&1) || {
    log "Claude execution failed"
    gh issue comment "$ISSUE_NUM" --repo "$REPO" --body "❌ **$AGENT Agent** encountered an error.

\`\`\`
$CLAUDE_OUTPUT
\`\`\`

---
*Automated by Worker Dispatcher*"
    notify_slack "Worker Alert: $AGENT agent failed on issue #$ISSUE_NUM"
    exit 1
}

# =============================================================================
# Commit and Push
# =============================================================================

log "Committing changes..."

# Stage all changes
git add -A

# Check if there are changes to commit
if git diff --cached --quiet; then
    log "No changes to commit"
    gh issue comment "$ISSUE_NUM" --repo "$REPO" --body "⚠️ **$AGENT Agent** completed but made no code changes.

Summary:
\`\`\`
$(echo "$CLAUDE_OUTPUT" | tail -50)
\`\`\`

---
*Automated by Worker Dispatcher*"
    exit 0
fi

# Commit
git commit -m "feat(#$ISSUE_NUM): $ISSUE_TITLE

Implemented by $AGENT agent.

🤖 Generated with Claude Code

Co-Authored-By: Claude <noreply@anthropic.com>"

# Push
log "Pushing to remote..."
git push -u origin "$BRANCH_NAME"

# =============================================================================
# Create PR
# =============================================================================

log "Creating PR..."

PR_URL=$(gh pr create \
    --repo "$REPO" \
    --title "feat(#$ISSUE_NUM): $ISSUE_TITLE" \
    --body "## Summary
Implements #$ISSUE_NUM

## Agent
$AGENT Agent

## Changes
$(git diff origin/main --stat | tail -20)

## Claude Output
<details>
<summary>Click to expand</summary>

\`\`\`
$(echo "$CLAUDE_OUTPUT" | tail -100)
\`\`\`

</details>

## Checklist
- [ ] Tests pass
- [ ] Feature file updated
- [ ] No unused code
- [ ] Reviewed by Tech Lead Agent

---
🤖 Generated with Claude Code" \
    --label "agent:$AGENT" \
    2>&1) || {
    log "PR creation failed"
    exit 1
}

log "PR created: $PR_URL"

# Post completion comment
gh issue comment "$ISSUE_NUM" --repo "$REPO" --body "✅ **$AGENT Agent** completed implementation.

PR: $PR_URL

Awaiting Tech Lead review.

---
*Automated by Worker Dispatcher*"

notify_slack "$AGENT Agent completed issue #$ISSUE_NUM. PR: $PR_URL"

log "Worker dispatch complete."
