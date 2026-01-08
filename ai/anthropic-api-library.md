# Anthropic SSE Streaming Handler

Replace Anthropix library's buggy SSE parsing with our own implementation.

## Root Cause: Buffering Bug (NOT Concurrency)

`deps/anthropix/lib/anthropix.ex:481-508` uses regex-based parsing on raw HTTP chunks:

```elixir
@sse_regex ~r/event:\s*(\w+)\ndata:\s*({.+})\n/
```

**The fundamental flaw**: HTTP chunks have arbitrary byte boundaries, but SSE frames are delimited by `\n\n`. The regex runs on each HTTP chunk individually and **silently discards anything that doesn't match**. There is no buffer to accumulate partial frames across chunks.

**This is NOT a concurrency issue.** Chunks arrive and are processed sequentially. The problem is simply that partial SSE frames are thrown away instead of being buffered until the frame is complete.

### How Data Gets Lost

```
HTTP Chunk 1: "event: content_block_delta\ndata: {\"delta\": {\"text\": \"kera"
              ↑ Regex doesn't match (no closing }}\n) → SILENTLY DROPPED

HTTP Chunk 2: "tin\"}}\n\nevent: content_block_delta\ndata: {\"delta\": {\"text\": \" protein\"}}\n\n"
              ↑ Regex matches this frame, but "kera" from chunk 1 is already lost

Result: User sees " protein" but never sees "keratin"
```

### Reproduction Evidence

```
Input:  "Cynatine is a keratin"
Output: "Cynatine is a ker"  <- "atin" lost

Input:  "I should search for products that contain these ingredients"
Output: "I should search for products that these ingredients" <- "contain" lost

Fatal: Jason.DecodeError at anthropix.ex:558 - accumulated JSON is incomplete
```

## Completed

- [x] Diagnosed root cause - buffering bug in Anthropix regex-based SSE parser
- [x] Created SSE parser module at `lib/ingredient_ai_app/services/ai/sse.ex`
- [x] Created SSE parser tests at `test/ingredient_ai_app/services/ai/sse_test.exs`
- [x] Modified `lib/ingredient_ai_app/services/ai/completions/anthropic.ex` to use direct Req streaming with SSE parser
- [x] Added `raw_stream/2` public function for mockability in tests
- [x] Updated streaming tests to use SSE-formatted mock data
- [x] Reversed `raw_stream/2` args to enable piping: `body |> raw_stream(api_key)`
- [x] Fixed silent stream errors: `raw_stream/2` now connects eagerly and returns `{:ok, stream} | {:error, reason}`
- [x] Fixed `:done` data loss: emit final batch items before transitioning to done state (was discarding data in same chunk as `:done`)
- [x] Fixed message isolation: pattern match on Req async ref to avoid consuming unrelated process messages

## Current Work

## Next Steps

- [ ] Test synthetic data generation - verify no garbled output
- [ ] Test interactive chat streaming
- [ ] Test tool calls (input_json_delta accumulation)
- [ ] Test extended thinking (thinking_delta)
- [ ] Remove Anthropix dependency if fully replaced

## SSE Format Reference

```
event: message_start
data: {"type": "message_start", "message": {...}}

event: content_block_start
data: {"type": "content_block_start", "index": 0, "content_block": {"type": "text", "text": ""}}

event: content_block_delta
data: {"type": "content_block_delta", "index": 0, "delta": {"type": "text_delta", "text": "Hello"}}

event: content_block_stop
data: {"type": "content_block_stop", "index": 0}

event: message_delta
data: {"type": "message_delta", "delta": {"stop_reason": "end_turn"}, "usage": {...}}

event: message_stop
data: {"type": "message_stop"}
```

Delta types:
- `text_delta` - `{"text": "..."}`
- `input_json_delta` - `{"partial_json": "..."}` (tool use)
- `thinking_delta` - `{"thinking": "..."}` (extended thinking)

## Architecture

```
HTTP Response (raw chunks)
  → SSE Parser (accumulate frames, parse JSON)
  → StreamHandlerAnthropic (existing - handles content/tool/thinking deltas)
  → AgentStreamHandler (existing - domain events)
```

Keep unchanged:
- `lib/ingredient_ai_app/agent_tools/stream_handler_anthropic.ex`
- `lib/ingredient_ai_app/agents/agent_stream_handler.ex`

## API Reference

https://platform.claude.com/docs/en/api/messages-streaming
