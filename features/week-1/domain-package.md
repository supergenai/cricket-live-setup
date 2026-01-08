# Domain Package

Core domain package containing event types, validation, and state management for cricket match data.

## Owner
Tech Lead Agent

## Priority
P0

## Acceptance Criteria
- [ ] JSON schema validation works with AJV
- [ ] applyEvent reducer is tested with all event types
- [ ] Invariant tests pass (balls can't go backwards, wickets 0-10, score can't decrease)
- [ ] Package exports clean TypeScript types
- [ ] All exports are used (no dead code)

## Completed
- [x] (empty initially)

## Current Work
- [ ] Create @cricket-live/domain package structure
  - Set up package.json with TypeScript configuration
  - Configure tsconfig.json for strict mode
  - Set up build scripts

- [ ] Define event types in TypeScript
  - Create MatchEvent discriminated union type
  - Define all event subtypes (BallEvent, WicketEvent, OverEvent, etc.)
  - Export core types (Match, Innings, Over, Ball, Player, Team)

- [ ] Implement JSON schema validation with AJV
  - Create JSON schemas for each event type
  - Set up AJV validator with strict mode
  - Write validation helper functions
  - Add schema compilation tests

- [ ] Implement applyEvent reducer
  - Create reducer function that applies events to match state
  - Handle all event types correctly
  - Maintain immutability
  - Write unit tests for each event type

- [ ] Create snapshot types
  - Define MatchSnapshot type
  - Define InningsSnapshot type
  - Define OverSnapshot type
  - Ensure snapshots are serializable

- [ ] Write invariant tests
  - Test: balls in an over can't go backwards (0-6)
  - Test: wickets remain between 0-10
  - Test: total score can't decrease
  - Test: over number can't decrease
  - Test: runs on a ball must be valid (0-6, or boundaries)
  - Add property-based tests with fast-check

## Next Steps
- [ ] Document the event sourcing architecture
- [ ] Add JSDoc comments to all public APIs
- [ ] Create example usage in README
- [ ] Set up package publishing to npm (if private registry needed)
