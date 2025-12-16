#!/bin/bash
# verify-scope.sh - Verify all staged changes are within tentacle scope
# Run before commit to catch scope violations

set -e

echo "=== SCOPE VERIFICATION ==="

# Check if we're a tentacle
if [ ! -f ".octopus-tentacle" ]; then
    echo "ERROR: Not a tentacle worktree (.octopus-tentacle not found)"
    exit 1
fi

# Extract scope from marker file
SCOPE=$(grep "^scope:" .octopus-tentacle | sed 's/scope: *//' | tr -d '"' | tr -d "'")

if [ -z "$SCOPE" ]; then
    echo "ERROR: No scope defined in .octopus-tentacle"
    exit 1
fi

echo "Tentacle scope: $SCOPE"
echo ""

# Get staged files
STAGED_FILES=$(git diff --cached --name-only)

if [ -z "$STAGED_FILES" ]; then
    echo "No staged files to check."
    exit 0
fi

# Convert scope to array of patterns
IFS=',' read -ra SCOPE_PATTERNS <<< "$SCOPE"

# Check each staged file
VIOLATIONS=""
for file in $STAGED_FILES; do
    IN_SCOPE=0

    for pattern in "${SCOPE_PATTERNS[@]}"; do
        # Trim whitespace
        pattern=$(echo "$pattern" | xargs)

        # Check if file matches pattern
        if [[ "$file" == $pattern* ]] || [[ "$file" == $pattern ]]; then
            IN_SCOPE=1
            break
        fi
    done

    # Special files always allowed
    if [[ "$file" == "TODO.md" ]] || [[ "$file" == ".octopus-tentacle" ]]; then
        IN_SCOPE=1
    fi

    # Test files for scope
    for pattern in "${SCOPE_PATTERNS[@]}"; do
        pattern=$(echo "$pattern" | xargs)
        # Allow tests/unit/<scope> and tests/integration/<scope>
        if [[ "$file" == tests/unit/$pattern* ]] || [[ "$file" == tests/integration/$pattern* ]] || [[ "$file" == tests/$pattern* ]]; then
            IN_SCOPE=1
            break
        fi
    done

    if [ $IN_SCOPE -eq 0 ]; then
        VIOLATIONS="${VIOLATIONS}  - $file\n"
    fi
done

if [ -n "$VIOLATIONS" ]; then
    echo "SCOPE VIOLATION DETECTED!"
    echo ""
    echo "Files outside your scope:"
    echo -e "$VIOLATIONS"
    echo ""
    echo "Your scope is: $SCOPE"
    echo ""
    echo "Options:"
    echo "  1. Unstage these files: git reset HEAD <file>"
    echo "  2. Document blocker in TODO.md and wait for brain"
    echo ""
    exit 1
else
    echo "All staged files are within scope."
    exit 0
fi
