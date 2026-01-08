# Debug Skill

Systematic debugging skill adapted from [obra/superpowers](https://github.com/obra/superpowers/tree/main/skills/systematic-debugging), converted to in-house style with DSL notation and full integration with TDD, code-review, and guardrails-agent.

## Completed

- [x] Created SKILL.md with DSL rules, four phases, anti-patterns, integration points
- [x] Created elixir.md with IEx.pry, dbg, Observer, Store/Context patterns
- [x] Created python.md with breakpoint, pdb, Prefect debugging, FDA examples
- [x] Created root-cause-tracing.md (overview) + language-specific example files
- [x] Created defense-in-depth.md (overview) + language-specific example files
- [x] Created condition-based-waiting.md (overview) + language-specific example files
- [x] Updated examples to use Fnord/Zardoz/Zed nonce words per style guide

## Current Work

## Next Steps

## Files

```
.claude/skills/debug/
├── SKILL.md                         - main skill, rules, phases
├── elixir.md                        - Elixir debugging guide
├── python.md                        - Python/Prefect debugging guide
├── root-cause-tracing.md            - backward tracing (overview)
├── root-cause-tracing-elixir.md     - Elixir tracing examples
├── root-cause-tracing-python.md     - Python tracing examples
├── defense-in-depth.md              - 4-layer validation (overview)
├── defense-in-depth-elixir.md       - Elixir validation examples
├── defense-in-depth-python.md       - Python validation examples
├── condition-based-waiting.md       - replace sleeps (overview)
├── condition-based-waiting-elixir.md - Elixir waiting patterns
└── condition-based-waiting-python.md - Python waiting patterns
```

## Integration

| Skill | Integration |
|-------|-------------|
| tdd | Phase 4: `See: #tdd:cycle:tests-first` |
| code-review | Post-fix: `See: #review:process:guardrails` |
| guardrails-agent | Invoke for context-specific debugging rules |
| prefect | Python debugging references Prefect patterns |
