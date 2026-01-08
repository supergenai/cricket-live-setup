# Agent Spawning: Parent-Child Agent Communication
## Core Concept

See: 
- Agents.EffectServer
- Agents.EffectAgent
- Chats.ChatAgentHook

- Facilitate child-parent communication through a hook and effect that 
  - hook that intercepts tool calls in the parent and issues a spawn_agent effect
  - spawn_agent effect that starts new chat agent and attaches hooks to the child
    to relay messages back to the parent


## Completed
- [x] Create `Agents.SpawnAgentHook`
- [x] Break Agents.SpawnAgentHook into a subcontext
  - Moved parent effect code into Agents.SpawnAgent.ParentEffect
  - Moved parent hook code into Agents.SpawnAgent.ParentHook
  - Moved child hook code into Agents.SpawnAgent.ChildHook
  - Moved child effect code into Agents.SpawnAgent.ChildEffect
  - Renamed Agents.SpawnAgentHook to Agents.SpawnAgent (git mv)
  - Top-level module keeps only agent/2 and on_mount/1
  - Updated all references across codebase and tests
  - All tests passing
- [x] Created comprehensive README.md documentation for Agents directory
  - Documented effect-based architecture with ASCII flow diagrams
  - Explained core concepts: Effects, Hooks, State, Lifecycle events
  - Detailed how ChatAgentHook enables chat functionality (persistence, broadcasting, history)
  - Complete parent-child communication flow with MonographResearch example
  - Architecture diagrams showing event flow and message processing
  - Module reference for all core and implementation modules
  - Building Your First Agent tutorial with code examples

## Current Work

## Up Next

### Implementation Plan

