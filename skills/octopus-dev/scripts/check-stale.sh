#!/bin/bash
# check-stale.sh - Detect tentacles that appear stuck
# Usage: ./check-stale.sh [hours_threshold]
# Default: 2 hours

THRESHOLD_HOURS="${1:-2}"
THRESHOLD_SECONDS=$((THRESHOLD_HOURS * 3600))
NOW=$(date +%s)

echo "=== STALE TENTACLE CHECK ==="
echo "Threshold: ${THRESHOLD_HOURS} hours without commits"
echo "Time: $(date '+%Y-%m-%d %H:%M')"
echo ""

WORKTREES_DIR=".worktrees"

if [ ! -d "$WORKTREES_DIR" ]; then
    echo "No .worktrees/ directory found."
    exit 0
fi

TENTACLES=$(find "$WORKTREES_DIR" -maxdepth 1 -mindepth 1 -type d 2>/dev/null)

if [ -z "$TENTACLES" ]; then
    echo "No tentacles found."
    exit 0
fi

STALE_COUNT=0

for wt in $TENTACLES; do
    if [ ! -f "$wt/.octopus-tentacle" ]; then
        continue
    fi

    cd "$wt"

    TENTACLE_ID=$(grep "^tentacle_id:" .octopus-tentacle 2>/dev/null | cut -d':' -f2 | xargs)
    DESCRIPTION=$(grep "^description:" .octopus-tentacle 2>/dev/null | cut -d'"' -f2)

    # Skip if already complete
    if git log -1 --oneline 2>/dev/null | grep -q "TENTACLE-COMPLETE"; then
        cd - > /dev/null
        continue
    fi

    # Get pending tasks count
    PENDING=0
    if [ -f "TODO.md" ]; then
        PENDING=$(grep -c "\[ \]" TODO.md 2>/dev/null || echo 0)
    fi

    if [ "$PENDING" -eq 0 ]; then
        cd - > /dev/null
        continue  # No pending tasks, not stale
    fi

    # Get last commit timestamp
    LAST_COMMIT_TS=$(git log -1 --format="%ct" 2>/dev/null || echo 0)
    AGE_SECONDS=$((NOW - LAST_COMMIT_TS))
    AGE_HOURS=$((AGE_SECONDS / 3600))
    AGE_MINS=$(((AGE_SECONDS % 3600) / 60))

    if [ "$AGE_SECONDS" -gt "$THRESHOLD_SECONDS" ]; then
        STALE_COUNT=$((STALE_COUNT + 1))

        echo "STALE: $TENTACLE_ID"
        echo "  Description: $DESCRIPTION"
        echo "  Worktree: $wt"
        echo "  Pending tasks: $PENDING"
        echo "  Last commit: ${AGE_HOURS}h ${AGE_MINS}m ago"
        echo "  Last message: $(git log -1 --format='%s' 2>/dev/null | cut -c1-50)"

        # Check for blockers
        if [ -f "TODO.md" ] && grep -q "## Blocked" TODO.md 2>/dev/null && grep -A5 "## Blocked" TODO.md | grep -qE "^\*\*|^-"; then
            echo "  Status: BLOCKED (documented in TODO.md)"
        else
            echo "  Status: POSSIBLY STUCK (no blocker documented)"
        fi

        echo ""
    fi

    cd - > /dev/null
done

if [ "$STALE_COUNT" -eq 0 ]; then
    echo "No stale tentacles found. All active tentacles have recent commits."
else
    echo "---"
    echo "Found $STALE_COUNT stale tentacle(s)."
    echo ""
    echo "Actions:"
    echo "  1. Check if session is still running"
    echo "  2. Review TODO.md for undocumented blockers"
    echo "  3. Add clarification to Notes section"
    echo "  4. Consider re-spawning the session"
    echo ""
    echo "To view tentacle TODO:"
    echo "  cat .worktrees/<tentacle-id>/TODO.md"
fi
