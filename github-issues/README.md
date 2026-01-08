# GitHub Issues for Cricket Live Commentary App

## Quick Start

```bash
# Ensure gh CLI is authenticated
gh auth login

# Create all issues at once
chmod +x create-issues.sh && ./create-issues.sh
```

## Issue Overview

| # | Title | Week | Priority | Owner |
|---|-------|------|----------|-------|
| 1 | Domain package (schema + codecs + reducer) | W1 | P0 | Tech Lead |
| 2 | GCP bootstrap (Cloud Run, Firestore, CI) | W1 | P0 | DevOps |
| 3 | Score provider adapter (mock first) | W1 | P0 | Data |
| 4 | Coding standards + repo guardrails | W1 | P0 | Tech Lead |
| 5 | event-processor service | W2 | P0 | Data |
| 6 | realtime-gateway (SSE) | W2 | P0 | Realtime |
| 7 | Web app live match screen | W2 | P0 | Frontend |
| 8 | Chat room MVP | W2 | P0 | Realtime |
| 9 | ai-orchestrator service | W3 | P0 | AI |
| 10 | AI triggers + throttling | W3 | P0 | AI |
| 11 | Style preset selector | W3 | P0 | Frontend |
| 12 | Login gating | W3 | P1 | Frontend |
| 13 | Load + soak tests | W4 | P0 | DevOps |
| 14 | Security + privacy review | W4 | P0 | Tech Lead |
| 15 | PWA + Capacitor packaging | W4 | P0 | Frontend |
| 16 | Observability dashboards | W4 | P0 | DevOps |

## Labels

### Type Labels
- `type:infra` - Infrastructure and DevOps
- `type:backend` - Backend services
- `type:frontend` - Frontend and mobile
- `type:ai` - AI and LLM related
- `type:qa` - Quality assurance and testing

### Priority Labels
- `prio:P0` - Critical, must complete this week
- `prio:P1` - Important, complete if time permits

### Agent Labels
- `agent:techlead` - Tech Lead Agent
- `agent:data` - Data Ingestion Agent
- `agent:realtime` - Realtime Agent
- `agent:ai` - AI Agent
- `agent:frontend` - Frontend Agent
- `agent:devops` - DevOps Agent

## Milestones

- **W1: Foundations** - Schema, domain package, GCP bootstrap, provider adapter
- **W2: Live Experience** - Event processor, realtime gateway, web app, chat
- **W3: AI + Polish** - AI orchestrator, triggers, style presets, login gating
- **W4: Hardening + Launch** - Load testing, security review, PWA/Capacitor, observability

## Agent Workflow

Each agent should:

1. Check assigned issues: `gh issue list --assignee @me`
2. Read the linked feature file for detailed tasks
3. Create a branch: `git checkout -b feature/issue-N-short-name`
4. Implement with TDD
5. Update feature file (mark tasks complete)
6. Open PR referencing the issue
7. Request review from Tech Lead

## Definition of Done

Before closing an issue:

- [ ] All acceptance criteria met
- [ ] Tests written and passing
- [ ] Feature file updated
- [ ] Code reviewed and approved
- [ ] Deployed to dev environment
- [ ] Documentation updated if needed
