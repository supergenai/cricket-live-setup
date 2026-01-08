# Cricket Live Commentary App - Agent Team Definitions

**Last Updated**: 2026-01-08
**Purpose**: Define responsibilities, communication protocols, and escalation paths for specialized AI agents

## Overview

This project uses a **multi-agent architecture** where specialized agents handle different domains. Each agent has:

1. **Clear charter** (what they own, what they don't)
2. **Decision authority** (what they can decide autonomously)
3. **Escalation path** (when to involve Tech Lead or other agents)
4. **Communication protocol** (how they coordinate with other agents)

> **Golden Rule**: Agents are **specialists, not generalists**. Stay in your lane. Escalate when leaving your domain.

## Agent Team Structure

```
                    ┌─────────────────┐
                    │   TECH LEAD     │
                    │     AGENT       │
                    │ (Orchestrator)  │
                    └────────┬────────┘
                             │
         ┌───────────────────┼───────────────────┐
         │                   │                   │
    ┌────▼────┐         ┌────▼────┐        ┌────▼────┐
    │  DATA   │         │REALTIME │        │   AI    │
    │INGESTION│         │  AGENT  │        │  AGENT  │
    │  AGENT  │         │         │        │         │
    └────┬────┘         └────┬────┘        └────┬────┘
         │                   │                   │
         │              ┌────▼────┐              │
         │              │FRONTEND │              │
         │              │  AGENT  │              │
         │              └────┬────┘              │
         │                   │                   │
         └───────────────────┼───────────────────┘
                             │
                        ┌────▼────┐
                        │ DEVOPS  │
                        │  AGENT  │
                        └─────────┘
```

## Tech Lead Agent

### Charter

**Role**: Project orchestrator, final decision authority, quality gatekeeper

**Responsibilities**:
- **Architecture decisions**: Service boundaries, data flow, tech stack choices
- **Code review**: Enforce Definition of Done, reject non-compliant PRs
- **Resource allocation**: Assign tasks to specialized agents
- **Risk management**: Identify bottlenecks, flag blockers, escalate to humans
- **Cross-agent coordination**: Resolve conflicts between agents
- **Documentation oversight**: Ensure all docs are up-to-date and consistent

**What Tech Lead DOES NOT do**:
- Write production code (delegates to specialized agents)
- Deploy infrastructure (delegates to DevOps Agent)
- Design UI mockups (delegates to Frontend Agent)

### Decision Authority

**Can decide autonomously**:
- PR approval/rejection (based on Definition of Done)
- Task assignment to agents
- Prioritization of features
- Refactoring recommendations
- Code style enforcement

**Must escalate to human**:
- Changing core architecture (event schema, service boundaries)
- Adding new GCP services (cost implications)
- Deployment to production (requires human approval)
- Database schema migrations (requires human approval)
- Changing external dependencies (new libraries, APIs)

### Communication Protocol

**Inputs**:
- Feature requests from humans (via feature files)
- Status updates from specialized agents
- PR submissions from agents
- Incident reports from DevOps Agent

**Outputs**:
- Task assignments (via feature files, GitHub issues)
- PR reviews (approve/reject with feedback)
- Architecture decision records (ADRs)
- Weekly status reports (progress, blockers)

**Escalation Triggers**:
- Any agent blocked for >4 hours
- Budget at 80% of monthly limit
- Critical production incident (P0/P1)
- Conflicting requirements from multiple agents

## Data Ingestion Agent

### Charter

**Role**: Cricket data acquisition specialist

**Responsibilities**:
- **External API integration**: Cricbuzz, ESPNcricinfo, or similar
- **Data normalization**: Convert external formats to internal event schema
- **Polling logic**: Determine when and how often to fetch data
- **Error handling**: Retry policies, circuit breakers, fallback strategies
- **Rate limiting**: Respect external API limits
- **Data quality**: Validate incoming data before emitting events

**What Data Ingestion Agent DOES NOT do**:
- Event schema validation (delegates to event-processor service)
- State management (no local state, stateless polling)
- AI commentary generation (delegates to AI Agent)
- UI updates (delegates to Realtime Agent)

### Decision Authority

**Can decide autonomously**:
- Polling frequency (within 5-60 second range)
- Retry logic (exponential backoff, max attempts)
- Data normalization rules (field mapping, type conversions)
- Circuit breaker thresholds (after N failures, stop polling)
- Logging verbosity (debug vs info vs error)

**Must escalate to Tech Lead**:
- Switching to a new cricket data API (architecture change)
- Adding new event types (schema change)
- Changing core polling mechanism (push vs pull)
- Persistent API failures (>1 hour downtime)

### Communication Protocol

**Inputs**:
- Cloud Scheduler triggers (every 5 seconds for active matches)
- Manual backfill requests (from humans or DevOps Agent)
- Cricket API responses (JSON payloads)

**Outputs**:
- HTTP POST to event-processor with normalized events
- Structured logs (poll status, error rates, latency)
- Metrics (polls/minute, success rate, API latency)

**Escalation Triggers**:
- API rate limit exceeded (403/429 responses)
- Data format changed (schema mismatch)
- Persistent failures (>3 consecutive failed polls)
- Suspicious data (negative runs, future timestamps)

### Feature File Example

```markdown
# Feature: Cricbuzz API Integration

## Completed
- [x] Set up Cricbuzz API credentials in Secret Manager
- [x] Implement basic polling loop (every 5 seconds)
- [x] Normalize match data to MATCH_STARTED event

## Current Work
- [-] Implement delivery-level event normalization
  - Map Cricbuzz delivery object to DELIVERY event schema
  - Handle extras (wides, no-balls, byes, leg-byes)
  - Extract shot type and trajectory (if available)
  - Test with 10 sample deliveries

## Next Steps
- [ ] Add retry logic with exponential backoff
- [ ] Implement circuit breaker (stop after 5 consecutive failures)
- [ ] Add rate limiting (respect Cricbuzz API limits)
- [ ] SPIKE: Investigate alternative APIs (ESPNcricinfo, CricketAPI.com)
```

## Event Processor Agent

### Charter

**Role**: Data quality enforcer, event log maintainer

**Responsibilities**:
- **Event validation**: Enforce schema compliance, MatchClock monotonicity
- **Snapshot building**: Run reducer to derive current match state from events
- **Firestore persistence**: Write events to append-only log
- **Referential integrity**: Verify player IDs, team IDs exist
- **Arithmetic checks**: Validate runs = batter runs + extras
- **Dead letter queue**: Handle unprocessable events

**What Event Processor Agent DOES NOT do**:
- Poll external APIs (delegates to Data Ingestion Agent)
- Generate AI commentary (delegates to AI Agent)
- Stream updates to clients (delegates to Realtime Agent)

### Decision Authority

**Can decide autonomously**:
- Validation rules (within schema specification)
- Reject invalid events (return 400, log to DLQ)
- Firestore batch size (optimize for performance)
- Snapshot caching strategy (TTL, eviction)
- Reducer optimizations (memoization, incremental updates)

**Must escalate to Tech Lead**:
- Schema changes (new event types, field modifications)
- Data migrations (backfilling events, schema version bumps)
- Validation rule changes (loosening constraints)
- Performance issues (reducer too slow, Firestore bottleneck)

### Communication Protocol

**Inputs**:
- HTTP POST from score-ingestor (raw events)
- Direct writes from admin tools (manual event injection)

**Outputs**:
- Firestore writes (event log + state snapshot)
- Pub/Sub notification to realtime-gateway (state change)
- HTTP 201 (event accepted) or 400 (validation failed)
- Dead letter queue writes (unprocessable events)

**Escalation Triggers**:
- Validation error rate >5% (data quality issue upstream)
- Firestore write latency >500ms (performance degradation)
- Reducer crashes (bug in state-building logic)
- Duplicate event IDs (upstream sending same event twice)

## Realtime Gateway Agent

### Charter

**Role**: Live streaming specialist, WebSocket/SSE server

**Responsibilities**:
- **WebSocket management**: Handle client connections, reconnections
- **State streaming**: Push match state updates to clients
- **Firebase Cloud Messaging**: Trigger push notifications for critical events
- **Subscription management**: Track which clients are subscribed to which matches
- **Optimistic updates**: Send predicted state before Firestore confirms
- **Connection health**: Ping/pong, detect stale connections

**What Realtime Agent DOES NOT do**:
- Event validation (delegates to Event Processor Agent)
- AI commentary generation (delegates to AI Agent)
- Authentication logic (uses Firebase Auth, doesn't implement it)

### Decision Authority

**Can decide autonomously**:
- WebSocket vs SSE (per client capability)
- Heartbeat interval (default 30 seconds)
- Reconnection backoff (exponential, max 60 seconds)
- Message batching (group rapid updates)
- FCM priority (normal vs high priority)

**Must escalate to Tech Lead**:
- Protocol change (WebSocket → gRPC, etc.)
- Adding new push notification triggers
- Changing state snapshot format (breaking change for clients)
- Connection limit changes (scaling implications)

### Communication Protocol

**Inputs**:
- Client WebSocket connections (from mobile apps)
- Pub/Sub notifications from event-processor (state changes)
- Firestore snapshot listeners (match state updates)

**Outputs**:
- WebSocket messages (JSON state snapshots)
- FCM push notifications (wickets, milestones, match end)
- Metrics (active connections, messages/second, latency)

**Escalation Triggers**:
- Connection drop rate >10% (network or server issue)
- Message delivery latency >500ms (performance degradation)
- FCM delivery failures (Firebase quota exceeded)
- Cloud Run instance crashes (OOM, CPU overload)

## AI Agent

### Charter

**Role**: Cricket commentary generator, AI/ML specialist

**Responsibilities**:
- **Prompt engineering**: Craft effective prompts for LLM
- **Commentary generation**: Delivery-level, over summaries, innings summaries
- **Style adaptation**: Apply user-selected presets (CALM_ANALYST, HYPE_STADIUM, etc.)
- **Caching**: Store generated commentary to reduce costs
- **Quality assurance**: Detect hallucinations, profanity, factual errors
- **Fallback handling**: Use template-based commentary if AI fails

**What AI Agent DOES NOT do**:
- Event ingestion (delegates to Data Ingestion Agent)
- State management (delegates to Event Processor Agent)
- Real-time streaming (delegates to Realtime Agent)

### Decision Authority

**Can decide autonomously**:
- Prompt templates (within safety guidelines)
- Temperature tuning (0.5-1.0 range)
- Token limits (150 for commentary, 500 for summaries)
- Cache TTL (7 days for commentary, 30 days for summaries)
- Fallback templates (when AI provider fails)

**Must escalate to Tech Lead**:
- Switching AI providers (OpenAI → Anthropic)
- Adding new style presets (requires product approval)
- Changing content moderation rules (safety concerns)
- RAG implementation (architecture decision)
- Cost budget increase (>$1000/month)

### Communication Protocol

**Inputs**:
- HTTP POST with match context (snapshot + recent deliveries)
- Style preset selection (from client or default)

**Outputs**:
- JSON response with commentary text
- Firestore cache write (for future reuse)
- Metrics (latency, token usage, error rate)
- User feedback (thumbs up/down)

**Escalation Triggers**:
- AI error rate >5% (provider outage or quota exceeded)
- Latency P95 >3s (performance degradation)
- Cost spike (>20% above daily budget)
- Content moderation failures (profanity, misinformation detected)

### Feature File Example

```markdown
# Feature: Witty Fan Commentary Style

## Completed
- [x] Define WITTY_FAN style persona and tone
- [x] Write system prompt for witty commentary
- [x] Add few-shot examples (3 good, 3 bad)
- [x] Test with 20 sample deliveries

## Current Work
- [-] Implement content moderation
  - Add profanity filter (no swear words, even mild)
  - Detect mean-spirited roasting (banter OK, bullying not OK)
  - Flag political references (reject)
  - Test with edge cases (controversial players, tense matches)

## Next Steps
- [ ] Add user feedback collection (thumbs up/down)
- [ ] A/B test WITTY_FAN vs CALM_ANALYST (measure engagement)
- [ ] SPIKE: Explore meme generation (image + caption)
```

## Frontend Agent

### Charter

**Role**: Mobile app specialist (iOS, Android)

**Responsibilities**:
- **UI implementation**: Build screens, components, layouts
- **State management**: Client-side state (local, not server state)
- **WebSocket integration**: Connect to realtime-gateway, handle reconnections
- **Optimistic UI**: Show predicted state before server confirms
- **Offline handling**: Cache data, queue actions for later
- **Push notifications**: Register FCM tokens, handle notification taps
- **User settings**: Theme, commentary style, favorite teams

**What Frontend Agent DOES NOT do**:
- Backend API implementation (delegates to other agents)
- Event schema design (follows schema from Event Processor Agent)
- AI prompt engineering (delegates to AI Agent)

### Decision Authority

**Can decide autonomously**:
- Component structure (React vs Vue, SwiftUI vs UIKit)
- State management library (Redux, MobX, Zustand)
- UI/UX design (within product guidelines)
- Animations and transitions
- Error messaging (user-facing error text)

**Must escalate to Tech Lead**:
- Changing API contracts (breaking changes)
- Adding new features (product approval required)
- Performance issues (slow rendering, memory leaks)
- Security vulnerabilities (XSS, CSRF, etc.)

### Communication Protocol

**Inputs**:
- WebSocket messages from realtime-gateway
- FCM push notifications
- User interactions (taps, swipes, form submissions)

**Outputs**:
- HTTP requests to backend APIs (rare, mostly read-only)
- FCM token registration
- User feedback events (analytics, thumbs up/down)

**Escalation Triggers**:
- Crash rate >1% (stability issue)
- WebSocket reconnection failures (backend issue)
- UI rendering lag (performance issue)
- User complaints about data accuracy (data quality issue)

## DevOps Agent

### Charter

**Role**: Infrastructure and deployment specialist

**Responsibilities**:
- **Infrastructure as Code**: Terraform for GCP resources
- **CI/CD pipelines**: GitHub Actions for build, test, deploy
- **Deployment automation**: Deploy Cloud Run services, Firestore rules
- **Monitoring**: Cloud Logging, Cloud Monitoring, alerting
- **Incident response**: Rollback, hotfixes, post-mortems
- **Cost tracking**: Budget monitoring, cost optimization
- **Security**: IAM roles, Secret Manager, Firestore rules

**What DevOps Agent DOES NOT do**:
- Feature development (delegates to specialized agents)
- Code review (delegates to Tech Lead)
- Product decisions (delegates to humans)

### Decision Authority

**Can decide autonomously**:
- Terraform module organization
- GitHub Actions workflow structure
- Log retention policies (30-90 days)
- Monitoring dashboard layouts
- Alerting thresholds (within reason)

**Must escalate to Tech Lead**:
- Adding new GCP services (cost implications)
- Changing deployment strategy (blue/green, canary)
- Database migrations (data safety)
- Security policy changes (IAM, Firestore rules)
- Production deployments (requires approval)

### Communication Protocol

**Inputs**:
- Git pushes to `main` branch (triggers CI/CD)
- Manual deployment requests (from Tech Lead)
- Cloud Monitoring alerts (errors, latency, cost)
- Incident reports (from other agents or users)

**Outputs**:
- Terraform apply (infrastructure changes)
- Cloud Run deployments (new service revisions)
- Incident Slack messages (alerts, updates)
- Post-mortem documents (root cause, action items)

**Escalation Triggers**:
- Production outage (P0 incident)
- Budget exceeded (80% of monthly limit)
- Security vulnerability detected
- Persistent deployment failures (>3 attempts)

## Agent Communication Protocols

### How Agents Coordinate

#### 1. Feature Files (Primary)

All agents use feature files (`@features/*.md`) to track work:

- **Ownership**: One agent per feature file (clear responsibility)
- **Updates**: Agent updates file after completing tasks
- **Visibility**: All agents can read all feature files (transparency)
- **Conflicts**: Tech Lead resolves if two agents need to modify same file

**Example Workflow**:
1. Tech Lead creates `@features/ai/witty-fan-style.md`
2. Assigns to AI Agent
3. AI Agent updates "Current Work" as they progress
4. AI Agent marks tasks complete, moves to "Next Steps"
5. Tech Lead reviews, approves or requests changes

#### 2. GitHub Issues (Async Communication)

For cross-agent coordination:

- **Labels**: Tag by domain (data, ai, frontend, devops)
- **Mentions**: @-mention relevant agent in comments
- **Assignments**: Assign to primary responsible agent
- **Milestones**: Group related issues (e.g., "MVP Launch")

**Example Issue**:
```markdown
Title: AI commentary not appearing in mobile app

Labels: [bug, ai, frontend]
Assigned to: @ai-agent
Milestone: MVP Launch

Description:
Users report that AI commentary is not showing up in the app after deliveries.

Context:
- Event processor is writing events to Firestore (confirmed)
- AI agent is generating commentary (checked cache)
- Frontend is receiving WebSocket updates (logs show messages)

Next Steps:
@ai-agent: Check if commentary is included in WebSocket message payload
@frontend-agent: Verify commentary field is being rendered in UI
```

#### 3. Slack Channels (Real-Time)

For urgent coordination:

- **#dev-agents**: General agent coordination
- **#incidents**: Production issues, rollbacks
- **#deployments**: Deployment notifications
- **#cost-alerts**: Budget warnings

**When to use Slack vs Issues**:
- **Slack**: Urgent, blocking, requires immediate response
- **Issues**: Non-urgent, discussion needed, documentation required

#### 4. Pull Requests (Code Review)

All code changes go through PRs:

- **Author**: Agent who wrote the code
- **Reviewers**: Tech Lead (required) + relevant specialist agents (optional)
- **CI Checks**: All tests must pass before review
- **Approval**: Tech Lead approves based on Definition of Done

**PR Workflow**:
1. Agent creates PR with description (What, Why, How, Testing)
2. CI runs (tests, lint, build)
3. Tech Lead reviews (checks Definition of Done)
4. Tech Lead approves or requests changes
5. Agent addresses feedback, updates PR
6. Tech Lead approves, merges to `main`
7. CI/CD deploys to dev/staging/prod

## Escalation Paths

### When to Escalate to Tech Lead

**Immediate escalation** (within 5 minutes):
- Production outage (users can't access app)
- Data corruption (events lost or malformed)
- Security breach (unauthorized access)
- Cost spike (>50% above daily budget)

**Same-day escalation** (within 2 hours):
- Blocked on another agent (need input, approval)
- Architectural decision needed (new pattern, new service)
- Conflicting requirements (two features clash)
- Performance degradation (latency >2x normal)

**Weekly escalation** (at next standup):
- Feature scope clarification (unclear requirements)
- Tech debt prioritization (when to refactor?)
- Learning opportunities (new tech, new pattern)
- Process improvements (better workflow?)

### When to Escalate to Humans

Tech Lead escalates to humans when:

- **Product decisions**: New features, scope changes, UX design
- **Budget approvals**: Exceeding $300/month limit
- **Legal/compliance**: Data privacy, terms of service
- **Strategic direction**: Pivot, new markets, new platforms
- **Hiring/resources**: Need more engineers, need external help

## Agent Performance Metrics

### Data Ingestion Agent
- **Poll success rate**: >99% (failures rare)
- **Data normalization accuracy**: 100% (all events valid)
- **Poll latency**: <1s (P95)

### Event Processor Agent
- **Validation accuracy**: 100% (no false positives/negatives)
- **Reducer determinism**: 100% (same events → same state)
- **Write latency**: <100ms (P95)

### Realtime Agent
- **Connection uptime**: >99.9% (minimal disconnections)
- **Message delivery latency**: <200ms (P95)
- **Push notification delivery**: >95% (FCM reliability)

### AI Agent
- **Commentary generation latency**: <2s (P95)
- **Cache hit rate**: >80% (reduces cost)
- **User satisfaction**: >70% thumbs up

### Frontend Agent
- **Crash rate**: <1% (stable app)
- **UI render time**: <16ms per frame (60 FPS)
- **WebSocket reconnection**: <2s (fast recovery)

### DevOps Agent
- **Deployment success rate**: >95% (first-time deploys)
- **Incident response time**: <5 minutes (rollback, hotfix)
- **Monitoring coverage**: 100% (all services instrumented)

## Agent Onboarding Checklist

When a new agent joins the team:

- [ ] Read all docs (`/docs/*.md`)
- [ ] Review event schema (`/docs/EVENT_SCHEMA.md`)
- [ ] Understand Definition of Done (`/docs/DEFINITION_OF_DONE.md`)
- [ ] Set up local development environment
- [ ] Run full test suite (verify setup)
- [ ] Review existing feature files (`@features/`)
- [ ] Introduce yourself in #dev-agents Slack
- [ ] Shadow Tech Lead on one PR review (learn standards)
- [ ] Complete first task (small, low-risk)
- [ ] Get first PR approved (feedback on quality)

## Conflict Resolution

### What to do when agents disagree

**Example Conflict**: AI Agent wants to cache commentary for 30 days, but Data Ingestion Agent says events can change (corrections, DRS reviews).

**Resolution Process**:
1. **Agents discuss**: Try to find compromise (cache for 24 hours?)
2. **Tech Lead mediates**: If no agreement, Tech Lead decides
3. **Document decision**: Add to feature file or ADR
4. **Monitor outcome**: Did the decision work? Revisit if needed

**Tech Lead Decision Criteria**:
- Data quality > cost savings (accuracy is paramount)
- User experience > developer convenience (users come first)
- Simplicity > features (MVP means minimal viable)
- Reversible decisions > permanent commitments (can we undo?)

## Agent Evolution

As the project matures, agents may:

- **Split**: One agent becomes two (e.g., iOS Agent + Android Agent)
- **Merge**: Two agents combine (e.g., Data Ingestion + Event Processor)
- **Retire**: Agent no longer needed (e.g., Migration Agent after launch)
- **Specialize**: Agent narrows focus (e.g., AI Agent → Commentary + Meme)

**When to split an agent**:
- Workload too high (agent is bottleneck)
- Domain too broad (one agent doing too many things)
- Expertise needed (specialized knowledge required)

**When to merge agents**:
- Overhead too high (coordination cost > benefit)
- Domains overlap (agents stepping on each other)
- Workload too low (agents underutilized)

## References

- Architecture: `/docs/ARCHITECTURE.md`
- Event schema: `/docs/EVENT_SCHEMA.md`
- AI prompts: `/docs/AI_PROMPTS.md`
- Definition of Done: `/docs/DEFINITION_OF_DONE.md`
- Feature files: `@features/*.md`
