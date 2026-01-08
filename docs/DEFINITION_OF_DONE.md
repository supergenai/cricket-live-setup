# Cricket Live Commentary App - Definition of Done

**Purpose**: Tech Lead enforcement gates for pull request approval
**Status**: Mandatory for all PRs
**Last Updated**: 2026-01-08

## Overview

A feature is **NOT DONE** until it meets ALL criteria in this document. Tech Lead MUST verify each checklist item before approving any PR.

> **Rule**: If ANY item is not checked, PR is REJECTED. No exceptions.

## Pre-PR Checklist (Developer Responsibility)

Before opening a PR, developer MUST:

1. ✅ Self-review code (read every line as if reviewing someone else's code)
2. ✅ Run full test suite locally (`npm test` or equivalent)
3. ✅ Run linter and fix all issues (`npm run lint`)
4. ✅ Run type checker (`npm run typecheck`)
5. ✅ Build successfully (`npm run build`)
6. ✅ Test manually in local environment (smoke test)
7. ✅ Update feature file (mark task as complete, add notes)
8. ✅ Write PR description with context and testing notes

## Code Review Checklist

### 1. Code Quality

**Tech Lead MUST verify:**

- [ ] **No commented-out code** (delete it, use git history if needed)
- [ ] **No debug statements** (`console.log`, `debugger`, etc.)
- [ ] **No TODO comments without GitHub issue** (every TODO → issue)
- [ ] **No hardcoded values** (API keys, URLs, magic numbers)
- [ ] **No copy-paste code** (if duplicated >2 times, extract to function)
- [ ] **Consistent naming conventions** (camelCase for vars, PascalCase for types)
- [ ] **Functions are <50 lines** (if longer, decompose)
- [ ] **Files are <500 lines** (if longer, split into modules)
- [ ] **No `any` types in TypeScript** (use proper types or `unknown`)
- [ ] **No `@ts-ignore` or `eslint-disable`** (fix the issue, don't suppress)

### 2. Architecture & Design

**Tech Lead MUST verify:**

- [ ] **Follows service boundaries** (no cross-service imports, use APIs)
- [ ] **Event schema compliance** (all events match `/docs/EVENT_SCHEMA.md`)
- [ ] **No direct Firestore writes from frontend** (use realtime-gateway)
- [ ] **Proper error handling** (try/catch, return errors, don't swallow)
- [ ] **No blocking I/O in event loops** (use async/await, Promises)
- [ ] **Idempotent operations** (retrying same request has no side effects)
- [ ] **Stateless services** (Cloud Run instances can be killed anytime)
- [ ] **No session state in Cloud Run** (use Firestore or client for state)

### 3. Data Quality & Validation

**Tech Lead MUST verify:**

- [ ] **All events validated against schema** (Zod or equivalent)
- [ ] **MatchClock monotonicity enforced** (no time travel)
- [ ] **Referential integrity checks** (player IDs exist in squad)
- [ ] **Arithmetic validation** (runs = batter runs + extras)
- [ ] **No silent failures** (validation errors logged and returned)
- [ ] **Degraded mode defined** (what happens when upstream fails?)
- [ ] **No stale data served** (snapshot rebuilt from events, not cached)

### 4. Testing

**Tech Lead MUST verify:**

- [ ] **Unit tests for new functions** (>80% coverage for business logic)
- [ ] **Integration tests for API endpoints** (test full request/response)
- [ ] **Event schema tests** (valid events accepted, invalid rejected)
- [ ] **Reducer determinism tests** (same events → same snapshot)
- [ ] **Error case tests** (network failures, timeouts, malformed data)
- [ ] **All tests pass in CI** (GitHub Actions green)
- [ ] **No flaky tests** (if test fails randomly, fix or delete)
- [ ] **Test data is realistic** (use actual match data, not toy examples)

**Test Coverage Minimums:**
- **Business logic**: 80% line coverage
- **API endpoints**: 100% (every endpoint has at least one test)
- **Event validators**: 100% (every validation rule tested)
- **Reducers**: 90% (all state transitions covered)

### 5. Performance

**Tech Lead MUST verify:**

- [ ] **No N+1 queries** (batch Firestore reads, use `Promise.all()`)
- [ ] **No unbounded loops** (always have max iteration limits)
- [ ] **Large payloads paginated** (max 100 items per response)
- [ ] **Expensive operations cached** (AI commentary, aggregations)
- [ ] **No synchronous crypto** (use `crypto.subtle`, not `crypto` sync APIs)
- [ ] **Database indexes exist** (for all query filters and sorts)
- [ ] **API responses <500ms** (P95, except AI calls)
- [ ] **Cloud Run timeout set** (30s max, lower for fast endpoints)

### 6. Security

**Tech Lead MUST verify:**

- [ ] **No secrets in code** (use Secret Manager, env vars)
- [ ] **No secrets in logs** (redact API keys, tokens)
- [ ] **Input sanitization** (validate all user inputs, reject malicious)
- [ ] **SQL injection prevention** (use parameterized queries, ORMs)
- [ ] **XSS prevention** (escape HTML, use Content Security Policy)
- [ ] **CSRF protection** (use Firebase Auth tokens, verify origin)
- [ ] **Rate limiting** (prevent DoS, abuse)
- [ ] **IAM roles minimal** (Cloud Run service accounts have least privilege)
- [ ] **Firestore rules enforced** (read/write permissions per collection)
- [ ] **HTTPS only** (no HTTP, TLS 1.3)

### 7. Documentation

**Tech Lead MUST verify:**

- [ ] **API endpoints documented** (OpenAPI/Swagger or inline comments)
- [ ] **Environment variables documented** (in README or `.env.example`)
- [ ] **Complex logic has comments** (why, not what)
- [ ] **Public functions have JSDoc** (params, returns, examples)
- [ ] **Feature file updated** (completed tasks checked off)
- [ ] **README updated** (if new service, setup instructions)
- [ ] **CHANGELOG updated** (if user-facing change)
- [ ] **Runbook exists** (for production incidents, if applicable)

### 8. Cost Optimization

**Tech Lead MUST verify:**

- [ ] **No unbounded AI calls** (rate limits, quotas enforced)
- [ ] **Caching strategy defined** (what, how long, eviction policy)
- [ ] **Firestore reads minimized** (use snapshot listeners, not polling)
- [ ] **Cloud Run autoscaling configured** (min 0, max reasonable limit)
- [ ] **Logs structured and minimal** (no verbose debug logs in prod)
- [ ] **No cold start performance issues** (pre-warm if needed)
- [ ] **Cost impact estimated** (how many requests/month, cost per request)
- [ ] **Budget alarms updated** (if new service adds cost)

**Cost Review Thresholds:**
- **New service**: Must estimate monthly cost, add to budget spreadsheet
- **New AI feature**: Must estimate tokens/month, add to AI budget
- **New Firestore collection**: Estimate reads/writes, add to DB budget

## PR Merge Requirements

### Before Merging, ALL of the following MUST be true:

1. ✅ **All checklist items above verified** (Tech Lead signed off)
2. ✅ **CI pipeline green** (tests, lint, build all pass)
3. ✅ **At least 1 approval** (from Tech Lead or senior engineer)
4. ✅ **No unresolved comments** (all review feedback addressed)
5. ✅ **Feature file updated** (task marked complete)
6. ✅ **No merge conflicts** (rebased on latest `main`)
7. ✅ **Deployment plan documented** (if infra change, how to rollback?)
8. ✅ **Monitoring added** (if new endpoint, logs and metrics tracked)

### PR Description Template

Every PR MUST include:

```markdown
## What
[Brief description of changes]

## Why
[Why is this change needed? Which feature/issue does it address?]

## How
[High-level approach, key design decisions]

## Testing
- [ ] Unit tests added/updated
- [ ] Integration tests added/updated
- [ ] Manually tested locally
- [ ] Tested in staging (if applicable)

## Deployment Notes
[Any special deployment steps, migrations, config changes]

## Rollback Plan
[How to rollback if this breaks production]

## Screenshots (if UI change)
[Before/after screenshots]

## Related Issues
- Closes #123
- Related to #456
```

## Testing Requirements (Detailed)

### Unit Tests

**Required for:**
- All business logic functions
- Utility functions (parsers, validators, formatters)
- Event reducers
- Data transformations

**Not required for:**
- Simple getters/setters
- Trivial pass-through functions
- Generated code (Prisma models, etc.)

**Example (Event Validator)**:
```typescript
describe("validateDeliveryEvent", () => {
  it("accepts valid DELIVERY event", () => {
    const event = createValidDeliveryEvent();
    const result = validateDeliveryEvent(event);
    expect(result.valid).toBe(true);
  });

  it("rejects DELIVERY with negative runs", () => {
    const event = createDeliveryEvent({ batterRuns: -1 });
    const result = validateDeliveryEvent(event);
    expect(result.valid).toBe(false);
    expect(result.reason).toBe("ARITHMETIC_ERROR");
  });

  it("rejects DELIVERY with missing striker", () => {
    const event = createDeliveryEvent({ striker: undefined });
    const result = validateDeliveryEvent(event);
    expect(result.valid).toBe(false);
    expect(result.reason).toBe("SCHEMA_VIOLATION");
  });
});
```

### Integration Tests

**Required for:**
- All HTTP endpoints (request → response)
- Firestore interactions (write → read)
- External API calls (mock responses)
- Full event flow (ingest → validate → persist → stream)

**Example (Event Processor API)**:
```typescript
describe("POST /api/events", () => {
  it("persists valid event to Firestore", async () => {
    const event = createValidDeliveryEvent();
    const response = await request(app).post("/api/events").send(event);

    expect(response.status).toBe(201);
    expect(response.body.eventId).toBe(event.eventId);

    const storedEvent = await getEventFromFirestore(event.eventId);
    expect(storedEvent).toEqual(event);
  });

  it("rejects invalid event with 400", async () => {
    const event = createInvalidEvent({ batterRuns: -1 });
    const response = await request(app).post("/api/events").send(event);

    expect(response.status).toBe(400);
    expect(response.body.error).toContain("ARITHMETIC_ERROR");
  });
});
```

### End-to-End Tests

**Required for:**
- Critical user flows (match start → delivery → commentary → UI update)
- Multi-service interactions (ingestor → processor → gateway → client)

**Example (Full Event Flow)**:
```typescript
describe("Live match commentary flow", () => {
  it("generates commentary for delivery and streams to client", async () => {
    // 1. Ingestor emits delivery event
    const delivery = await ingestDeliveryFromCricbuzz(matchId);

    // 2. Event processor validates and persists
    const storedEvent = await waitForEventInFirestore(delivery.eventId);
    expect(storedEvent).toBeDefined();

    // 3. AI orchestrator generates commentary
    const commentary = await waitForCommentary(delivery.eventId);
    expect(commentary.text).toBeDefined();
    expect(commentary.text.length).toBeLessThan(200);

    // 4. Realtime gateway streams to client
    const clientUpdate = await waitForWebSocketMessage(matchId);
    expect(clientUpdate.eventId).toBe(delivery.eventId);
    expect(clientUpdate.commentary).toBe(commentary.text);
  });
});
```

## Documentation Requirements (Detailed)

### README.md (Every Service)

Must include:

1. **Service Overview** (1-2 sentences)
2. **Responsibilities** (what it does, what it doesn't)
3. **Setup Instructions**
   - Prerequisites (Node version, dependencies)
   - Installation (`npm install`)
   - Configuration (env vars, secrets)
4. **Running Locally**
   - Dev server (`npm run dev`)
   - Running tests (`npm test`)
   - Building (`npm run build`)
5. **Deployment**
   - How to deploy to GCP
   - Environment variables
   - Rollback procedure
6. **API Documentation**
   - Endpoints (method, path, description)
   - Request/response schemas
   - Error codes
7. **Monitoring & Logging**
   - Key metrics to watch
   - Log format
   - Dashboard links

### Code Comments

**Required for:**
- Complex algorithms (explain approach)
- Non-obvious business logic (explain why)
- Workarounds or hacks (explain context and issue link)
- Performance optimizations (explain trade-off)

**Not required for:**
- Self-explanatory code (good names > comments)
- Generated code
- Trivial getters/setters

**Example (Good Comment)**:
```typescript
/**
 * Calculates required run rate for chase.
 *
 * RRR = (target - current score) / (overs remaining)
 *
 * Edge cases:
 * - If overs remaining = 0, return Infinity (impossible chase)
 * - If target already achieved, return 0
 *
 * @param target - Runs needed to win
 * @param currentScore - Current team score
 * @param oversRemaining - Overs left in innings
 * @returns Required run rate (runs per over)
 */
function calculateRequiredRunRate(
  target: number,
  currentScore: number,
  oversRemaining: number
): number {
  if (oversRemaining === 0) return Infinity;
  if (currentScore >= target) return 0;
  return (target - currentScore) / oversRemaining;
}
```

**Example (Bad Comment - Obvious)**:
```typescript
// Set x to 5
const x = 5; // ❌ Don't do this
```

## Security Checklist (Detailed)

### 1. Secrets Management

- [ ] **No secrets in `.env.example`** (only placeholder values)
- [ ] **All secrets in GCP Secret Manager** (not in code or config)
- [ ] **Secrets rotation policy** (rotate API keys every 90 days)
- [ ] **Secrets never logged** (redact before logging)

### 2. Input Validation

- [ ] **Whitelist validation** (allow known good, reject rest)
- [ ] **Length limits** (max string length, array size)
- [ ] **Type validation** (string, number, boolean)
- [ ] **Range validation** (positive numbers, valid enums)
- [ ] **Regex validation** (email, UUID, etc.)

**Example (Input Validation)**:
```typescript
const DeliveryEventSchema = z.object({
  eventId: z.string().uuid(),
  schemaVersion: z.literal("1.0"),
  eventType: z.literal("DELIVERY"),
  matchId: z.string().min(1).max(50),
  matchClock: z.object({
    over: z.number().min(0).max(50),
    ball: z.number().min(0).max(10),
    totalDeliveries: z.number().min(0),
    innings: z.union([z.literal(1), z.literal(2)]),
  }),
  payload: z.object({
    outcome: z.object({
      batterRuns: z.union([
        z.literal(0),
        z.literal(1),
        z.literal(2),
        z.literal(3),
        z.literal(4),
        z.literal(6),
      ]),
      // ... rest of schema
    }),
  }),
});
```

### 3. Authentication & Authorization

- [ ] **All admin endpoints require auth** (Firebase Auth token)
- [ ] **JWT tokens validated** (signature, expiry, issuer)
- [ ] **User ID extracted from token** (not from request body)
- [ ] **Firestore rules enforce permissions** (users can only read their data)

### 4. Rate Limiting

- [ ] **Global rate limit** (1000 requests/minute per IP)
- [ ] **Per-user rate limit** (100 requests/minute per user)
- [ ] **AI call rate limit** (10 calls/minute per user)
- [ ] **Rate limit headers returned** (`X-RateLimit-Remaining`, etc.)

## Cost Review Requirements

### New Service Checklist

Before deploying a new Cloud Run service:

- [ ] **Estimated requests/month** (based on traffic projections)
- [ ] **CPU/memory requirements** (512MB RAM? 1 CPU?)
- [ ] **Cold start impact** (acceptable latency?)
- [ ] **Autoscaling limits** (min 0, max?)
- [ ] **Cost per request** (compute + Firestore + external APIs)
- [ ] **Monthly cost estimate** (requests × cost per request)
- [ ] **Budget buffer** (20% margin for spikes)
- [ ] **Cost alarm configured** (alert at 80% of budget)

**Cost Estimate Template**:
```markdown
## Cost Estimate: ai-orchestrator

**Assumptions:**
- 10 concurrent matches
- 60 deliveries per match
- 600 AI calls per match
- 6000 AI calls per day
- 180K AI calls per month

**Cost Breakdown:**
- OpenAI GPT-4 Turbo: $0.01/1K input tokens, $0.03/1K output tokens
- Average prompt: 1K tokens, response: 150 tokens
- Cost per call: (1 × $0.01) + (0.15 × $0.03) = $0.0145
- Monthly cost: 180K × $0.0145 = $2,610

**Mitigation:**
- Cache commentary (80% hit rate) → 36K fresh calls
- Actual monthly cost: 36K × $0.0145 = $522
- Budget allocation: $600/month (18% buffer)

**Approval:** ✅ Within $1000 AI budget
```

## Rollback & Incident Response

### Rollback Checklist

If deployment causes issues:

- [ ] **Rollback triggered within 5 minutes** (of incident detection)
- [ ] **Previous Cloud Run revision restored** (one-click revert)
- [ ] **Firestore writes paused** (if data corruption suspected)
- [ ] **Incident Slack channel created** (#incident-YYYY-MM-DD)
- [ ] **Stakeholders notified** (users, PMs, execs if customer-impacting)
- [ ] **Root cause identified** (what broke, why)
- [ ] **Fix deployed** (after thorough testing)
- [ ] **Post-mortem written** (within 48 hours)

### Post-Mortem Template

```markdown
# Post-Mortem: [Incident Title]

**Date:** YYYY-MM-DD
**Duration:** X hours Y minutes
**Impact:** [Customer-facing? How many users affected?]
**Severity:** P0 (critical) / P1 (high) / P2 (medium)

## Summary
[2-3 sentence summary of what happened]

## Timeline
- HH:MM - Deployment started
- HH:MM - Error rate spike detected
- HH:MM - Incident declared
- HH:MM - Rollback initiated
- HH:MM - Service restored

## Root Cause
[What was the underlying cause? Code bug, config error, infra issue?]

## Resolution
[How was it fixed?]

## Action Items
- [ ] [Fix X] - Assigned to @engineer
- [ ] [Add monitoring for Y] - Assigned to @devops
- [ ] [Update documentation Z] - Assigned to @tech-lead

## Lessons Learned
[What did we learn? How do we prevent this in the future?]
```

## Approval Authority

### Who Can Approve PRs?

- **Tech Lead**: All PRs (final authority)
- **Senior Engineers**: Non-critical PRs (features, refactors)
- **Junior Engineers**: Cannot approve (can review and comment)

### Approval Rules

- **Critical PRs** (database migrations, infra changes): Requires Tech Lead approval
- **Regular PRs** (features, bug fixes): Requires 1 senior engineer approval
- **Hotfixes** (production incidents): Can be merged with Tech Lead approval only, post-mortem required

## Continuous Improvement

This document is **living**. If a PR reveals a gap in these checks, update this document immediately.

**Process for Updates:**
1. Identify missing check (during PR review or post-mortem)
2. Propose addition to this document
3. Get Tech Lead approval
4. Update DEFINITION_OF_DONE.md
5. Announce update in team Slack

## References

- Code style guide: `/docs/ARCHITECTURE.md`
- Event schema: `/docs/EVENT_SCHEMA.md`
- AI prompting guide: `/docs/AI_PROMPTS.md`
- GCP best practices: https://cloud.google.com/docs/enterprise/best-practices-for-enterprise-organizations
