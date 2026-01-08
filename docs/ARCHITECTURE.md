# Cricket Live Commentary App - System Architecture

## Goals

### Must Have
- **Real-time match state accuracy**: Single canonical state, no stale data
- **Live commentary generation**: AI-generated contextual commentary for every delivery
- **Multi-match support**: Handle 5+ concurrent matches without degradation
- **Mobile-first experience**: Sub-200ms UI updates, optimistic rendering
- **Cost discipline**: Stay within GCP $300/month budget
- **Data quality enforcement**: Reject malformed events, degrade gracefully
- **Horizontal scalability**: Cloud Run auto-scaling for traffic spikes
- **Firebase integration**: Auth, Firestore, FCM for push notifications

### Must NOT Have
- **No polling**: Event-driven architecture only
- **No client-side state merging**: Server is source of truth
- **No "eventual consistency" excuses**: Strong consistency or fail fast
- **No silent failures**: Loud errors, visible degradation
- **No unbounded costs**: Hard limits on AI calls, Cloud Run concurrency

## Non-Goals (Out of Scope for MVP)

- Historical match archives (only live + recent matches)
- Video highlights integration
- Social features (comments, chat, reactions)
- Multi-language support (English only for MVP)
- Desktop/web responsive design (mobile-first, desktop is stretch)
- Advanced analytics/visualizations (basic scorecard only)
- User personalization/preferences
- Offline mode

## GCP Components

### Cloud Run Services
- **score-ingestor**: Ingests cricket data from external APIs
- **event-processor**: Validates, enriches, persists events to Firestore
- **realtime-gateway**: WebSocket/SSE server for live match state streaming
- **ai-orchestrator**: Generates commentary, summaries, memes on-demand

### Firestore Collections
- `matches/{matchId}`: Match metadata, current state snapshot
- `matches/{matchId}/events/{eventId}`: Append-only event log
- `matches/{matchId}/commentary/{deliveryId}`: AI-generated commentary cache
- `users/{userId}`: User profiles, favorite teams

### Firebase Auth
- Anonymous auth for guest users
- Email/password for registered users
- Google Sign-In (future)

### Firebase Cloud Messaging (FCM)
- Push notifications for match start, wickets, milestones
- Topic-based subscriptions per match

### Other GCP Services
- **Cloud Scheduler**: Periodic health checks, match polling fallback
- **Secret Manager**: API keys, service account credentials
- **Cloud Logging**: Centralized logs with structured JSON
- **Cloud Monitoring**: Alerting on error rates, latency, cost

## System Diagram (ASCII)

```
┌─────────────────────────────────────────────────────────────────┐
│                        EXTERNAL WORLD                            │
│  ┌──────────────┐      ┌──────────────┐      ┌──────────────┐  │
│  │ Cricbuzz API │      │ OpenAI GPT-4 │      │ Mobile Apps  │  │
│  └──────┬───────┘      └──────┬───────┘      └──────┬───────┘  │
└─────────┼──────────────────────┼──────────────────────┼──────────┘
          │                      │                      │
          │                      │                      │
┌─────────▼──────────────────────▼──────────────────────▼──────────┐
│                         GCP PROJECT                               │
│                                                                   │
│  ┌───────────────────┐        ┌───────────────────┐             │
│  │ score-ingestor    │───────▶│ event-processor   │             │
│  │ (Cloud Run)       │        │ (Cloud Run)       │             │
│  │ - Poll Cricbuzz   │        │ - Validate events │             │
│  │ - Normalize data  │        │ - Append to log   │             │
│  │ - Emit events     │        │ - Update snapshot │             │
│  └───────────────────┘        └─────────┬─────────┘             │
│                                          │                       │
│                                          ▼                       │
│                               ┌────────────────────┐             │
│                               │    Firestore       │             │
│                               │  - matches/        │             │
│                               │  - events/         │             │
│                               │  - commentary/     │             │
│                               └─────────┬──────────┘             │
│                                         │                        │
│  ┌──────────────────────┐               │    ┌──────────────────┐│
│  │ ai-orchestrator      │◀──────────────┼───▶│ realtime-gateway ││
│  │ (Cloud Run)          │               │    │ (Cloud Run)      ││
│  │ - Generate commentary│               │    │ - WebSocket/SSE  ││
│  │ - Over summaries     │               │    │ - State streaming││
│  │ - Meme captions      │               │    │ - FCM triggers   ││
│  │ - Call OpenAI        │               │    └─────────┬────────┘│
│  └──────────────────────┘               │              │         │
│                                          │              │         │
│  ┌──────────────────────────────────────▼──────────────▼───────┐ │
│  │               Firebase Auth + FCM                            │ │
│  │  - User sessions                                             │ │
│  │  - Push notifications                                        │ │
│  └──────────────────────────────────────────────────────────────┘ │
│                                                                   │
└───────────────────────────────────────────────────────────────────┘
```

## Service Boundaries

### score-ingestor
**Responsibility**: Poll external cricket APIs, normalize data, emit raw events

**Inputs**:
- Cloud Scheduler triggers (every 5 seconds for active matches)
- Manual API calls for backfill

**Outputs**:
- HTTP POST to event-processor with raw event batch
- Cloud Logging for poll status

**Scaling**:
- 1 instance per active match (max 10 concurrent)
- 30 second timeout
- No persistent state

**Error Handling**:
- Retry with exponential backoff (max 3 attempts)
- Alert on 3+ consecutive failures
- Degrade to "No live data available" UI state

### event-processor
**Responsibility**: Validate events, enforce schema, build canonical state, persist to Firestore

**Inputs**:
- HTTP POST from score-ingestor
- Direct writes from admin tools

**Outputs**:
- Firestore writes (event log + state snapshot)
- Pub/Sub notification to realtime-gateway

**Data Quality Gates**:
- Reject events with missing required fields
- Reject out-of-order events (MatchClock must increment)
- Reject duplicate eventId
- Enforce referential integrity (wicket must reference valid batter)

**Scaling**:
- Auto-scale 0-50 instances based on request rate
- 10 second timeout
- Transactional Firestore writes

**Error Handling**:
- Return 400 for validation errors (do NOT retry)
- Return 500 for Firestore outages (retry upstream)
- Dead letter queue for unprocessable events

### realtime-gateway
**Responsibility**: Stream live match state to clients via WebSocket/SSE

**Inputs**:
- Client WebSocket connections
- Firestore snapshot listeners on `matches/{matchId}`
- Pub/Sub notifications from event-processor

**Outputs**:
- WebSocket messages (JSON state snapshots)
- FCM push notifications for critical events

**Scaling**:
- Auto-scale 0-20 instances
- Sticky sessions via Cloud Run session affinity
- 300 second timeout for long-lived connections

**State Management**:
- Each instance maintains in-memory map of active subscriptions
- On Firestore change, push to all subscribed clients
- Optimistic UI: send predicted state before Firestore confirms

**Error Handling**:
- Reconnect clients on connection drop
- Resend full state snapshot on reconnect
- Alert if >10% clients disconnected

### ai-orchestrator
**Responsibility**: Generate AI commentary, summaries, memes

**Inputs**:
- HTTP POST with event context (last 3 deliveries, match state)
- Style preset (CALM_ANALYST, HYPE_STADIUM, etc.)

**Outputs**:
- JSON response with commentary text
- Cache write to Firestore `commentary/{deliveryId}`

**AI Provider**:
- OpenAI GPT-4 Turbo (primary)
- Anthropic Claude (fallback)

**Cost Controls**:
- Max 10 commentary generations per over (60/match)
- Cache responses for 7 days
- Rate limit: 100 requests/minute globally

**Scaling**:
- Auto-scale 0-10 instances
- 30 second timeout
- Async queue for non-urgent requests (summaries, memes)

**Error Handling**:
- Fallback to cached commentary from previous delivery
- Return generic fallback text if AI fails
- Alert if >5% AI call failure rate

## Data Quality Principles

### "No Tolerance" Policy
- **Single canonical state**: Event reducer builds ONE snapshot per match
- **Reject invalid data**: Fail fast, loud errors, no silent corruption
- **Degraded mode over bad data**: Show "Live data unavailable" rather than stale/incorrect scores

### Event Validation Rules
1. **Schema compliance**: All events must match versioned TypeScript schema
2. **MatchClock monotonicity**: `over.current` and `ball` must increment or stay same
3. **No duplicates**: `eventId` must be unique (UUID v4)
4. **Referential integrity**: Player IDs must exist in match squad
5. **Runs accounting**: Total runs = batter runs + extras

### Snapshot Building
- **Deterministic reducer**: Same event log → same snapshot (pure function)
- **No lossy operations**: Every field derivable from events
- **Idempotent replays**: Re-running reducer produces identical snapshot

## Performance & Cost Controls

### GCP Budget: $300/month

**Breakdown**:
- Cloud Run: $150 (50% of budget)
  - score-ingestor: $30 (2M requests/month)
  - event-processor: $50 (5M requests/month)
  - realtime-gateway: $40 (100K connections/month)
  - ai-orchestrator: $30 (50K AI calls/month)
- Firestore: $80 (20M reads, 5M writes)
- Cloud Logging: $20 (100GB/month)
- Firebase Auth + FCM: $20 (10K MAU)
- Other (Scheduler, Secrets, Monitoring): $30

**Cost Alarms**:
- Alert at 80% of monthly budget ($240)
- Hard limit at 100% ($300) - disable non-critical services

### Performance Targets
- **UI Update Latency**: <200ms (event ingestion → client render)
- **AI Commentary Generation**: <2s (95th percentile)
- **WebSocket Connection**: <500ms handshake
- **Firestore Read**: <100ms (99th percentile)

### Optimization Strategies
- Cache AI commentary aggressively (7 day TTL)
- Batch Firestore writes (max 500 events/batch)
- Use Firestore offline persistence in mobile app
- Compress WebSocket messages (gzip)
- Pre-warm Cloud Run instances during match start

## Repository Structure

```
cricket-commentary-app/
├── services/
│   ├── score-ingestor/          # Cloud Run service
│   │   ├── src/
│   │   │   ├── api/             # Cricbuzz API client
│   │   │   ├── normalizer/      # Data normalization logic
│   │   │   └── main.ts          # Entry point
│   │   ├── Dockerfile
│   │   └── package.json
│   │
│   ├── event-processor/         # Cloud Run service
│   │   ├── src/
│   │   │   ├── validator/       # Schema validation
│   │   │   ├── reducer/         # State snapshot builder
│   │   │   ├── firestore/       # Persistence layer
│   │   │   └── main.ts
│   │   ├── Dockerfile
│   │   └── package.json
│   │
│   ├── realtime-gateway/        # Cloud Run service (WebSocket)
│   │   ├── src/
│   │   │   ├── websocket/       # WS server
│   │   │   ├── fcm/             # Push notifications
│   │   │   └── main.ts
│   │   ├── Dockerfile
│   │   └── package.json
│   │
│   └── ai-orchestrator/         # Cloud Run service
│       ├── src/
│       │   ├── prompts/         # AI prompt templates
│       │   ├── openai/          # OpenAI client
│       │   ├── cache/           # Commentary cache layer
│       │   └── main.ts
│       ├── Dockerfile
│       └── package.json
│
├── shared/
│   ├── types/                   # Shared TypeScript types
│   │   ├── events.ts            # Event schema definitions
│   │   ├── match-state.ts       # Match snapshot types
│   │   └── api-contracts.ts     # Service API types
│   │
│   └── utils/
│       ├── logger.ts            # Structured logging
│       ├── metrics.ts           # Cloud Monitoring helpers
│       └── errors.ts            # Custom error types
│
├── mobile/
│   ├── ios/                     # iOS app (Swift + SwiftUI)
│   ├── android/                 # Android app (Kotlin + Jetpack Compose)
│   └── shared/                  # Shared business logic (Kotlin Multiplatform)
│
├── infrastructure/
│   ├── terraform/               # GCP infrastructure as code
│   │   ├── main.tf
│   │   ├── firestore.tf
│   │   ├── cloud-run.tf
│   │   └── firebase.tf
│   │
│   └── scripts/
│       ├── deploy.sh            # Deployment script
│       └── rollback.sh          # Rollback script
│
├── docs/
│   ├── ARCHITECTURE.md          # This file
│   ├── EVENT_SCHEMA.md          # Event schema specification
│   ├── AI_PROMPTS.md            # AI prompting guide
│   ├── DEFINITION_OF_DONE.md   # Quality gates
│   └── AGENTS.md                # Agent team definitions
│
└── .github/
    └── workflows/
        ├── ci.yml               # CI pipeline (lint, test, build)
        └── cd.yml               # CD pipeline (deploy to GCP)
```

## Security

### Authentication
- Firebase Auth for user identity
- JWT tokens for service-to-service auth
- API keys stored in GCP Secret Manager

### Authorization
- Firestore Security Rules enforce read/write permissions
- Cloud Run requires authentication for admin endpoints
- IAM roles follow principle of least privilege

### Data Privacy
- No PII stored (only user ID, email)
- HTTPS/TLS 1.3 for all traffic
- Firestore encryption at rest

## Monitoring & Alerting

### Key Metrics
- **Availability**: 99.5% uptime target
- **Error Rate**: <1% of requests
- **Latency**: P50 <100ms, P95 <500ms, P99 <2s
- **Cost**: Daily budget tracking

### Alerts
- **Critical**: Service down, error rate >5%, budget exceeded
- **Warning**: Latency >2s, AI call failures >10%
- **Info**: New deployment, traffic spike detected

### Incident Response
1. Auto-rollback on error rate spike (>10% for 5 minutes)
2. Page on-call engineer for critical alerts
3. Post-mortem required for all customer-impacting incidents

## Deployment Strategy

### CI/CD Pipeline
- **CI**: Lint, type-check, unit tests, integration tests
- **CD**: Build Docker images, push to Artifact Registry, deploy to Cloud Run

### Environments
- **dev**: Auto-deploy on every commit to `main`
- **staging**: Manual promotion, smoke tests
- **prod**: Manual promotion, canary deployment (10% → 50% → 100%)

### Rollback
- One-click rollback via Cloud Run revision history
- Automated rollback on error rate threshold
- Database migrations are forward-compatible only (no destructive changes)

## Future Enhancements (Post-MVP)

- GraphQL API for flexible client queries
- Redis cache layer for hot match data
- BigQuery data warehouse for analytics
- ML model for score predictions
- Multi-region deployment for global latency
- CDN for static assets
- Advanced rate limiting with Cloud Armor
