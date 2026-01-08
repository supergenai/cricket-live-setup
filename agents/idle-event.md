# Agent Idle Event

Add `{:agent, :idle}` event to EffectServer for session-based completion detection.

## Motivation

`{:turn, :completed}` fires after each LLM response, but tools and sub-agents may still be running. Hooks that need "agent is truly done" (like tracing) have no reliable signal.

## Completed

- [x] Add `AgentState.idle?/1` convenience function
- [x] Add `check_idle/1` and `emit_idle/1` to EffectServer
- [x] Modify `consume_inbox/1` to emit idle in empty branch
- [x] Add tests for idle detection (AgentState and EffectServer)

## Current Work

## Next Steps

- [ ] Update SyntheticHook to use `{:agent, :idle}` (in synthetic-traces branch)
- [ ] Consider migrating TraceEffect to use `{:agent, :idle}`

## Implementation Notes

### Idle Conditions

```elixir
def idle?(%__MODULE__{} = state) do
  map_size(state.child_processes) == 0 and length(state.messages) > 0
end
```

### Event Emission Point

In `check_inbox/1` empty branch, after effects have processed:

```elixir
case state.inbox do
  [] ->
    {:noreply, state |> check_idle()}
  _ ->
    consume_inbox(state)
end
```
