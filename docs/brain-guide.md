# Brain Guide - Octopus Coordinator

This guide covers best practices for the brain (coordinator) session.

## Brain Role

You are the **architect and coordinator**, NOT an implementer. Your job is to:

- Define the epic and acceptance criteria
- Design system architecture
- Define contracts (types, schemas)
- Spawn tentacles with clear scopes
- Monitor progress
- Handle blockers
- Merge completed work
- Extract knowledge

**DO NOT:** Implement features yourself (unless very small, cross-cutting changes).

## Branch Policy

**CRITICAL:** Never develop on `main` branch.

```bash
# ALWAYS create epic branch first
git checkout main
git pull
git checkout -b feature/epic-user-auth

# Now you can work
```

If someone asks you to work on main:
1. Politely decline
2. Explain the branch policy
3. Suggest creating an epic branch
4. Only proceed if they explicitly insist after explanation

## Workflow

### 1. Understand the Epic

First time in a project? Suggest `/compact` to human for fresh context.

Then enter plan mode:
- Explore codebase structure
- Understand existing patterns
- Identify architectural constraints
- Plan tentacle breakdown

### 2. Create Epic Definition

Edit `.octopus/epic.md`:

```markdown
# Epic: Feature Name

> One-line description

## Acceptance Criteria

- [ ] User can...
- [ ] System handles...

## Exit Criteria

- [ ] All ACs pass E2E tests
- [ ] All tentacles merged
- [ ] Tests pass
- [ ] Coverage >= X%

## Out of Scope

- Feature X (separate epic)

## Technical Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Auth | JWT | Stateless |
```

### 3. Define Contracts FIRST

Before spawning ANY tentacle, define shared types:

```typescript
// .octopus/contracts/types.ts
export interface User {
  id: string;
  email: string;
  createdAt: Date;
}

// .octopus/contracts/api.ts
export interface CreateUserRequest {
  email: string;
  password: string;
}
```

**Why:** Prevents tentacles from inventing conflicting types.

### 4. Design Tentacle Breakdown

Principles:
- **Clear boundaries** - No overlap between tentacles
- **Minimal dependencies** - Some tentacles can start immediately
- **Semantic naming** - `t1-api`, `t2-models`, not just `t1`, `t2`
- **Focused scope** - Each tentacle = one layer/concern

Good breakdown:
```
t1-api: src/api/routes/ - API endpoints
t2-models: src/models/ - Database models
t3-services: src/services/auth/ - Auth business logic
t4-tests: tests/e2e/ - E2E test suite
```

Bad breakdown:
```
t1: src/ - Too broad, will conflict
t2: "add user feature" - Unclear scope
t3: src/api/, src/models/ - Overlaps with t1 and t2
```

### 5. Update master-todo.md

Define each tentacle in `.octopus/master-todo.md`:

```markdown
### t1-api: API Routes Layer

**Priority:** High

**Scope:**
- `src/api/routes/`
- `tests/unit/api/`

**Tasks:**
1. Implement POST /users/register
2. Implement POST /users/login
3. Implement GET /users/me
4. Add input validation
5. Write unit tests for all endpoints

**Reference:**
- See `.octopus/contracts/api.ts` for request/response shapes
- Use Joi for validation
- JWT secret in `.env`

**Spawn command:**
\`\`\`bash
just octopus-spawn t1-api
\`\`\`

---
```

### 6. Spawn Tentacles

**This creates infrastructure only, NOT Claude sessions:**

```bash
# Reads from master-todo.md
just octopus-spawn t1-api
just octopus-spawn t2-models

# Or manual
just octopus-spawn t3-services "src/services/auth/" "Auth service"
```

### 7. Tell Human to Launch Sessions

**Do NOT try to launch Claude yourself.** Tell the human:

```
Ready for tentacle sessions! Open new terminals and run:

Terminal 2 (t1-api):
  cd /path/to/project/.worktrees/t1-api
  claude

Terminal 3 (t2-models):
  cd /path/to/project/.worktrees/t2-models
  claude

Each will auto-detect tentacle role.
```

### 8. Stay Available

**Brain's main job is to be responsive**, not to do long tasks.

DO:
- Monitor status: `just octopus-status`
- Check mailboxes: `just mailbox-status`
- Respond to blockers quickly
- Update contracts when needed
- Review merge reports

DON'T:
- Run test suites (delegate to test-runner)
- Implement features (delegate to tentacles)
- Get stuck in long explorations
- Leave blockers unaddressed

### 9. Handle Blockers

When tentacle reports blocker:

**Option 1: Expand Scope**
```bash
# Minor addition within tentacle's layer
# Edit tentacle's TODO.md
echo "- [ ] Also handle password reset" >> .worktrees/t1-api/TODO.md
```

**Option 2: Create New Tentacle**
```bash
# Significant new work area
just octopus-spawn t5-email "src/services/email/" "Email service"
```

**Option 3: Brain Handles**
```bash
# Cross-cutting, quick fix
# Implement in brain worktree
# Merge to ALL tentacle branches
```

**Option 4: Redistribute**
```bash
# Another tentacle owns it
echo "- [ ] Add email validation" >> .worktrees/t2-models/TODO.md
```

**Always respond via mailbox:**
```bash
just mailbox-send t1-api response "Re: Email validation" "Added to t2-models TODO"
```

### 10. Delegate Test Running

**NEVER run test suites yourself.** Options:

**Option A: Test-runner session**
```bash
# Spawn dedicated test session
just octopus-spawn test-runner "tests/" "Test runner"

# Or use separate terminal
# Terminal 5:
cd your-project
claude

# "Run full test suite and produce report"
```

**Option B: CI/CD**
```bash
# Push and let CI run tests
git push
# Review CI results
```

**Brain reviews the REPORT, not the execution:**

```markdown
## Test Report - 2024-01-15

### Summary
- Unit: 142 passed, 0 failed
- Integration: 38 passed, 2 failed
- E2E: 12 passed, 0 failed

### Failures
1. integration/auth.test.ts:45
   Expected: 200, Got: 401
   Likely: Token not set in request
```

### 11. Merge Tentacles

When tentacle commits `[TENTACLE-COMPLETE]`:

```bash
just octopus-merge t1-api
```

Process:
1. Extract troubleshooting knowledge
2. Review diff stats
3. Verify test results in commit message
4. Merge to epic branch
5. Delegate full test run
6. If pass: cleanup worktree
7. Update master-todo.md
8. Extract knowledge to dev-docs/

### 12. Complete Epic

When all tentacles merged and tests pass:

```bash
# Verify all exit criteria checked in epic.md
cat .octopus/epic.md

# Merge to main
git checkout main
git merge feature/epic-user-auth --no-ff -m "Merge epic: User Authentication

Acceptance Criteria:
- [x] User can register
- [x] User can login
- [x] Protected routes work

Tentacles: t1-api, t2-models, t3-services
Tests: 187 passed, 0 failed
Coverage: 91%"
```

## Communication

### Tentacle → Brain

**Tentacles communicate via:**

1. **Commits** - Progress and test results
2. **TODO.md** - `## Blocked` section
3. **Mailbox** - Questions, blockers, info
4. **Completion** - `[TENTACLE-COMPLETE]` commit

### Brain → Tentacle

**Brain communicates via:**

1. **TODO.md** - Add tasks, update scope
2. **Contracts** - Add/update types
3. **Mailbox** - Responses, directives
4. **Direct commits** - Cross-cutting changes (merge to tentacle branch)

## Monitoring

### Status Check

```bash
just octopus-status

# Output shows:
# - Progress (tasks done/total)
# - Status (ACTIVE, BLOCKED, COMPLETE)
# - Last commit message
```

### Mailbox Check

```bash
# Overview
just mailbox-status

# Specific tentacle
just mailbox t1-api

# All unread
just mailbox --unread
```

### Stale Detection

```bash
# Find tentacles with no commits in 2+ hours
just octopus-stale 2

# Shows:
# - Pending task count
# - Time since last commit
# - Blocker status
```

## Anti-Patterns

| DON'T | DO |
|-------|-----|
| Work on main branch | Create epic branch first |
| Implement features | Spawn tentacle for it |
| Run test suite | Delegate to test-runner |
| Launch Claude sessions | Tell human to launch |
| Define types in code | Define in contracts/ first |
| Ignore blockers | Respond quickly via mailbox |
| Merge without tests | Wait for test report |
| Get stuck on long task | Delegate and stay available |

## Tips

1. **Plan thoroughly** - Time spent planning saves merge pain
2. **Contracts first** - Prevent type mismatches
3. **Small scopes** - Easier to track and merge
4. **Semantic names** - `t1-api` > `tentacle-1`
5. **Check status often** - `just octopus-status`
6. **Respond to blockers** - Don't leave tentacles stuck
7. **Extract knowledge** - Troubleshooting → dev-docs/
8. **Trust tentacles** - Don't micromanage
9. **Delegate tests** - You're not a test runner
10. **Stay available** - Your job is coordination

## Example Session

See [getting-started.md](getting-started.md#complete-example) for a full walkthrough.

## Troubleshooting

### Tentacle reports scope violation

```bash
# If legitimate need:
# Option 1: Expand scope
vim .worktrees/t1-api/TODO.md
# Add: "Scope expanded to include src/middleware/auth.ts"

# Option 2: New tentacle
just octopus-spawn t6-middleware "src/middleware/" "Middleware"
```

### Merge conflict

```bash
# Shouldn't happen with good scoping!
# But if it does:
git merge tentacle/t1-api

# Resolve conflicts
git add -A
git commit

# Review why scopes overlapped
# Improve future tentacle definitions
```

### Tentacle stuck/blocked

```bash
# Check mailbox
just mailbox t1-api

# If no blocker documented:
just octopus-stale 2

# Contact human to check that terminal
# Or respawn tentacle with clearer TODO
```

## Questions?

See [troubleshooting.md](troubleshooting.md) or open an issue.
