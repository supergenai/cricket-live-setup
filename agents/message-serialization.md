# Message Architecture Unification

Unify message representation across Agent (ephemeral), Chat (persisted), and Eval (trace) contexts with a canonical `Agents.Message` struct, fixing the artifact markdown serialization bug in the process.

### ✅ Completed Modules

**`Agents.MessageSchema`** (`lib/ingredient_ai_app/agents/message_schema.ex`)
- Macro module providing reusable schema definitions
- `message_fields()` - defines all message fields
- `embedded_message_schema/1` - creates typed_embedded_schema
- `message_schema/2` - creates typed_schema for table-backed schemas

**`Agents.Message`** (`lib/ingredient_ai_app/agents/message.ex`)
- Canonical embedded message struct
- Validation: `:text` → content; `:user_artifact` → artifact; `:tool_use` → tool_id, tool, args; `:tool_result` → tool_id, artifact
- `new/1`, `new!/1` constructors with validation
- `serialize(message, provider: :anthropic)` - delegates to serializer
- Auto-generates UUIDs

**`Agents.MessageSerializers.Anthropic`** (`lib/ingredient_ai_app/agents/message_serializers/anthropic.ex`)
- Structure-based serialization (no options needed)
- `:text` → wraps with thinking/agent tags as needed
- `:user_artifact` → `<attachment>#{artifact.markdown}</attachment>`
- `:tool_use` → Anthropic tool_use format
- `:tool_result` → Uses `artifact.markdown` (🔴 CRITICAL: NOT `artifact.content.summary`)
- Error handling: `Artifact.error?/1` → adds `is_error: true`

### ✅ Integration Points

**`Chats.Message`** (`lib/ingredient_ai_app/chats/message.ex`)
- `to_message/2` - Converts to Anthropic format via `to_agent_message/1` → serializer
- `to_agent_message/1` - Converts Chats.Message → Agents.Message using `AgentMessage.new!/1` (validates on conversion)
- Protocol implementation removed (commented out lines 247-271)

