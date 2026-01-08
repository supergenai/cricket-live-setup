# ETL Manual Command Workflow

## Overview

A manual, command-driven workflow for authoring ETL pipelines. Main Claude stays in control; subagents are consultants that return reports.

### Design Principles

- **Main Claude in control** - no autonomous multi-bullet execution
- **Per-bullet checkpoints** - each feature file bullet is a unit of work
- **Review as consultant** - review agent returns structured report, main Claude decides
- **Manual invocation** - user triggers each step explicitly

## Commands

| Command | Purpose | Execution |
|---------|---------|-----------|
| `/etl-discovery` | SPIKE - interactive ideation | Main Claude directly |
| `/etl-implement` | Execute current bullet with TDD | Main Claude directly |
| `/etl-review` | Get structured code review | Spawns review subagent |
| `/etl-branch` | Propose/create stacked branch | Main Claude directly |
| `/etl-resume` | Orient after context clear | Main Claude directly |

## Workflow Example

```
# Start new jurisdiction
User: /etl-discovery fda
→ Main Claude investigates, writes feature file

# Implement bullet by bullet
User: /etl-implement
→ Main Claude: TDD for bullet 1, marks complete

User: /etl-implement
→ Main Claude: TDD for bullet 2, marks complete

# Periodic review
User: /etl-review
→ Review agent: returns report
→ Main Claude: reads, fixes issues if needed

# Continue implementing
User: /etl-implement
→ ...

# Branch when needed
User: /etl-branch
→ Main Claude: proposes split, creates stacked branch

# After context clear
User: /etl-resume
→ Main Claude: summarizes state, ready to continue
```

## Subagents

#### `etl-review-agent`
- **Purpose**: Code review that returns structured report
- **Skills**: `code-review`, `prefect`
- **Behavior**: Analyzes code, categorizes issues, returns report
- **Constraint**: Report only - does NOT make changes

### Skills Used

- `/prefect` - ETL architecture, patterns, state management
- `/tdd` - test-first discipline
- `/code-review` - structured review
- `/graphite` - stacked PR management
- `/feature-file` - bullet format, SPIKE rules

## Completed

- [x] `/feature-file` skill: SKILL.md + docs/complex-workflows.md
- [x] `/graphite` skill enhancements: docs/branch-boundaries.md + docs/etl.md
- [x] Original subagent architecture (orchestrator → implementation → review) - **superseded**
- [x] Revision to manual command architecture:
  - Removed: `etl-orchestrator`, `etl-implementation-agent`, `/etl` command
  - Updated: `etl-review-agent` (report only, no auto-fixes)
  - Created: `/etl-discovery`, `/etl-implement`, `/etl-review`, `/etl-branch`, `/etl-resume`

## Current Work

(none)

## Next Steps

- [ ] Test workflow with a real ETL source

## Session Recovery

Run `/etl-resume` to orient after context clear.

## Files

```
.claude/
├── agents/
│   └── etl-review-agent.md           # Report-only code review
└── commands/
    ├── etl-discovery.md              # SPIKE mode
    ├── etl-implement.md              # TDD per bullet
    ├── etl-review.md                 # Spawn review agent
    ├── etl-branch.md                 # Stacked branches
    └── etl-resume.md                 # Session recovery
```
