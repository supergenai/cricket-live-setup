# Structured Executor Behaviour

## Usage Example

```elixir
# Basic executor with runtime config
defmodule IngredientAiApp.FnordExecutor do
  use IngredientAiApp.Agents.StructuredExecutor,
    schema: IngredientAiApp.Schema.Fnord,
    template: "Extract {{FNORD_TYPE}} information from {{SOURCE}}."
end

IngredientAiApp.FnordExecutor.execute(
  fnord_type: "nutritional",
  source: "scientific paper",
  config: [
    provider: :anthropic,
    model: "claude-sonnet-4-5-20250929"
  ]
)
# Returns: {:ok, %IngredientAiApp.Schema.Fnord{...}}

# With default config at module level
defmodule IngredientAiApp.ConfiguredExecutor do
  use IngredientAiApp.Agents.StructuredExecutor,
    schema: IngredientAiApp.Schema.Fnord,
    template: "Extract {{FNORD_TYPE}} information from {{SOURCE}}.",
    config: [
      provider: :anthropic,
      model: "claude-sonnet-4-5-20250929",
      max_retries: 5
    ]
end

# Uses default config
IngredientAiApp.ConfiguredExecutor.execute(
  fnord_type: "nutritional",
  source: "scientific paper"
)

# Override specific config at runtime
IngredientAiApp.ConfiguredExecutor.execute(
  fnord_type: "nutritional",
  source: "scientific paper",
  config: [model: "claude-opus-4-20250514"]
)
```

