#!/bin/bash
# merge-tentacle.sh - Merge a completed tentacle with knowledge extraction
# Usage: ./merge-tentacle.sh <tentacle-id>

set -e

TENTACLE_ID="$1"

if [ -z "$TENTACLE_ID" ]; then
    echo "Usage: $0 <tentacle-id>"
    echo ""
    echo "Example: $0 t1"
    echo "         $0 api-routes"
    echo ""
    echo "Available tentacles:"
    if [ -d ".worktrees" ]; then
        for wt in .worktrees/*/; do
            if [ -f "${wt}.octopus-tentacle" ]; then
                id=$(grep "^tentacle_id:" "${wt}.octopus-tentacle" | cut -d':' -f2 | xargs)
                desc=$(grep "^description:" "${wt}.octopus-tentacle" | cut -d'"' -f2)
                echo "  $id - $desc"
            fi
        done
    fi
    exit 1
fi

WORKTREES_DIR=".worktrees"
WORKTREE="${WORKTREES_DIR}/${TENTACLE_ID}"

# Try to find worktree by ID if direct path doesn't exist
if [ ! -d "$WORKTREE" ]; then
    # Search for matching tentacle_id
    for wt in ${WORKTREES_DIR}/*/; do
        if [ -f "${wt}.octopus-tentacle" ]; then
            id=$(grep "^tentacle_id:" "${wt}.octopus-tentacle" | cut -d':' -f2 | xargs)
            if [ "$id" = "$TENTACLE_ID" ]; then
                WORKTREE="${wt%/}"
                break
            fi
        fi
    done
fi

if [ ! -d "$WORKTREE" ]; then
    echo "ERROR: Worktree not found for tentacle: $TENTACLE_ID"
    echo "Looked in: ${WORKTREES_DIR}/${TENTACLE_ID}"
    exit 1
fi

# Get branch from marker file
BRANCH=$(grep "^branch:" "${WORKTREE}/.octopus-tentacle" | cut -d':' -f2 | xargs)
DESCRIPTION=$(grep "^description:" "${WORKTREE}/.octopus-tentacle" | cut -d'"' -f2)

echo "=== MERGING TENTACLE: $TENTACLE_ID ==="
echo "Description: $DESCRIPTION"
echo "Worktree: $WORKTREE"
echo "Branch: $BRANCH"
echo ""

cd "$WORKTREE"

# Check if complete
if ! git log -1 --oneline | grep -q "TENTACLE-COMPLETE"; then
    echo "WARNING: Tentacle not marked complete."
    echo "Last commit: $(git log -1 --oneline)"
    echo ""
    read -p "Merge anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Merge aborted."
        exit 1
    fi
fi

echo "Step 1: Extracting troubleshooting knowledge..."
TROUBLESHOOTING=$(git log --grep="Troubleshooting:" --format="%B" | grep -A100 "Troubleshooting:" | grep -v "^$" || true)

if [ -n "$TROUBLESHOOTING" ]; then
    echo "Found troubleshooting notes:"
    echo "$TROUBLESHOOTING" | head -20
    echo ""

    # Save for later extraction
    KNOWLEDGE_FILE="/tmp/tentacle-${TENTACLE_ID}-troubleshooting.txt"
    echo "# Troubleshooting from $TENTACLE_ID ($DESCRIPTION)" > "$KNOWLEDGE_FILE"
    echo "# Merged: $(date '+%Y-%m-%d')" >> "$KNOWLEDGE_FILE"
    echo "" >> "$KNOWLEDGE_FILE"
    echo "$TROUBLESHOOTING" >> "$KNOWLEDGE_FILE"
    echo ">>> Saved to $KNOWLEDGE_FILE"
    echo ">>> Add to dev-docs/troubleshooting.md after merge"
else
    echo "No troubleshooting notes found."
fi
echo ""

echo "Step 2: Review diff..."
cd - > /dev/null
DIFF_STATS=$(git diff main...$BRANCH --stat 2>/dev/null | tail -1 || echo "Unable to diff")
echo "Changes: $DIFF_STATS"
echo ""

echo "Step 3: Verify tests passed..."
cd "$WORKTREE"
LAST_COMMIT_MSG=$(git log -1 --format="%B")
if echo "$LAST_COMMIT_MSG" | grep -qiE "(test|tests):.*(pass|passed|✓)"; then
    echo "Tests: VERIFIED in commit message"
else
    echo "WARNING: No test verification found in commit message"
    echo "Last commit excerpt:"
    echo "$LAST_COMMIT_MSG" | head -10
fi
cd - > /dev/null
echo ""

echo "Step 4: Ready to merge"
echo ""
echo "Commands to execute:"
echo "  git merge $BRANCH --no-ff -m \"Merge tentacle $TENTACLE_ID: $DESCRIPTION\""
echo ""

read -p "Proceed with merge? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    git merge "$BRANCH" --no-ff -m "Merge tentacle $TENTACLE_ID: $DESCRIPTION

$(cd "$WORKTREE" && git log --oneline HEAD~5..HEAD 2>/dev/null | head -5 | sed 's/^/- /')"

    echo ""
    echo "=== MERGED ==="
    echo ""
    echo "Next steps:"
    echo "  1. Run test suite (delegate to test-runner)"
    echo "  2. If tests pass, cleanup:"
    echo "     git worktree remove $WORKTREE"
    echo "     git branch -d $BRANCH"
    echo "  3. Update .octopus/master-todo.md"
    if [ -n "$TROUBLESHOOTING" ]; then
        echo "  4. Add troubleshooting to dev-docs/ (see $KNOWLEDGE_FILE)"
    fi
else
    echo "Merge aborted."
fi
