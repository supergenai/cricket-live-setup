# Tool Progress Broadcasting with Event-Based Architecture

## Overview
Create a reusable `ProgressBroadcaster` behavior that allows any function module (like `Generator`) to emit progress events that automatically flow through the tool event system to ChatView, eliminating the need for callbacks and manual PubSub subscriptions.

## Current State Analysis

### Existing Callback-Based Flow
**Location**: `lib/ingredient_ai_app/formulas/tools.ex` (lines 67-88, 138-148)

**Current Problems**:
- Tools require `:on_request_created` callback parameter in schema
- `build_callback/1` creates user-specific PubSub broadcaster (lines 138-148)
- LiveView must subscribe to user-specific topic: `"user:#{user_id}:formulation_setup"`
- Then LiveView must subscribe AGAIN to formulation-specific events
- Generator broadcasts to `formulation_request.id` topic (separate from chat)
- Dual subscription model is complex and error-prone

**Current Flow**:
```
Tool calls Generator with callback
  ↓
Generator executes callback on creation
  ↓
Callback broadcasts to user-specific PubSub topic
  ↓
LiveView receives setup event
  ↓
LiveView subscribes to formulation-specific events
  ↓
Generator broadcasts progress to formulation topic
  ↓
LiveView receives progress events
```

### ChatView Already Has Tool Events!
**Location**: `lib/ingredient_ai_app_web/chat_view/event_handlers.ex` (lines 80-108)

**Existing Infrastructure**:
- ChatView handles `:tool` events: `:started`, `:called`, `:completed`, `:failed`
- ReplyExecutor broadcasts tool events to chat PubSub (lines 256-289)
- ChatView is already subscribed to chat_id topic
- Line 102: `apply_results(tool_result_message.artifact.entity_id)` automatically loads entity!

**We're reinventing the wheel!** ChatView already provides everything we need.

## Target Architecture

### ProgressBroadcaster Behavior
Create a reusable behavior that any function module can use to emit progress events.

**Location**: `lib/ingredient_ai_app/behaviours/progress_broadcaster.ex`

```elixir
defmodule IngredientAiApp.Behaviours.ProgressBroadcaster do
  @moduledoc """
  Allows function modules to broadcast progress events that are automatically
  captured by Tool execution and forwarded to chat PubSub.

  When a function is called by a tool through ReplyExecutor, it automatically
  receives a :progress_broadcaster in opts that connects to the chat PubSub system.

  ## Usage

      defmodule MyModule do
        use IngredientAiApp.Behaviours.ProgressBroadcaster

        def process(opts) do
          broadcast_progress(:started, %{message: "Starting..."}, opts)
          # ... work ...
          broadcast_progress(:processing, %{progress: 50}, opts)
          # ... more work ...
          broadcast_progress(:completed, %{result: result}, opts)
          {:ok, result}
        end
      end
  """

  defmacro __using__(_opts) do
    quote do
      @doc """
      Broadcasts a progress event through the tool event system.

      If opts contains a :progress_broadcaster function, calls it with event_type and payload.
      If no broadcaster present, silently succeeds (graceful degradation for non-tool usage).

      ## Parameters
      - event_type: Atom identifying the progress event type (e.g., :started, :completed)
      - payload: Map containing event data
      - opts: Keyword list that may contain :progress_broadcaster function

      ## Examples

          broadcast_progress(:research_complete, %{study_count: 10}, opts)
          broadcast_progress(:formulation_started, %{formula_count: 3}, opts)
      """
      def broadcast_progress(event_type, payload, opts \\ []) when is_atom(event_type) and is_map(payload) do
        case Keyword.get(opts, :progress_broadcaster) do
          broadcaster when is_function(broadcaster, 2) ->
            broadcaster.(event_type, payload)

          nil ->
            # No broadcaster present - this is fine, module may be called outside tool context
            :ok
        end
      end
    end
  end
end
```

### Event Flow Architecture
```
[Generator uses ProgressBroadcaster]
Generator.broadcast_progress(:research_complete, payload, opts)
  ↓ (checks opts[:progress_broadcaster])
progress_broadcaster.(:research_complete, payload)
  ↓ (function injected by ReplyExecutor)
PubSub.broadcast(chat_id, subject: :tool, event: :progress, payload: {:research_complete, payload})
  ↓ (ChatView already subscribed to chat_id)
ChatView receives {:chat, {:tool, :progress, {:research_complete, payload}}}
  ↓ (LiveView can override handle_info)
Generate.Formulas handles specific progress events
```

## Implementation Tasks

### Phase 1: Create ProgressBroadcaster Behavior
- [ ] Create `lib/ingredient_ai_app/behaviours/progress_broadcaster.ex`
- [ ] Implement `__using__` macro that provides `broadcast_progress/3`
- [ ] Add comprehensive documentation and examples
- [ ] Ensure graceful degradation when no broadcaster present

### Phase 2: Update ReplyExecutor to Inject Broadcaster
- [ ] Read `lib/ingredient_ai_app/chats/reply_executor.ex`
- [ ] In `execute_tool_call/3` (line 344), create progress broadcaster function:
  ```elixir
  progress_broadcaster = fn event_type, payload ->
    PubSub.broadcast(
      chat_id,
      subject: :tool,
      event: :progress,
      payload: {event_type, payload}
    )
  end
  ```
- [ ] Add `:progress_broadcaster` to opts_with_user before calling tool
- [ ] Ensure broadcaster has access to chat_id from scope

### Phase 3: Update Generator to Use ProgressBroadcaster
- [ ] Read `lib/ingredient_ai_app/formulas/generator.ex`
- [ ] Add `use IngredientAiApp.Behaviours.ProgressBroadcaster` at top
- [ ] Update `formulate/1` to accept and pass opts to `generate_formulas/2`
- [ ] Replace all `PubSub.broadcast(formulation_request.id, ...)` calls with:
  - Line 206: `broadcast_progress(:started, formulation_request, opts)`
  - Line 214: `broadcast_progress(:research_complete, %{study_claim_dosages: study_claim_dosages}, opts)`
  - Line 245: `broadcast_progress(:no_research_found, %{message: "..."}, opts)`
  - Line 273: `broadcast_progress(:formulation_started, %{formula_count: formula_count}, opts)`
  - Line 287: `broadcast_progress(:formulation_completed, %{formulas: formulas}, opts)`
  - Line 228, 302: `broadcast_progress(:failed, %{error: reason}, opts)`
- [ ] Ensure opts are threaded through all function calls
- [ ] Keep existing `Store.update_formulation_request_status` calls (still needed for persistence)

### Phase 4: Update Formulas.AgentTools
- [ ] Read `lib/ingredient_ai_app/formulas/tools.ex`
- [ ] Remove `:on_request_created` from `@formulate_opts_schema` (line 82-85)
- [ ] Remove `:on_request_created` from `@amend_formula_opts_schema` if present
- [ ] Update `formulate/1` (line 67-88):
  - Remove `on_request_created` callback extraction (line 117)
  - Remove callback execution (lines 127-129)
  - Tools now just pass opts through to Generator
- [ ] Update `amend_formula/1` (line 90-128) similarly
- [ ] Remove `build_callback/1` helper function (lines 138-148)
- [ ] Tool functions now look like:
  ```elixir
  def formulate(opts) do
    validated_opts = NimbleOptions.validate!(opts, @formulate_opts_schema)
    # ... existing validation ...
    Generator.formulate(validated_opts)  # Just pass through
  end
  ```

### Phase 5: Add Tool Progress Handler to ChatView
- [ ] Read `lib/ingredient_ai_app_web/chat_view/event_handlers.ex`
- [ ] Add new handler after line 108:
  ```elixir
  def handle_info({:chat, {:tool, :progress, {event_type, payload}}}, socket) do
    Logger.debug("Tool progress event: #{event_type}, payload: #{inspect(payload)}")
    # Default: just log, LiveViews can override for specific handling
    {:noreply, socket}
  end
  ```
- [ ] Add to moduledoc list of events (line 29)
- [ ] Document that LiveViews can override for custom progress handling

### Phase 6: Update Generate.Formulas LiveView
- [ ] Read `lib/ingredient_ai_app_web/live/generate/formulas.ex`
- [ ] Remove user-specific PubSub subscription in `apply_params/3` (lines 152-159)
- [ ] Remove `handle_info({:setup_formulation_request, ...}, socket)` (lines 382-409)
- [ ] Override tool progress handlers:
  ```elixir
  def handle_info({:chat, {:tool, :progress, {:started, formulation_request}}}, socket) do
    # Subscribe to formulation-specific events here
    Formulas.subscribe(formulation_request)

    socket =
      socket
      |> assign(:generation_status, "setup_complete")
      |> assign(:generation_status_text, "Query extracted successfully")
      |> assign(:formulation_request, AsyncResult.ok(formulation_request))
      |> assign(:current_query, formulation_request.query || "")
      |> push_event("scroll_to_section", %{section_id: "workflow-step-2"})

    {:noreply, socket}
  end

  def handle_info({:chat, {:tool, :progress, {:research_complete, payload}}}, socket) do
    # Handle research completion
    # ... existing logic from line 437-483 ...
  end

  def handle_info({:chat, {:tool, :progress, {:formulation_completed, payload}}}, socket) do
    # Handle formulation completion
    # ... existing logic from line 486-512 ...
  end

  # Add similar handlers for :no_research_found, :failed, etc.
  ```
- [ ] Keep existing formulation-specific event handlers (lines 412-540)
- [ ] Those still come through `{:formulas, {:formulation_request, ...}}` from PubSub.subscribe

### Phase 7: Testing
- [ ] Test tool execution with progress events
- [ ] Verify events arrive in correct order
- [ ] Test graceful degradation when Generator called outside tool context
- [ ] Verify ChatView receives and handles progress events
- [ ] Test Generate.Formulas workflow end-to-end
- [ ] Ensure entity_id in artifact triggers proper entity loading
- [ ] Test that removing callback doesn't break existing functionality

### Phase 8: Cleanup
- [ ] Remove unused Formulas.PubSub functions if they're only for formulation_request topics
- [ ] Update any documentation referencing callbacks
- [ ] Search codebase for other tools that might benefit from ProgressBroadcaster
- [ ] Consider adding ProgressBroadcaster to other long-running operations

## Technical Specifications

### ProgressBroadcaster API
```elixir
# Behavior Usage
defmodule MyModule do
  use IngredientAiApp.Behaviours.ProgressBroadcaster

  def process(opts) do
    broadcast_progress(:started, %{...}, opts)
    broadcast_progress(:completed, %{result: ...}, opts)
  end
end
```

### Broadcaster Function Signature
```elixir
# Created by ReplyExecutor, injected into opts
progress_broadcaster :: (event_type :: atom(), payload :: map()) -> :ok
```

### Tool Progress Event Format
```elixir
{:chat, {:tool, :progress, {event_type :: atom(), payload :: map()}}}

# Examples:
{:chat, {:tool, :progress, {:started, %{formulation_request: ...}}}}
{:chat, {:tool, :progress, {:research_complete, %{study_claim_dosages: [...]}}}}
{:chat, {:tool, :progress, {:formulation_completed, %{formulas: [...]}}}}
```

### Graceful Degradation
When called outside tool context (no :progress_broadcaster in opts):
- `broadcast_progress/3` returns `:ok` silently
- No errors or warnings
- Function continues normally
- Useful for testing or direct Generator calls

## Benefits

### Unified Event Architecture
- Single event flow through chat PubSub system
- No dual subscription model
- ChatView handles all tool events consistently
- Leverages existing infrastructure

### Reusable Pattern
- Any module can use ProgressBroadcaster
- Works for any long-running operation
- Graceful degradation for non-tool usage
- Easy to understand and maintain

### Simplified Tool Implementation
- No callback parameters in tool schemas
- Tools just pass opts through
- No manual PubSub management
- Cleaner function signatures

### Better Developer Experience
- Clear event flow
- Easier to debug
- Consistent patterns
- Self-documenting through events

## Success Criteria
- [ ] ProgressBroadcaster behavior created and documented
- [ ] ReplyExecutor injects progress broadcaster automatically
- [ ] Generator uses ProgressBroadcaster for all progress events
- [ ] ChatView handles tool progress events with default logging
- [ ] Generate.Formulas overrides progress handlers for custom behavior
- [ ] Callback parameter removed from Formulas.AgentTools
- [ ] User-specific setup subscription removed from LiveView
- [ ] All existing formulation functionality works unchanged
- [ ] Events arrive in correct order at LiveView
- [ ] Graceful degradation when called outside tool context
- [ ] No breaking changes to external APIs

## Risks and Mitigation

### Risk: Event Ordering
- **Issue**: Progress events might arrive out of order
- **Mitigation**: Events are sent synchronously through PubSub, order guaranteed within same process

### Risk: Missing Broadcaster
- **Issue**: Generator called without progress_broadcaster in opts
- **Mitigation**: Graceful degradation built into behavior, returns :ok silently

### Risk: Breaking Existing Functionality
- **Issue**: Removing callbacks might break existing code
- **Mitigation**:
  - Keep existing formulation-specific event handlers
  - Thorough testing of complete workflow
  - Progressive rollout with feature flag if needed

### Risk: Increased Coupling to Chat System
- **Issue**: Generator now depends on chat PubSub
- **Mitigation**: Dependency is optional via broadcaster function, can be mocked for testing

## Future Enhancements

### Other Modules Using ProgressBroadcaster
- Monograph research operations
- Study processing pipelines
- Document analysis workflows
- Any long-running agent operations

### Enhanced Progress Events
- Progress percentage tracking
- Estimated time remaining
- Cancellation support
- Pause/resume capabilities

### Testing Infrastructure
- Mock broadcaster for unit tests
- Event recording for integration tests
- Progress timeline visualization in dev tools

## Notes

This refactor simplifies the tool event architecture by leveraging the existing ChatView infrastructure. The key insight is that ChatView already handles tool events perfectly - we just need to make progress events flow through the same system instead of maintaining a separate PubSub subscription model.

The ProgressBroadcaster behavior provides a clean, reusable pattern that any module can adopt for broadcasting progress without coupling to the chat system. The graceful degradation ensures the pattern works everywhere, not just in tool context.
