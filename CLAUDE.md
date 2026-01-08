# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Execution Model

**ALL implementation work MUST be delegated to subagents via the Task tool.**

Main Claude orchestrates and reviews; subagents execute. This ensures:
- Parallel execution where tasks are independent
- Specialized agents for specific domains
- Clear ownership and accountability

```
Main Claude (Tech Lead)
    ├── Task: Data Ingestion Agent
    ├── Task: Realtime Agent
    ├── Task: AI Agent
    ├── Task: Frontend Agent
    └── Task: DevOps Agent
```

## Quick Start

```bash
# Bootstrap the project
chmod +x setup.sh && ./setup.sh

# Then in ~/Projects/cricket-live:
pnpm install           # Install dependencies
pnpm build             # Build all packages
pnpm dev               # Start dev servers
pnpm test              # Run all tests
pnpm test:unit         # Unit tests only
pnpm typecheck         # Type checking
pnpm lint              # Linting
pnpm deploy:dev        # Deploy to dev
```

## Architecture Overview

Event-driven, functional core / imperative shell:

```
Provider API → score-ingestor → event-processor → Firestore
                                       ↓
                              ai-orchestrator → commentary
                                       ↓
                              realtime-gateway → clients (SSE)
```

### Services (Cloud Run)
| Service | Purpose | Owner |
|---------|---------|-------|
| `score-ingestor` | Poll provider, normalize events | Data Agent |
| `event-processor` | Validate, persist, derive milestones | Data Agent |
| `realtime-gateway` | SSE subscriptions for clients | Realtime Agent |
| `ai-orchestrator` | LLM prompts, strict JSON outputs | AI Agent |

### Packages (Pure Functions)
| Package | Purpose |
|---------|---------|
| `@cricket-live/domain` | Event schema, codecs, `applyEvent` reducer (NO I/O) |
| `@cricket-live/infra` | Config, logging, HTTP client |
| `@cricket-live/ui-kit` | Shared React components |

## Agent Team

### Tech Lead Agent (Main Claude)
**Charter**: Architecture coherence, performance, reliability, cost envelope

Responsibilities:
- Orchestrate work via subagents
- Enforce "no bloat" - only ship needed code
- Require functional core purity + tests
- Gate merges with review checklist
- Monitor GCP spend against $300 budget

### Data Ingestion Agent
**Charter**: Provider adapters, polling, retries, degraded mode

Triggers:
- `features/week-1/score-provider-adapter.md`
- `features/week-2/event-processor.md`

### Realtime Agent
**Charter**: SSE gateway, Firestore subscriptions, backpressure

Triggers:
- `features/week-2/realtime-gateway.md`
- `features/week-2/chat-room.md`

### AI Agent
**Charter**: Prompt templates, JSON parsing, safety, throttling

Triggers:
- `features/week-3/ai-orchestrator.md`
- `features/week-3/ai-triggers.md`

### Frontend Agent
**Charter**: Live match UI, chat UI, PWA + Capacitor

Triggers:
- `features/week-2/web-app-live-match.md`
- `features/week-3/style-preset-selector.md`
- `features/week-4/pwa-capacitor.md`

### DevOps Agent
**Charter**: Cloud Run deploys, secrets, CI, Firestore rules

Triggers:
- `features/week-1/gcp-bootstrap.md`
- `features/week-4/observability.md`

## Code Review Checklist (NON-NEGOTIABLE)

Every PR must pass these gates:

- [ ] New module proves it's used (imports traced)
- [ ] Domain logic is pure and tested
- [ ] No speculative abstractions
- [ ] No new dependencies without justification
- [ ] All external I/O behind small interfaces
- [ ] Logs + correlation IDs for all requests
- [ ] Firestore read amplification checked
- [ ] AI cost bounded (tokens/minute cap)

## Feature File Format

Track work in `/features/` using this structure:

```markdown
# [Feature Name]

[Brief description]

## Completed
- [x] Completed task

## Current Work
- [-] In-progress task
  - Implementation details

## Next Steps
- [ ] Upcoming task
- [ ] SPIKE: Research task that outputs more tasks
```

## DSL Reference (for guardrails)

Priority: 🔴 CRITICAL | 🟡 IMPORTANT | 🟢 RECOMMENDED
Actions: ✅ DO | ❌ DON'T
Logic: `&` AND | `|` OR | `~` NOT | `->` IMPLIES

## Implementation Defaults

- **Language**: TypeScript everywhere
- **Runtime**: Node 20 on Cloud Run
- **Client**: React + Vite PWA
- **Realtime**: SSE (simple, scalable)
- **Validation**: AJV for JSON schema
- **State**: `applyEvent(state, event)` is the ONLY way to mutate match snapshot

## Firestore Layout

```
/matches/{matchId}                    # Snapshot doc
/matches/{matchId}/events/{eventId}   # Append-only log
/matches/{matchId}/commentary/{id}    # AI-generated
/matches/{matchId}/chat/{messageId}   # User messages
```

## Event Schema Version

Current: `1.0`

See `docs/EVENT_SCHEMA.md` for full specification.

## AI Style Presets

- `CALM_ANALYST` - Measured, analytical tone
- `HYPE_STADIUM` - Energetic, exclamatory
- `WITTY_FAN` - Tongue-in-cheek, playful
- `DRY_STATISTICIAN` - Facts-focused, minimal flair

## Cost Controls (GCP $300 Budget)

- Cloud Run: min instances = 0 (scale-to-zero)
- Firestore: One snapshot doc + append-only events (avoid read amplification)
- AI: Generate commentary only on key events, cap tokens/minute per match
- Chat: Rate limits per user

---

## Headless Agent System (Mac Mini)

Autonomous agents run 24/7 on a Mac Mini for continuous development.

### Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Mac Mini (Always On)                      │
├─────────────────────────────────────────────────────────────┤
│  ┌──────────────┐   ┌──────────────┐   ┌──────────────┐    │
│  │ Tech Lead    │   │ Project Mgr  │   │ Worker Pool  │    │
│  │ (hourly)     │   │ (2x daily)   │   │ (on-demand)  │    │
│  └──────────────┘   └──────────────┘   └──────────────┘    │
│                            │                                 │
│                   GitHub Issues (State)                      │
│                            │                                 │
│                      Slack (Alerts)                          │
└─────────────────────────────────────────────────────────────┘
```

### Agent Schedules

| Agent | Schedule | Purpose |
|-------|----------|---------|
| Tech Lead | Hourly | PR review, architecture checks, dispatch workers |
| PM Standup | 9am, 5pm | Progress reports, blocker identification |
| PM Weekly | Friday 5pm | Weekly summary, milestone tracking |
| Workers | On-demand | Implement features (dispatched by Tech Lead) |

### Setup on Mac Mini

```bash
# 1. Clone this repo
git clone https://github.com/YOUR_ORG/cricket-live-setup.git
cd cricket-live-setup

# 2. Run setup (interactive)
chmod +x agents/headless/setup-mac-mini.sh
./agents/headless/setup-mac-mini.sh

# 3. Verify agents are running
launchctl list | grep cricket
```

### Manual Commands

```bash
# Run Tech Lead now
~/cricket-agents/tech-lead.sh

# Generate standup report
~/cricket-agents/project-manager.sh standup

# Dispatch specific issue to worker
~/cricket-agents/dispatch-worker.sh --agent frontend --issue 7

# Process all unassigned P0 issues
~/cricket-agents/run-all-workers.sh
```

### Monitoring

```bash
# View agent logs
tail -f ~/cricket-agents/logs/techlead.out
tail -f ~/cricket-agents/logs/pm.out
tail -f ~/cricket-agents/logs/workers.log

# Check launchd status
launchctl list | grep cricket
```

### Communication

- **State**: GitHub Issues (single source of truth)
- **Alerts**: Slack webhook for blockers, failures, completions
- **Reports**: Auto-created GitHub Issues for standups/weeklies

### Environment Variables (Required)

```bash
export CRICKET_PROJECT_ROOT="$HOME/Projects/cricket-live"
export CRICKET_GITHUB_REPO="your-org/cricket-live"
export SLACK_WEBHOOK_URL="https://hooks.slack.com/services/XXX"
export ANTHROPIC_API_KEY="sk-ant-..."
```

See `agents/headless/README.md` for full documentation.
