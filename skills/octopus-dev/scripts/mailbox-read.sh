#!/bin/bash
# mailbox-read.sh - Read mailbox messages
# Usage: ./mailbox-read.sh [--all] [--unread] [tentacle-id]
#
# If tentacle: reads own mailbox, shows messages from brain
# If brain: reads specified tentacle's mailbox or all

set -e

SHOW_ALL=false
UNREAD_ONLY=false
MARK_READ=true

while [[ $# -gt 0 ]]; do
    case $1 in
        --all)
            SHOW_ALL=true
            shift
            ;;
        --unread)
            UNREAD_ONLY=true
            shift
            ;;
        --no-mark)
            MARK_READ=false
            shift
            ;;
        *)
            TENTACLE_TARGET="$1"
            shift
            ;;
    esac
done

# Detect role
if [ -f ".octopus-tentacle" ]; then
    ROLE="tentacle"
    TENTACLE_ID=$(grep "^tentacle_id:" .octopus-tentacle | cut -d' ' -f2)
    MAILBOX="MAILBOX.json"
    # Tentacle reads messages FROM brain
    FILTER_FROM="brain"
else
    ROLE="brain"
    # Brain reads messages FROM tentacles
    FILTER_FROM="tentacle"
fi

print_messages() {
    local mailbox="$1"
    local filter_from="$2"
    local tentacle_name="$3"

    if [ ! -f "$mailbox" ]; then
        return
    fi

    local query='.messages'

    if [ "$UNREAD_ONLY" = true ]; then
        query="$query | map(select(.read == false))"
    fi

    if [ -n "$filter_from" ]; then
        query="$query | map(select(.from == \"$filter_from\"))"
    fi

    query="$query | sort_by(.timestamp) | reverse"

    local messages
    messages=$(jq -r "$query | .[] | \"\(.id)|\(.timestamp)|\(.from)|\(.type)|\(.subject)|\(.read)|\(.content)\"" "$mailbox" 2>/dev/null || echo "")

    if [ -z "$messages" ]; then
        return
    fi

    if [ -n "$tentacle_name" ]; then
        echo ""
        echo "=== $tentacle_name ==="
    fi

    local has_unread=false
    while IFS='|' read -r id ts from type subject read content; do
        local status=""
        if [ "$read" = "false" ]; then
            status=" [NEW]"
            has_unread=true
        fi

        echo ""
        echo "#$id$status [$type] $subject"
        echo "  From: $from | $ts"
        echo "  ---"
        echo "$content" | sed 's/^/  /'
        echo ""
    done <<< "$messages"

    # Mark as read if requested
    if [ "$MARK_READ" = true ] && [ "$has_unread" = true ]; then
        if [ "$ROLE" = "tentacle" ]; then
            # Mark brain's messages as read
            jq '.messages |= map(if .from == "brain" and .read == false then .read = true else . end)' \
                "$mailbox" > "${mailbox}.tmp" && mv "${mailbox}.tmp" "$mailbox"
        else
            # Brain marks tentacle's messages as read
            jq '.messages |= map(if .from == "tentacle" and .read == false then .read = true else . end)' \
                "$mailbox" > "${mailbox}.tmp" && mv "${mailbox}.tmp" "$mailbox"
        fi
    fi
}

if [ "$ROLE" = "tentacle" ]; then
    echo "MAILBOX: $TENTACLE_ID"
    echo "Reading messages from brain..."

    if [ ! -f "$MAILBOX" ]; then
        echo "(No mailbox yet - use 'just mailbox-send' to create)"
        exit 0
    fi

    print_messages "$MAILBOX" "$FILTER_FROM" ""

    # Show count of own pending messages
    pending=$(jq '[.messages[] | select(.from == "tentacle" and .read == false)] | length' "$MAILBOX" 2>/dev/null || echo "0")
    if [ "$pending" -gt 0 ]; then
        echo "---"
        echo "You have $pending message(s) awaiting brain response."
    fi

else
    # Brain mode
    if [ -n "$TENTACLE_TARGET" ]; then
        # Read specific tentacle
        MAILBOX=".worktrees/${TENTACLE_TARGET}/MAILBOX.json"
        if [ ! -f "$MAILBOX" ]; then
            echo "ERROR: Mailbox not found: $MAILBOX"
            exit 1
        fi
        echo "MAILBOX: $TENTACLE_TARGET"
        print_messages "$MAILBOX" "$FILTER_FROM" ""
    else
        # Read all tentacles
        echo "ALL MAILBOXES"
        echo "============="

        found_any=false
        for worktree in .worktrees/*/; do
            if [ -d "$worktree" ]; then
                tentacle=$(basename "$worktree")
                mailbox="${worktree}MAILBOX.json"
                if [ -f "$mailbox" ]; then
                    found_any=true
                    print_messages "$mailbox" "$FILTER_FROM" "$tentacle"
                fi
            fi
        done

        if [ "$found_any" = false ]; then
            echo "(No mailboxes found)"
        fi
    fi
fi
