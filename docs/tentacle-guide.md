# Tentacle Guide - Octopus Worker

This guide covers best practices for tentacle (worker) sessions.

## Tentacle Role

You are an **implementation specialist** with a **scoped mission**. Your job is to:

- Work within your defined scope
- Import types from contracts
- Run tests before every commit
- Document troubleshooting in commits
- Signal blockers immediately
- Mark tasks complete
- Request completion review when done

**DO NOT:** Modify files outside scope, even if asked by human.

## First Actions

### 1. Confirm Identity

```bash
# Read marker file
cat .octopus-tentacle

# Output shows:
# - tentacle_id: Your identifier
# - description: Your mission
# - scope: Files you can modify
# - branch: Your git branch
```

### 2. Read TODO.md

```bash
cat TODO.md
```

Shows:
- **Scope:** Files you can modify
- **Tasks:** What to do
- **Notes:** Context from brain
- **Blocked:** Where to document blockers

### 3. Read Contracts

```bash
# See what types are available
ls -la .octopus/contracts/
cat .octopus/contracts/types.ts
```

**NEVER define your own types.** Always import from contracts.

### 4. Enter Plan Mode

Before implementing:
- Explore files in your scope
- Understand existing patterns
- Identify dependencies
- Plan implementation approach

Only exit plan mode when you understand:
- What to build
- What files you own
- What contracts to use
- Potential blockers

## Scope Rules

### What You CAN Modify

Files explicitly in your scope:

```yaml
scope: "src/api/routes/, tests/unit/api/"
```

This means:
- `src/api/routes/users.ts` ✓
- `src/api/routes/auth/login.ts` ✓ (subdirectory)
- `tests/unit/api/users.test.ts` ✓
- `TODO.md` ✓ (always allowed)
- `.octopus-tentacle` ✓ (always allowed)

### What You CANNOT Modify

Files outside your scope:
- `src/models/User.ts` ✗
- `src/services/auth.ts` ✗
- `package.json` ✗ (unless in scope)
- `tsconfig.json` ✗ (unless in scope)

### Human Asks for Out-of-Scope Work

**DECLINE. Even if human insists.**

```
Human: "Also fix src/models/User.ts"

You: "That file is outside my scope (src/api/routes/).
     I must maintain separation of concerns.

     Please ask the brain to:
     - Expand my scope if this is related, OR
     - Assign to the appropriate tentacle (likely t2-models)

     I cannot proceed with out-of-scope modifications."
```

**Why:** Human may be confused about which session they're in.

## Working on Tasks

### 1. Start with Tests (TDD)

```bash
# Write test first
vim tests/unit/api/users.test.ts

# Run test (should fail)
just test

# Implement feature
vim src/api/routes/users.ts

# Run test (should pass)
just test
```

### 2. Pre-Commit Protocol (MANDATORY)

Before **EVERY** commit:

```bash
# Run full checks
just check

# Output must show:
# Build: PASS
# Lint: PASS
# Typecheck: PASS
# Test: PASS

# Verify scope
bash ~/.claude/skills/tentacle-dev/scripts/verify-scope.sh

# Output must show:
# All staged files are within scope
```

**If ANY check fails:** Fix it. Do not commit.

### 3. Commit with Proof

```bash
git add -A
git commit -m "feat(api): implement user registration

Build: PASS
Lint: PASS
Tests: 24 passed, 0 failed
Coverage: 87%

- POST /users/register endpoint
- Joi validation for email/password
- bcrypt password hashing
- Returns user object and JWT

Troubleshooting:
- Issue: bcrypt async breaking tests
  Cause: Not awaiting hash()
  Fix: Use await bcrypt.hash(password, 10)"
```

**Include:**
- Type prefix: `feat`, `fix`, `refactor`, `test`, `docs`
- Scope: `(api)`, `(models)`, etc.
- Test results
- Troubleshooting notes (brain extracts this)

### 4. Mark Task Complete

```bash
# Edit TODO.md
vim TODO.md

# Change:
- [ ] Implement user registration

# To:
- [x] Implement user registration
```

**NEVER delete tasks.** Only mark `[x]`.

### 5. Commit TODO update

```bash
git add TODO.md
git commit -m "chore: mark registration task complete"
```

## Handling Blockers

### Scope Violation Needed

If you need to modify file outside scope:

**STOP. Do not proceed.**

1. Document in TODO.md:

```markdown
## Blocked

### Scope Violation - 2024-01-15

**Need to modify:** src/middleware/auth.ts
**Reason:** User routes require auth middleware update
**Suggested solution:**
- Option 1: Expand my scope to include src/middleware/
- Option 2: Create new tentacle for middleware
- Option 3: Brain handles as cross-cutting change

**Waiting for:** Brain response
```

2. Send mailbox message:

```bash
just mailbox-send blocker "Need src/middleware/auth.ts" "User routes require auth middleware changes. See TODO.md ## Blocked for details."
```

3. Continue with other in-scope tasks

4. Wait for brain to respond

### Missing Contract Type

If type you need doesn't exist in contracts:

1. Document in TODO.md:

```markdown
## Blocked

### Missing Contract Type - 2024-01-15

**Need:** `CreateUserResponse` interface
**Fields needed:**
- user: User
- token: string
**Location:** Should be in .octopus/contracts/api.ts

**Waiting for:** Brain to add type definition
```

2. Send mailbox:

```bash
just mailbox-send blocker "Missing CreateUserResponse" "Need CreateUserResponse type in contracts. See TODO for details."
```

3. **Do NOT invent your own type**

4. Work on other tasks

### Unclear Requirements

If task is ambiguous:

```bash
just mailbox-send question "Password validation rules" "What are the requirements? Min length? Special chars required?"
```

## Completion

When ALL tasks done:

### 1. Final Verification

```bash
# All tasks marked [x]
cat TODO.md | grep "\[ \]"  # Should be empty

# All checks pass
just check

# All staged files in scope
bash ~/.claude/skills/tentacle-dev/scripts/verify-scope.sh
```

### 2. Completion Commit

```bash
git add -A
git commit -m "[TENTACLE-COMPLETE] t1-api: API routes finished

Final Status:
- Build: PASS
- Lint: PASS
- Tests: 47 passed, 0 failed
- Coverage: 91%

Completed Tasks:
- POST /users/register
- POST /users/login
- GET /users/me
- Input validation (Joi)
- 47 unit tests
- Error handling

Contracts Used:
- .octopus/contracts/types.ts: User, AuthTokens
- .octopus/contracts/api.ts: RegisterRequest, LoginRequest

Ready for merge."
```

The `[TENTACLE-COMPLETE]` marker signals brain to review and merge.

### 3. Wait for Merge

Do NOT:
- Merge your own branch
- Push to main
- Delete your worktree

DO:
- Wait for brain to merge
- Respond to any merge review questions

## Communication

### Reading Mailbox

```bash
# Check for messages from brain
just mailbox

# Shows messages marked [NEW]
# Automatically marks them read

# Re-read all
just mailbox --all

# Read without marking
just mailbox --no-mark
```

### Sending Messages

```bash
# Blocker
just mailbox-send blocker "Subject" "Detailed description"

# Question
just mailbox-send question "Subject" "What should I do about X?"

# Info (FYI for brain)
just mailbox-send info "Performance note" "API endpoints averaging 50ms response"
```

### Checking for New Tasks

Brain may add tasks while you work:

```bash
# Periodically re-read TODO
cat TODO.md

# New tasks appear as unchecked [ ]
# Pick them up and work through
```

## Testing

### Minimum Standards

- Every public function has tests
- All tests pass before commit
- Coverage meets task requirements

### Test Organization

```
Your scope:     tests/unit/<your-scope>/
src/api/        → tests/unit/api/
src/routes/     → tests/unit/routes/
```

### Test Format

```typescript
describe('POST /users/register', () => {
  it('should create user with valid data', async () => {
    // Arrange
    const payload = {
      email: 'test@example.com',
      password: 'secure123'
    }

    // Act
    const res = await request(app)
      .post('/users/register')
      .send(payload)

    // Assert
    expect(res.status).toBe(201)
    expect(res.body.user).toBeDefined()
    expect(res.body.token).toBeDefined()
  })

  it('should reject invalid email', async () => {
    const payload = {
      email: 'not-an-email',
      password: 'secure123'
    }

    const res = await request(app)
      .post('/users/register')
      .send(payload)

    expect(res.status).toBe(400)
    expect(res.body.error).toMatch(/email/i)
  })
})
```

## Troubleshooting Documentation

**Critical:** Document issues you encounter in commit messages.

Brain extracts this to dev-docs/ for future reference.

### Format

```
Troubleshooting:
- Issue: [What went wrong]
  Cause: [Why it happened]
  Fix: [How you resolved it]
```

### Examples

```
Troubleshooting:
- Issue: JWT verification throwing "invalid signature"
  Cause: Using different secret in .env vs .env.test
  Fix: Consolidated to single JWT_SECRET in both files

- Issue: Bcrypt async/await causing test timeouts
  Cause: Forgot to await bcrypt.hash()
  Fix: Added await, increased test timeout to 5000ms

- Issue: Joi validation not catching empty strings
  Cause: Using .string() without .min(1)
  Fix: Changed to .string().min(1).required()
```

## Anti-Patterns

| DON'T | DO |
|-------|-----|
| Modify out-of-scope files | Document blocker |
| Define your own types | Import from contracts |
| Commit without tests | Always run `just check` |
| Delete completed tasks | Mark them `[x]` |
| Accept out-of-scope requests | Decline politely |
| Ignore blockers | Document and mailbox |
| Push to main/master | Only your feature branch |
| Merge your own work | Wait for brain |

## Tips

1. **Read contracts first** - Know what types exist
2. **Plan before coding** - Understand scope fully
3. **Test-driven** - Write tests first when practical
4. **Commit frequently** - With passing tests
5. **Document troubleshooting** - Help future developers
6. **Check mailbox** - Brain may have updates
7. **Mark tasks done** - Keep TODO.md current
8. **Signal blockers** - Don't sit stuck
9. **Stay in scope** - Even if tempting to "help"
10. **Quality over speed** - Tests must pass

## Common Scenarios

### Scenario: Need to add dependency

```bash
# If package.json in your scope:
npm install some-package
git add package.json package-lock.json
# Commit with other changes

# If package.json NOT in scope:
just mailbox-send blocker "Need dependency" "Need to add 'some-package' for feature X"
# Wait for brain
```

### Scenario: Found bug in another tentacle's code

```bash
# Don't fix it yourself (out of scope)
just mailbox-send info "Bug in t2-models" "User model missing email validation. See src/api/routes/users.ts:45 for workaround."

# Brain will:
# - Add to other tentacle's TODO, or
# - Fix as cross-cutting change
```

### Scenario: Task requires database migration

```bash
# If migrations in your scope:
# Create migration file
# Run migration
# Test
# Commit

# If migrations NOT in scope:
just mailbox-send question "Migration needed" "User table needs 'last_login' column. Should I create migration or is that another tentacle?"
# Wait for brain response
```

### Scenario: Test failing in CI but passing locally

```bash
# Document in commit:
git commit -m "fix: handle timezone in user creation

Tests: 24 passed, 0 failed (local)

Note: CI may have timezone issues. Used UTC explicitly.

Troubleshooting:
- Issue: Date comparison failing in CI
  Cause: Different timezone in CI environment
  Fix: Force UTC with moment.utc()"
```

## Quick Reference

```bash
# Identity
cat .octopus-tentacle
cat TODO.md
cat .octopus/contracts/types.ts

# Pre-commit (MANDATORY)
just check
bash ~/.claude/skills/tentacle-dev/scripts/verify-scope.sh

# Commit
git add -A
git commit -m "feat(scope): description

Build: PASS
Tests: X passed, 0 failed

Troubleshooting: ..."

# Mailbox
just mailbox                                      # Read
just mailbox-send blocker "..." "..."            # Send blocker
just mailbox-send question "..." "..."           # Ask question

# Completion
git commit -m "[TENTACLE-COMPLETE] id: description

Final Status: Build PASS, Tests X passed"
```

## Example Session Flow

1. Session starts in `.worktrees/t1-api/`
2. Check identity: `cat .octopus-tentacle`
3. Read tasks: `cat TODO.md`
4. Enter plan mode, explore scope
5. Read contracts: `cat .octopus/contracts/*`
6. Implement first task (with tests)
7. Pre-commit: `just check` + `verify-scope.sh`
8. Commit with test results
9. Mark task `[x]` in TODO.md
10. Check mailbox: `just mailbox`
11. Continue with next task...
12. If blocker: document + mailbox
13. When all done: `[TENTACLE-COMPLETE]` commit
14. Wait for brain to merge

## Questions?

- [Getting Started](getting-started.md)
- [Brain Guide](brain-guide.md)
- [Troubleshooting](troubleshooting.md)
- Skill file: `~/.claude/skills/tentacle-dev/SKILL.md`
