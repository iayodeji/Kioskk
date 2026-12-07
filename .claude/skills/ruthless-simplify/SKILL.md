---
name: ruthless-simplify
description: End-of-session simplification pass. Questions every big-picture abstraction in the code this session touched, cuts branches and lines of code by 2-4x, and tightens types (strict typing, discriminated unions, AI-oriented lint rules). A Stop hook runs it once at the end of any session that changed code; also use it whenever asked to simplify, slim down, de-abstract or clean up code.
---

# Ruthless simplify

> "Question every single big picture abstraction, and ruthlessly cut the number of branches and LOC by 2-4x. Have extreme simplicity, strictly typed code, discriminated unions, and look up AI linting rules."

# When to fire
- At the end of every session that changed code, before the final commit and push. In repos that carry `.claude/hooks/ruthless-simplify.sh`, a Stop hook triggers this once per session automatically.
- Whenever the user asks to simplify, slim down, de-abstract or clean up code.
- Not for sessions that changed no code (questions, docs-only edits).

# Steps
1. Scope: the code this session changed plus what it directly calls or is called by. Get it from `git diff <session-start-commit>` (the hook names the commit) or `git diff origin/<default-branch>...HEAD`, plus `git status`. Leave the rest of the repo alone.
2. Measure: lines of code and branches in scope (if/else, switch cases, ternaries, `?.`/`??` fallbacks, try/catch). Write the numbers down.
3. Question every big-picture abstraction in scope: each class, wrapper, factory, hook, layer, config option, helper file and generic. Keep it only if it has 2+ real callers today and removing it would make the code longer or less clear. Otherwise inline it or delete it.
4. Cut branches: delete checks for states that cannot happen, unused options and flags, duplicate paths and dead code. Parse and validate once at the edge (input, network, storage) so the inside can trust its types.
5. Type strictly: no `any`, untyped dicts or stringly-typed state. Model state as discriminated unions (`{kind:"loading"} | {kind:"ok", data} | {kind:"error", error}`) instead of optional fields plus booleans, and switch on the tag with an exhaustiveness check (`const _exhaustive: never = x` in TypeScript, `assert_never` in Python).
6. Look up AI linting rules: read the repo's linter and type-checker config, then look up (web or docs, not memory) the current strict presets for the stack and turn on the rules that catch typical AI-written code. Starting points: TypeScript `strict` + `noUncheckedIndexedAccess`; typescript-eslint `strictTypeChecked` with `switch-exhaustiveness-check`, `no-explicit-any`, `no-unnecessary-condition`; ESLint `complexity`; Python `mypy --strict` or pyright strict, plus ruff `ANN`, `C90`, `PLR0912`. Fix what they flag in scope.
7. Re-measure. Target: LOC and branches in scope down 2-4x. If that isn't reachable, say why in one line (for example, the diff was already minimal).
8. Prove nothing broke: run the build, type check, lint and tests. If the touched code has no test, run it once by hand.
9. Commit separately as `Simplify: <what>` and report three numbers: LOC before -> after, branches before -> after, abstractions removed.

# Checks
- Build, type check, lint and tests pass; no test was deleted, skipped or weakened.
- Public APIs, URLs, file formats and user-visible behavior are unchanged.
- No new abstraction was added unless the total got smaller.
- Shorter also reads clearer: no clever one-liners or code golf.
- Generated, vendored and lock files are untouched.

# Failure modes
- Rewriting the whole repo every session: churn and risk. Stay in the session's scope.
- Cutting error handling at real boundaries (network, user input, files): keep those; delete only impossible-state checks.
- Turning on a strict lint preset repo-wide and drowning in errors: enable it, fix the scope, and leave a per-directory override or a note for the rest.
- Chasing the 2-4x number by golfing: the goal is fewer concepts, not fewer characters.
- Running the pass in a loop: once per session; the hook enforces this.

# Why it works
Fewer abstractions, fewer branches and strict types make a codebase small enough for an AI agent (and a person) to hold in its head again, so bugs are easier to find and new code is faster to write. Discriminated unions make illegal states unrepresentable, which removes whole classes of branches. Rejected alternatives: a whole-codebase rewrite each session (too much churn), a note in CLAUDE.md alone (easy to forget, so repos also get a Stop hook), running on every turn (too costly).
