# Headless Agent System

Autonomous Claude Code agents running on Mac Mini for continuous development.

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Mac Mini (Always On)                      │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐       │
│  │ Tech Lead    │    │ Project Mgr  │    │ Worker Pool  │       │
│  │ (hourly)     │    │ (2x daily)   │    │ (on-demand)  │       │
│  └──────┬───────┘    └──────┬───────┘    └──────┬───────┘       │
│         │                   │                   │                │
│         └───────────────────┴───────────────────┘                │
│                             │                                    │
│                    ┌────────▼────────┐                          │
│                    │  State Manager  │                          │
│                    │  (GitHub API)   │                          │
│                    └────────┬────────┘                          │
│                             │                                    │
└─────────────────────────────┼────────────────────────────────────┘
                              │
              ┌───────────────┼───────────────┐
              ▼               ▼               ▼
        ┌──────────┐   ┌──────────┐   ┌──────────┐
        │  GitHub  │   │  Slack   │   │  Notion  │
        │  Issues  │   │  Alerts  │   │  (opt)   │
        └──────────┘   └──────────┘   └──────────┘
```

## Agent Roles

### 1. Tech Lead Agent (Hourly)
**Purpose**: Quality gate, architecture enforcement, PR review

Responsibilities:
- Review open PRs against Definition of Done
- Check for code quality violations
- Ensure feature files are updated
- Block merges that don't meet standards
- Assign work to worker agents

### 2. Project Manager Agent (2x Daily)
**Purpose**: Timeline tracking, blocker identification, stakeholder updates

Responsibilities:
- Check milestone progress
- Identify blocked issues
- Generate daily standup summary
- Escalate risks to Slack
- Rebalance work across agents

### 3. Worker Agents (On-Demand)
**Purpose**: Implement features, fix bugs, write tests

Specialists:
- Data Agent (score-ingestor, event-processor)
- Realtime Agent (gateway, chat)
- AI Agent (orchestrator, prompts)
- Frontend Agent (web app, mobile)
- DevOps Agent (infra, CI/CD)

## State Management

GitHub Issues are the **single source of truth**:
- Issue state = work state
- Labels = ownership and priority
- Comments = agent activity log
- PRs = deliverables

Agents NEVER maintain local state. All decisions based on GitHub API queries.

## Communication Protocol

1. **Agent → GitHub**: All work logged as issue comments
2. **Agent → Slack**: Alerts for blockers, completions, failures
3. **PM → Notion** (optional): Weekly summaries

## Security Model

```
┌─────────────────────────────────────────┐
│           Permission Levels             │
├─────────────────────────────────────────┤
│ Tech Lead:  Read all, Write PRs/Issues  │
│ PM:         Read all, Write Issues      │
│ Workers:    Read assigned, Write code   │
└─────────────────────────────────────────┘
```

## Setup Requirements

### Mac Mini Prerequisites
```bash
# 1. Install Claude Code
npm install -g @anthropic-ai/claude-code

# 2. Authenticate Claude
claude auth login

# 3. Install GitHub CLI
brew install gh
gh auth login

# 4. Clone the project
git clone https://github.com/YOUR_ORG/cricket-live.git ~/Projects/cricket-live

# 5. Install agent runners
cp -r agents/headless ~/cricket-agents
chmod +x ~/cricket-agents/*.sh

# 6. Install launchd services
cp ~/cricket-agents/launchd/*.plist ~/Library/LaunchAgents/
launchctl load ~/Library/LaunchAgents/com.cricket.*.plist
```

### Environment Variables
```bash
# ~/.zshrc or ~/.bash_profile
export CRICKET_PROJECT_ROOT="$HOME/Projects/cricket-live"
export CRICKET_GITHUB_REPO="YOUR_ORG/cricket-live"
export SLACK_WEBHOOK_URL="https://hooks.slack.com/services/XXX"
export ANTHROPIC_API_KEY="sk-ant-..."
```

## Running Agents Manually

```bash
# Tech Lead review
~/cricket-agents/tech-lead.sh

# PM standup
~/cricket-agents/project-manager.sh standup

# Dispatch work to a worker
~/cricket-agents/dispatch-worker.sh --agent data --issue 5

# Run all pending work
~/cricket-agents/run-all-workers.sh
```

## Monitoring

```bash
# View agent logs
tail -f ~/cricket-agents/logs/tech-lead.log
tail -f ~/cricket-agents/logs/pm.log
tail -f ~/cricket-agents/logs/workers.log

# Check launchd status
launchctl list | grep cricket

# View recent activity
gh issue list --repo $CRICKET_GITHUB_REPO --state all --limit 20
```

## Failure Handling

1. **Agent Crash**: launchd auto-restarts after 60s
2. **GitHub Rate Limit**: Exponential backoff, max 5 retries
3. **Claude Error**: Log error, notify Slack, skip to next task
4. **Merge Conflict**: Create issue, assign to human, pause work on branch
