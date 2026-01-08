#!/bin/bash
# =============================================================================
# Cricket Live Commentary App - Copy Project Files
# Run this AFTER setup.sh to copy documentation and feature files
# Usage: chmod +x copy-project-files.sh && ./copy-project-files.sh
# =============================================================================

set -e

PROJECT_ROOT="$HOME/Projects/cricket-live"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "Copying project files to $PROJECT_ROOT..."

# Check if project exists
if [ ! -d "$PROJECT_ROOT" ]; then
    echo "Error: Project directory not found at $PROJECT_ROOT"
    echo "Please run setup.sh first"
    exit 1
fi

# Copy CLAUDE.md
echo "Copying CLAUDE.md..."
cp "$SCRIPT_DIR/CLAUDE.md" "$PROJECT_ROOT/CLAUDE.md"

# Copy documentation
echo "Copying documentation..."
mkdir -p "$PROJECT_ROOT/docs"
cp -r "$SCRIPT_DIR/docs/"* "$PROJECT_ROOT/docs/" 2>/dev/null || true

# Copy feature files
echo "Copying feature files..."
mkdir -p "$PROJECT_ROOT/features/week-1"
mkdir -p "$PROJECT_ROOT/features/week-2"
mkdir -p "$PROJECT_ROOT/features/week-3"
mkdir -p "$PROJECT_ROOT/features/week-4"
cp -r "$SCRIPT_DIR/features/"* "$PROJECT_ROOT/features/" 2>/dev/null || true

# Copy GitHub issues
echo "Copying GitHub issue templates..."
mkdir -p "$PROJECT_ROOT/github-issues"
cp -r "$SCRIPT_DIR/github-issues/"* "$PROJECT_ROOT/github-issues/" 2>/dev/null || true
chmod +x "$PROJECT_ROOT/github-issues/create-issues.sh" 2>/dev/null || true

echo ""
echo "Project files copied successfully!"
echo ""
echo "Next steps:"
echo "  1. cd $PROJECT_ROOT"
echo "  2. git add -A && git commit -m 'Add project documentation and feature files'"
echo "  3. gh repo create cricket-live --public --source=. --push"
echo "  4. cd github-issues && ./create-issues.sh"
echo ""
