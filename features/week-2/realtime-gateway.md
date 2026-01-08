# Realtime Gateway

SSE-based realtime gateway for streaming match updates to clients with connection management and backpressure handling.

## Owner
Realtime Agent

## Priority
P0

## Acceptance Criteria
- [ ] Clients receive updates within 2-3 seconds of ingest
- [ ] Handles 100 concurrent connections stably
- [ ] SSE endpoint at /matches/{id}/live operational
- [ ] Backpressure prevents memory exhaustion
- [ ] Anonymous access allowed until gating threshold
- [ ] Graceful connection cleanup on client disconnect

## Completed
- [x] (empty initially)

## Current Work
- [ ] Implement SSE endpoint /matches/{id}/live
  - Set proper headers: text/event-stream, no-cache
  - Keep connection alive with heartbeat messages
  - Handle client disconnection gracefully
  - Return 404 if match not found

- [ ] Subscribe to Firestore snapshot + event stream
  - Listen to /matches/{matchId}/snapshot for state changes
  - Listen to /matches/{matchId}/events for new events
  - Combine both streams into single SSE feed
  - Include event type in SSE message data

- [ ] Client connection management
  - Track active connections per match
  - Maintain connection registry with timestamps
  - Implement connection timeout (5 min idle)
  - Clean up subscriptions on disconnect

- [ ] Implement backpressure handling
  - Buffer size limit per connection (100 messages)
  - Drop oldest messages if buffer full
  - Emit warning event when backpressure applied
  - Monitor per-connection memory usage

- [ ] Access rules implementation
  - Allow anonymous access initially
  - Track unique viewers per match
  - Apply gating (auth required) after threshold reached
  - Return 401 with upgrade message when gated

## Next Steps
- [ ] Add connection metrics (active connections, throughput)
- [ ] Implement reconnection token for seamless resume
- [ ] Add compression for large event payloads
- [ ] Create load testing suite for 1000+ connections
