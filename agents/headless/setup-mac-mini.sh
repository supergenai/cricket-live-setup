#!/bin/bash
# =============================================================================
# Mac Mini Setup - Configure Headless Agent System
# Run this once on your Mac Mini to set up autonomous agents
# Usage: chmod +x setup-mac-mini.sh && ./setup-mac-mini.sh
# =============================================================================

set -e

echo "🏏 Setting up Cricket Live Headless Agents..."

# =============================================================================
# Configuration
# =============================================================================

read -p "Enter your GitHub username/org: " GITHUB_ORG
read -p "Enter repo name [cricket-live]: " REPO_NAME
REPO_NAME="${REPO_NAME:-cricket-live}"
read -p "Enter Slack webhook URL (or press Enter to skip): " SLACK_URL
read -p "Enter your macOS username: " MAC_USERNAME

REPO="$GITHUB_ORG/$REPO_NAME"
PROJECT_ROOT="$HOME/Projects/$REPO_NAME"
AGENTS_DIR="$HOME/cricket-agents"

echo ""
echo "Configuration:"
echo "  GitHub Repo: $REPO"
echo "  Project Root: $PROJECT_ROOT"
echo "  Agents Dir: $AGENTS_DIR"
echo ""

read -p "Continue? (y/n): " CONFIRM
if [ "$CONFIRM" != "y" ]; then
    echo "Aborted."
    exit 1
fi

# =============================================================================
# Prerequisites Check
# =============================================================================

echo "Checking prerequisites..."

# Check for Homebrew
if ! command -v brew &> /dev/null; then
    echo "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

# Check for Node.js
if ! command -v node &> /dev/null; then
    echo "Installing Node.js..."
    brew install node
fi

# Check for GitHub CLI
if ! command -v gh &> /dev/null; then
    echo "Installing GitHub CLI..."
    brew install gh
fi

# Check for jq
if ! command -v jq &> /dev/null; then
    echo "Installing jq..."
    brew install jq
fi

# Check for Claude Code
if ! command -v claude &> /dev/null; then
    echo "Installing Claude Code..."
    npm install -g @anthropic-ai/claude-code
fi

echo "Prerequisites OK"

# =============================================================================
# Authentication
# =============================================================================

echo ""
echo "Setting up authentication..."

# GitHub auth
if ! gh auth status &> /dev/null; then
    echo "Please authenticate with GitHub:"
    gh auth login
fi

# Claude auth
echo "Please ensure Claude Code is authenticated:"
echo "Run: claude auth login"
read -p "Press Enter when Claude is authenticated..."

# =============================================================================
# Clone Project
# =============================================================================

echo ""
echo "Setting up project..."

mkdir -p "$HOME/Projects"

if [ -d "$PROJECT_ROOT" ]; then
    echo "Project already exists, pulling latest..."
    cd "$PROJECT_ROOT"
    git pull origin main
else
    echo "Cloning repository..."
    gh repo clone "$REPO" "$PROJECT_ROOT"
fi

# =============================================================================
# Install Agent Scripts
# =============================================================================

echo ""
echo "Installing agent scripts..."

mkdir -p "$AGENTS_DIR"
mkdir -p "$AGENTS_DIR/logs"

# Copy scripts
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cp "$SCRIPT_DIR/tech-lead.sh" "$AGENTS_DIR/"
cp "$SCRIPT_DIR/project-manager.sh" "$AGENTS_DIR/"
cp "$SCRIPT_DIR/dispatch-worker.sh" "$AGENTS_DIR/"
cp "$SCRIPT_DIR/run-all-workers.sh" "$AGENTS_DIR/"

chmod +x "$AGENTS_DIR"/*.sh

# =============================================================================
# Configure Environment
# =============================================================================

echo ""
echo "Configuring environment..."

# Add to shell profile
PROFILE="$HOME/.zshrc"
if [ -f "$HOME/.bash_profile" ]; then
    PROFILE="$HOME/.bash_profile"
fi

# Check if already configured
if ! grep -q "CRICKET_PROJECT_ROOT" "$PROFILE" 2>/dev/null; then
    cat >> "$PROFILE" << EOF

# Cricket Live Agent Configuration
export CRICKET_PROJECT_ROOT="$PROJECT_ROOT"
export CRICKET_GITHUB_REPO="$REPO"
export SLACK_WEBHOOK_URL="$SLACK_URL"
export PATH="\$PATH:$AGENTS_DIR"
EOF
    echo "Added environment variables to $PROFILE"
fi

# Source the profile
source "$PROFILE" 2>/dev/null || true

# =============================================================================
# Install LaunchAgents
# =============================================================================

echo ""
echo "Installing launch agents..."

LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
mkdir -p "$LAUNCH_AGENTS_DIR"

# Tech Lead Agent (hourly)
cat > "$LAUNCH_AGENTS_DIR/com.cricket.techlead.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.cricket.techlead</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>-c</string>
        <string>source $PROFILE && $AGENTS_DIR/tech-lead.sh</string>
    </array>
    <key>StartInterval</key>
    <integer>3600</integer>
    <key>StandardOutPath</key>
    <string>$AGENTS_DIR/logs/techlead.out</string>
    <key>StandardErrorPath</key>
    <string>$AGENTS_DIR/logs/techlead.err</string>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin:$HOME/.nvm/versions/node/v20.0.0/bin</string>
        <key>HOME</key>
        <string>$HOME</string>
        <key>CRICKET_PROJECT_ROOT</key>
        <string>$PROJECT_ROOT</string>
        <key>CRICKET_GITHUB_REPO</key>
        <string>$REPO</string>
        <key>SLACK_WEBHOOK_URL</key>
        <string>$SLACK_URL</string>
    </dict>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <dict>
        <key>SuccessfulExit</key>
        <false/>
    </dict>
</dict>
</plist>
EOF

# PM Agent (9am and 5pm)
cat > "$LAUNCH_AGENTS_DIR/com.cricket.pm.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.cricket.pm</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>-c</string>
        <string>source $PROFILE && $AGENTS_DIR/project-manager.sh standup</string>
    </array>
    <key>StartCalendarInterval</key>
    <array>
        <dict>
            <key>Hour</key>
            <integer>9</integer>
            <key>Minute</key>
            <integer>0</integer>
        </dict>
        <dict>
            <key>Hour</key>
            <integer>17</integer>
            <key>Minute</key>
            <integer>0</integer>
        </dict>
    </array>
    <key>StandardOutPath</key>
    <string>$AGENTS_DIR/logs/pm.out</string>
    <key>StandardErrorPath</key>
    <string>$AGENTS_DIR/logs/pm.err</string>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin:$HOME/.nvm/versions/node/v20.0.0/bin</string>
        <key>HOME</key>
        <string>$HOME</string>
        <key>CRICKET_PROJECT_ROOT</key>
        <string>$PROJECT_ROOT</string>
        <key>CRICKET_GITHUB_REPO</key>
        <string>$REPO</string>
        <key>SLACK_WEBHOOK_URL</key>
        <string>$SLACK_URL</string>
    </dict>
    <key>RunAtLoad</key>
    <false/>
</dict>
</plist>
EOF

# Weekly Report (Friday 5pm)
cat > "$LAUNCH_AGENTS_DIR/com.cricket.weekly.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.cricket.weekly</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>-c</string>
        <string>source $PROFILE && $AGENTS_DIR/project-manager.sh weekly</string>
    </array>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Weekday</key>
        <integer>5</integer>
        <key>Hour</key>
        <integer>17</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
    <key>StandardOutPath</key>
    <string>$AGENTS_DIR/logs/weekly.out</string>
    <key>StandardErrorPath</key>
    <string>$AGENTS_DIR/logs/weekly.err</string>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin:$HOME/.nvm/versions/node/v20.0.0/bin</string>
        <key>HOME</key>
        <string>$HOME</string>
        <key>CRICKET_PROJECT_ROOT</key>
        <string>$PROJECT_ROOT</string>
        <key>CRICKET_GITHUB_REPO</key>
        <string>$REPO</string>
        <key>SLACK_WEBHOOK_URL</key>
        <string>$SLACK_URL</string>
    </dict>
    <key>RunAtLoad</key>
    <false/>
</dict>
</plist>
EOF

# Load the agents
echo "Loading launch agents..."
launchctl unload "$LAUNCH_AGENTS_DIR/com.cricket.techlead.plist" 2>/dev/null || true
launchctl unload "$LAUNCH_AGENTS_DIR/com.cricket.pm.plist" 2>/dev/null || true
launchctl unload "$LAUNCH_AGENTS_DIR/com.cricket.weekly.plist" 2>/dev/null || true

launchctl load "$LAUNCH_AGENTS_DIR/com.cricket.techlead.plist"
launchctl load "$LAUNCH_AGENTS_DIR/com.cricket.pm.plist"
launchctl load "$LAUNCH_AGENTS_DIR/com.cricket.weekly.plist"

# =============================================================================
# Verify Installation
# =============================================================================

echo ""
echo "Verifying installation..."

echo "Launch agents status:"
launchctl list | grep cricket || echo "  (none loaded yet - will start on schedule)"

echo ""
echo "Testing Tech Lead agent (dry run)..."
cd "$PROJECT_ROOT"
"$AGENTS_DIR/tech-lead.sh" 2>&1 | head -20 || echo "Initial run may fail if no PRs exist yet"

# =============================================================================
# Done
# =============================================================================

echo ""
echo "=============================================="
echo "Setup Complete!"
echo "=============================================="
echo ""
echo "Agents installed:"
echo "  - Tech Lead: Runs hourly"
echo "  - PM Standup: Runs at 9am and 5pm"
echo "  - Weekly Report: Runs Fridays at 5pm"
echo ""
echo "Useful commands:"
echo "  # View logs"
echo "  tail -f $AGENTS_DIR/logs/techlead.out"
echo "  tail -f $AGENTS_DIR/logs/pm.out"
echo ""
echo "  # Run agents manually"
echo "  $AGENTS_DIR/tech-lead.sh"
echo "  $AGENTS_DIR/project-manager.sh standup"
echo "  $AGENTS_DIR/dispatch-worker.sh --agent frontend --issue 7"
echo "  $AGENTS_DIR/run-all-workers.sh"
echo ""
echo "  # Check agent status"
echo "  launchctl list | grep cricket"
echo ""
echo "  # Stop/start agents"
echo "  launchctl stop com.cricket.techlead"
echo "  launchctl start com.cricket.techlead"
echo ""
echo "Keep this Mac Mini running for autonomous development!"
