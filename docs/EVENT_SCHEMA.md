# Cricket Live Commentary App - Event Schema Specification

**Schema Version**: 1.0
**Last Updated**: 2026-01-08
**Status**: Canonical Reference

## Core Principles

### 1. Append-Only Event Log
- Events are **immutable** once written to Firestore
- No updates or deletes (only new events)
- Event log is the **source of truth**
- Current match state is **derived** by reducing the event log

### 2. Deterministic Snapshot Building
- Same event sequence → same match snapshot
- Reducer is a **pure function** (no side effects, no external state)
- Every field in snapshot must be derivable from events
- Replaying events from scratch produces identical state

### 3. Schema Versioning
- All events carry `schemaVersion` field
- Breaking changes require new schema version
- Old events never retroactively modified
- Migration logic handles multi-version event logs

### 4. Strong Typing
- All schemas defined in TypeScript
- Compile-time type safety enforced
- Runtime validation using Zod or similar
- No `any` types allowed in event definitions

## Event Envelope

Every event shares a common envelope structure:

```typescript
/**
 * Match clock - monotonically increasing logical timestamp
 */
interface MatchClock {
  /** Current over number (0-based, e.g., 0 = first over) */
  over: number;

  /** Current ball in over (0-5 for regular, 6+ for wides/no-balls) */
  ball: number;

  /** Total deliveries bowled (legal + extras) */
  totalDeliveries: number;

  /** Innings number (1 or 2) */
  innings: 1 | 2;
}

/**
 * Generic event envelope (wraps all event types)
 */
interface EventEnvelope<TPayload> {
  /** Unique event identifier (UUID v4) */
  eventId: string;

  /** Schema version (semver) */
  schemaVersion: "1.0";

  /** Event type discriminator */
  eventType: EventType;

  /** Match identifier (external API match ID) */
  matchId: string;

  /** Logical timestamp for event ordering */
  matchClock: MatchClock;

  /** Wall-clock timestamp (ISO 8601 UTC) */
  timestamp: string;

  /** Event-specific data */
  payload: TPayload;

  /** Optional metadata (source system, ingestor version, etc.) */
  metadata?: {
    source?: "cricbuzz" | "manual" | "backfill";
    ingestorVersion?: string;
    correlationId?: string;
  };
}
```

## MVP Event Types

### Match Lifecycle Events

#### MATCH_STARTED
Emitted when a match begins (toss complete, teams confirmed)

```typescript
interface MatchStartedPayload {
  /** Match format */
  format: "T20" | "ODI" | "TEST";

  /** Team batting first */
  battingTeam: {
    id: string;
    name: string;
    shortName: string; // e.g., "IND"
  };

  /** Team bowling first */
  bowlingTeam: {
    id: string;
    name: string;
    shortName: string;
  };

  /** Toss result */
  toss: {
    winner: string; // team ID
    decision: "bat" | "bowl";
  };

  /** Venue details */
  venue: {
    name: string;
    city: string;
    country: string;
  };

  /** Match officials */
  officials?: {
    umpires?: string[];
    referee?: string;
  };

  /** Squad lists */
  squads: {
    [teamId: string]: {
      playerId: string;
      name: string;
      role: "batter" | "bowler" | "allrounder" | "wicketkeeper";
    }[];
  };
}
```

#### INNINGS_STARTED
Emitted when an innings begins

```typescript
interface InningsStartedPayload {
  /** Innings number (1 or 2) */
  inningsNumber: 1 | 2;

  /** Batting team ID */
  battingTeamId: string;

  /** Bowling team ID */
  bowlingTeamId: string;

  /** Target score (only for innings 2) */
  target?: number;

  /** Opening batters */
  openingBatters: {
    striker: {
      playerId: string;
      name: string;
    };
    nonStriker: {
      playerId: string;
      name: string;
    };
  };

  /** Opening bowler */
  openingBowler: {
    playerId: string;
    name: string;
  };
}
```

#### INNINGS_ENDED
Emitted when an innings concludes

```typescript
interface InningsEndedPayload {
  /** Innings number */
  inningsNumber: 1 | 2;

  /** Reason for innings end */
  reason: "all-out" | "overs-complete" | "declared" | "target-reached";

  /** Final score */
  finalScore: {
    runs: number;
    wickets: number;
    overs: number;
    balls: number;
  };

  /** Optional partnership summary */
  partnerships?: {
    batter1: string;
    batter2: string;
    runs: number;
    balls: number;
  }[];
}
```

#### MATCH_ENDED
Emitted when the match concludes

```typescript
interface MatchEndedPayload {
  /** Match result */
  result: {
    type: "win" | "tie" | "draw" | "no-result" | "abandoned";
    winner?: string; // team ID (if type === "win")
    margin?: {
      type: "runs" | "wickets";
      value: number;
    };
    message: string; // e.g., "India won by 6 wickets"
  };

  /** Player of the match */
  playerOfTheMatch?: {
    playerId: string;
    name: string;
    performance: string; // e.g., "72 runs off 45 balls"
  };

  /** Final scores for both innings */
  finalScores: {
    innings1: {
      teamId: string;
      runs: number;
      wickets: number;
      overs: number;
    };
    innings2?: {
      teamId: string;
      runs: number;
      wickets: number;
      overs: number;
    };
  };
}
```

### Delivery-Level Events

#### DELIVERY
The most frequent event - represents a single ball bowled

```typescript
interface DeliveryPayload {
  /** Delivery outcome */
  outcome: {
    /** Runs scored by batter */
    batterRuns: 0 | 1 | 2 | 3 | 4 | 6;

    /** Extra runs (wide, no-ball, bye, leg-bye) */
    extras: {
      total: number;
      wides?: number;
      noBalls?: number;
      byes?: number;
      legByes?: number;
      penalty?: number; // rare
    };

    /** Total runs for this delivery */
    totalRuns: number; // batterRuns + extras.total

    /** Whether this is a legal delivery (false for wide/no-ball) */
    isLegal: boolean;

    /** Whether a wicket fell on this delivery */
    isWicket: boolean;
  };

  /** Batter on strike */
  striker: {
    playerId: string;
    name: string;

    /** Cumulative stats after this delivery */
    stats: {
      runs: number;
      balls: number;
      fours: number;
      sixes: number;
      strikeRate: number;
    };
  };

  /** Batter at non-striker end */
  nonStriker: {
    playerId: string;
    name: string;

    stats: {
      runs: number;
      balls: number;
      fours: number;
      sixes: number;
      strikeRate: number;
    };
  };

  /** Bowler */
  bowler: {
    playerId: string;
    name: string;

    /** Cumulative stats after this delivery */
    stats: {
      overs: number;
      balls: number;
      maidens: number;
      runs: number;
      wickets: number;
      economy: number;
    };
  };

  /** Shot type (optional, for enrichment) */
  shot?: {
    type: "drive" | "cut" | "pull" | "sweep" | "flick" | "defense" | "leave" | "other";
    timing: "well-timed" | "mistimed" | "edged";
    placement: "cover" | "mid-wicket" | "square-leg" | "fine-leg" | "third-man" | "other";
  };

  /** Delivery trajectory (optional, for enrichment) */
  trajectory?: {
    length: "full" | "good" | "short" | "yorker";
    line: "off-stump" | "middle-stump" | "leg-stump" | "wide-outside-off" | "down-leg";
    speed?: number; // km/h
  };

  /** Commentary preview (optional, for caching) */
  commentaryPreview?: string;
}
```

#### WICKET
Emitted when a wicket falls (always accompanies a DELIVERY event)

```typescript
interface WicketPayload {
  /** Dismissed batter */
  dismissedBatter: {
    playerId: string;
    name: string;

    /** Final stats for this innings */
    finalStats: {
      runs: number;
      balls: number;
      fours: number;
      sixes: number;
      strikeRate: number;
    };
  };

  /** Dismissal type */
  dismissalType:
    | "bowled"
    | "caught"
    | "lbw"
    | "run-out"
    | "stumped"
    | "hit-wicket"
    | "caught-and-bowled"
    | "obstructing-field"
    | "timed-out"
    | "retired-hurt"; // not counted as wicket

  /** Fielder involved (if applicable) */
  fielder?: {
    playerId: string;
    name: string;
  };

  /** Bowler who took the wicket (null for run-outs) */
  bowler?: {
    playerId: string;
    name: string;
  };

  /** New batter coming in */
  newBatter?: {
    playerId: string;
    name: string;
    battingPosition: number;
  };

  /** Team score after wicket */
  teamScore: {
    runs: number;
    wickets: number;
    overs: number;
    balls: number;
  };
}
```

#### EXTRA
Emitted for extras that don't involve a batter (pure wides, byes)

```typescript
interface ExtraPayload {
  /** Extra type */
  type: "wide" | "no-ball" | "bye" | "leg-bye" | "penalty";

  /** Runs from extra */
  runs: number;

  /** Bowler responsible */
  bowler: {
    playerId: string;
    name: string;
    stats: {
      overs: number;
      balls: number;
      runs: number;
      wickets: number;
      economy: number;
    };
  };

  /** Team score after extra */
  teamScore: {
    runs: number;
    wickets: number;
    overs: number;
    balls: number;
  };
}
```

### Derived Milestone Events

These events are **derived** from DELIVERY events by the event processor. They represent significant moments worth highlighting.

#### MILESTONE_FIFTY
Emitted when a batter reaches 50 runs

```typescript
interface MilestoneFiftyPayload {
  /** Batter who reached milestone */
  batter: {
    playerId: string;
    name: string;
    runs: 50;
    balls: number;
    strikeRate: number;
  };

  /** Match context */
  teamScore: {
    runs: number;
    wickets: number;
    overs: number;
  };
}
```

#### MILESTONE_CENTURY
Emitted when a batter reaches 100 runs

```typescript
interface MilestoneCenturyPayload {
  /** Batter who reached milestone */
  batter: {
    playerId: string;
    name: string;
    runs: 100;
    balls: number;
    strikeRate: number;
  };

  /** Match context */
  teamScore: {
    runs: number;
    wickets: number;
    overs: number;
  };
}
```

#### MILESTONE_DUCK
Emitted when a batter is dismissed for 0

```typescript
interface MilestoneDuckPayload {
  /** Batter dismissed */
  batter: {
    playerId: string;
    name: string;
    balls: number;
  };

  /** Dismissal details */
  dismissalType: string;

  /** Duck type */
  duckType: "golden" | "silver" | "diamond"; // 0(1), 0(2-9), 0(10+)
}
```

#### OVER_ENDED
Emitted at the end of each over (6 legal deliveries)

```typescript
interface OverEndedPayload {
  /** Completed over number */
  overNumber: number;

  /** Bowler who bowled the over */
  bowler: {
    playerId: string;
    name: string;
    stats: {
      overs: number;
      runs: number;
      wickets: number;
      economy: number;
    };
  };

  /** Over summary */
  summary: {
    runs: number;
    wickets: number;
    extras: number;
    isMaiden: boolean;
  };

  /** Ball-by-ball rundown (e.g., "1 4 . W 2 1") */
  rundown: string;

  /** Team score after over */
  teamScore: {
    runs: number;
    wickets: number;
    overs: number;
    runRate: number;
    requiredRunRate?: number; // only in innings 2
  };

  /** New bowler for next over */
  nextBowler?: {
    playerId: string;
    name: string;
  };
}
```

## Event Type Union

```typescript
type EventType =
  | "MATCH_STARTED"
  | "INNINGS_STARTED"
  | "INNINGS_ENDED"
  | "MATCH_ENDED"
  | "DELIVERY"
  | "WICKET"
  | "EXTRA"
  | "MILESTONE_FIFTY"
  | "MILESTONE_CENTURY"
  | "MILESTONE_DUCK"
  | "OVER_ENDED";

type EventPayload =
  | MatchStartedPayload
  | InningsStartedPayload
  | InningsEndedPayload
  | MatchEndedPayload
  | DeliveryPayload
  | WicketPayload
  | ExtraPayload
  | MilestoneFiftyPayload
  | MilestoneCenturyPayload
  | MilestoneDuckPayload
  | OverEndedPayload;

type CricketEvent = EventEnvelope<EventPayload>;
```

## Data Quality Gates

The **event-processor** service enforces these validation rules. Events failing validation are **rejected** (HTTP 400) and logged to a dead-letter queue.

### Rejection Conditions (Fail Fast)

1. **Missing Required Fields**
   - Any `undefined` or `null` in required fields
   - Example: `DELIVERY` without `striker.playerId`

2. **Schema Version Mismatch**
   - `schemaVersion !== "1.0"` (for current schema)
   - Future: support multiple versions with migration

3. **MatchClock Violations**
   - Non-monotonic clock (current event clock < previous event clock)
   - Example: Over 5.3 → Over 5.1 (backwards time travel)

4. **Duplicate Event ID**
   - `eventId` already exists in Firestore event log
   - Indicates duplicate submission or UUID collision

5. **Referential Integrity Failures**
   - Player ID not in match squad
   - Team ID not in match metadata
   - Example: Wicket references non-existent fielder

6. **Arithmetic Inconsistencies**
   - `totalRuns !== batterRuns + extras.total`
   - `teamScore` doesn't match sum of previous events
   - Negative runs or wickets

7. **Invalid State Transitions**
   - `INNINGS_STARTED` before `MATCH_STARTED`
   - `WICKET` event when innings already ended (10 wickets down)
   - `DELIVERY` after `MATCH_ENDED`

8. **Malformed Timestamps**
   - Non-ISO 8601 format
   - Future timestamps (more than 5 minutes ahead of server time)
   - Timestamps before match start

### Degraded Mode (Warn + Accept)

If non-critical fields are missing or malformed, **accept** the event but log a warning:

1. **Optional Enrichment Missing**
   - `shot.type`, `trajectory.speed` not provided
   - Action: Accept, log warning, proceed

2. **Metadata Incomplete**
   - `metadata.source` not set
   - Action: Accept, default to `"unknown"`

3. **Commentary Preview Absent**
   - `commentaryPreview` not generated
   - Action: Accept, will generate on-demand later

### Validation Workflow

```typescript
async function validateEvent(event: CricketEvent): Promise<ValidationResult> {
  // 1. Schema validation (Zod runtime check)
  const schemaResult = EventSchema.safeParse(event);
  if (!schemaResult.success) {
    return {
      valid: false,
      reason: "SCHEMA_VIOLATION",
      details: schemaResult.error.errors,
    };
  }

  // 2. MatchClock monotonicity check
  const previousEvent = await getLatestEvent(event.matchId);
  if (previousEvent && !isClockMonotonic(previousEvent.matchClock, event.matchClock)) {
    return {
      valid: false,
      reason: "CLOCK_VIOLATION",
      details: "Non-monotonic MatchClock",
    };
  }

  // 3. Duplicate check
  const exists = await eventExists(event.eventId);
  if (exists) {
    return {
      valid: false,
      reason: "DUPLICATE_EVENT",
      details: `Event ${event.eventId} already exists`,
    };
  }

  // 4. Referential integrity
  const matchMetadata = await getMatchMetadata(event.matchId);
  if (!validatePlayerReferences(event, matchMetadata)) {
    return {
      valid: false,
      reason: "REFERENTIAL_INTEGRITY",
      details: "Player ID not in squad",
    };
  }

  // 5. Arithmetic checks
  if (!validateArithmetic(event)) {
    return {
      valid: false,
      reason: "ARITHMETIC_ERROR",
      details: "Runs/wickets don't add up",
    };
  }

  return { valid: true };
}
```

## Snapshot State Schema

The **event reducer** builds this snapshot from the event log:

```typescript
interface MatchSnapshot {
  /** Match metadata */
  matchId: string;
  format: "T20" | "ODI" | "TEST";
  status: "upcoming" | "live" | "completed" | "abandoned";

  /** Teams */
  teams: {
    [teamId: string]: {
      id: string;
      name: string;
      shortName: string;
    };
  };

  /** Current state */
  currentState: {
    /** Which innings is active */
    innings: 1 | 2;

    /** Batting team ID */
    battingTeamId: string;

    /** Current score */
    score: {
      runs: number;
      wickets: number;
      overs: number;
      balls: number;
      runRate: number;
      requiredRunRate?: number;
    };

    /** Batters at crease */
    batters: {
      striker: BatterState;
      nonStriker: BatterState;
    };

    /** Current bowler */
    bowler: BowlerState;

    /** Last 5 deliveries (for context) */
    recentDeliveries: DeliveryPayload[];

    /** Partnership */
    currentPartnership: {
      runs: number;
      balls: number;
      batter1: string;
      batter2: string;
    };
  };

  /** Innings summaries */
  innings: {
    1?: InningsSummary;
    2?: InningsSummary;
  };

  /** Last updated timestamp */
  lastUpdated: string;

  /** Event log cursor (last processed event ID) */
  lastEventId: string;
}

interface BatterState {
  playerId: string;
  name: string;
  runs: number;
  balls: number;
  fours: number;
  sixes: number;
  strikeRate: number;
}

interface BowlerState {
  playerId: string;
  name: string;
  overs: number;
  balls: number;
  runs: number;
  wickets: number;
  economy: number;
}

interface InningsSummary {
  battingTeamId: string;
  bowlingTeamId: string;
  finalScore: {
    runs: number;
    wickets: number;
    overs: number;
  };
  topScorers: {
    playerId: string;
    name: string;
    runs: number;
    balls: number;
  }[];
  topBowlers: {
    playerId: string;
    name: string;
    wickets: number;
    runs: number;
    overs: number;
  }[];
}
```

## Schema Evolution Strategy

### Adding New Event Types (Non-Breaking)
- Add new `EventType` literal
- Add corresponding payload interface
- Update `EventPayload` union type
- Reducer ignores unknown event types (graceful degradation)

### Adding New Fields to Existing Events (Non-Breaking)
- Make new fields **optional** (use `?:` in TypeScript)
- Reducer provides sensible defaults for missing fields
- Old events remain valid

### Removing/Renaming Fields (Breaking Change)
- Increment schema version to `"2.0"`
- Support dual-version reading in reducer
- Migrate old events lazily (on read, transform to new schema)
- Never mutate old events in Firestore

### Migration Example
```typescript
function normalizeEvent(event: CricketEvent): CricketEventV2 {
  if (event.schemaVersion === "1.0") {
    // Transform v1.0 event to v2.0 format
    return {
      ...event,
      schemaVersion: "2.0",
      payload: transformPayload(event.payload),
    };
  }
  return event; // Already v2.0
}
```

## Testing Strategy

### Unit Tests
- Schema validation (valid/invalid events)
- MatchClock monotonicity checks
- Reducer determinism (same events → same snapshot)

### Integration Tests
- End-to-end event ingestion flow
- Firestore write/read consistency
- Snapshot rebuilding from event log

### Property-Based Tests
- Generate random valid event sequences
- Verify reducer invariants (total runs = sum of delivery runs)
- Verify idempotency (replaying events produces same state)

## References

- TypeScript schema definitions: `/shared/types/events.ts`
- Zod validators: `/services/event-processor/src/validator/schemas.ts`
- Event reducer: `/services/event-processor/src/reducer/match-state-reducer.ts`
