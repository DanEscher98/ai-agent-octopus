#!/bin/bash
# spawn-tentacle.sh - Create a new tentacle worktree
# Usage:
#   ./spawn-tentacle.sh <tentacle-id>                    # Read from master-todo.md
#   ./spawn-tentacle.sh <tentacle-id> <scope> [desc]     # Manual (legacy)
#
# If .octopus/master-todo.md exists and contains a spec for the tentacle ID,
# it will extract scope, description, and tasks automatically.
# Otherwise, falls back to command line arguments.

set -e

TENTACLE_ID="$1"
SCOPE="$2"
DESCRIPTION="$3"
BASE_BRANCH="${4:-$(git branch --show-current)}"

if [ -z "$TENTACLE_ID" ]; then
    echo "Usage: $0 <tentacle-id> [scope] [description] [base-branch]"
    echo ""
    echo "If .octopus/master-todo.md exists with tentacle spec, scope/description are read from it."
    echo ""
    echo "Examples:"
    echo "  $0 t1-ci                              # Read from master-todo.md"
    echo "  $0 t1 'src/api/' 'API routes'         # Manual specification"
    exit 1
fi

# Try to read from master-todo.md if it exists and has the tentacle spec
MASTER_TODO=".octopus/master-todo.md"
if [ -f "$MASTER_TODO" ] && grep -q "^### ${TENTACLE_ID}:" "$MASTER_TODO"; then
    echo "Found tentacle spec in $MASTER_TODO"

    # Extract description from header line: ### t1-ci: CI/Build Infrastructure
    if [ -z "$DESCRIPTION" ]; then
        DESCRIPTION=$(grep "^### ${TENTACLE_ID}:" "$MASTER_TODO" | sed "s/^### ${TENTACLE_ID}: //")
    fi

    # Extract scope (lines between **Scope:** and next **)
    if [ -z "$SCOPE" ]; then
        SCOPE=$(awk "/^### ${TENTACLE_ID}:/,/^---\$/" "$MASTER_TODO" | \
                awk '/^\*\*Scope:\*\*$/,/^\*\*[^S]/' | \
                grep -E '^- ' | \
                sed 's/^- //' | \
                tr '\n' ',' | \
                sed 's/,$//')
    fi

    # Extract tasks
    TASKS=$(awk "/^### ${TENTACLE_ID}:/,/^---\$/" "$MASTER_TODO" | \
            awk '/^\*\*Tasks:\*\*$/,/^\*\*[^T]|^$/' | \
            grep -E '^[0-9]+\.' | \
            sed 's/^/- [ ] /')
else
    if [ -z "$SCOPE" ]; then
        echo "Error: No scope specified and tentacle '$TENTACLE_ID' not found in $MASTER_TODO"
        echo ""
        if [ -f "$MASTER_TODO" ]; then
            echo "Available tentacles in master-todo.md:"
            grep -E '^### t[0-9]+-' "$MASTER_TODO" | sed 's/### /  /' || echo "  (none found)"
        else
            echo "No $MASTER_TODO found. Provide scope manually:"
            echo "  $0 $TENTACLE_ID 'src/path/' 'Description'"
        fi
        exit 1
    fi
    TASKS=""
fi

# Default description if still empty
DESCRIPTION="${DESCRIPTION:-$TENTACLE_ID}"

# Sanitize for directory/branch name
SAFE_NAME=$(echo "$TENTACLE_ID" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd 'a-z0-9-')

WORKTREES_DIR=".worktrees"
WORKTREE="${WORKTREES_DIR}/${SAFE_NAME}"
BRANCH="tentacle/${SAFE_NAME}"
TODAY=$(date '+%Y-%m-%d')
PROJECT_ROOT=$(pwd)

echo "=== SPAWNING TENTACLE: $TENTACLE_ID ==="
echo "Description: $DESCRIPTION"
echo "Scope: $SCOPE"
echo "Branch: $BRANCH"
echo "Worktree: $WORKTREE"
echo "Base: $BASE_BRANCH"
echo ""

# Create worktrees directory if needed
if [ ! -d "$WORKTREES_DIR" ]; then
    mkdir -p "$WORKTREES_DIR"

    # Add to gitignore if not already there
    if [ -f ".gitignore" ]; then
        if ! grep -q "^\.worktrees/?$" .gitignore 2>/dev/null; then
            echo "" >> .gitignore
            echo "# Octopus tentacle worktrees" >> .gitignore
            echo ".worktrees/" >> .gitignore
            echo "Added .worktrees/ to .gitignore"
        fi
    else
        echo "# Octopus tentacle worktrees" > .gitignore
        echo ".worktrees/" >> .gitignore
        echo "Created .gitignore with .worktrees/"
    fi
fi

# Check if already exists - if so, just resume
if [ -d "$WORKTREE" ]; then
    echo "Worktree already exists at $WORKTREE"
    echo "Resuming Claude session..."
    cd "$WORKTREE" && exec claude "tentacle-dev"
fi

if git branch --list | grep -q "^[* ] *$BRANCH$"; then
    echo "ERROR: Branch already exists: $BRANCH"
    exit 1
fi

# Create worktree
echo "Creating worktree..."
git worktree add "$WORKTREE" -b "$BRANCH" "$BASE_BRANCH"

cd "$WORKTREE"

# Create tentacle marker
echo "Creating .octopus-tentacle..."
cat > .octopus-tentacle << EOF
tentacle_id: $TENTACLE_ID
description: "$DESCRIPTION"
branch: $BRANCH
scope: "$SCOPE"
created: $TODAY
brain_worktree: "$PROJECT_ROOT"
worktree_path: "$WORKTREE"
EOF

# Create MAILBOX.json
echo "Creating MAILBOX.json..."
cat > MAILBOX.json << EOF
{
  "tentacle_id": "$TENTACLE_ID",
  "messages": []
}
EOF

# Create TODO.md
echo "Creating TODO.md..."
cat > TODO.md << EOF
# Tentacle: $TENTACLE_ID
## $DESCRIPTION

**Scope:** $SCOPE

## Tasks
EOF

# Add tasks if extracted from master-todo.md
if [ -n "$TASKS" ]; then
    echo "$TASKS" >> TODO.md
else
    cat >> TODO.md << EOF
- [ ] Task 1
- [ ] Task 2
- [ ] Write unit tests
EOF
fi

cat >> TODO.md << EOF

## Notes
<!-- Context from brain -->

## Blocked
<!-- If scope exceeded, document here and STOP -->

---
*Auto-generated from .octopus/master-todo.md*
EOF

# Initial commit
git add .octopus-tentacle TODO.md MAILBOX.json
git commit -m "chore: initialize tentacle $TENTACLE_ID ($DESCRIPTION)

Scope: $SCOPE
Branch: $BRANCH
Worktree: $WORKTREE"

echo ""
echo "=== TENTACLE SPAWNED ==="
echo ""
echo "Worktree: $WORKTREE"
echo "Branch: $BRANCH"
echo ""
echo "Starting Claude session with tentacle-dev skill..."

# Launch Claude with tentacle-dev skill
exec claude "tentacle-dev"
