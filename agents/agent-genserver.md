# Agent GenServer Architecture

Transform Agent from compile-time behavior → GenServer runtime system for conversational state, multi-turn orchestration, tool execution & streaming.

## Completed
- [x] Compare this branch to `main` and succinctly summarize the work on the new Agents.Server
  - 103 files changed: 7,050 insertions, 854 deletions
  - Agents.Server GenServer orchestrates conversational state, streaming, tool execution & PubSub events
  - Agents.AgentState manages runtime state with message queues, turn tracking & Phoenix-style assigns
  - Agents.Message protocol abstracts message conversion across system boundaries
  - Agents.AgentStreamHandler transforms provider events → domain events
  - Chats.ChatAgent macro provides database persistence layer for conversational agents
  - Agent behavior refactored: multiple callbacks → single handle_agent(event, state)
  - Dynamic supervision via AgentSupervisor & AgentRegistry for process management
  - Internal message queue enables multi-turn processing without message loss
  - Removed Chats.ReplyExecutor (replaced by Agents.Server architecture)

## Current Work
