# StructuredExecutor Multi-Template Support

Enhance `StructuredExecutor` to support three mutually exclusive modes: single template (backward compatible), multi-template with generated functions per template, and custom params with overridden prompt logic.

## Completed

- SPIKE: Analyzed current implementation and created detailed refactoring plan
- Implemented three-mode system (single template, multi-template, custom params)
- Migrated AgentDetailsUpdater to Mode 2 (execute_add/1, execute_remove/1)
- Migrated AgentDetailsSummaryGenerator to Mode 1
- Updated SubstanceAdder and SubstanceRemover to use new API
- Added comprehensive test coverage (29 tests for StructuredExecutor)
- Improved documentation with examples of all three modes
- Eliminated code duplication via generate_execute_body_ast and merge_config_defaults_ast helpers
- Made error messages consistent across modes
- Added validation to prevent :config param in params mode
- Fixed all test mocks in SubstanceAdderTest and SubstanceRemoverTest (9 stubs updated)
- Full test suite passing: 4816 tests, 0 failures

## Current Work

## Next Steps

### Core Implementation

- [ ] Add mode detection and validation in `__using__/1` macro
  - Validate exactly one of `template:`, `templates:`, or `params:` is provided
  - Raise compile error with clear message if multiple or none provided
  - Set mode-specific module attributes (`@mode`, `@template`, `@templates`, or `@params`)

- [ ] Extract template variables for Mode 1 & 2
  - Mode 1: Single template variable extraction (existing logic)
  - Mode 2: Extract variables per template, store as `%{template_name => [vars]}`
  - Validate no template variable is named "config" across all templates

- [ ] Implement Mode 1 (Single Template) - backward compatible
  - Keep existing `execute/1` generation logic
  - Maintain default `prompt/1` implementation with `Prompts.template!/2`
  - Ensure all existing tests pass

- [ ] Implement Mode 2 (Multi-Template)
  - Generate `execute_#{template_name}/1` for each template in `templates:` map
  - Each function gets its own NimbleOptions schema with only its template variables
  - Each function calls default `prompt/1` with template name parameter (internal only)
  - Generate per-function documentation with specific variables listed

- [ ] Implement Mode 3 (Custom Params)
  - Generate single `execute/1` with provided `params:` schema
  - In `__before_compile__/1`, verify `prompt/1` callback was overridden
  - Raise compile error if `prompt/1` not overridden: "params: mode requires prompt/1 override"
  - Generate documentation showing custom params schema

### Validation & Safety

- [ ] Add compile-time checks for mode conflicts
  - Error if `template:` and `templates:` both provided
  - Error if `template:` or `templates:` used with `params:`
  - Error if `prompt/1` overridden in Mode 1 or Mode 2
  - Error if `prompt/1` not overridden in Mode 3

- [ ] Validate template names in Mode 2
  - Must be valid atoms
  - Cannot be Elixir keywords or reserved words
  - Cannot be empty map

- [ ] Update NimbleOptions schema for macro options
  - Add `templates:` as `type: {:map, :atom, :string}` or keyword list
  - Add `params:` as `type: :non_empty_keyword_list` with NimbleOptions schema format
  - Make `template:`, `templates:`, and `params:` mutually exclusive

### Documentation

- [ ] Update module @moduledoc with three mode examples
  - Show Mode 1 (single template) example
  - Show Mode 2 (multi-template) example with different variables per template
  - Show Mode 3 (custom params) example with struct/atom params
  - Document compile-time validation rules

- [ ] Generate accurate per-function @doc
  - Mode 1: Document extracted variables and config
  - Mode 2: Each `execute_*` function documents only its specific variables
  - Mode 3: Document custom params schema exactly as defined
  - Include returns and error cases

### Migration & Testing

- [ ] Refactor `AgentDetailsUpdater` to use Mode 2
  - Replace single template with `templates: [add: "...", remove: "..."]`
  - Remove custom `prompt/1` override
  - Update callers to use `execute_add/1` and `execute_remove/1`
  - Remove `change_type` parameter from calls

- [ ] Write tests for Mode 1 (existing behavior)
  - Ensure backward compatibility
  - Test variable extraction
  - Test execute/1 generation

- [ ] Write tests for Mode 2 (multi-template)
  - Test multiple `execute_*` functions generated
  - Test each function validates only its variables
  - Test different variables per template
  - Test compile errors for invalid template names

- [ ] Write tests for Mode 3 (custom params)
  - Test execute/1 with custom param types (map, atom, struct)
  - Test compile error when prompt/1 not overridden
  - Test custom prompt/1 receives correct opts

- [ ] Write tests for mode validation
  - Test compile error when multiple modes specified
  - Test compile error when no mode specified
  - Test compile error when prompt/1 overridden in Mode 1/2

- [ ] Update existing StructuredExecutor usages in codebase
  - Audit all modules using StructuredExecutor
  - Verify they still work with Mode 1
  - Consider if any would benefit from Mode 2 or Mode 3

## Design Notes

### Three Modes

1. **Mode 1: Single Template** (backward compatible)
   - `template: "string"`
   - Generates `execute/1`
   - Variables extracted from template
   - Simple string replacement

2. **Mode 2: Multi-Template**
   - `templates: [add: "...", remove: "..."]`
   - Generates `execute_add/1`, `execute_remove/1`, etc.
   - Each template can have different variables
   - Simple string replacement per template

3. **Mode 3: Custom Params**
   - `params: [...]`
   - Generates `execute/1`
   - Must override `prompt/1`
   - Supports any param types (map, atom, struct, etc.)

### Mutual Exclusivity

Only one mode can be used per module. Compile-time validation ensures:
- Exactly one of `template:`, `templates:`, or `params:` provided
- No mixing of modes
- Clear error messages for violations

### Config Handling

The `config:` option works identically across all modes:
- Defined in `use` macro as defaults
- Can be overridden at runtime via `config:` parameter
- Merged with defaults using `Keyword.merge/2`
- Validated against `Completions.completions_opts/0`

### Variable Extraction

- Mode 1 & 2: Variables extracted via `Prompts.get_variable_names/2`
- All template variables become `[type: :string, required: true]`
- "config" is reserved and cannot be a variable name
- Mode 3: No extraction, uses provided `params:` schema directly

## Implementation Plan

### Current Implementation Analysis

**Existing Structure:**
- `__using__/1` (lines 120-143): Validates opts, sets attributes (`@schema`, `@template`, `@default_config`, `@template_vars`), provides default `prompt/1` with `defoverridable`
- `__before_compile__/1` (lines 145-267): Builds NimbleOptions schema from template vars, generates single `execute/1` function
- `@macro_opts` (lines 102-118): Currently requires `schema:` and `template:`, optional `config:`

**Current Usages in Codebase:**
1. `DosageDeterminer` - Simple template, no override (Mode 1)
2. `AgentDetailsUpdater` - Template + custom `prompt/1` selecting between templates (will become Mode 2)
3. `AgentDetailsSummaryGenerator` - (not analyzed, likely Mode 1)
4. `Projector` - (not analyzed, likely Mode 1)
5. `JudgeExecutor` - Simple template, no override (Mode 1)

### Refactoring Strategy

#### Phase 1: Module Attributes Structure

**All modes set:**
- `@schema` - Response schema module
- `@default_config` - Completions API config (can be nil)
- `@mode` - One of `:single_template`, `:multi_template`, or `:custom_params`

**Mode-specific attributes:**
- **Mode 1:** `@template` (string), `@template_vars` (list of strings)
- **Mode 2:** `@templates` (keyword list), `@template_vars` (map of atom => list of strings)
- **Mode 3:** `@params` (NimbleOptions schema keyword list)

#### Phase 2: `__using__/1` Refactoring

**Step 1:** Update `@macro_opts` to make all three mode options optional

**Step 2:** After NimbleOptions validation, detect mode:
```elixir
mode_opts = [opts[:template], opts[:templates], opts[:params]]
mode_count = Enum.count(mode_opts, &(!is_nil(&1)))

mode = case {mode_count, opts} do
  {1, %{template: t}} when not is_nil(t) -> :single_template
  {1, %{templates: ts}} when not is_nil(ts) -> :multi_template
  {1, %{params: ps}} when not is_nil(ps) -> :custom_params
  {0, _} -> raise CompileError, "Must provide exactly one of: template, templates, or params"
  _ -> raise CompileError, "Cannot use template, templates, and params together"
end
```

**Step 3:** Mode-specific setup in quoted block:
- Set `@mode` attribute
- Mode 1 & 2: Extract template variables, validate "config" not used
- Mode 2: Validate template names (atoms, not keywords, not empty)
- All modes: Don't define `prompt/1` - will be inline or required

**Step 4:** Remove `@behaviour` and `@callback prompt/1` entirely

#### Phase 3: `__before_compile__/1` Refactoring

**Structure:**
```elixir
defmacro __before_compile__(env) do
  mode = Module.get_attribute(env.module, :mode)
  schema = Module.get_attribute(env.module, :schema)
  default_config = Module.get_attribute(env.module, :default_config)

  case mode do
    :single_template -> generate_single_template_execute(env, schema, default_config)
    :multi_template -> generate_multi_template_executes(env, schema, default_config)
    :custom_params -> generate_custom_params_execute(env, schema, default_config)
  end
end
```

**Mode 1 (Single Template):**
- Extract `@template` and `@template_vars`
- Build schema from vars (current logic)
- Generate `execute/1` with inline `Prompts.template!(@template, template_vars)`
- No `prompt/1` function

**Mode 2 (Multi-Template):**
- Extract `@templates` and `@template_vars` (map)
- For each `{template_name, template_string}` in `@templates`:
  - Build schema from `@template_vars[template_name]`
  - Generate `execute_#{template_name}/1` function
  - Inline `Prompts.template!(template_string, template_vars)`
  - Generate per-function `@doc`

**Mode 3 (Custom Params):**
- Extract `@params`
- Check if `prompt/1` function exists: `Module.defines?(env.module, {:prompt, 1}, :def)`
- If not, raise CompileError: "params: mode requires implementing prompt/1 function"
- Generate `execute/1` with `@params` schema
- Calls `prompt(template_vars)` to get content

#### Phase 4: Shared Logic Extraction

Extract common logic into private functions in `__before_compile__/1`:
- `build_template_var_schema/1` - Converts var list to NimbleOptions schema
- `build_config_schema/0` - Builds config option schema (current logic)
- `generate_execute_body/1` - Common execute logic (validation, config merge, API call)

#### Phase 5: Documentation Generation

Each mode generates appropriate `@doc` strings:
- Mode 1: Single function doc with all template vars
- Mode 2: Per-function docs with specific vars
- Mode 3: Single function doc with custom params

Use existing documentation template from current implementation, adapted per mode.

### Backward Compatibility

**Mode 1 preserves existing behavior:**
- Same `execute/1` function signature
- Same parameter validation
- Same config merging
- All existing tests should pass without modification

**Breaking changes:**
- `@callback prompt/1` removed (was defoverridable anyway)
- Modules overriding `prompt/1` in Mode 1 will need refactoring
- Only `AgentDetailsUpdater` currently does this (will migrate to Mode 2)
