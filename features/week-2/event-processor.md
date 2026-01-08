# Event Processor

Robust event processing pipeline with idempotency, automatic event derivation, and data quality gates.

## Owner
Data Ingestion Agent

## Priority
P0

## Acceptance Criteria
- [ ] Replaying same feed produces identical Firestore snapshot
- [ ] Derived events (OVER_ENDED, MILESTONE_*) fire correctly
- [ ] Invalid events rejected with clear error messages
- [ ] DEGRADED mode activates when feed inconsistencies detected
- [ ] Event log subcollection maintains chronological order
- [ ] Idempotency prevents duplicate processing

## Completed
- [x] (empty initially)

## Current Work
- [ ] Implement idempotency mechanism
  - Use composite key: event_id + idempotency_key
  - Store processed event IDs in Firestore
  - Return early if event already processed

- [ ] Firestore write structure
  - Write snapshot document to /matches/{matchId}/snapshot
  - Append events to /matches/{matchId}/events subcollection
  - Include timestamp and sequence number

- [ ] Derive OVER_ENDED events automatically
  - Detect when ball count reaches 6
  - Emit OVER_ENDED with over summary stats
  - Reset ball counter

- [ ] Derive milestone events
  - MILESTONE_FIFTY: batsman reaches 50 runs
  - MILESTONE_CENTURY: batsman reaches 100 runs
  - MILESTONE_DUCK: batsman out for 0
  - Track batsman state to avoid duplicate milestones

- [ ] Implement data quality gates
  - Validate required fields present
  - Check score consistency (runs <= balls * 6)
  - Verify batsman/bowler IDs exist
  - Reject malformed events with detailed errors

- [ ] Implement DEGRADED mode
  - Detect score rollbacks or inconsistencies
  - Set match status to DEGRADED
  - Log inconsistency details
  - Continue processing but flag data as unreliable

## Next Steps
- [ ] Add metrics collection (events/sec, rejection rate)
- [ ] Implement retry logic for transient Firestore failures
- [ ] Add event validation schema versioning
- [ ] Create monitoring dashboard for data quality
