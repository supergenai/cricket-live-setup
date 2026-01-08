#!/bin/bash
# =============================================================================
# Cricket Live Commentary App - Project Bootstrap Script
# Run this on your Mac to create the full project structure
# Usage: chmod +x setup-cricket-project.sh && ./setup-cricket-project.sh
# =============================================================================

set -e

PROJECT_NAME="cricket-live"
PROJECT_ROOT="$HOME/Projects/$PROJECT_NAME"

echo "🏏 Setting up Cricket Live Commentary App..."
echo "📁 Project root: $PROJECT_ROOT"

# Create project root
mkdir -p "$PROJECT_ROOT"
cd "$PROJECT_ROOT"

# =============================================================================
# Core Directory Structure
# =============================================================================

echo "📂 Creating directory structure..."

# Apps (frontend)
mkdir -p apps/web/src/{components,hooks,pages,lib,styles}
mkdir -p apps/mobile

# Services (backend)
mkdir -p services/score-ingestor/src/{adapters,handlers}
mkdir -p services/event-processor/src/{handlers,reducers}
mkdir -p services/realtime-gateway/src/{handlers,subscriptions}
mkdir -p services/ai-orchestrator/src/{prompts,handlers}

# Shared packages
mkdir -p packages/domain/src/{events,schemas,reducers,types}
mkdir -p packages/domain/tests
mkdir -p packages/infra/src/{config,logging,http}
mkdir -p packages/ui-kit/src/components

# Infrastructure
mkdir -p infra/gcp/{terraform,scripts}
mkdir -p infra/docker

# Documentation
mkdir -p docs/{architecture,api,runbooks}

# Claude Code specific
mkdir -p .claude/{prompts,context,memory}

# Test fixtures
mkdir -p fixtures/{matches,providers}

# Scripts
mkdir -p scripts

echo "✅ Directory structure created"

# =============================================================================
# Initialize Git
# =============================================================================

echo "🔧 Initializing git..."
git init
git branch -M main

# =============================================================================
# Create .claude/settings.json for Claude Code permissions
# =============================================================================

echo "🤖 Creating Claude Code configuration..."

cat > .claude/settings.json << 'EOF'
{
  "permissions": {
    "allow_all_tools": true,
    "allow_bash": true,
    "allow_file_edit": true,
    "allow_file_create": true,
    "allow_mcp": true,
    "allow_network": true
  },
  "allowed_commands": [
    "npm",
    "npx",
    "node",
    "tsc",
    "pnpm",
    "gcloud",
    "docker",
    "terraform",
    "git",
    "curl",
    "cat",
    "ls",
    "mkdir",
    "cp",
    "mv",
    "rm",
    "grep",
    "find",
    "echo",
    "touch",
    "chmod"
  ],
  "allowed_paths": [
    "."
  ],
  "auto_approve": {
    "read": true,
    "write": true,
    "execute": true
  }
}
EOF

# =============================================================================
# Create CLAUDE.md - The master context file for Claude Code
# =============================================================================

cat > CLAUDE.md << 'EOF'
# Cricket Live Commentary App - Claude Code Context

## Quick Start Commands
```bash
pnpm install           # Install all dependencies
pnpm build             # Build all packages
pnpm dev               # Start development servers
pnpm test              # Run all tests
pnpm deploy:dev        # Deploy to dev environment
```

## Project Overview
Real-time cricket commentary app with AI-generated commentary, live scores, and chat.

## Architecture
- **Monorepo** with pnpm workspaces
- **Backend**: TypeScript services on Cloud Run
- **Frontend**: React + Vite PWA
- **Database**: Firestore (real-time)
- **AI**: Pluggable LLM with strict JSON outputs

## Key Principles (ENFORCE THESE)
1. **Functional Core / Imperative Shell**: Domain logic is PURE functions only
2. **No Bloat**: Every module must be used, no speculative abstractions
3. **Strict Validation**: All events validated against JSON schema
4. **Data Quality**: Single source of truth via `applyEvent(state, event)` reducer

## Directory Structure
```
/apps
  /web                 # React + Vite PWA
  /mobile              # Capacitor wrapper
/services
  /score-ingestor      # Polls provider API, normalizes events
  /event-processor     # Validates, persists, derives milestones
  /realtime-gateway    # SSE subscriptions for clients
  /ai-orchestrator     # LLM prompts, strict JSON outputs
/packages
  /domain              # Pure functions: schemas, reducers, types (NO I/O)
  /infra               # Shared: config, logging, http client
  /ui-kit              # Shared React components
/infra
  /gcp                 # Terraform + deploy scripts
/docs                  # Architecture, API docs, runbooks
/fixtures              # Test data for matches
```

## Event Flow
```
Provider API → score-ingestor → event-processor → Firestore
                                       ↓
                              ai-orchestrator → commentary
                                       ↓
                              realtime-gateway → clients
```

## Code Review Checklist (NON-NEGOTIABLE)
- [ ] Any new module must prove it's used (imports traced)
- [ ] Domain logic is pure and tested
- [ ] No speculative abstractions
- [ ] No new dependencies without justification
- [ ] All external I/O behind small interfaces
- [ ] Logs + correlation IDs for all requests
- [ ] Firestore read amplification checked

## Event Schema Version
Current: `1.0`

## Style Presets (AI Commentary)
- CALM_ANALYST
- HYPE_STADIUM
- WITTY_FAN
- DRY_STATISTICIAN

## Environment Variables
See `/infra/gcp/.env.example` for required variables.

## Testing
- Unit tests: `pnpm test:unit`
- Integration tests: `pnpm test:integration`
- E2E tests: `pnpm test:e2e`

## Deployment
- Dev: `pnpm deploy:dev`
- Prod: `pnpm deploy:prod` (requires approval)
EOF

# =============================================================================
# Create package.json (root)
# =============================================================================

cat > package.json << 'EOF'
{
  "name": "cricket-live",
  "version": "0.1.0",
  "private": true,
  "packageManager": "pnpm@9.0.0",
  "scripts": {
    "build": "pnpm -r build",
    "dev": "pnpm -r --parallel dev",
    "test": "pnpm -r test",
    "test:unit": "pnpm -r test:unit",
    "test:integration": "pnpm -r test:integration",
    "lint": "pnpm -r lint",
    "typecheck": "pnpm -r typecheck",
    "clean": "pnpm -r clean && rm -rf node_modules",
    "deploy:dev": "./scripts/deploy-dev.sh",
    "deploy:prod": "./scripts/deploy-prod.sh"
  },
  "devDependencies": {
    "@types/node": "^20.0.0",
    "typescript": "^5.4.0",
    "vitest": "^1.6.0",
    "eslint": "^8.57.0",
    "@typescript-eslint/eslint-plugin": "^7.0.0",
    "@typescript-eslint/parser": "^7.0.0",
    "prettier": "^3.2.0"
  },
  "engines": {
    "node": ">=20.0.0",
    "pnpm": ">=9.0.0"
  }
}
EOF

# =============================================================================
# Create pnpm-workspace.yaml
# =============================================================================

cat > pnpm-workspace.yaml << 'EOF'
packages:
  - 'apps/*'
  - 'services/*'
  - 'packages/*'
EOF

# =============================================================================
# Create tsconfig.json (base)
# =============================================================================

cat > tsconfig.json << 'EOF'
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "NodeNext",
    "moduleResolution": "NodeNext",
    "lib": ["ES2022"],
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "declaration": true,
    "declarationMap": true,
    "sourceMap": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "noFallthroughCasesInSwitch": true,
    "noImplicitReturns": true,
    "resolveJsonModule": true
  }
}
EOF

# =============================================================================
# Create .eslintrc.json
# =============================================================================

cat > .eslintrc.json << 'EOF'
{
  "root": true,
  "parser": "@typescript-eslint/parser",
  "plugins": ["@typescript-eslint"],
  "extends": [
    "eslint:recommended",
    "plugin:@typescript-eslint/recommended",
    "plugin:@typescript-eslint/recommended-requiring-type-checking"
  ],
  "parserOptions": {
    "project": true
  },
  "rules": {
    "@typescript-eslint/no-unused-vars": "error",
    "@typescript-eslint/no-explicit-any": "error",
    "@typescript-eslint/explicit-function-return-type": "warn",
    "no-console": ["warn", { "allow": ["warn", "error"] }]
  }
}
EOF

# =============================================================================
# Create .gitignore
# =============================================================================

cat > .gitignore << 'EOF'
# Dependencies
node_modules/
.pnpm-store/

# Build outputs
dist/
build/
*.tsbuildinfo

# Environment
.env
.env.local
.env.*.local

# IDE
.idea/
.vscode/
*.swp
*.swo
.DS_Store

# Logs
logs/
*.log
npm-debug.log*
pnpm-debug.log*

# Test coverage
coverage/

# GCP
.gcloud/
*.tfstate
*.tfstate.*
.terraform/

# Capacitor
apps/mobile/android/
apps/mobile/ios/

# Misc
.cache/
tmp/
EOF

# =============================================================================
# Create Domain Package
# =============================================================================

echo "📦 Creating domain package..."

cat > packages/domain/package.json << 'EOF'
{
  "name": "@cricket-live/domain",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "main": "./dist/index.js",
  "types": "./dist/index.d.ts",
  "exports": {
    ".": "./dist/index.js",
    "./events": "./dist/events/index.js",
    "./schemas": "./dist/schemas/index.js",
    "./reducers": "./dist/reducers/index.js"
  },
  "scripts": {
    "build": "tsc",
    "dev": "tsc --watch",
    "test": "vitest run",
    "test:watch": "vitest",
    "typecheck": "tsc --noEmit",
    "clean": "rm -rf dist"
  },
  "dependencies": {
    "ajv": "^8.12.0",
    "uuid": "^9.0.0"
  },
  "devDependencies": {
    "@types/uuid": "^9.0.0",
    "vitest": "^1.6.0"
  }
}
EOF

cat > packages/domain/tsconfig.json << 'EOF'
{
  "extends": "../../tsconfig.json",
  "compilerOptions": {
    "outDir": "./dist",
    "rootDir": "./src"
  },
  "include": ["src/**/*"],
  "exclude": ["node_modules", "dist", "tests"]
}
EOF

# Event types
cat > packages/domain/src/events/types.ts << 'EOF'
// =============================================================================
// Event Schema - Version 1.0
// This is the SINGLE SOURCE OF TRUTH for all cricket events
// =============================================================================

export const SCHEMA_VERSION = "1.0" as const;
export type SchemaVersion = typeof SCHEMA_VERSION;

// -----------------------------------------------------------------------------
// Match Clock - Position in the match
// -----------------------------------------------------------------------------
export type MatchClock = {
  innings: 1 | 2 | 3 | 4;
  over: number;
  ball_in_over: number;
  delivery_index: number; // Monotonically increases within innings
};

// -----------------------------------------------------------------------------
// Event Envelope - Wraps all events
// -----------------------------------------------------------------------------
export type EventEnvelope<TType extends string, TPayload> = {
  schema_version: SchemaVersion;
  event_type: TType;
  event_id: string;
  idempotency_key: string;
  provider: {
    name: string;
    match_id: string;
    event_id?: string;
  };
  match_id: string;
  occurred_at: string;
  ingested_at: string;
  clock: MatchClock;
  payload: TPayload;
};

// -----------------------------------------------------------------------------
// Event Types
// -----------------------------------------------------------------------------
export type EventType =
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

// -----------------------------------------------------------------------------
// Player Reference
// -----------------------------------------------------------------------------
export type PlayerRef = {
  player_id: string;
  name: string;
};

// -----------------------------------------------------------------------------
// Dismissal Types
// -----------------------------------------------------------------------------
export type DismissalKind =
  | "BOWLED"
  | "CAUGHT"
  | "LBW"
  | "RUN_OUT"
  | "STUMPED"
  | "HIT_WICKET"
  | "OBSTRUCTING_FIELD"
  | "RETIRED_HURT"
  | "RETIRED_OUT";

// -----------------------------------------------------------------------------
// Delivery Payload - The core ball-by-ball event
// -----------------------------------------------------------------------------
export type DeliveryPayload = {
  batting_team: string;
  bowling_team: string;
  striker: PlayerRef;
  non_striker: PlayerRef;
  bowler: PlayerRef;
  runs: {
    batter: number;
    extras: number;
    total: number;
  };
  extras?: {
    wide?: number;
    no_ball?: number;
    bye?: number;
    leg_bye?: number;
    penalty?: number;
  };
  wicket?: {
    kind: DismissalKind;
    player_out: PlayerRef;
    fielder?: PlayerRef;
  };
  score_after: {
    runs: number;
    wickets: number;
  };
};

// -----------------------------------------------------------------------------
// Concrete Event Types
// -----------------------------------------------------------------------------
export type MatchStartedEvent = EventEnvelope<"MATCH_STARTED", {
  format: "T20" | "ODI" | "TEST";
  teams: { home: string; away: string };
  venue: string;
  toss?: { winner: string; decision: "BAT" | "BOWL" };
}>;

export type InningsStartedEvent = EventEnvelope<"INNINGS_STARTED", {
  batting_team: string;
  bowling_team: string;
}>;

export type InningsEndedEvent = EventEnvelope<"INNINGS_ENDED", {
  batting_team: string;
  runs: number;
  wickets: number;
  overs: number;
}>;

export type MatchEndedEvent = EventEnvelope<"MATCH_ENDED", {
  result: string;
  winner?: string;
  margin?: string;
}>;

export type DeliveryEvent = EventEnvelope<"DELIVERY", DeliveryPayload>;

export type OverEndedEvent = EventEnvelope<"OVER_ENDED", {
  over: number;
  runs_in_over: number;
  wickets_in_over: number;
  bowler: PlayerRef;
  score_after: { runs: number; wickets: number };
}>;

export type MilestoneFiftyEvent = EventEnvelope<"MILESTONE_FIFTY", {
  player: PlayerRef;
  runs: number;
  balls: number;
}>;

export type MilestoneCenturyEvent = EventEnvelope<"MILESTONE_CENTURY", {
  player: PlayerRef;
  runs: number;
  balls: number;
}>;

export type MilestoneDuckEvent = EventEnvelope<"MILESTONE_DUCK", {
  player: PlayerRef;
  balls_faced: number;
}>;

// Union of all events
export type MatchEvent =
  | MatchStartedEvent
  | InningsStartedEvent
  | InningsEndedEvent
  | MatchEndedEvent
  | DeliveryEvent
  | OverEndedEvent
  | MilestoneFiftyEvent
  | MilestoneCenturyEvent
  | MilestoneDuckEvent;
EOF

cat > packages/domain/src/events/index.ts << 'EOF'
export * from "./types.js";
EOF

# Match state types
cat > packages/domain/src/types/match-state.ts << 'EOF'
import type { PlayerRef, MatchClock } from "../events/types.js";

export type MatchStatus = 
  | "SCHEDULED"
  | "LIVE"
  | "INNINGS_BREAK"
  | "COMPLETED"
  | "ABANDONED"
  | "DEGRADED";

export type BatterState = {
  player: PlayerRef;
  runs: number;
  balls_faced: number;
  fours: number;
  sixes: number;
  is_out: boolean;
  dismissal?: string;
};

export type BowlerState = {
  player: PlayerRef;
  overs: number;
  maidens: number;
  runs: number;
  wickets: number;
  economy: number;
};

export type InningsState = {
  batting_team: string;
  bowling_team: string;
  runs: number;
  wickets: number;
  overs: number;
  balls_in_current_over: number;
  run_rate: number;
  batters: Record<string, BatterState>;
  bowlers: Record<string, BowlerState>;
  striker_id?: string;
  non_striker_id?: string;
  current_bowler_id?: string;
  last_6_balls: string[];
};

export type MatchSnapshot = {
  match_id: string;
  status: MatchStatus;
  format: "T20" | "ODI" | "TEST";
  teams: { home: string; away: string };
  venue: string;
  toss?: { winner: string; decision: "BAT" | "BOWL" };
  current_innings: number;
  innings: InningsState[];
  clock: MatchClock;
  last_event_id: string;
  updated_at: string;
};
EOF

cat > packages/domain/src/types/index.ts << 'EOF'
export * from "./match-state.js";
EOF

# Reducer - Pure function to apply events
cat > packages/domain/src/reducers/match-reducer.ts << 'EOF'
import type { MatchSnapshot, InningsState } from "../types/match-state.js";
import type { MatchEvent, DeliveryPayload } from "../events/types.js";

// =============================================================================
// PURE FUNCTION: applyEvent
// This is the ONLY way to mutate match state
// No side effects, no I/O, completely deterministic
// =============================================================================

export function applyEvent(state: MatchSnapshot, event: MatchEvent): MatchSnapshot {
  switch (event.event_type) {
    case "MATCH_STARTED":
      return {
        ...state,
        match_id: event.match_id,
        status: "LIVE",
        format: event.payload.format,
        teams: event.payload.teams,
        venue: event.payload.venue,
        toss: event.payload.toss,
        current_innings: 0,
        innings: [],
        clock: event.clock,
        last_event_id: event.event_id,
        updated_at: event.ingested_at,
      };

    case "INNINGS_STARTED":
      return {
        ...state,
        status: "LIVE",
        current_innings: state.current_innings + 1,
        innings: [
          ...state.innings,
          createNewInnings(event.payload.batting_team, event.payload.bowling_team),
        ],
        clock: event.clock,
        last_event_id: event.event_id,
        updated_at: event.ingested_at,
      };

    case "DELIVERY":
      return applyDelivery(state, event.payload, event);

    case "INNINGS_ENDED":
      return {
        ...state,
        status: "INNINGS_BREAK",
        clock: event.clock,
        last_event_id: event.event_id,
        updated_at: event.ingested_at,
      };

    case "MATCH_ENDED":
      return {
        ...state,
        status: "COMPLETED",
        clock: event.clock,
        last_event_id: event.event_id,
        updated_at: event.ingested_at,
      };

    case "OVER_ENDED":
    case "MILESTONE_FIFTY":
    case "MILESTONE_CENTURY":
    case "MILESTONE_DUCK":
      // Derived events don't change core state, just update clock
      return {
        ...state,
        clock: event.clock,
        last_event_id: event.event_id,
        updated_at: event.ingested_at,
      };

    default:
      return state;
  }
}

function createNewInnings(battingTeam: string, bowlingTeam: string): InningsState {
  return {
    batting_team: battingTeam,
    bowling_team: bowlingTeam,
    runs: 0,
    wickets: 0,
    overs: 0,
    balls_in_current_over: 0,
    run_rate: 0,
    batters: {},
    bowlers: {},
    last_6_balls: [],
  };
}

function applyDelivery(
  state: MatchSnapshot,
  delivery: DeliveryPayload,
  event: MatchEvent
): MatchSnapshot {
  const currentInningsIndex = state.current_innings - 1;
  if (currentInningsIndex < 0) return state;

  const currentInnings = state.innings[currentInningsIndex];
  if (!currentInnings) return state;

  const updatedInnings = updateInningsWithDelivery(currentInnings, delivery);
  const newInnings = [...state.innings];
  newInnings[currentInningsIndex] = updatedInnings;

  return {
    ...state,
    innings: newInnings,
    clock: event.clock,
    last_event_id: event.event_id,
    updated_at: event.ingested_at,
  };
}

function updateInningsWithDelivery(
  innings: InningsState,
  delivery: DeliveryPayload
): InningsState {
  // Update batter
  const strikerId = delivery.striker.player_id;
  const existingBatter = innings.batters[strikerId] || {
    player: delivery.striker,
    runs: 0,
    balls_faced: 0,
    fours: 0,
    sixes: 0,
    is_out: false,
  };

  const updatedBatter: typeof existingBatter = {
    ...existingBatter,
    runs: existingBatter.runs + delivery.runs.batter,
    balls_faced: existingBatter.balls_faced + 1,
    fours: existingBatter.fours + (delivery.runs.batter === 4 ? 1 : 0),
    sixes: existingBatter.sixes + (delivery.runs.batter === 6 ? 1 : 0),
    is_out: delivery.wicket !== undefined,
    dismissal: delivery.wicket?.kind,
  };

  // Update bowler
  const bowlerId = delivery.bowler.player_id;
  const existingBowler = innings.bowlers[bowlerId] || {
    player: delivery.bowler,
    overs: 0,
    maidens: 0,
    runs: 0,
    wickets: 0,
    economy: 0,
  };

  const updatedBowler: typeof existingBowler = {
    ...existingBowler,
    runs: existingBowler.runs + delivery.runs.total,
    wickets: existingBowler.wickets + (delivery.wicket ? 1 : 0),
  };

  // Update last 6 balls
  const ballDisplay = delivery.wicket
    ? "W"
    : delivery.extras?.wide
    ? "Wd"
    : delivery.extras?.no_ball
    ? "Nb"
    : String(delivery.runs.total);
  
  const last6 = [...innings.last_6_balls, ballDisplay].slice(-6);

  // Calculate overs
  const isLegalDelivery = !delivery.extras?.wide && !delivery.extras?.no_ball;
  const newBallsInOver = isLegalDelivery
    ? (innings.balls_in_current_over + 1) % 6
    : innings.balls_in_current_over;
  const newOvers = isLegalDelivery && innings.balls_in_current_over === 5
    ? innings.overs + 1
    : innings.overs;

  const newRuns = delivery.score_after.runs;
  const totalOvers = newOvers + newBallsInOver / 6;
  const runRate = totalOvers > 0 ? newRuns / totalOvers : 0;

  return {
    ...innings,
    runs: delivery.score_after.runs,
    wickets: delivery.score_after.wickets,
    overs: newOvers,
    balls_in_current_over: newBallsInOver,
    run_rate: Math.round(runRate * 100) / 100,
    batters: { ...innings.batters, [strikerId]: updatedBatter },
    bowlers: { ...innings.bowlers, [bowlerId]: updatedBowler },
    striker_id: delivery.wicket ? undefined : strikerId,
    non_striker_id: delivery.non_striker.player_id,
    current_bowler_id: bowlerId,
    last_6_balls: last6,
  };
}

// Create initial state
export function createInitialMatchState(matchId: string): MatchSnapshot {
