# Cricket Live Commentary App - AI Prompting Guide

**Last Updated**: 2026-01-08
**AI Provider**: OpenAI GPT-4 Turbo (primary), Anthropic Claude (fallback)

## Philosophy: Keep It Simple

### Why No LangChain/LangGraph in MVP?

**Decision**: Direct OpenAI/Anthropic SDK calls only. No orchestration frameworks.

**Rationale**:
1. **Overkill for current needs**: We have simple, stateless prompt→response flows
2. **Bloat**: LangChain adds 50+ dependencies for features we don't need
3. **Debugging overhead**: Framework abstractions make it harder to trace issues
4. **Learning curve**: Team knows OpenAI API, doesn't know LangChain
5. **Performance**: Direct API calls have lower latency than framework wrappers

**What we actually need**:
- Send structured context (match state + events) to LLM
- Get back JSON-formatted commentary
- Cache responses
- Fallback on errors

**Solution**: 200 lines of TypeScript wrapping OpenAI SDK. Done.

### When to Adopt LangChain/LangGraph (Post-MVP)

Consider frameworks **only if** we need:
- **Multi-step workflows** (e.g., "generate commentary → fact-check → rewrite")
- **Agent-based reasoning** (e.g., "decide which stats to highlight, then generate")
- **Tool calling** (e.g., LLM queries database for historical stats)
- **Prompt chaining** (e.g., "summarize innings → generate highlights → create tweet thread")

For MVP: We don't need any of this. One-shot prompts are sufficient.

## RAG Decision (Retrieval-Augmented Generation)

### Do We Need RAG for MVP?

**No.** Here's why:

**RAG is useful when**:
- LLM lacks domain knowledge (cricket rules, player history)
- Context exceeds token limits (need to retrieve relevant chunks)
- Data changes frequently (can't retrain model)

**Our situation**:
- **Cricket knowledge**: GPT-4 already knows cricket rules, famous players, terminology
- **Match context**: Fits in ~2K tokens (last 3 deliveries + current state)
- **Player stats**: Embedded in event payload (runs, balls, strike rate)
- **No external knowledge needed**: Everything for commentary is in the event stream

**What we provide to LLM**:
```json
{
  "matchState": {
    "score": "156/4 in 18.2 overs",
    "target": "180",
    "requiredRunRate": "14.4",
    "batter": "Virat Kohli - 72(45)",
    "bowler": "Jasprit Bumrah - 3/28 (3.2)"
  },
  "lastThreeDeliveries": [
    "Ball 1: Kohli flicks to mid-wicket, 1 run",
    "Ball 2: Pant drives to cover, dot ball",
    "Ball 3: Pant lofted over long-on, SIX!"
  ],
  "stylePreset": "HYPE_STADIUM"
}
```

This is **structured context**, not unstructured documents. No retrieval needed.

### When to Add RAG (Post-MVP)

Consider RAG if we add:
- **Historical comparisons**: "Best chase ever at this venue" (needs past match database)
- **Player career stats**: "Kohli's 50th T20I fifty" (needs player history)
- **Head-to-head records**: "India 12-3 vs Pakistan in T20s" (needs match archive)

For now: **Skip RAG**. Keep it simple.

## Prompting Architecture

### Core Components

```typescript
interface CommentaryRequest {
  /** Match context (snapshot state) */
  matchState: MatchSnapshot;

  /** Recent deliveries for narrative continuity */
  recentDeliveries: DeliveryPayload[];

  /** Current delivery (the one to comment on) */
  currentDelivery: DeliveryPayload;

  /** Style preset */
  style: StylePreset;

  /** Optional constraints */
  constraints?: {
    maxLength?: number; // characters
    tone?: "neutral" | "positive" | "dramatic";
    audience?: "casual" | "expert";
  };
}

interface CommentaryResponse {
  /** Generated commentary text */
  text: string;

  /** Confidence score (0-1) */
  confidence: number;

  /** Token usage */
  usage: {
    promptTokens: number;
    completionTokens: number;
    totalTokens: number;
  };

  /** Model used */
  model: string;
}
```

### Style Presets

Users can select commentary style. Each preset has distinct system prompt.

#### CALM_ANALYST
**Persona**: Neutral, data-driven, educational
**Use Case**: Users who want facts without hype
**Tone**: Measured, informative, strategic

**Characteristics**:
- Focus on statistics and trends
- Minimal exclamations, no ALL CAPS
- Strategic analysis (required run rate, bowling changes)
- References historical context when relevant

**Example Output**:
> "Kohli tucks it to mid-wicket for a single. He's now on 73 from 46 balls, strike rate 158. India need 24 from 10 balls, required rate now 14.4. Bumrah has one over left."

---

#### HYPE_STADIUM
**Persona**: Energetic crowd announcer
**Use Case**: T20 fans, excitement seekers
**Tone**: Loud, dramatic, celebratory

**Characteristics**:
- Enthusiastic exclamations
- Emojis allowed (fire, muscle, explosion)
- Short punchy sentences
- Focuses on momentum and crowd energy

**Example Output**:
> "BANG! Kohli absolutely CRUNCHES that through extra cover! What a shot! 🔥 The crowd is on its feet! India need just 23 more from 9 balls!"

---

#### WITTY_FAN
**Persona**: Clever, sarcastic cricket nerd
**Use Case**: Users who enjoy humor and banter
**Tone**: Playful, tongue-in-cheek, meme-friendly

**Characteristics**:
- Pop culture references
- Gentle roasting (bowler's misery, batter's struggle)
- Cricket memes and inside jokes
- Self-aware commentary on the commentary

**Example Output**:
> "Kohli casually flicks that for one. Man's treating Bumrah like a club bowler. Bumrah looks like he's seen a ghost. Somewhere, a bowling coach weeps."

---

#### DRY_STATISTICIAN
**Persona**: Minimalist, just-the-facts
**Use Case**: Users who want scoreboard updates only
**Tone**: Terse, clinical, no fluff

**Characteristics**:
- One sentence max
- Numbers only, no adjectives
- No narrative, pure data
- Cricket scorebook style

**Example Output**:
> "Kohli, 1 run to mid-wicket. 73(46). India 156/4 (18.2), need 24 from 10."

## Prompt Templates

### Template 1: Live Commentary Line

**Use Case**: Generate commentary for a single delivery
**Frequency**: Every ball (60-120 times per match)
**Max Tokens**: 150 (keep it short)

```typescript
const SYSTEM_PROMPT_COMMENTARY = `
You are a cricket commentator for a live T20 match mobile app.

Your role:
- Generate concise, engaging commentary for each delivery
- Adapt tone based on style preset: ${stylePreset}
- Provide context from recent deliveries and match state
- Output ONLY the commentary text (no labels, no JSON)

Constraints:
- Max 200 characters (one line for mobile UI)
- No markdown, no special formatting
- Always mention the batter's name
- Include score impact when significant (wicket, boundary, milestone)

Style: ${getStyleDescription(stylePreset)}
`;

const USER_PROMPT_COMMENTARY = `
Match State:
- Score: ${matchState.score.runs}/${matchState.score.wickets} in ${matchState.score.overs} overs
- Target: ${matchState.target || "N/A"}
- Required Run Rate: ${matchState.score.requiredRunRate || "N/A"}
- Batter (striker): ${currentDelivery.striker.name} - ${currentDelivery.striker.stats.runs}(${currentDelivery.striker.stats.balls})
- Bowler: ${currentDelivery.bowler.name} - ${currentDelivery.bowler.stats.wickets}/${currentDelivery.bowler.stats.runs} (${currentDelivery.bowler.stats.overs})

Recent Deliveries:
${recentDeliveries.map((d, i) => `${i + 1}. ${d.outcome.totalRuns} run(s) - ${d.striker.name}`).join("\n")}

Current Delivery:
- Batter: ${currentDelivery.striker.name}
- Runs: ${currentDelivery.outcome.batterRuns}
- Total Runs: ${currentDelivery.outcome.totalRuns}
- Extras: ${currentDelivery.outcome.extras.total > 0 ? JSON.stringify(currentDelivery.outcome.extras) : "None"}
- Is Wicket: ${currentDelivery.outcome.isWicket ? "YES" : "NO"}
- Shot Type: ${currentDelivery.shot?.type || "N/A"}

Generate commentary for this delivery.
`;
```

**Expected Output** (CALM_ANALYST):
```
Kohli clips it to mid-wicket for a single. He's on 73(46), strike rate 158. India need 24 from 10 balls.
```

**Expected Output** (HYPE_STADIUM):
```
Kohli finds the gap! Single to mid-wicket! 🔥 He's on 73! India need 24 from 10!
```

---

### Template 2: Over Summary

**Use Case**: Summarize a completed over
**Frequency**: Every 6th ball (10-20 times per match)
**Max Tokens**: 300

```typescript
const SYSTEM_PROMPT_OVER_SUMMARY = `
You are a cricket commentator summarizing a completed over.

Your role:
- Provide a concise over summary (2-3 sentences)
- Highlight key events (wickets, boundaries, milestones)
- Mention over cost and bowler performance
- Adapt tone to style preset: ${stylePreset}

Output Format:
{
  "summary": "2-3 sentence summary",
  "keyMoment": "Most important event (or null)",
  "overCost": 12
}
`;

const USER_PROMPT_OVER_SUMMARY = `
Over Number: ${overEndedPayload.overNumber}
Bowler: ${overEndedPayload.bowler.name}
Runs Conceded: ${overEndedPayload.summary.runs}
Wickets: ${overEndedPayload.summary.wickets}
Is Maiden: ${overEndedPayload.summary.isMaiden}
Rundown: ${overEndedPayload.rundown}

Team Score After Over: ${overEndedPayload.teamScore.runs}/${overEndedPayload.teamScore.wickets} (${overEndedPayload.teamScore.overs})
Required Run Rate: ${overEndedPayload.teamScore.requiredRunRate || "N/A"}

Generate over summary as JSON.
`;
```

**Expected Output**:
```json
{
  "summary": "Bumrah bowls a brilliant over, conceding just 4 runs. Kohli managed a single, but Bumrah kept it tight with three dot balls. India need 20 from the last 2 overs.",
  "keyMoment": "Three consecutive dots to Pant",
  "overCost": 4
}
```

---

### Template 3: Innings Summary

**Use Case**: Summarize a completed innings
**Frequency**: 2 times per match (one per innings)
**Max Tokens**: 500

```typescript
const SYSTEM_PROMPT_INNINGS_SUMMARY = `
You are a cricket analyst providing an innings summary.

Your role:
- Summarize the innings in a paragraph (4-5 sentences)
- Highlight top performers (batters and bowlers)
- Mention key partnerships and turning points
- Provide context for the chase (if innings 1)

Output Format:
{
  "summary": "Paragraph summary",
  "topPerformers": [
    {"name": "Player Name", "performance": "72(45)"}
  ],
  "turningPoint": "Description of key moment"
}
`;

const USER_PROMPT_INNINGS_SUMMARY = `
Innings Number: ${inningsEndedPayload.inningsNumber}
Final Score: ${inningsEndedPayload.finalScore.runs}/${inningsEndedPayload.finalScore.wickets} in ${inningsEndedPayload.finalScore.overs} overs
Reason for End: ${inningsEndedPayload.reason}

Top Batters:
${innings.topScorers.map((b) => `${b.name}: ${b.runs}(${b.balls})`).join("\n")}

Top Bowlers:
${innings.topBowlers.map((b) => `${b.name}: ${b.wickets}/${b.runs} (${b.overs})`).join("\n")}

Key Partnerships:
${inningsEndedPayload.partnerships?.map((p) => `${p.batter1} & ${p.batter2}: ${p.runs}(${p.balls})`).join("\n")}

Generate innings summary as JSON.
`;
```

**Expected Output**:
```json
{
  "summary": "India posted a competitive 179/5 in their 20 overs. Virat Kohli anchored the innings with a sublime 72 off 45 balls, including 6 fours and 3 sixes. Rishabh Pant provided the late fireworks with a quickfire 34 off 18. For Pakistan, Shaheen Afridi was the pick of the bowlers with 2/28. A strong batting display sets up an exciting chase.",
  "topPerformers": [
    {"name": "Virat Kohli", "performance": "72(45), 6x4, 3x6"},
    {"name": "Rishabh Pant", "performance": "34(18), 2x4, 2x6"},
    {"name": "Shaheen Afridi", "performance": "2/28 (4 overs)"}
  ],
  "turningPoint": "Kohli-Pant 58-run partnership in 4.3 overs"
}
```

---

### Template 4: Meme Caption

**Use Case**: Generate meme-worthy captions for viral moments
**Frequency**: On-demand (user-triggered or auto for big moments)
**Max Tokens**: 100

```typescript
const SYSTEM_PROMPT_MEME = `
You are a cricket meme lord.

Your role:
- Generate a witty, shareable meme caption
- Reference popular cricket memes and internet culture
- Keep it short (max 100 characters)
- Make it funny, not mean-spirited

Output: Just the caption text (no JSON, no formatting)
`;

const USER_PROMPT_MEME = `
Event: ${event.eventType}
Context: ${event.description}

Examples:
- Wicket of a top batter: "He gone. Absolutely plumb. No reviews left. Sad."
- Massive six: "That ball has left the stadium. NASA tracking it now."
- Duck dismissal: "Zero. Zilch. Nada. Golden duck. Walk of shame."

Generate meme caption.
`;
```

**Expected Output** (for golden duck):
```
"Man came, man saw, man left. 0(1). Stadium silent. Twitter erupts."
```

## Safety & Quality Constraints

### Content Moderation
- No profanity (even mild)
- No political references
- No player insults (banter is OK, personal attacks are not)
- No predictions (gambling concerns)

### Accuracy Guardrails
- Always use provided stats (don't hallucinate numbers)
- If context is missing, say "N/A" rather than guessing
- Flag low-confidence outputs (< 0.7 confidence score)

### Fallback Strategy
1. **Primary**: OpenAI GPT-4 Turbo
2. **Fallback**: Anthropic Claude 3 Sonnet (if OpenAI fails)
3. **Emergency**: Template-based fallback (if both AI providers fail)

**Template Fallback Example**:
```typescript
function getFallbackCommentary(delivery: DeliveryPayload): string {
  if (delivery.outcome.isWicket) {
    return `${delivery.striker.name} is out! ${delivery.outcome.batterRuns} runs.`;
  }
  if (delivery.outcome.batterRuns === 6) {
    return `${delivery.striker.name} hits a SIX! What a shot!`;
  }
  if (delivery.outcome.batterRuns === 4) {
    return `${delivery.striker.name} finds the boundary! Four runs.`;
  }
  return `${delivery.striker.name}, ${delivery.outcome.totalRuns} run(s).`;
}
```

## Prompt Engineering Best Practices

### 1. JSON Output Mode
Always use OpenAI's `response_format: { type: "json_object" }` for structured outputs.

```typescript
const response = await openai.chat.completions.create({
  model: "gpt-4-turbo-preview",
  messages: [
    { role: "system", content: systemPrompt },
    { role: "user", content: userPrompt },
  ],
  response_format: { type: "json_object" },
  temperature: 0.7,
  max_tokens: 300,
});
```

### 2. Few-Shot Examples
Include 2-3 examples in system prompt for better output quality.

```typescript
const SYSTEM_PROMPT_WITH_EXAMPLES = `
${baseSystemPrompt}

Examples:

Input:
Batter: Kohli, Runs: 4, Total: 4, Is Wicket: NO, Shot: cover-drive
Output:
"Kohli leans into a gorgeous cover drive! Four runs! Textbook stroke."

Input:
Batter: Pant, Runs: 0, Total: 0, Is Wicket: YES, Dismissal: caught
Output:
"Pant edges it! The keeper takes a simple catch! He's out for 12."

Now generate commentary for the given input.
`;
```

### 3. Temperature Tuning
- **Factual commentary**: 0.5-0.7 (some creativity, but grounded)
- **Hype commentary**: 0.8-0.9 (more varied, energetic)
- **Memes**: 0.9-1.0 (maximum creativity)

### 4. Token Budgeting
- **Prompt tokens**: ~1000 (match state + recent deliveries)
- **Completion tokens**: 150 (commentary), 300 (summaries)
- **Cost per call**: ~$0.02 (GPT-4 Turbo pricing)
- **Monthly budget**: 50K calls × $0.02 = $1000 (within AI budget)

### 5. Caching Strategy
- Cache commentary by `deliveryId` (7 day TTL)
- Cache over summaries by `overNumber` (30 day TTL)
- Cache innings summaries by `inningsNumber` (permanent)
- Cache hit rate target: >80%

## Testing AI Outputs

### Unit Tests
- Validate JSON structure (all required fields present)
- Check character limits (commentary < 200 chars)
- Verify no profanity (use profanity filter library)

### Integration Tests
- End-to-end: delivery event → AI commentary → cache write
- Fallback testing: simulate OpenAI outage, verify Claude fallback
- Load testing: 100 concurrent commentary requests

### Human Evaluation
- Weekly review of 100 random commentaries
- Flag hallucinations (stats not in input)
- Flag tone mismatches (calm preset but hype output)
- Track user feedback (thumbs up/down on commentary)

## Monitoring & Observability

### Key Metrics
- **AI call latency**: P50 <1s, P95 <2s, P99 <3s
- **Error rate**: <1% (OpenAI failures, timeouts)
- **Cache hit rate**: >80% (reduces cost and latency)
- **Token usage**: <1M tokens/day (cost control)
- **User satisfaction**: Thumbs up rate >70%

### Alerts
- **Critical**: AI error rate >5% for 5 minutes
- **Warning**: Latency P95 >3s for 10 minutes
- **Info**: Cache hit rate <70% (optimization opportunity)

## Future Enhancements (Post-MVP)

### Advanced Features
- **Personalization**: User-specific style (saved preferences)
- **Multi-language**: Hindi, Tamil, Bengali commentary
- **Voice commentary**: Text-to-speech integration
- **Context-aware humor**: "This is the 5th dropped catch by Pakistan"
- **Interactive polls**: "Best shot of the over?" (user voting)

### Orchestration (When Needed)
If we add multi-step workflows:
- **LangChain**: For prompt chaining (summary → highlights → tweet)
- **LangGraph**: For agent-based reasoning (decide stats → generate)
- **Prompt Hub**: Centralized prompt versioning and A/B testing

For now: **Keep it simple**. One-shot prompts work great.

## References

- OpenAI API docs: https://platform.openai.com/docs/api-reference
- Anthropic Claude docs: https://docs.anthropic.com/
- Prompt templates: `/services/ai-orchestrator/src/prompts/`
- Style presets: `/services/ai-orchestrator/src/prompts/styles.ts`
