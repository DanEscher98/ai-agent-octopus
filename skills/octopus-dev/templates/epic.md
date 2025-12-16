# Epic: [Name]

> One-line description of what this epic delivers

## Acceptance Criteria

What must be true when this epic is done:

- [ ] AC1: User can...
- [ ] AC2: System handles...
- [ ] AC3: Performance meets...

## Exit Criteria

ALL must be satisfied before merging to main:

- [ ] All acceptance criteria demonstrated (E2E tests pass)
- [ ] All tentacles marked COMPLETE and merged to epic branch
- [ ] Full test suite passes (unit + integration + E2E)
- [ ] No P0/P1 bugs in scope
- [ ] Code coverage >= X% (if applicable)
- [ ] Documentation updated
- [ ] Knowledge extracted to dev-docs/

## Out of Scope

Explicitly NOT part of this epic (prevents scope creep):

- Feature X (separate epic: #123)
- Edge case Y (tech debt ticket: #456)
- Integration with Z (blocked by external team)

## Technical Decisions

Key architectural choices (tentacles follow these):

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Auth method | JWT | Stateless, scales horizontally |
| Database | PostgreSQL | ACID compliance required |
| API style | REST | Team familiarity |

## Contracts

Types and interfaces that tentacles must use:

```
.octopus/contracts/
├── types.ts          # Shared domain types
├── api.ts            # API request/response shapes
└── events.ts         # Event payloads (if applicable)
```

See `.octopus/contracts/` for definitions. Tentacles import, never redefine.

## Tentacle Breakdown

| ID | Scope | Owner | Dependencies | Status |
|----|-------|-------|--------------|--------|
| s1 | src/api/, src/routes/ | - | none | pending |
| s2 | src/models/, src/db/ | - | none | pending |
| s3 | src/services/ | - | s1, s2 | pending |
| s4 | tests/e2e/ | - | s1, s2, s3 | pending |

## Dependency Graph

```
s1 (API) ─────┐
              ├──► s3 (Services) ──► s4 (E2E)
s2 (Models) ──┘
```

## Risk Assessment

| Risk | Impact | Mitigation |
|------|--------|------------|
| Integration failures | High | Contract tests, early integration |
| Scope creep | Medium | Strict out-of-scope list |
| Performance | Medium | Baseline metrics, load test |

## Testing Strategy

| Level | Owner | When |
|-------|-------|------|
| Unit tests | Each tentacle | Before task marked done |
| Contract tests | Each tentacle | Before TENTACLE-COMPLETE |
| Integration tests | Brain (or delegate) | After each merge |
| E2E tests | Dedicated tentacle (s4) | Before epic merge |
| Performance tests | Brain | Before epic merge |

## Timeline (Optional)

Not estimates, but milestones for coordination:

- [ ] Contracts defined: [date]
- [ ] All tentacles spawned: [date]
- [ ] First integration: [date]
- [ ] E2E green: [date]
- [ ] Epic merge: [date]

## Notes

Additional context for tentacles:

- Existing patterns to follow: see `src/existing/example.ts`
- Related documentation: [link]
- External API docs: [link]
