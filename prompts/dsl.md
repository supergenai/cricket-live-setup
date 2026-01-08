# Emoji-Driven DSL for Guardrails and Prompts

A standardized, compact DSL for expressing rules, patterns, and constraints in guardrails and prompt files using emojis, logical operators, and universal reference IDs.

## Goals

- **Scannability**: Quickly identify rule priority and type through visual markers
- **Compactness**: Replace verbose prose with concise logical expressions
- **Consistency**: Standardize rule format across all guardrails and prompts
- **Maintainability**: Use greppable IDs for cross-referencing rules
- **Clarity**: Combine visual cues with logical operators for unambiguous meaning

## DSL Specification

### Priority Markers

- 🔴 **CRITICAL**: Security, data safety, production breaking - never compromise
- 🟡 **IMPORTANT**: Quality, maintainability, professionalism - strong preference
- 🟢 **RECOMMENDED**: Optimization, style, best practices - apply when practical
- ✅ **DO**: Correct pattern or approach
- ❌ **DON'T**: Anti-pattern or incorrect approach
- `>` **PREFER**: Preference ordering (A > B > C means prefer A, B acceptable, C last resort)

### Logical Operators

- `&` **AND**: Combined requirements - both must be true
  - Example: `validate & sanitize`
- `|` **OR**: Alternative options - either is acceptable
  - Example: `Store.get | Store.fetch`
- `~` **NOT**: Negation - must not be true
  - Example: `~business logic in Store`
- `->` **IMPLIES**: Conditional relationship - if A then B
  - Example: `public API -> validate with NimbleOptions`
- `<->` **IFF** (if and only if): Bidirectional implication
  - Example: `user-scoped resource <-> fetch_*_authorized function`
- `()` **GROUPING**: Explicit precedence for complex expressions
  - Example: `🔴 (validate & sanitize) -> safe output`

### Precedence and Evaluation

- No implicit operator precedence - use parentheses for clarity
- Encourage simple expressions; use sub-bullets for complex logic
- Example:
  ```
  🔴 safe output
    - validate input
    - sanitize data
    - escape output
  ```

### Reference System

**Definitions** - Declare a rule with a unique ID:
- Format: `[file:category:rule-id]`
- Example: `[store:crud:use-macro]`
- Example: `[context:delegation:group-by-type]`

**References** - Link to another rule:
- Format: `#file:category:rule-id`
- Example: `See #context:orchestration:with-pattern`
- Example: `See #store:queries:private-helpers`

**Naming Convention**:
- File: Full guardrail name without `-module` suffix (context, store, executor, worker, workflow, pubsub, live, test, migration)
- Category: Short kebab-case category name (crud, db, queries, delegation, etc.)
- Rule ID: Descriptive kebab-case identifier (use-macro, no-business-logic, group-aliases)

### Structure Template

Each guardrail file follows this structure:

```markdown
# Module Name

Brief single-sentence purpose statement.

[file:category]

[file:category:simple-rule] 🔴 simple rule expression with 1-2 operators
✅ correct example code
❌ incorrect example code
See #other-file:category:rule

[file:category:complex-rule] 🟡 complex rule with many requirements
  - first requirement detail
  - second requirement detail
  - third requirement detail
✅ example showing all requirements
❌ anti-pattern violating the rule

## Another Category

[file:category:rule] 🟢 rule
Example code inline
```

## Completed
- [x] Design DSL syntax and semantics
- [x] Define reference system with greppable IDs
- [x] Establish guardrail file structure template
- [x] Create feature file
- [x] Critique and refine DSL design decisions
- [x] Add DSL cheat sheet to CLAUDE.md
- [x] Convert guardrails/README.md to DSL format
- [x] Remove -module.md suffixes 
- [x] Convert guardrails to DSL
- [x] Refactor guardrail files to centralize style rules in style.md
- [x] Add inline references to summary sections
- [x] Validate cross-references and fix broken links
- [x] Add .claude/agents/guardrails-agent.md module for rule summaries
- [x] Migrate mix-task.md guardrails
- [x] Write a bash script to check references (e.g. #context:purpose)

## Implementation Notes

### Design Decisions

- **Logical operators chosen**: Standard symbols (`&`, `|`, `~`, `->`, `<->`) familiar to developers
- **List semantics**: Unparenthesized lists like `a & b & c` denote "all of these are your responsibilities" rather than strict logical AND; this semantic interpretation makes rules more readable when expressing grouped requirements
- **Reference IDs include filename**: Ensures greppability across entire codebase
- **Inline examples preferred**: Keep rules and examples together for quick scanning
- **Category grouping**: Organize by logical concern rather than priority
- **Complex rule handling**: Break rules into sub-bullets when they contain more than 2-3 operators; prioritize scannability over ultimate compactness
- **Priority scope**: Priority markers (🔴🟡🟢) apply to the entire logical expression as a unit, not to individual components
- **Reference ID granularity**: Only parent rules receive reference IDs; sub-bullets are implementation details without individual IDs
- **Full namespace convention**: Use complete guardrail names without `-module` suffix (e.g., `context`, `store`, `executor`) rather than abbreviations
- **Example placement**: Code examples (✅/❌) appear at the end of rule sections, after any sub-bullets
- **Cross-file references**: Claude uses judgment about whether to follow `#file:category:rule` references based on task context
- **Marker flexibility**: Authors can choose between priority markers, DO/DON'T markers, or PREFER operators based on what best communicates the rule

### Three-Tier Documentation

1. **CLAUDE.md**: Universal language rules, DSL cheat sheet, project-wide conventions
2. **guardrails/README.md**: Module type selection guide
3. **Individual guardrails**: Specific rules per module type, maximally compact

### Example DSL Usage

**Before** (verbose):
```markdown
## Core Responsibilities

**Store modules should:**
- Handle all database operations (CRUD, queries, aggregations)
- Provide standardized function naming patterns

**Store modules should NOT:**
- Contain business logic beyond data validation
- Handle external API calls
```

**After** (DSL):
```markdown
## Responsibilities

[store:core:crud-only] 🔴 database ops & ~business logic
[store:core:use-behaviour] 🔴 use CRUD behaviour
✅ `use IngredientAiApp.Behaviours.CRUD`
✅ `crud Entity`
❌ manual CRUD implementation

[store:core:no-external] 🔴 ~external API calls
See #executor:purpose:external-ops
```

