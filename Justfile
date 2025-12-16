# Justfile for Agent Octopus
# Installation and management commands

set shell := ["bash", "-uc"]

# Show available commands
default:
    @just --list

# Install skills to ~/.claude/skills/
install:
    #!/usr/bin/env bash
    set -euo pipefail

    echo "=== Installing Agent Octopus Skills ==="
    echo ""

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
    cp -r skills/octopus-dev ~/.claude/skills/
    chmod +x ~/.claude/skills/octopus-dev/scripts/*.sh

    echo "Installing tentacle-dev skill..."
    cp -r skills/tentacle-dev ~/.claude/skills/
    chmod +x ~/.claude/skills/tentacle-dev/scripts/*.sh

    echo ""
    echo "=== Installation Complete ==="
    echo ""
    echo "Skills installed to:"
    echo "  ~/.claude/skills/octopus-dev/"
    echo "  ~/.claude/skills/tentacle-dev/"
    echo ""
    echo "Quick start:"
    echo "  1. cd your-project/"
    echo "  2. claude octopus-dev"
    echo "  3. Follow the brain's instructions"
    echo ""
    echo "Documentation: ./docs/getting-started.md"

# Uninstall skills from ~/.claude/skills/
uninstall:
    #!/usr/bin/env bash
    set -euo pipefail

    echo "=== Uninstalling Agent Octopus Skills ==="

    if [ -d ~/.claude/skills/octopus-dev ]; then
        rm -rf ~/.claude/skills/octopus-dev
        echo "Removed octopus-dev skill"
    else
        echo "octopus-dev skill not found"
    fi

    if [ -d ~/.claude/skills/tentacle-dev ]; then
        rm -rf ~/.claude/skills/tentacle-dev
        echo "Removed tentacle-dev skill"
    else
        echo "tentacle-dev skill not found"
    fi

    echo ""
    echo "Uninstallation complete."

# Update skills (reinstall)
update: uninstall install

# Verify installation
verify:
    #!/usr/bin/env bash
    set -euo pipefail

    echo "=== Verifying Installation ==="
    echo ""

    errors=0

    # Check octopus-dev
    if [ -f ~/.claude/skills/octopus-dev/SKILL.md ]; then
        echo "✓ octopus-dev skill found"
    else
        echo "✗ octopus-dev skill MISSING"
        errors=$((errors + 1))
    fi

    # Check tentacle-dev
    if [ -f ~/.claude/skills/tentacle-dev/SKILL.md ]; then
        echo "✓ tentacle-dev skill found"
    else
        echo "✗ tentacle-dev skill MISSING"
        errors=$((errors + 1))
    fi

    # Check scripts
    scripts=(
        "~/.claude/skills/octopus-dev/scripts/spawn-tentacle.sh"
        "~/.claude/skills/octopus-dev/scripts/status.sh"
        "~/.claude/skills/octopus-dev/scripts/merge-tentacle.sh"
        "~/.claude/skills/octopus-dev/scripts/check-stale.sh"
        "~/.claude/skills/octopus-dev/scripts/mailbox-send.sh"
        "~/.claude/skills/octopus-dev/scripts/mailbox-read.sh"
        "~/.claude/skills/octopus-dev/scripts/mailbox-status.sh"
        "~/.claude/skills/tentacle-dev/scripts/pre-commit-check.sh"
        "~/.claude/skills/tentacle-dev/scripts/verify-scope.sh"
    )

    for script in "${scripts[@]}"; do
        expanded="${script/#\~/$HOME}"
        if [ -x "$expanded" ]; then
            echo "✓ $(basename $script) executable"
        else
            echo "✗ $(basename $script) NOT executable or missing"
            errors=$((errors + 1))
        fi
    done

    # Check templates
    templates=(
        "~/.claude/skills/octopus-dev/templates/epic.md"
        "~/.claude/skills/octopus-dev/templates/Justfile"
        "~/.claude/skills/octopus-dev/templates/master-todo.md"
    )

    for template in "${templates[@]}"; do
        expanded="${template/#\~/$HOME}"
        if [ -f "$expanded" ]; then
            echo "✓ $(basename $template) template found"
        else
            echo "✗ $(basename $template) template MISSING"
            errors=$((errors + 1))
        fi
    done

    echo ""
    if [ $errors -eq 0 ]; then
        echo "✓ All components verified successfully!"
        echo ""
        echo "Ready to use. Run 'claude octopus-dev' in your project."
    else
        echo "✗ Found $errors errors. Try running 'just install' again."
        exit 1
    fi

# Check requirements
check-deps:
    #!/usr/bin/env bash

    echo "=== Checking Dependencies ==="
    echo ""

    # Check Claude Code
    if command -v claude &> /dev/null; then
        version=$(claude --version 2>&1 || echo "unknown")
        echo "✓ Claude Code: $version"
    else
        echo "✗ Claude Code NOT FOUND"
        echo "  Install from: https://github.com/anthropics/claude-code"
    fi

    # Check Git
    if command -v git &> /dev/null; then
        version=$(git --version | cut -d' ' -f3)
        echo "✓ Git: $version"

        # Check git version for worktree support
        major=$(echo $version | cut -d. -f1)
        minor=$(echo $version | cut -d. -f2)
        if [ "$major" -gt 2 ] || ([ "$major" -eq 2 ] && [ "$minor" -ge 5 ]); then
            echo "  (worktree support: yes)"
        else
            echo "  ⚠ Git 2.5+ recommended for worktree support"
        fi
    else
        echo "✗ Git NOT FOUND"
    fi

    # Check just
    if command -v just &> /dev/null; then
        version=$(just --version | cut -d' ' -f2)
        echo "✓ just: $version"
    else
        echo "⚠ just NOT FOUND (recommended)"
        echo "  Install from: https://github.com/casey/just"
    fi

    # Check jq
    if command -v jq &> /dev/null; then
        version=$(jq --version)
        echo "✓ jq: $version"
    else
        echo "⚠ jq NOT FOUND (required for mailbox system)"
        echo "  Install: apt install jq / brew install jq"
    fi

    echo ""
    echo "Note: ⚠ indicates optional but recommended dependencies"

# Run tests (if any)
test:
    @echo "No tests defined yet"

# Generate documentation
docs:
    @echo "Documentation available in ./docs/"
    @ls -1 docs/

# Create a sample project structure (for testing)
demo:
    #!/usr/bin/env bash
    set -euo pipefail

    DEMO_DIR="/tmp/octopus-demo-$(date +%s)"

    echo "Creating demo project in $DEMO_DIR"
    mkdir -p "$DEMO_DIR"
    cd "$DEMO_DIR"

    # Initialize git
    git init
    git config user.email "demo@example.com"
    git config user.name "Demo User"

    # Create basic project structure
    mkdir -p src/{api,models,services}
    echo "# Demo Project" > README.md
    echo "console.log('Hello');" > src/api/index.js

    # Create package.json
    cat > package.json << 'EOF'
{
  "name": "octopus-demo",
  "version": "1.0.0",
  "scripts": {
    "test": "echo \"No tests\" && exit 0",
    "lint": "echo \"No lint\" && exit 0",
    "build": "echo \"Build OK\" && exit 0"
  }
}
EOF

    # Initial commit
    git add -A
    git commit -m "Initial commit"

    echo ""
    echo "Demo project created at: $DEMO_DIR"
    echo ""
    echo "To try octopus methodology:"
    echo "  cd $DEMO_DIR"
    echo "  claude octopus-dev"

# Show skill file locations
show-paths:
    @echo "Skill locations:"
    @echo "  octopus-dev: ~/.claude/skills/octopus-dev/"
    @echo "  tentacle-dev: ~/.claude/skills/tentacle-dev/"
    @echo ""
    @echo "Templates:"
    @ls -1 ~/.claude/skills/octopus-dev/templates/ 2>/dev/null || echo "  (not installed)"
    @echo ""
    @echo "Scripts:"
    @ls -1 ~/.claude/skills/octopus-dev/scripts/*.sh 2>/dev/null | xargs -n1 basename || echo "  (not installed)"

# Clean up installation artifacts
clean:
    @echo "No build artifacts to clean"
