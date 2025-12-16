# Getting Started with Agent Octopus

This guide will walk you through your first octopus development session.

## Prerequisites

1. **Install Claude Code**
   ```bash
   # Follow instructions at https://github.com/anthropics/claude-code
   ```

2. **Install just** (recommended)
   ```bash
   # macOS
   brew install just

   # Linux
   curl --proto '=https' --tlsv1.2 -sSf https://just.systems/install.sh | bash

   # Or use cargo
   cargo install just
   ```

3. **Install jq** (for mailbox system)
   ```bash
   # macOS
   brew install jq

   # Ubuntu/Debian
   sudo apt install jq

   # Fedora
   sudo dnf install jq
   ```

4. **Install Agent Octopus skills**
   ```bash
   cd ~/agent-octopus
   just install
   just verify
   ```

## Your First Epic

Let's build a simple user authentication feature using octopus methodology.

### Step 1: Initialize Your Project

```bash
cd your-project/

# Check if you have a clean git state
git status
```

### Step 2: Start Brain Session

```bash
# Start Claude Code with octopus-dev skill
claude octopus-dev

# Or if you prefer not to specify skill (it will auto-detect if needed)
claude
```

The brain will:
1. Ask about the project (if first time)
2. Suggest creating an epic branch (REQUIRED - never work on main)
3. Enter plan mode to understand your project

### Step 3: Brain Creates Epic Branch

**IMPORTANT:** Never develop on `main` branch.

```bash
# Brain creates epic branch
git checkout -b feature/epic-user-auth main
```

### Step 4: Brain Initializes Structure

Brain creates coordination files:

```bash
mkdir -p .octopus/contracts

# Copy templates
cp ~/.claude/skills/octopus-dev/templates/epic.md .octopus/epic.md
cp ~/.claude/skills/octopus-dev/templates/Justfile ./Justfile
cp ~/.claude/skills/octopus-dev/templates/master-todo.md .octopus/master-todo.md
```

### Step 5: Define Epic and Contracts

Brain edits `.octopus/epic.md`:

```markdown
# Epic: User Authentication

> Users can register, login, and access protected routes

## Acceptance Criteria

- [ ] User can register with email/password
- [ ] User can login and receive JWT token
- [ ] Protected routes verify JWT
- [ ] Passwords are hashed with bcrypt

## Exit Criteria

- [ ] All acceptance criteria pass E2E tests
- [ ] All tentacles merged
- [ ] Test coverage >= 80%
- [ ] No security vulnerabilities

## Technical Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Auth | JWT | Stateless, scalable |
| Hash | bcrypt | Industry standard |
| Storage | PostgreSQL | ACID compliance |
```

Brain defines contracts in `.octopus/contracts/types.ts`:

```typescript
export interface User {
  id: string;
  email: string;
  passwordHash: string;
  createdAt: Date;
}

export interface AuthTokens {
  accessToken: string;
  refreshToken: string;
}

export interface RegisterRequest {
  email: string;
  password: string;
}

export interface LoginRequest {
  email: string;
  password: string;
}
```

### Step 6: Spawn Tentacles

Brain spawns tentacle worktrees:

```bash
# Using master-todo.md definitions
just octopus-spawn t1-api
just octopus-spawn t2-models
just octopus-spawn t3-auth

# Or manually
just octopus-spawn t1-api "src/api/routes/" "API routes"
just octopus-spawn t2-models "src/models/" "Database models"
just octopus-spawn t3-auth "src/services/auth/" "Auth service"
```

This creates:
- `.worktrees/t1-api/` - API routes worktree
- `.worktrees/t2-models/` - Models worktree
- `.worktrees/t3-auth/` - Auth service worktree

Each with:
- `.octopus-tentacle` - Identity marker
- `TODO.md` - Task list
- `MAILBOX.json` - Communication channel

### Step 7: Human Launches Tentacles

**Brain tells you to open new terminals:**

```
Ready for tentacle sessions! Open new terminals and run:

Terminal 2 (t1-api):
  cd /path/to/project/.worktrees/t1-api
  claude

Terminal 3 (t2-models):
  cd /path/to/project/.worktrees/t2-models
  claude

Terminal 4 (t3-auth):
  cd /path/to/project/.worktrees/t3-auth
  claude
```

**You (human) execute these commands in separate terminal windows.**

Each tentacle auto-detects its role from `.octopus-tentacle` marker.

### Step 8: Tentacles Work

**Terminal 2 (t1-api):**
```bash
# Tentacle detects marker
cat .octopus-tentacle
# Output: tentacle_id: t1-api, scope: src/api/routes/

# Reads tasks
cat TODO.md

# Enters plan mode
# - Explores src/api/routes/
# - Reads .octopus/contracts/types.ts
# - Understands scope

# Implements features:
# 1. POST /register
# 2. POST /login
# 3. GET /me (protected)

# Before each commit:
just check
bash ~/.claude/skills/tentacle-dev/scripts/verify-scope.sh

# Commits with test results
git add -A
git commit -m "feat(api): implement auth routes

Build: PASS
Lint: PASS
Tests: 18 passed, 0 failed
Coverage: 85%

- POST /register validates email/password
- POST /login returns JWT
- GET /me requires valid token

Troubleshooting:
- Issue: JWT verification failing
  Cause: Wrong secret in env
  Fix: Use process.env.JWT_SECRET"

# Signals completion
git commit -m "[TENTACLE-COMPLETE] t1-api: Auth routes finished"
```

**Similar process in Terminal 3 (t2-models) and Terminal 4 (t3-auth)**

### Step 9: Brain Monitors

**Terminal 1 (Brain):**

```bash
# Check status
just octopus-status

# Output:
# TENTACLE     DESCRIPTION            PROGRESS   STATUS     LAST COMMIT
# --------     -----------            --------   ------     -----------
# t1-api       API routes            5/5        COMPLETE   abc1234 [TENTACLE-COMPLETE]
# t2-models    Database models       3/4        ACTIVE     def5678 feat: add User model
# t3-auth      Auth service          2/5        BLOCKED    ghi9012 chore: setup bcrypt

# Check mailbox for blockers
just mailbox-status

# Read t3-auth's blocker
just mailbox t3-auth
# Shows: "Need PASSWORD_MIN_LENGTH constant"

# Respond
just mailbox-send t3-auth response "Re: Password length" "Added to .octopus/contracts/constants.ts"
```

### Step 10: Merge Tentacles

When tentacles complete:

```bash
# Merge t1-api (complete)
just octopus-merge t1-api

# Script will:
# 1. Extract troubleshooting knowledge
# 2. Show diff stats
# 3. Verify tests passed
# 4. Prompt for merge
# 5. Merge to epic branch

# After successful test run (delegate to test-runner):
just octopus-cleanup t1-api

# Repeat for t2-models and t3-auth
```

### Step 11: Complete Epic

When all tentacles merged:

```bash
# Run full E2E tests (delegate to test-runner session)
# Review report

# If all pass, merge epic to main
git checkout main
git merge feature/epic-user-auth --no-ff -m "Merge epic: User Authentication

Acceptance Criteria:
- [x] User can register with email/password
- [x] User can login and receive JWT token
- [x] Protected routes verify JWT
- [x] Passwords hashed with bcrypt

Tentacles merged: t1-api, t2-models, t3-auth
Tests: 87 passed, 0 failed
Coverage: 91%"
```

## Complete Example

See the [example project](../examples/) for a full implementation.

## Common Commands

### Brain Commands
```bash
git checkout -b feature/epic-name main  # Create epic branch (REQUIRED)
just octopus-spawn <id> <scope> <desc>  # Spawn tentacle
just octopus-status                     # Check all tentacles
just octopus-stale 2                    # Find stuck tentacles
just mailbox-status                     # Unread messages
just octopus-merge <id>                 # Merge tentacle
```

### Tentacle Commands
```bash
cat .octopus-tentacle                   # Check identity
cat TODO.md                             # Read tasks
just check                              # Pre-commit checks
just mailbox                            # Read messages
just mailbox-send blocker "..." "..."   # Report blocker
```

## Tips

1. **Always create epic branch** - Never work on main directly
2. **Define contracts first** - Prevent type mismatches
3. **Small scopes** - Keep tentacles focused
4. **Commit frequently** - With test results in commit message
5. **Use mailbox** - Don't let blockers sit in TODO.md
6. **Delegate tests** - Brain doesn't run test suites
7. **Extract knowledge** - Troubleshooting notes → dev-docs/

## Troubleshooting

### Tentacle won't start
```bash
# Check marker file
cat .worktrees/t1-api/.octopus-tentacle

# Check if worktree exists
git worktree list
```

### Scope violation error
```bash
# In tentacle, check what's staged
git diff --cached --name-only

# Unstage out-of-scope files
git reset HEAD src/out-of-scope/file.ts

# Document blocker in TODO.md
```

### Tests fail in tentacle
```bash
# Fix the code - DO NOT commit without passing tests
just check

# If need to modify out-of-scope code:
# Document in TODO.md ## Blocked section
# Wait for brain to expand scope or create new tentacle
```

### Merge conflicts
This shouldn't happen with proper scoping! But if it does:
```bash
# Brain resolves conflicts
git merge tentacle/t1-api
# Fix conflicts
git add -A
git commit
```

## Next Steps

- Read the [Brain Guide](brain-guide.md) for coordinator best practices
- Read the [Tentacle Guide](tentacle-guide.md) for worker best practices
- See [Troubleshooting](troubleshooting.md) for common issues

## Questions?

Open an issue on GitHub or check existing discussions.
