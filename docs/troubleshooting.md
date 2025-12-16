# Troubleshooting Guide

Common issues and solutions for Agent Octopus.

## Installation Issues

### Skills not found

**Symptom:** Claude doesn't recognize octopus-dev or tentacle-dev skills.

**Solution:**
```bash
# Verify installation
just verify

# If missing, reinstall
just install

# Check paths
ls -la ~/.claude/skills/octopus-dev/
ls -la ~/.claude/skills/tentacle-dev/
```

### Scripts not executable

**Symptom:** Permission denied errors when running scripts.

**Solution:**
```bash
chmod +x ~/.claude/skills/octopus-dev/scripts/*.sh
chmod +x ~/.claude/skills/tentacle-dev/scripts/*.sh
```

### jq not found

**Symptom:** Mailbox commands fail with "jq: command not found"

**Solution:**
```bash
# macOS
brew install jq

# Ubuntu/Debian
sudo apt install jq

# Fedora
sudo dnf install jq
```

## Brain Session Issues

### "Won't work on main branch"

**Symptom:** Brain refuses to continue on main branch.

**Explanation:** This is by design. Main branch is protected.

**Solution:**
```bash
# Create epic branch
git checkout -b feature/epic-name main

# Now continue
```

### Tentacle won't spawn

**Symptom:** `just octopus-spawn` fails.

**Checks:**
```bash
# 1. Are you in a git repo?
git status

# 2. Do you have uncommitted changes on epic branch?
git status

# 3. Check master-todo.md format
cat .octopus/master-todo.md

# 4. Try manual spawn
just octopus-spawn test-id "src/test/" "Test tentacle"
```

### .worktrees/ conflicts with .gitignore

**Symptom:** Git tries to track .worktrees/

**Solution:**
```bash
# Should be automatically added, but verify
grep -q "^\.worktrees/" .gitignore || echo ".worktrees/" >> .gitignore
```

## Tentacle Session Issues

### Tentacle doesn't auto-detect role

**Symptom:** Claude doesn't activate tentacle-dev skill automatically.

**Check:**
```bash
# 1. Verify marker exists
cat .octopus-tentacle

# 2. Verify TODO.md exists
cat TODO.md

# 3. Manually activate skill
claude tentacle-dev
```

### Scope verification fails

**Symptom:** Pre-commit check reports scope violation.

**Solution:**
```bash
# Check what's staged
git diff --cached --name-only

# Check your scope
cat .octopus-tentacle | grep scope

# Unstage out-of-scope files
git reset HEAD path/to/out-of-scope/file.ts

# Document blocker if you need that file
vim TODO.md
# Add to ## Blocked section
```

### Pre-commit checks fail

**Symptom:** `just check` fails before commit.

**Solution:**
```bash
# Run individual checks to see what failed
just build
just lint
just typecheck
just test

# Fix the issues
# DO NOT commit without passing checks

# If checks are misconfigured:
# Edit Justfile or create .justfile in project root
```

### Can't find contracts

**Symptom:** Import errors for contract types.

**Solution:**
```bash
# Check contracts exist
ls -la .octopus/contracts/

# Use relative import from worktree
import { User } from '../.octopus/contracts/types'

# NOT from absolute path
# NOT defining your own types
```

## Communication Issues

### Mailbox not working

**Symptom:** Mailbox commands fail or show empty.

**Check:**
```bash
# 1. jq installed?
which jq

# 2. MAILBOX.json exists?
ls -la MAILBOX.json  # (in tentacle worktree)

# 3. Valid JSON?
jq . MAILBOX.json

# 4. Re-initialize if corrupt
cat > MAILBOX.json << 'EOF'
{
  "tentacle_id": "t1-api",
  "messages": []
}
EOF
```

### Messages not showing as read

**Symptom:** Messages stay marked unread after reading.

**Solution:**
```bash
# Default behavior marks messages read
just mailbox

# To read without marking
just mailbox --no-mark

# To re-read all
just mailbox --all
```

## Merge Issues

### Merge conflicts

**Symptom:** Conflicts when merging tentacle.

**This shouldn't happen with proper scoping!**

**Solution:**
```bash
# Review scopes
cat .worktrees/t1-api/.octopus-tentacle | grep scope
cat .worktrees/t2-models/.octopus-tentacle | grep scope

# If overlap found, that's the problem
# Resolve conflict manually
git merge tentacle/t1-api
# Fix conflicts
git add -A
git commit

# Improve future tentacle definitions
```

### Can't merge - tests failed

**Symptom:** Merge script reports test failures in commit.

**Solution:**
```bash
# Go to tentacle worktree
cd .worktrees/t1-api

# Run tests
just check

# Fix failures
# Commit with passing tests

# Then merge
```

### Tentacle not marked complete

**Symptom:** `just octopus-merge` warns tentacle not complete.

**Check:**
```bash
# Is completion commit present?
cd .worktrees/t1-api
git log -1 --oneline | grep "TENTACLE-COMPLETE"

# If not, tentacle isn't done yet
# Check TODO.md for remaining tasks
cat TODO.md | grep "\[ \]"

# Or force merge if intentional
# merge-tentacle.sh will prompt
```

## Workflow Issues

### Tentacle seems stuck

**Symptom:** No commits in hours, tasks still pending.

**Check:**
```bash
# Brain runs stale check
just octopus-stale 2

# Shows stuck tentacles
# Options:
# 1. Human checks that terminal - is Claude waiting for input?
# 2. Check for undocumented blockers in TODO.md
# 3. Add clarifications to Notes section
# 4. Respawn tentacle if session died
```

### Lost track of tentacles

**Symptom:** Forgot which tentacles exist or their status.

**Solution:**
```bash
# Brain checks status
just octopus-status

# Lists all worktrees
git worktree list

# Check .worktrees/ directory
ls -la .worktrees/

# Read master-todo.md
cat .octopus/master-todo.md
```

### Tests pass locally but fail in CI

**Symptom:** Tentacle reports passing tests, but CI fails after merge.

**Causes:**
1. Different environment variables
2. Missing dependencies in CI
3. Timing issues
4. Platform differences

**Solution:**
```bash
# Match CI environment locally
# Run tests in Docker container matching CI

# Or delegate to CI before merging
git push tentacle-branch-name
# Wait for CI
# Then merge
```

## Git Worktree Issues

### Can't remove worktree

**Symptom:** `git worktree remove` fails.

**Solution:**
```bash
# Force remove
git worktree remove -f .worktrees/t1-api

# If still fails, manual cleanup
rm -rf .worktrees/t1-api
git worktree prune
```

### Worktree out of sync

**Symptom:** Worktree shows unexpected changes.

**Solution:**
```bash
# In worktree
cd .worktrees/t1-api

# Check status
git status

# Reset if needed (loses uncommitted work!)
git reset --hard HEAD

# Or stash
git stash
```

## Performance Issues

### Too many tentacles

**Symptom:** Hard to track, mailbox overwhelming, merges complex.

**Solution:** Fewer, larger tentacles > many tiny ones.

**Good:**
```
t1-api: All API routes
t2-models: All models
t3-services: All business logic
```

**Bad:**
```
t1: User registration API
t2: User login API
t3: User routes
t4: User validation
...
```

### Slow pre-commit checks

**Symptom:** `just check` takes too long.

**Solutions:**
```bash
# 1. Skip tests for WIP commits (not recommended)
just build lint typecheck  # Manual, skip tests

# 2. Run only affected tests
just test -- path/to/affected/

# 3. Improve test performance
# - Use test.only for debugging
# - Run in parallel
# - Cache dependencies
```

## Common Mistakes

### Mistake: Tentacle modifies out-of-scope files

**Problem:** Scope violation errors, conflicts.

**Fix:**
- Tentacle documents blocker
- Brain expands scope or creates new tentacle
- Never bypass scope checks

### Mistake: Brain implements features

**Problem:** Brain gets stuck, can't monitor other tentacles.

**Fix:**
- Delegate to tentacle
- Brain stays available for coordination

### Mistake: Committing without tests

**Problem:** Bugs slip through, merge failures.

**Fix:**
- Always run `just check` before commit
- Never commit with failing tests
- Include test results in commit message

### Mistake: Tentacles define their own types

**Problem:** Type conflicts, merge failures.

**Fix:**
- All types in `.octopus/contracts/`
- Tentacles import, never define
- Brain updates contracts when needed

### Mistake: Developing on main branch

**Problem:** Violates branch policy, risks production code.

**Fix:**
- ALWAYS create epic branch first
- Work on `feature/epic-name`
- Merge to main only when complete

## Getting Help

### Check Documentation

1. [Getting Started](getting-started.md)
2. [Brain Guide](brain-guide.md)
3. [Tentacle Guide](tentacle-guide.md)
4. Skill files: `~/.claude/skills/octopus-dev/SKILL.md`

### Debug Mode

```bash
# Run scripts with debug output
bash -x ~/.claude/skills/octopus-dev/scripts/status.sh

# Check what commands are actually running
set -x
just octopus-status
set +x
```

### Report Issues

If you found a bug:

1. Check if it's a known issue
2. Gather information:
   - OS and versions
   - Exact commands run
   - Error output
   - Relevant file contents
3. Open GitHub issue with details

### Questions?

- GitHub Discussions for questions
- GitHub Issues for bugs
- Documentation in `/docs`

## Still Stuck?

Try the [demo project](../README.md#demo):

```bash
just demo
cd /tmp/octopus-demo-*
claude octopus-dev
```

This creates a clean environment to test without affecting your project.
