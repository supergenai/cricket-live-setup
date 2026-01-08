# Agent Memory System

An abstraction for managing mutable sections of an agent's system prompt: rules and working memory.

## Overview

Agent memory provides two mutable areas that augment the agent's system prompt:

1. **Rules** - Structured directives that guide agent behavior
  - System rules (static, defined by agent at compile-time)
  - Runtime rules (dynamic, accumulated during conversation/session)
2. **Working Memory** - Current task context and artifacts

## Design Decisions

### Rules

#### System Rules (Static)
- Keyword lists defined in agent modules at compile-time
- Keys are atoms (safe - controlled by developers)
- Applied via `system_rules/2` after setting optional `system_rule_key/2` namespace
- Example:
  ```elixir
  state
  |> system_rule_key(:monographs)  # Optional namespace prefix
  |> system_rules([
      abilities: [search: "You can search monographs"],
      workflow: "When a user asks..."
    ])
  ```
- Converted to `Rule` structs at render time via `Rule.from_list/1`

#### Runtime Rules (Dynamic)
- `%Rule{key: String.t(), content: String.t()}` structs
- Keys are strings (safe - no atom creation from user input, prevents DOS attacks)
- Stored in `state.runtime_rules` (separate from system rules)
- Can be added via `handle_agent/2` callbacks, effects, or hooks
- Example: `%Rule{key: "runtime:user:preference", content: "User prefers terse responses"}`

#### Rule Rendering
- System rules converted to `Rule` structs first
- Runtime rules appended (always at bottom)
- All rendered as unified list with prefix distinction:
  ```markdown
  ## Rules
  - [monographs:abilities:search] You can search monographs
  - [monographs:workflow] When a user asks...
  - [runtime:user:preference] User prefers terse responses
  ```

### Working Memory

#### Structure
- Flat map: `%{atom() => String.t()}`
- Keys are atoms, values are markdown strings
- Examples:
  - `search_results: "| Result | Score |\n..."`
  - `current_task: "Analyzing Panax Ginseng safety profile"`

#### Updates
- Updated in `handle_agent/2` callbacks when processing tool results or child messages
- Updates happen BEFORE the message is sent to the API (ensures fresh context in system prompt)
- Example:
  ```elixir
  def handle_agent({:tool, {:completed, message}}, state) do
    case message.artifact do
      %Artifact{type: MonographSearchResults} = artifact ->
        state = assign_working_memory(state, :search_results, artifact.markdown)
        {:ok, state, []}
      _otherwise ->
        {:ok, state, []}
    end
  end
  ```

#### Rendering
- Injected as separate section in system prompt after Rules
- Each key becomes a markdown subsection:
  ```markdown
  ## Working Memory

  ### search_results
  | Result | Score |

  ### current_task
  Analyzing Panax Ginseng safety profile
  ```

### System Prompt Template

```
{{SYSTEM}}

## Rules
{{RULES}}

## Working Memory
{{WORKING_MEMORY}}

## Examples
{{EXAMPLES}}
```

## Implementation

### AgentState Fields
```elixir
field :working_memory, :map, default: %{}
field :runtime_rules, {:array, :map}, default: []
```

### AgentState Helpers

**Working Memory:**
- `assign_working_memory(state, key, content)` - assign single key
- `put_working_memory(state, map)` - replace entire map
- `delete_working_memory(state, key)` - delete single key

**Runtime Rules:**
- `add_runtime_rule(state, %Rule{})` - append single rule
- `put_runtime_rules(state, [%Rule{}])` - replace all runtime rules
- `delete_runtime_rule(state, key)` - remove rule by key

### Rule Module
```elixir
defmodule IngredientAiApp.Agents.Rule do
  defstruct [:key, :content]

  @type t :: %__MODULE__{
    key: String.t(),
    content: String.t()
  }

  @spec from_list(keyword()) :: [t()]
  # Flattens nested keyword list to Rule structs
end
```

### Storage (Chat-scoped)

**Schema Changes:**
```elixir
# chats table
field :working_memory, :map  # JSONB column
field :runtime_rules, {:array, :map}  # JSONB array of Rule structs
```

**Loading:**
- Restored in `ChatAgentHook.handle_agent({:get_or_create_chat, chat}, state)`
- Applied before first turn

**Persistence:**
- Agent returns `{:ok, state, [persist_chat: chat_id]}` after updating memory/rules
- Existing chat persistence effect saves working_memory and runtime_rules

## Completed
- [x] Add `working_memory` and `runtime_rules` fields to AgentState (schema fields, JSON encoder, changeset casting)
- [x] Implement AgentState helper functions (assign_working_memory, put_working_memory, delete_working_memory, add_runtime_rule, put_runtime_rules, delete_runtime_rule)
- [x] Create Rule module with `from_list/1` and move rule list flattening from SystemPrompt
- [x] Update SystemPrompt.fetch_rules/1 to merge system and runtime rules
- [x] Add SystemPrompt.fetch_working_memory/1 to render working memory as markdown subsections
- [x] Update SystemPrompt template to include Working Memory section
- [x] Add MonographResearch.handle_agent/2 callback example updating working memory on search completion

## Current Work

## Next Steps
- [ ] Add migration for chats table columns
- [ ] Add effect for saving memory and rules to Chat
- [ ] Update ChatAgentHook for loading/saving rules and memory
