# AI Commentary Orchestrator

Implements the core AI prompt execution system for generating cricket commentary with strict JSON validation, safety constraints, and provider abstraction.

## Owner
AI Agent

## Priority
P0

## Acceptance Criteria
- [ ] Always returns valid JSON or gracefully skips on failure
- [ ] Safety rules enforced (no profanity, no speculation on injuries)
- [ ] Retry logic handles LLM failures without crashing
- [ ] Schema validation catches malformed outputs
- [ ] Provider-agnostic design allows switching LLMs

## Completed
- [x] (empty initially)

## Current Work
- [ ] Implement prompt runner module (no LangChain)
  - Create `PromptRunner` module with execute/2 function
  - Handle HTTP requests to LLM API endpoints
  - Implement timeout handling (10s max per call)
  - Return {:ok, result} | {:error, reason} tuples

- [ ] Create prompt templates
  - Live Commentary Line template (for WICKET, FOUR, SIX, MILESTONE)
    - Input: event_type, player_name, runs, ball_details, match_context
    - Output: {commentary_line: string, excitement_level: 1-10}
  - Over Summary template
    - Input: over_number, balls[], runs_scored, wickets
    - Output: {summary: string, key_moments: []}
  - Innings Summary template
    - Input: team_name, total_runs, wickets, overs, top_scorers[]
    - Output: {summary: string, highlights: [], turning_points: []}
  - Meme Caption template
    - Input: event_type, context, player_name
    - Output: {caption: string, meme_type: "celebration"|"disaster"|"milestone"}

- [ ] Implement strict JSON output parsing with schema validation
  - Use ExJsonSchema or similar for validation
  - Define schemas for each template type
  - Validate structure before returning
  - Log validation failures for debugging

- [ ] Add retry logic (max 1 retry on invalid JSON)
  - Retry only on parse/validation errors
  - Don't retry on timeout or rate limit errors
  - Track retry metrics (success rate after retry)

- [ ] Enforce safety constraints
  - Pre-prompt instructions: no profanity, no injury speculation
  - Post-processing filter for flagged content
  - Fallback to generic commentary if safety violated
  - Log all safety violations

- [ ] Create LLM provider abstraction
  - Define `LLMProvider` behaviour
  - Implement OpenAI adapter
  - Implement Anthropic adapter (optional)
  - Configuration-based provider selection
  - Swap providers via config without code changes

## Next Steps
- [ ] Add telemetry for prompt execution (latency, token usage)
- [ ] Implement prompt caching for repeated contexts
- [ ] Build prompt testing harness with fixtures
- [ ] Add cost tracking per match/session
