#!/bin/bash
# =============================================================================
# Cricket Live Commentary App - GitHub Issue Creator
# Run this script to create all GitHub issues for the 4-week plan
# Requires: gh CLI authenticated
# Usage: chmod +x create-issues.sh && ./create-issues.sh
# =============================================================================

set -e

echo "Creating GitHub milestones..."

gh milestone create "W1: Foundations" --description "Schema, domain package, GCP bootstrap, provider adapter"
gh milestone create "W2: Live Experience" --description "Event processor, realtime gateway, web app, chat"
gh milestone create "W3: AI + Polish" --description "AI orchestrator, triggers, style presets, login gating"
gh milestone create "W4: Hardening + Launch" --description "Load testing, security review, PWA/Capacitor, observability"

echo "Creating GitHub labels..."

# Type labels
gh label create "type:infra" --color "5319E7" --description "Infrastructure and DevOps"
gh label create "type:backend" --color "0E8A16" --description "Backend services"
gh label create "type:frontend" --color "1D76DB" --description "Frontend and mobile"
gh label create "type:ai" --color "D93F0B" --description "AI and LLM related"
gh label create "type:qa" --color "FBCA04" --description "Quality assurance and testing"

# Priority labels
gh label create "prio:P0" --color "B60205" --description "Critical - must complete this week"
gh label create "prio:P1" --color "D93F0B" --description "Important - complete if time permits"

# Agent labels
gh label create "agent:techlead" --color "0052CC" --description "Tech Lead Agent"
gh label create "agent:data" --color "006B75" --description "Data Ingestion Agent"
gh label create "agent:realtime" --color "5319E7" --description "Realtime Agent"
gh label create "agent:ai" --color "D93F0B" --description "AI Agent"
gh label create "agent:frontend" --color "1D76DB" --description "Frontend Agent"
gh label create "agent:devops" --color "0E8A16" --description "DevOps Agent"

echo "Creating Week 1 issues..."

# Issue 1
gh issue create \
  --title "[P0][W1] Create domain package (schema + codecs + reducer)" \
  --label "type:backend,prio:P0,agent:techlead" \
  --milestone "W1: Foundations" \
  --body "$(cat <<'EOF'
## Description
Create the `@cricket-live/domain` package with event schema, codecs, and reducer.

## Feature File
`features/week-1/domain-package.md`

## Tasks
- [ ] Define event types (TypeScript discriminated unions)
- [ ] Implement JSON schema validation with AJV
- [ ] Implement `applyEvent(state, event)` reducer
- [ ] Create snapshot types for serialization
- [ ] Write invariant tests

## Acceptance Criteria
- [ ] JSON schema validation works for all event types
- [ ] `applyEvent` produces correct state for all event types
- [ ] Invariant tests pass:
  - balls_in_over: 0-6
  - wickets: 0-10
  - score never decreases
  - clock never goes backwards

## Definition of Done
- [ ] All tests pass
- [ ] No unused exports
- [ ] Types exported for other packages
EOF
)"

# Issue 2
gh issue create \
  --title "[P0][W1] GCP bootstrap (Cloud Run, Firestore, CI)" \
  --label "type:infra,prio:P0,agent:devops" \
  --milestone "W1: Foundations" \
  --body "$(cat <<'EOF'
## Description
Set up GCP infrastructure for the Cricket Live app.

## Feature File
`features/week-1/gcp-bootstrap.md`

## Tasks
- [ ] Create Cloud Run service placeholders (4 services)
- [ ] Set up Firestore database
- [ ] Configure CI pipeline (Cloud Build or GitHub Actions)
- [ ] Set up Secret Manager for secrets
- [ ] Create `deploy-dev.sh` script
- [ ] Set up Artifact Registry for images

## Acceptance Criteria
- [ ] `pnpm deploy:dev` works in one command
- [ ] All 4 services deploy successfully
- [ ] Firestore accessible from services
- [ ] Secrets injected at runtime

## Infrastructure
- score-ingestor (Cloud Run)
- event-processor (Cloud Run)
- realtime-gateway (Cloud Run)
- ai-orchestrator (Cloud Run)

## Cost Target
Stay within $300/month GCP free credits
EOF
)"

# Issue 3
gh issue create \
  --title "[P0][W1] Score provider adapter (mock first)" \
  --label "type:backend,prio:P0,agent:data" \
  --milestone "W1: Foundations" \
  --body "$(cat <<'EOF'
## Description
Create the score provider adapter with mock data for testing.

## Feature File
`features/week-1/score-provider-adapter.md`

## Tasks
- [ ] Define provider interface
- [ ] Create mock provider with deterministic fixtures
- [ ] Build adapter that normalizes to MatchEvent[]
- [ ] Create test fixtures covering all event types
- [ ] Implement polling mechanism with backoff

## Acceptance Criteria
- [ ] Can replay a match feed into processor
- [ ] Fixtures cover all event types
- [ ] Mock provider returns deterministic data
- [ ] Polling respects rate limits

## Test Fixtures Needed
- Full T20 match (120+ deliveries)
- Match with all dismissal types
- Match with all milestones (50, 100, duck)
- Edge cases (super over, abandoned match)
EOF
)"

# Issue 4
gh issue create \
  --title "[P0][W1] Coding standards + repo guardrails" \
  --label "type:infra,prio:P0,agent:techlead" \
  --milestone "W1: Foundations" \
  --body "$(cat <<'EOF'
## Description
Set up code quality enforcement for the repository.

## Feature File
`features/week-1/coding-standards.md`

## Tasks
- [ ] Configure ESLint with strict TypeScript rules
- [ ] Set up "no unused code" gate (ts-prune or knip)
- [ ] Configure bundle size budgets for web app
- [ ] Set up pre-commit hooks (husky + lint-staged)
- [ ] Create PR template with checklist

## Acceptance Criteria
- [ ] CI fails on unused exports
- [ ] CI fails on dead code
- [ ] CI fails on lint errors
- [ ] Bundle size reported in CI

## ESLint Rules (minimum)
- no-explicit-any: error
- no-unused-vars: error
- explicit-function-return-type: warn
- no-console: warn (allow warn/error)
EOF
)"

echo "Creating Week 2 issues..."

# Issue 5
gh issue create \
  --title "[P0][W2] event-processor service" \
  --label "type:backend,prio:P0,agent:data" \
  --milestone "W2: Live Experience" \
  --body "$(cat <<'EOF'
## Description
Build the event processor service for validating and persisting events.

## Feature File
`features/week-2/event-processor.md`

## Tasks
- [ ] Implement idempotency (event_id + idempotency_key)
- [ ] Firestore writes: snapshot doc + event log subcollection
- [ ] Derive OVER_ENDED events automatically
- [ ] Derive milestone events (FIFTY, CENTURY, DUCK)
- [ ] Implement data quality gates
- [ ] Implement DEGRADED mode

## Acceptance Criteria
- [ ] Replaying same feed produces identical snapshot
- [ ] Derived events fire on correct triggers
- [ ] Invalid events rejected with clear error
- [ ] DEGRADED mode activates on inconsistent data

## Data Quality Gates
Reject if:
- schema_version unknown
- clock goes backwards
- score decreases
- wickets decreases
- wickets > 10
EOF
)"

# Issue 6
gh issue create \
  --title "[P0][W2] realtime-gateway (SSE)" \
  --label "type:backend,prio:P0,agent:realtime" \
  --milestone "W2: Live Experience" \
  --body "$(cat <<'EOF'
## Description
Build the SSE-based realtime gateway for live updates.

## Feature File
`features/week-2/realtime-gateway.md`

## Tasks
- [ ] Implement SSE endpoint `/matches/{id}/live`
- [ ] Subscribe to Firestore snapshot + events
- [ ] Client connection management
- [ ] Implement backpressure handling
- [ ] Access rules (anon allowed initially)

## Acceptance Criteria
- [ ] Clients see updates <2-3s after ingest
- [ ] Handles 100 concurrent connections
- [ ] Graceful reconnection support
- [ ] Memory stable under load

## SSE Event Format
```
event: snapshot
data: {"match_id": "...", "score": {...}}

event: delivery
data: {"event_type": "DELIVERY", ...}
```
EOF
)"

# Issue 7
gh issue create \
  --title "[P0][W2] Web app live match screen" \
  --label "type:frontend,prio:P0,agent:frontend" \
  --milestone "W2: Live Experience" \
  --body "$(cat <<'EOF'
## Description
Build the main live match viewing experience.

## Feature File
`features/week-2/web-app-live-match.md`

## Tasks
- [ ] Match list page
- [ ] Live match view component
  - Score display
  - Current batsmen (runs/balls)
  - Current bowler (figures)
  - Last 6 balls visualization
  - Commentary feed placeholder
- [ ] Mobile-first responsive design
- [ ] SSE subscription hook

## Acceptance Criteria
- [ ] Works on mobile viewport (375px+)
- [ ] Updates in real-time via SSE
- [ ] Smooth animations for score changes
- [ ] Loading and error states

## Tech Stack
- React + Vite
- TailwindCSS
- React Query for data fetching
EOF
)"

# Issue 8
gh issue create \
  --title "[P0][W2] Chat room MVP" \
  --label "type:backend,type:frontend,prio:P0,agent:realtime" \
  --milestone "W2: Live Experience" \
  --body "$(cat <<'EOF'
## Description
Build the match chat room with moderation.

## Feature File
`features/week-2/chat-room.md`

## Tasks
- [ ] Firestore chat collection per match
- [ ] Real-time message subscription
- [ ] Rate limiting (5 msgs/min)
- [ ] Basic spam detection
- [ ] Chat UI component

## Acceptance Criteria
- [ ] 50 concurrent users stable
- [ ] Rate limits enforced
- [ ] Spam messages blocked
- [ ] Messages appear <1s after send

## Spam Detection
- Block repeated identical messages
- Block messages with URLs (MVP)
- Rate limit per user
EOF
)"

echo "Creating Week 3 issues..."

# Issue 9
gh issue create \
  --title "[P0][W3] ai-orchestrator service" \
  --label "type:ai,prio:P0,agent:ai" \
  --milestone "W3: AI + Polish" \
  --body "$(cat <<'EOF'
## Description
Build the AI orchestrator for generating commentary.

## Feature File
`features/week-3/ai-orchestrator.md`

## Tasks
- [ ] Implement prompt runner (no LangChain)
- [ ] Create prompt templates:
  - Live Commentary Line
  - Over Summary
  - Innings Summary
  - Meme Caption
- [ ] Strict JSON output parsing
- [ ] Retry logic (max 1 retry)
- [ ] Safety constraints
- [ ] LLM provider abstraction

## Acceptance Criteria
- [ ] Always returns valid JSON or gracefully skips
- [ ] Safety rules enforced (no profanity, no injury speculation)
- [ ] Latency <2s p95
- [ ] Provider swappable via config

## Style Presets
- CALM_ANALYST
- HYPE_STADIUM
- WITTY_FAN
- DRY_STATISTICIAN
EOF
)"

# Issue 10
gh issue create \
  --title "[P0][W3] AI triggers + throttling" \
  --label "type:backend,type:ai,prio:P0,agent:ai" \
  --milestone "W3: AI + Polish" \
  --body "$(cat <<'EOF'
## Description
Implement event-driven AI triggers with cost controls.

## Feature File
`features/week-3/ai-triggers.md`

## Tasks
- [ ] Trigger on: WICKET, FOUR, SIX, MILESTONE, OVER_ENDED
- [ ] Per-match rate limits (tokens/min)
- [ ] Batch summaries every 2 overs
- [ ] Innings summary at innings end
- [ ] Commentary queue management

## Acceptance Criteria
- [ ] Cost bounded (track token usage)
- [ ] No spam (respects rate limits)
- [ ] Triggers fire on correct events
- [ ] Queue drains during quiet periods

## Rate Limits
- Max 1000 tokens/minute per match
- Max 3 commentary lines per over
- Summary every 2 overs
EOF
)"

# Issue 11
gh issue create \
  --title "[P0][W3] Style preset selector" \
  --label "type:frontend,prio:P0,agent:frontend" \
  --milestone "W3: AI + Polish" \
  --body "$(cat <<'EOF'
## Description
Build the UI for selecting commentary style presets.

## Feature File
`features/week-3/style-preset-selector.md`

## Tasks
- [ ] Style preset UI component (4 options)
- [ ] Local storage for anonymous users
- [ ] Firestore sync for logged-in users
- [ ] Commentary adapts to selection
- [ ] Default preset selection

## Acceptance Criteria
- [ ] Commentary tone changes based on selection
- [ ] Preference persists across sessions
- [ ] Works for both anon and logged-in users

## Presets
1. CALM_ANALYST - Measured, analytical
2. HYPE_STADIUM - Energetic, exclamatory
3. WITTY_FAN - Tongue-in-cheek, playful
4. DRY_STATISTICIAN - Facts-focused, minimal flair
EOF
)"

# Issue 12
gh issue create \
  --title "[P1][W3] Login gating" \
  --label "type:frontend,prio:P1,agent:frontend" \
  --milestone "W3: AI + Polish" \
  --body "$(cat <<'EOF'
## Description
Implement soft authentication gating.

## Feature File
`features/week-3/login-gating.md`

## Tasks
- [ ] Firebase Auth integration
- [ ] Anonymous session tracking (5-10 limit)
- [ ] Gate chat behind login
- [ ] Gate preference saving behind login
- [ ] Soft gate: banner prompting login
- [ ] Login/signup flow UI

## Acceptance Criteria
- [ ] Gating works without breaking browsing
- [ ] Smooth login flow
- [ ] Session count accurate
- [ ] Clear messaging on gates

## Gating Rules
- Allow: Browse matches, view scores, read commentary
- Gate after 5-10 sessions: Chat, save preferences
EOF
)"

echo "Creating Week 4 issues..."

# Issue 13
gh issue create \
  --title "[P0][W4] Load + soak tests" \
  --label "type:qa,prio:P0,agent:devops" \
  --milestone "W4: Hardening + Launch" \
  --body "$(cat <<'EOF'
## Description
Comprehensive load and soak testing.

## Feature File
`features/week-4/load-testing.md`

## Tasks
- [ ] Create load test scripts (k6)
- [ ] Simulate match feed injection
- [ ] Simulate 1000 concurrent SSE clients
- [ ] Measure Firestore read/write costs
- [ ] 4-hour soak test
- [ ] Identify bottlenecks

## Acceptance Criteria
- [ ] Stable under 1000 concurrent clients
- [ ] No runaway Firestore costs
- [ ] Latency <3s p95
- [ ] Memory stable over 4 hours

## Test Scenarios
1. Normal load: 100 clients, 1 match
2. Peak load: 1000 clients, 5 matches
3. Burst: 500 clients connect in 10s
4. Soak: 200 clients for 4 hours
EOF
)"

# Issue 14
gh issue create \
  --title "[P0][W4] Security + privacy review" \
  --label "type:qa,prio:P0,agent:techlead" \
  --milestone "W4: Hardening + Launch" \
  --body "$(cat <<'EOF'
## Description
Security audit before launch.

## Feature File
`features/week-4/security-review.md`

## Tasks
- [ ] Audit Firebase Auth rules
- [ ] Audit Firestore security rules
- [ ] Review API authentication
- [ ] Data retention policy
- [ ] Privacy review
- [ ] Secrets audit

## Acceptance Criteria
- [ ] No open writes/reads in Firestore
- [ ] All APIs authenticated
- [ ] Retention policy documented
- [ ] No hardcoded secrets

## Security Checklist
- [ ] Firestore rules deny by default
- [ ] Rate limiting on all endpoints
- [ ] Input validation on all inputs
- [ ] No PII in logs
EOF
)"

# Issue 15
gh issue create \
  --title "[P0][W4] PWA + Capacitor packaging" \
  --label "type:frontend,prio:P0,agent:frontend" \
  --milestone "W4: Hardening + Launch" \
  --body "$(cat <<'EOF'
## Description
Package app for web, iOS, and Android.

## Feature File
`features/week-4/pwa-capacitor.md`

## Tasks
- [ ] PWA manifest + service worker
- [ ] Offline handling (cached data)
- [ ] Capacitor iOS build
- [ ] Capacitor Android build
- [ ] App store metadata
- [ ] Push notifications (FCM) - defer if needed

## Acceptance Criteria
- [ ] PWA installs on mobile browsers
- [ ] iOS build runs on simulator
- [ ] Android build runs on emulator
- [ ] Live match works in all environments

## App Store Prep
- App icons (all sizes)
- Screenshots (phone + tablet)
- App description
- Privacy policy URL
EOF
)"

# Issue 16
gh issue create \
  --title "[P0][W4] Observability dashboards" \
  --label "type:infra,prio:P0,agent:devops" \
  --milestone "W4: Hardening + Launch" \
  --body "$(cat <<'EOF'
## Description
Production monitoring and alerting.

## Feature File
`features/week-4/observability.md`

## Tasks
- [ ] Cloud Logging setup
- [ ] Error Reporting config
- [ ] Cloud Trace for requests
- [ ] Create dashboards:
  - Error rates
  - Latency percentiles
  - AI failure rate
  - Provider mismatch alarms
  - Firestore metrics
- [ ] Error budget definition
- [ ] Alerting rules

## Acceptance Criteria
- [ ] Dashboards functional
- [ ] Alerts fire on errors
- [ ] Oncall-ready runbooks

## Key Metrics
- p50/p95/p99 latency
- Error rate < 0.1%
- AI success rate > 95%
- Firestore read cost/hour
EOF
)"

echo ""
echo "All 16 issues created successfully!"
echo ""
echo "Summary:"
echo "- Week 1 (Foundations): 4 issues"
echo "- Week 2 (Live Experience): 4 issues"
echo "- Week 3 (AI + Polish): 4 issues"
echo "- Week 4 (Hardening + Launch): 4 issues"
echo ""
echo "View issues: gh issue list"
