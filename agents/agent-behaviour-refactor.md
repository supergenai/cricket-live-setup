# EffectAgent Behaviour Refactor

Goal: remove the static system prompt and replace with a more dynamic approach

## Completed
- [x] Added 8 typed fields to AgentState schema (provider, model, system, rules, examples, system_rule_key, temperature, tool_choice) with proper defaults and type specifications
- [x] Added 8 helper functions to AgentState with deep merge support for system_rules/2
- [x] Created SystemPrompt module with build_system_prompt/1, validates all sections non-empty, returns error tuples
- [x] Removed @system_prompt compile-time requirement from EffectAgent
- [x] Removed provider: and model: from use EffectAgent opts
- [x] Removed generated system_prompt/0, provider/0, model/0 functions
- [x] Removed prompt macro and get_prompt/1 infrastructure (no longer needed)
- [x] Updated EffectAgent tests for new API
- [x] Updated MonographResearch agent to use dynamic system prompts with rules and examples as module constants
- [x] Updated IngredientsResearch agent to use dynamic system prompts with rules and examples
- [x] Updated CompetitiveAnalysisResearch agent to use dynamic system prompts with rules and examples
- [x] Fixed AgentState.tool/2 to use state.provider instead of state.agent.provider()
- [x] All EffectAgent tests passing
- [x] Added state_to_completion_opts/1 helper function to EffectServer
- [x] Updated EffectServer.consume_inbox/1 to use state_to_completion_opts/1 with error handling
- [x] Updated EffectServer tests to use dynamic system prompts
- [x] Updated MonographResearchTest to test new dynamic prompt structure
- [x] Updated SpawnAgentTest test agents to use dynamic system prompts
- [x] Fixed AgentState.system_rule_key/2 to convert atoms to strings
- [x] Added custom changeset cast for system_rule_key to handle atom inputs
- [x] Fixed SpawnAgent.ParentHook to use state.provider instead of state.agent.provider()
- [x] Update guardrails/agents.md to reflect changes to agents
- [x] Created AgentExample module with declarative example syntax using clean macro design

