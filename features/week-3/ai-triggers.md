# AI Commentary Triggers

Manages when and how AI commentary generation is triggered based on match events, with rate limiting and cost controls.

## Owner
AI Agent

## Priority
P0

## Acceptance Criteria
- [ ] Cost bounded by per-match token limits
- [ ] No spam (intelligent batching and deduplication)
- [ ] Triggers fire on correct events with proper context
- [ ] Rate limits prevent runaway costs
- [ ] Queue management handles concurrent matches gracefully

## Completed
- [x] (empty initially)

## Current Work
- [ ] Trigger commentary on key events
  - WICKET event → Immediate live commentary line
  - FOUR event → Immediate live commentary line
  - SIX event → Immediate live commentary line
  - MILESTONE event (50, 100, 200 runs for team/player) → Immediate commentary
  - OVER_ENDED event → Queue for batch processing
  - Include match context (score, overs, required run rate) in trigger

- [ ] Implement per-match rate limits
  - Track tokens consumed per match in Redis or ETS
  - Set max tokens/minute cap (e.g., 1000 tokens/min)
  - Reject triggers if limit exceeded
  - Reset counter every minute
  - Log rate limit violations with match_id

- [ ] Batch summaries every 2 overs
  - Collect OVER_ENDED events in queue
  - When over_number % 2 == 0, trigger Over Summary
  - Include previous 2 overs data
  - Clear queue after summary generation
  - Handle edge case: innings ends mid-batch

- [ ] Generate innings summary at innings end
  - Listen for INNINGS_END event
  - Trigger Innings Summary prompt
  - Include full innings statistics
  - Mark as high-priority in queue
  - Wait for summary before allowing next innings UI update

- [ ] Implement commentary queue management
  - Priority queue: WICKET > SIX > FOUR > MILESTONE > OVER_SUMMARY
  - Process queue with GenServer or Broadway pipeline
  - Concurrent execution limit (max 3 parallel LLM calls)
  - Timeout old queue items (>30s) to prevent backlog
  - Backpressure handling when queue exceeds 50 items
  - Per-match queue isolation (different matches don't interfere)

## Next Steps
- [ ] Add dynamic rate limit adjustment based on match phase
- [ ] Implement commentary deduplication (similar events within 10s)
- [ ] Build admin dashboard for monitoring trigger metrics
- [ ] Add A/B testing for different trigger thresholds
