# Agent Octopus

A parallel development methodology for Claude Code that enables coordinated multi-session workflows. Work on different parts of your codebase simultaneously with multiple AI agents while maintaining clean separation of concerns.

## What is Agent Octopus?

Agent Octopus is a development methodology that splits complex work across multiple Claude Code sessions:

- **Brain Session** (Tech Lead/Coordinator): Plans architecture, defines contracts, delegates work, and merges results
- **Tentacle Sessions** (Implementation): Independent Claude sessions working on scoped tasks in isolated worktrees
- **Human Oversight**: Each session runs in its own terminal under human supervision

### Why Use This?

- **Parallel Development**: Work on API, models, services simultaneously
- **No Merge Conflicts**: Each tentacle works in an isolated git worktree
- **Scoped Work**: Tentacles have strict boundaries, preventing scope creep
- **Quality Gates**: Tests must pass before each commit
- **Knowledge Extraction**: Troubleshooting insights preserved from commits
- **Better Visibility**: Clear task tracking and status monitoring

## Architecture

```
PROJECT_ROOT/
├── .octopus/              # Coordination files (brain manages)
│   ├── epic.md            # Current epic definition
│   ├── contracts/         # Shared types (single source of truth)
│   ├── master-todo.md     # All tentacles and status
│   └── log.md             # Progress log
├── .worktrees/            # Tentacle worktrees (gitignored)
│   ├── t1-api/            # Tentacle 1: API routes
│   ├── t2-models/         # Tentacle 2: Database models
│   └── t3-services/       # Tentacle 3: Business logic
└── ... (project files)
```

## Quick Start

### Installation

```bash
# Clone and install
git clone <repo-url> ~/agent-octopus
cd ~/agent-octopus
just install

# Or manual installation
./install.sh
```

This installs the skills to `~/.claude/skills/`:
- `octopus-dev`: Brain (coordinator) skill
- `tentacle-dev`: Tentacle (worker) skill

### Basic Workflow

**Terminal 1 (Brain):**
```bash
cd your-project/
claude octopus-dev

# Brain will:
# 1. Create epic branch (never work on main!)
# 2. Initialize .octopus/ structure
# 3. Define contracts in .octopus/contracts/
# 4. Spawn tentacle worktrees
# 5. Tell you which terminals to open
```

**Terminal 2, 3, 4... (Tentacles):**
```bash
# Human opens new terminal and navigates to worktree
cd your-project/.worktrees/t1-api
claude

# Tentacle auto-detects role and:
# 1. Reads TODO.md for tasks
# 2. Works within defined scope
# 3. Runs tests before every commit
# 4. Signals when complete
```

**Back to Brain:**
```bash
# Monitor progress
just octopus-status

# Merge completed tentacles
just octopus-merge t1-api

# Complete epic when all done
```

## Core Concepts

### Branch Policy

**NEVER develop on `main` branch.** Each epic gets its own feature branch:

```bash
git checkout -b feature/epic-user-auth main
```

This protects main and allows clean epic-level merges.

### Brain Responsibilities

| DO | DON'T |
|----|-------|
| Define epic, acceptance criteria | Implement features (delegate!) |
| Define contracts (types, schemas) | Let tentacles invent types |
| Spawn tentacle worktrees | Work in tentacle worktrees |
| Monitor status | Micromanage implementation |
| Merge completed work | Run test suites yourself |
| Extract knowledge to dev-docs | Lose troubleshooting info |

**Delegation principle:** If a task takes >5 minutes, delegate to a tentacle.

### Tentacle Rules

| DO | DON'T |
|----|-------|
| Work only within scope | Modify files outside scope |
| Import from contracts | Define your own types |
| Run pre-commit checks | Commit without tests passing |
| Document troubleshooting | Delete tasks from TODO |
| Signal blockers | Accept out-of-scope requests |

### Communication

**Tentacle → Brain:**
- `[TENTACLE-COMPLETE]` commit message when done
- `## Blocked` section in TODO.md for blockers
- Mailbox system for questions/blockers

**Brain → Tentacle:**
- Edit tentacle's TODO.md (add tasks, expand scope)
- Update contracts (tentacle pulls)
- Mailbox system for responses/directives

## Commands

### Brain Commands

```bash
# Create epic branch (REQUIRED - never work on main)
git checkout -b feature/epic-name main

# Initialize epic
mkdir -p .octopus/contracts
cp ~/.claude/skills/octopus-dev/templates/epic.md .octopus/epic.md
cp ~/.claude/skills/octopus-dev/templates/Justfile ./Justfile

# Spawn tentacles (creates infrastructure, doesn't launch Claude)
just octopus-spawn t1-api "src/api/, src/routes/" "API routes layer"
just octopus-spawn t2-models "src/models/" "Database models"

# Monitor
just octopus-status                    # Overview of all tentacles
just octopus-stale 2                   # Find tentacles stuck >2 hours

# Mailbox
just mailbox-status                    # Unread messages overview
just mailbox t1-api                    # Read t1-api's messages
just mailbox-send t1-api response "Re: Issue" "Fixed in contracts"

# Merge
just octopus-merge t1-api              # Merge completed tentacle
just octopus-cleanup t1-api            # Remove worktree after merge
```

### Tentacle Commands

```bash
# Check identity
cat .octopus-tentacle
cat TODO.md

# Pre-commit (MANDATORY before every commit)
just check                             # Build + lint + typecheck + test
bash ~/.claude/skills/tentacle-dev/scripts/verify-scope.sh

# Mailbox
just mailbox                           # Read messages from brain
just mailbox-send blocker "Need UserSchema" "Cannot proceed without type"
just mailbox-send question "Auth approach" "JWT or session?"

# Completion
git commit -m "[TENTACLE-COMPLETE] t1-api: All tasks done

Final Status:
- Build: PASS
- Tests: 47 passed, 0 failed
- Coverage: 91%"
```

## Features

### Mailbox System

Asynchronous communication between brain and tentacles:

```bash
# Tentacle sends blocker
just mailbox-send blocker "Missing UserSchema" "Need User type definition to continue"

# Brain reads all mailboxes
just mailbox-status

# Brain responds
just mailbox-send t1-api response "Re: UserSchema" "Added to .octopus/contracts/types.ts"

# Tentacle reads response
just mailbox
```

### Pre-Commit Quality Gates

Every tentacle commit requires:
- Build: PASS
- Lint: PASS
- Typecheck: PASS
- Tests: PASS

Automatically detects project type (Node, Rust, Python, Go, etc.) and runs appropriate checks.

### Scope Enforcement

Tentacles cannot modify files outside their defined scope. The `verify-scope.sh` script checks staged files before commit.

### Stale Detection

Find tentacles that might be stuck:

```bash
just octopus-stale 2  # Find tentacles with no commits in 2+ hours
```

### Knowledge Extraction

Troubleshooting notes from tentacle commits are automatically extracted during merge and can be added to `dev-docs/`.

## Documentation

- [Getting Started Guide](docs/getting-started.md)
- [Brain Guide](docs/brain-guide.md)
- [Tentacle Guide](docs/tentacle-guide.md)
- [Troubleshooting](docs/troubleshooting.md)

## Example Session

See a [complete walkthrough](docs/getting-started.md#complete-example) of building a user authentication feature with octopus methodology.

## Requirements

- [Claude Code](https://github.com/anthropics/claude-code) CLI
- Git 2.5+ (for worktrees)
- [just](https://github.com/casey/just) command runner (recommended)
- jq (for mailbox system)

## Project Status

This methodology has been used for:
- Multi-module web applications
- API + database + service layer separation
- Parallel feature development
- Test suite creation alongside implementation

## Contributing

Contributions welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## License

MIT License - see [LICENSE](LICENSE)

## Credits

Created for use with [Claude Code](https://github.com/anthropics/claude-code) by Anthropic.

---

**Get started:** `just install` or see [Getting Started](docs/getting-started.md)
