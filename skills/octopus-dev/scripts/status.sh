#!/bin/bash
# status.sh - Quick overview of all tentacles
# Run from brain's worktree (PROJECT_ROOT)

echo "=== OCTOPUS STATUS ==="
echo "Project: $(basename $(pwd))"
echo "Time: $(date '+%Y-%m-%d %H:%M')"
echo ""

WORKTREES_DIR=".worktrees"

# Check if worktrees directory exists
if [ ! -d "$WORKTREES_DIR" ]; then
    echo "No .worktrees/ directory found."
    echo "Spawn tentacles with: just octopus-spawn <id> <scope>"
    exit 0
fi

# Get all tentacle worktrees
TENTACLES=$(find "$WORKTREES_DIR" -maxdepth 1 -mindepth 1 -type d 2>/dev/null)

if [ -z "$TENTACLES" ]; then
    echo "No tentacles found in .worktrees/"
    exit 0
fi

# Table header
printf "%-12s %-25s %-10s %-10s %s\n" "TENTACLE" "DESCRIPTION" "PROGRESS" "STATUS" "LAST COMMIT"
printf "%-12s %-25s %-10s %-10s %s\n" "--------" "-----------" "--------" "------" "-----------"

for wt in $TENTACLES; do
    if [ ! -f "$wt/.octopus-tentacle" ]; then
        continue
    fi

    cd "$wt"

    # Get tentacle info
    TENTACLE_ID=$(grep "^tentacle_id:" .octopus-tentacle 2>/dev/null | cut -d':' -f2 | xargs)
    DESCRIPTION=$(grep "^description:" .octopus-tentacle 2>/dev/null | cut -d'"' -f2 | cut -c1-23)

    # Get progress
    if [ -f "TODO.md" ]; then
        DONE=$(grep -c "\[x\]" TODO.md 2>/dev/null || echo 0)
        TOTAL=$(grep -c "\[.\]" TODO.md 2>/dev/null || echo 0)
        PROGRESS="$DONE/$TOTAL"
    else
        PROGRESS="-"
    fi

    # Get status
    if git log -1 --oneline 2>/dev/null | grep -q "TENTACLE-COMPLETE"; then
        STATUS="COMPLETE"
    elif [ -f "TODO.md" ] && grep -q "## Blocked" TODO.md 2>/dev/null && grep -A5 "## Blocked" TODO.md | grep -qE "^\*\*|^-"; then
        STATUS="BLOCKED"
    else
        STATUS="ACTIVE"
    fi

    # Last commit (short)
    LAST_COMMIT=$(git log -1 --format="%h %s" 2>/dev/null | cut -c1-35)

    printf "%-12s %-25s %-10s %-10s %s\n" "$TENTACLE_ID" "$DESCRIPTION" "$PROGRESS" "$STATUS" "$LAST_COMMIT"

    cd - > /dev/null
done

echo ""

# Summary counts
COMPLETE_COUNT=0
BLOCKED_COUNT=0
ACTIVE_COUNT=0

for wt in $TENTACLES; do
    if [ ! -f "$wt/.octopus-tentacle" ]; then
        continue
    fi

    cd "$wt"

    if git log -1 --oneline 2>/dev/null | grep -q "TENTACLE-COMPLETE"; then
        COMPLETE_COUNT=$((COMPLETE_COUNT + 1))
    elif [ -f "TODO.md" ] && grep -q "## Blocked" TODO.md 2>/dev/null && grep -A5 "## Blocked" TODO.md | grep -qE "^\*\*|^-"; then
        BLOCKED_COUNT=$((BLOCKED_COUNT + 1))
    else
        ACTIVE_COUNT=$((ACTIVE_COUNT + 1))
    fi

    cd - > /dev/null
done

TOTAL_TENTACLES=$(echo "$TENTACLES" | wc -w)
echo "Summary: $TOTAL_TENTACLES tentacles | $ACTIVE_COUNT active | $COMPLETE_COUNT ready | $BLOCKED_COUNT blocked"

# Show blocked details
if [ "$BLOCKED_COUNT" -gt 0 ]; then
    echo ""
    echo "BLOCKED TENTACLES:"
    for wt in $TENTACLES; do
        if [ -f "$wt/.octopus-tentacle" ] && [ -f "$wt/TODO.md" ]; then
            if grep -q "## Blocked" "$wt/TODO.md" 2>/dev/null && grep -A5 "## Blocked" "$wt/TODO.md" | grep -qE "^\*\*|^-"; then
                TENTACLE_ID=$(grep "^tentacle_id:" "$wt/.octopus-tentacle" 2>/dev/null | cut -d':' -f2 | xargs)
                echo "  $TENTACLE_ID ($wt):"
                grep -A10 "## Blocked" "$wt/TODO.md" | grep -v "^##" | grep -v "^<!--" | grep -v "^$" | head -3 | sed 's/^/    /'
            fi
        fi
    done
fi

# Show ready for merge
if [ "$COMPLETE_COUNT" -gt 0 ]; then
    echo ""
    echo "READY FOR MERGE:"
    for wt in $TENTACLES; do
        if [ -f "$wt/.octopus-tentacle" ]; then
            cd "$wt"
            if git log -1 --oneline 2>/dev/null | grep -q "TENTACLE-COMPLETE"; then
                TENTACLE_ID=$(grep "^tentacle_id:" .octopus-tentacle 2>/dev/null | cut -d':' -f2 | xargs)
                echo "  $TENTACLE_ID: just octopus-merge $TENTACLE_ID"
            fi
            cd - > /dev/null
        fi
    done
fi
