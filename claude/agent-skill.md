# Agent Skill for Claude Code

Claude skill providing comprehensive guidance for building AI agents using the EffectAgent/EffectServer framework.

## Completed

- [x] Design approved
- [x] Create SKILL.md with frontmatter, key concepts, condensed rules, doc reference table
- [x] Create architecture.md - event pipeline, state model, GenServer lifecycle
- [x] Create creating-agents.md - mount/handle_agent patterns, minimal skeleton
- [x] Create adding-tools.md - tool modules, ToolServer, registration
- [x] Create hooks-and-effects.md - hook/effect behaviours, attach_middleware
- [x] Create multi-agent.md - spawning, parent-child communication
- [x] Create prompt-engineering.md - rules, examples, working memory
- [x] Create testing.md - unit test patterns, mocking
- [x] Create api-reference.md - AgentState helpers, callbacks, behaviours

## Current Work

- [ ] Review and refine based on usage

## Next Steps

- [ ] Add additional patterns as discovered during agent development
- [ ] Update when new framework features are added
- [ ] Consider consolidating test fixtures module (separate PR)

## File Structure

```
.claude/skills/agent/
├── SKILL.md              # Main entry point
└── docs/
    ├── architecture.md       # Core concepts
    ├── creating-agents.md    # Getting started
    ├── adding-tools.md       # Tool integration
    ├── hooks-and-effects.md  # Middleware
    ├── multi-agent.md        # Orchestration
    ├── prompt-engineering.md # Prompts
    ├── testing.md            # Testing patterns
    └── api-reference.md      # Quick lookup
```

## Notes

- Skill references `guardrails/agents.md` for complete rule set
- Testing docs avoid referencing specific fixture modules (not yet consolidated)
- Code examples kept minimal (5-15 lines) per design decision
