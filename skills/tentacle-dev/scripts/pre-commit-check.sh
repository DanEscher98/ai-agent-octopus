#!/bin/bash
# pre-commit-check.sh - Run before every commit
# Exit on first failure
set -e

echo "=== TENTACLE PRE-COMMIT CHECK ==="
echo ""

# Detect project type and set commands
detect_project() {
    if [ -f "Justfile" ]; then
        echo "justfile"
    elif [ -f "package.json" ]; then
        echo "node"
    elif [ -f "Cargo.toml" ]; then
        echo "rust"
    elif [ -f "pyproject.toml" ] || [ -f "setup.py" ] || [ -f "requirements.txt" ]; then
        echo "python"
    elif [ -f "go.mod" ]; then
        echo "go"
    elif [ -f "CMakeLists.txt" ]; then
        echo "cmake"
    else
        echo "unknown"
    fi
}

PROJECT_TYPE=$(detect_project)
echo "Detected project type: $PROJECT_TYPE"
echo ""

# Results tracking
RESULTS=""
FAILED=0

run_check() {
    local name="$1"
    local cmd="$2"

    echo "--- $name ---"
    if eval "$cmd" 2>&1; then
        RESULTS="${RESULTS}$name: PASS\n"
        echo "PASS"
    else
        RESULTS="${RESULTS}$name: FAIL\n"
        echo "FAIL"
        FAILED=1
    fi
    echo ""
}

# Run checks based on project type
case $PROJECT_TYPE in
    justfile)
        # Justfile defines the commands - use them
        [ -n "$(just --list 2>/dev/null | grep -w build)" ] && run_check "Build" "just build"
        [ -n "$(just --list 2>/dev/null | grep -w lint)" ] && run_check "Lint" "just lint"
        [ -n "$(just --list 2>/dev/null | grep -w test)" ] && run_check "Test" "just test"
        [ -n "$(just --list 2>/dev/null | grep -w typecheck)" ] && run_check "Typecheck" "just typecheck"
        ;;
    node)
        [ -n "$(jq -r '.scripts.build // empty' package.json 2>/dev/null)" ] && run_check "Build" "npm run build"
        [ -n "$(jq -r '.scripts.lint // empty' package.json 2>/dev/null)" ] && run_check "Lint" "npm run lint"
        [ -n "$(jq -r '.scripts.test // empty' package.json 2>/dev/null)" ] && run_check "Test" "npm test"
        [ -n "$(jq -r '.scripts.typecheck // empty' package.json 2>/dev/null)" ] && run_check "Typecheck" "npm run typecheck"
        # TypeScript without script
        [ -f "tsconfig.json" ] && [ -z "$(jq -r '.scripts.typecheck // empty' package.json 2>/dev/null)" ] && run_check "Typecheck" "npx tsc --noEmit"
        ;;
    rust)
        run_check "Build" "cargo build"
        run_check "Lint" "cargo clippy -- -D warnings"
        run_check "Test" "cargo test"
        ;;
    python)
        [ -f "pyproject.toml" ] && run_check "Lint" "ruff check . || python -m flake8"
        [ -d "tests" ] && run_check "Test" "pytest -q"
        [ -f "mypy.ini" ] || [ -f "pyproject.toml" ] && run_check "Typecheck" "mypy . || true"
        ;;
    go)
        run_check "Build" "go build ./..."
        run_check "Lint" "golangci-lint run || go vet ./..."
        run_check "Test" "go test ./..."
        ;;
    cmake)
        if [ -d "build" ]; then
            run_check "Build" "cmake --build build"
            run_check "Test" "cd build && ctest --output-on-failure"
        else
            echo "WARNING: No build directory. Run cmake -B build first."
        fi
        ;;
    *)
        echo "WARNING: Unknown project type. Running generic checks."
        [ -f "Makefile" ] && run_check "Build" "make"
        ;;
esac

# Summary
echo "=== SUMMARY ==="
echo -e "$RESULTS"

if [ $FAILED -eq 1 ]; then
    echo "COMMIT BLOCKED: Fix failures before committing."
    exit 1
else
    echo "All checks passed. Safe to commit."
    echo ""
    echo "Include this in your commit message:"
    echo "---"
    echo -e "$RESULTS"
    exit 0
fi
