#!/bin/bash
# mailbox-status.sh - Overview of all mailboxes (brain only)
# Usage: ./mailbox-status.sh [--detect-conflicts]
#
# Shows unread message counts and can detect collective issues

set -e

DETECT_CONFLICTS=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --detect-conflicts|-c)
            DETECT_CONFLICTS=true
            shift
            ;;
        *)
            shift
            ;;
    esac
done

# Must be brain
if [ -f ".octopus-tentacle" ]; then
    echo "ERROR: This command is for the brain only."
    echo "Use 'just mailbox' to read your messages."
    exit 1
fi

if [ ! -d ".worktrees" ]; then
    echo "No worktrees found. No tentacles spawned yet."
    exit 0
fi

echo "MAILBOX STATUS"
echo "=============="
echo ""
printf "%-15s %-10s %-10s %-10s %s\n" "TENTACLE" "UNREAD" "BLOCKERS" "QUESTIONS" "LATEST"
printf "%-15s %-10s %-10s %-10s %s\n" "--------" "------" "--------" "---------" "------"

declare -a all_subjects=()
declare -a blocker_subjects=()

for worktree in .worktrees/*/; do
    if [ -d "$worktree" ]; then
        tentacle=$(basename "$worktree")
        mailbox="${worktree}MAILBOX.json"

        if [ -f "$mailbox" ]; then
            # Count unread from tentacle
            unread=$(jq '[.messages[] | select(.from == "tentacle" and .read == false)] | length' "$mailbox" 2>/dev/null || echo "0")
            blockers=$(jq '[.messages[] | select(.from == "tentacle" and .read == false and .type == "blocker")] | length' "$mailbox" 2>/dev/null || echo "0")
            questions=$(jq '[.messages[] | select(.from == "tentacle" and .read == false and .type == "question")] | length' "$mailbox" 2>/dev/null || echo "0")

            # Get latest unread subject
            latest=$(jq -r '[.messages[] | select(.from == "tentacle" and .read == false)] | sort_by(.timestamp) | last | .subject // "-"' "$mailbox" 2>/dev/null || echo "-")

            # Collect subjects for conflict detection
            if [ "$DETECT_CONFLICTS" = true ]; then
                subjects=$(jq -r '.messages[] | select(.from == "tentacle" and .read == false) | .subject' "$mailbox" 2>/dev/null || echo "")
                while IFS= read -r subj; do
                    if [ -n "$subj" ]; then
                        all_subjects+=("$subj")
                    fi
                done <<< "$subjects"

                blocker_subjs=$(jq -r '.messages[] | select(.from == "tentacle" and .read == false and .type == "blocker") | .subject' "$mailbox" 2>/dev/null || echo "")
                while IFS= read -r subj; do
                    if [ -n "$subj" ]; then
                        blocker_subjects+=("$subj")
                    fi
                done <<< "$blocker_subjs"
            fi

            # Color coding
            if [ "$blockers" -gt 0 ]; then
                status_color="\033[31m"  # Red for blockers
            elif [ "$unread" -gt 0 ]; then
                status_color="\033[33m"  # Yellow for unread
            else
                status_color="\033[32m"  # Green for clear
            fi
            reset="\033[0m"

            printf "${status_color}%-15s %-10s %-10s %-10s %s${reset}\n" "$tentacle" "$unread" "$blockers" "$questions" "${latest:0:30}"
        else
            printf "%-15s %-10s %-10s %-10s %s\n" "$tentacle" "-" "-" "-" "(no mailbox)"
        fi
    fi
done

echo ""

# Detect collective issues
if [ "$DETECT_CONFLICTS" = true ] && [ ${#blocker_subjects[@]} -gt 1 ]; then
    echo "CONFLICT DETECTION"
    echo "=================="
    echo ""

    # Find common keywords in blocker subjects
    declare -A keyword_counts

    for subj in "${blocker_subjects[@]}"; do
        # Extract keywords (lowercase, split by space)
        words=$(echo "$subj" | tr '[:upper:]' '[:lower:]' | tr -cs '[:alnum:]' ' ')
        for word in $words; do
            if [ ${#word} -gt 3 ]; then  # Skip short words
                ((keyword_counts[$word]++)) || keyword_counts[$word]=1
            fi
        done
    done

    # Report keywords appearing in multiple blockers
    found_conflict=false
    for keyword in "${!keyword_counts[@]}"; do
        count=${keyword_counts[$keyword]}
        if [ "$count" -gt 1 ]; then
            if [ "$found_conflict" = false ]; then
                echo "Potential collective issues detected:"
                found_conflict=true
            fi
            echo "  - '$keyword' appears in $count blocker subjects"
        fi
    done

    if [ "$found_conflict" = true ]; then
        echo ""
        echo "RECOMMENDATION: Multiple tentacles may be hitting related issues."
        echo "Consider re-entering plan mode to address systematically."
    else
        echo "No obvious conflicts detected across blockers."
    fi
fi

# Summary
total_unread=$(find .worktrees -name "MAILBOX.json" -exec jq '[.messages[] | select(.from == "tentacle" and .read == false)] | length' {} \; 2>/dev/null | awk '{s+=$1} END {print s+0}')
total_blockers=$(find .worktrees -name "MAILBOX.json" -exec jq '[.messages[] | select(.from == "tentacle" and .read == false and .type == "blocker")] | length' {} \; 2>/dev/null | awk '{s+=$1} END {print s+0}')

echo "---"
echo "Total unread: $total_unread ($total_blockers blockers)"

if [ "$total_blockers" -gt 0 ]; then
    echo ""
    echo "Use 'just mailbox <tentacle-id>' to read specific mailbox"
    echo "Use 'just mailbox-send <tentacle-id> response <subject> <content>' to respond"
fi
