# Contributing to Agent Octopus

Thank you for considering contributing to Agent Octopus! This document provides guidelines for contributing.

## Ways to Contribute

1. **Report bugs** - Open an issue describing the problem
2. **Suggest enhancements** - Propose new features or improvements
3. **Improve documentation** - Fix typos, clarify explanations, add examples
4. **Submit code** - Fix bugs or implement features

## Getting Started

1. Fork the repository
2. Clone your fork: `git clone https://github.com/your-username/agent-octopus.git`
3. Create a branch: `git checkout -b feature/your-feature-name`
4. Make your changes
5. Test your changes
6. Commit with clear messages
7. Push and create a pull request

## Development Setup

```bash
# Clone the repo
git clone <your-fork-url>
cd agent-octopus

# Install to test locally
just install
just verify

# Test in a sample project
cd /tmp/test-project
claude octopus-dev
```

## Code Guidelines

### Shell Scripts

- Use `#!/usr/bin/env bash` shebang
- Use `set -e` or `set -euo pipefail`
- Add comments for complex logic
- Make scripts executable: `chmod +x script.sh`
- Test on both Linux and macOS if possible

### Markdown Documentation

- Use clear, concise language
- Include code examples
- Use proper headings hierarchy
- Add table of contents for long documents

### Commit Messages

Follow conventional commits format:

```
feat: add mailbox conflict detection
fix: scope verification for nested directories
docs: clarify tentacle spawning process
chore: update dependencies
```

## Testing

Before submitting:

1. **Test installation**
   ```bash
   just install
   just verify
   ```

2. **Test in real project**
   ```bash
   just demo  # Creates demo project
   # Try spawning tentacles, merging, etc.
   ```

3. **Test scripts independently**
   ```bash
   bash skills/octopus-dev/scripts/status.sh
   bash skills/tentacle-dev/scripts/pre-commit-check.sh
   ```

## Pull Request Process

1. **Update documentation** if you changed functionality
2. **Add tests** if applicable
3. **Update CHANGELOG.md** with your changes
4. **Reference issues** in PR description
5. **Request review** from maintainers

### PR Title Format

```
[type] Brief description

type: feat | fix | docs | chore | refactor | test
```

Examples:
- `[feat] Add stale tentacle detection`
- `[fix] Handle spaces in tentacle IDs`
- `[docs] Add troubleshooting guide`

## Reporting Bugs

Include:

1. **Description** - What happened vs. what you expected
2. **Steps to reproduce** - Exact commands/actions
3. **Environment**
   - OS (Linux/macOS)
   - Claude Code version
   - Git version
   - just version (if applicable)
4. **Logs/Output** - Error messages, stack traces
5. **Context** - Project type, octopus setup

## Suggesting Enhancements

Include:

1. **Use case** - What problem does this solve?
2. **Proposed solution** - How should it work?
3. **Alternatives considered** - Other approaches?
4. **Impact** - Who benefits? Breaking changes?

## Code of Conduct

- Be respectful and inclusive
- Provide constructive feedback
- Focus on the issue, not the person
- Help others learn and grow

## Questions?

- Open a discussion on GitHub
- Check existing issues and PRs
- Read the documentation in `/docs`

## License

By contributing, you agree that your contributions will be licensed under the MIT License.

Thank you for contributing!
