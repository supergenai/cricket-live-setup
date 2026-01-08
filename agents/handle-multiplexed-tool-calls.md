# Parallel Tool Execution with Batched Collection

Agent responses with multiple tool calls should execute tools in parallel and batch results into conversation history.

## Completed

- [x] Modified `AgentStreamHandler` to batch tool calls - Tools accumulate during stream and emit as list on message completion or usage event
- [x] Update the Agents.Server logic to process entire inbox on each turn
- [x] Fixed inbox draining bug - inbox now properly drains when messages are processed
- [x] Updated agent server tests for new logic - renamed/updated tests for parallel execution and inbox draining
