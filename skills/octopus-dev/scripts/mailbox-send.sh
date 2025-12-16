#!/bin/bash
# mailbox-send.sh - Send a message to the mailbox
# Usage: ./mailbox-send.sh <type> <subject> [content]
#
# Types: blocker, question, info, response, directive
#
# If content is not provided, reads from stdin or opens editor
# If in tentacle: sends to own mailbox (for brain to read)
# If in brain: requires tentacle-id as first arg

set -e

# Detect if we're a tentacle or brain
if [ -f ".octopus-tentacle" ]; then
    ROLE="tentacle"
    TENTACLE_ID=$(grep "^tentacle_id:" .octopus-tentacle | cut -d' ' -f2)
    MAILBOX="MAILBOX.json"
else
    ROLE="brain"
fi

# Parse arguments based on role
if [ "$ROLE" = "brain" ]; then
    TENTACLE_TARGET="$1"
    MSG_TYPE="$2"
    SUBJECT="$3"
    CONTENT="$4"

    if [ -z "$TENTACLE_TARGET" ] || [ -z "$MSG_TYPE" ] || [ -z "$SUBJECT" ]; then
        echo "Usage (brain): $0 <tentacle-id> <type> <subject> [content]"
        echo ""
        echo "Types: response, directive, info"
        echo ""
        echo "Examples:"
        echo "  $0 t1-api response 'Re: Schema issue' 'Added to contracts'"
        echo "  $0 t2-models directive 'Priority change' 'Focus on User model first'"
        exit 1
    fi

    # Find the mailbox
    MAILBOX=".worktrees/${TENTACLE_TARGET}/MAILBOX.json"
    if [ ! -f "$MAILBOX" ]; then
        echo "ERROR: Mailbox not found: $MAILBOX"
        echo "Available tentacles:"
        ls -d .worktrees/*/ 2>/dev/null | xargs -I{} basename {} || echo "  (none)"
        exit 1
    fi

    FROM="brain"
else
    MSG_TYPE="$1"
    SUBJECT="$2"
    CONTENT="$3"

    if [ -z "$MSG_TYPE" ] || [ -z "$SUBJECT" ]; then
        echo "Usage (tentacle): $0 <type> <subject> [content]"
        echo ""
        echo "Types: blocker, question, info"
        echo ""
        echo "Examples:"
        echo "  $0 blocker 'Need UserSchema' 'Cannot proceed without type definition'"
        echo "  $0 question 'Auth approach' 'JWT or session cookies?'"
        exit 1
    fi

    FROM="tentacle"
fi

# Get content from stdin if not provided
if [ -z "$CONTENT" ]; then
    if [ -t 0 ]; then
        # Interactive - use temp file
        TMPFILE=$(mktemp)
        echo "# Enter message content (save and close to send)"
        echo "# Subject: $SUBJECT"
        echo "# Type: $MSG_TYPE"
        echo "" > "$TMPFILE"
        ${EDITOR:-vi} "$TMPFILE"
        CONTENT=$(cat "$TMPFILE")
        rm "$TMPFILE"
    else
        # Read from stdin
        CONTENT=$(cat)
    fi
fi

if [ -z "$CONTENT" ]; then
    echo "ERROR: No content provided"
    exit 1
fi

# Generate timestamp and ID
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Initialize mailbox if needed
if [ ! -f "$MAILBOX" ]; then
    if [ "$ROLE" = "tentacle" ]; then
        echo "{\"tentacle_id\": \"$TENTACLE_ID\", \"messages\": []}" > "$MAILBOX"
    else
        echo "{\"tentacle_id\": \"$TENTACLE_TARGET\", \"messages\": []}" > "$MAILBOX"
    fi
fi

# Get next ID
LAST_ID=$(jq '.messages | map(.id) | max // 0' "$MAILBOX")
NEXT_ID=$((LAST_ID + 1))

# Add message
jq --arg from "$FROM" \
   --arg type "$MSG_TYPE" \
   --arg subject "$SUBJECT" \
   --arg content "$CONTENT" \
   --arg ts "$TIMESTAMP" \
   --argjson id "$NEXT_ID" \
   '.messages += [{
     "id": $id,
     "timestamp": $ts,
     "from": $from,
     "type": $type,
     "subject": $subject,
     "content": $content,
     "read": false
   }]' "$MAILBOX" > "${MAILBOX}.tmp" && mv "${MAILBOX}.tmp" "$MAILBOX"

echo "Message sent (#$NEXT_ID)"
echo "  Type: $MSG_TYPE"
echo "  Subject: $SUBJECT"
echo "  To: $([ "$ROLE" = "brain" ] && echo "$TENTACLE_TARGET" || echo "brain")"
