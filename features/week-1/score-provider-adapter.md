# Score Provider Adapter

Build adapter layer to normalize cricket score provider data into internal MatchEvent format.

## Owner
Data Ingestion Agent

## Priority
P0

## Acceptance Criteria
- [ ] Can replay a full match feed into processor
- [ ] Fixtures cover all event types (ball, wicket, over, innings, match)
- [ ] Mock provider produces deterministic data
- [ ] Polling mechanism works reliably
- [ ] Adapter handles all provider quirks and edge cases

## Completed
- [x] (empty initially)

## Current Work
- [ ] Define provider interface
  - Create TypeScript interface for provider contract
  - Define fetchMatchData method signature
  - Define polling interval configuration
  - Document expected provider data format
  - Create error types for provider failures

- [ ] Create mock provider with deterministic fixtures
  - Build fixtures for a complete T20 match
  - Include all event types: runs, wickets, boundaries, extras, overs
  - Create edge cases: run outs, stumpings, no balls, wides
  - Ensure fixtures are reproducible
  - Add timestamps for realistic replay

- [ ] Build adapter that normalizes provider data to MatchEvent[]
  - Parse provider data format
  - Map to internal MatchEvent types
  - Handle missing or malformed data gracefully
  - Validate events before returning
  - Add comprehensive unit tests

- [ ] Create test fixtures for a full match
  - Complete innings with 20 overs
  - Multiple wickets at different stages
  - Boundaries (4s and 6s)
  - Extras (wides, no-balls, byes, leg-byes)
  - Partnerships and milestones
  - Match conclusion events

- [ ] Implement polling mechanism
  - Create configurable polling interval
  - Handle rate limiting from provider
  - Implement exponential backoff on errors
  - Detect and handle duplicate events
  - Add circuit breaker for provider outages
  - Log all polling activity

## Next Steps
- [ ] Integrate with real cricket data provider API
- [ ] Add provider health monitoring
- [ ] Create provider switching mechanism for failover
- [ ] Implement caching layer for provider responses
- [ ] Add metrics for provider performance
