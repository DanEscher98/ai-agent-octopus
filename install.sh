#!/usr/bin/env bash
# install.sh - Install Agent Octopus skills to ~/.claude/skills/

set -euo pipefail

echo "=== Installing Agent Octopus Skills ==="
echo ""

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Create skills directory if needed
mkdir -p ~/.claude/skills

# Remove old versions if they exist
if [ -d ~/.claude/skills/octopus-dev ]; then
    echo "Removing old octopus-dev skill..."
    rm -rf ~/.claude/skills/octopus-dev
fi

if [ -d ~/.claude/skills/tentacle-dev ]; then
    echo "Removing old tentacle-dev skill..."
    rm -rf ~/.claude/skills/tentacle-dev
fi

# Copy skills
echo "Installing octopus-dev skill..."
cp -r "$SCRIPT_DIR/skills/octopus-dev" ~/.claude/skills/
chmod +x ~/.claude/skills/octopus-dev/scripts/*.sh

echo "Installing tentacle-dev skill..."
cp -r "$SCRIPT_DIR/skills/tentacle-dev" ~/.claude/skills/
chmod +x ~/.claude/skills/tentacle-dev/scripts/*.sh

echo ""
echo "=== Installation Complete ==="
echo ""
echo "Skills installed to:"
echo "  ~/.claude/skills/octopus-dev/"
echo "  ~/.claude/skills/tentacle-dev/"
echo ""
echo "Verify installation:"
echo "  just verify"
echo ""
echo "Quick start:"
echo "  1. cd your-project/"
echo "  2. claude octopus-dev"
echo "  3. Follow the brain's instructions"
echo ""
echo "Documentation: ./docs/getting-started.md"
