# Global Agent Instructions

## Core Safety & Interaction Rules

- **Questions vs. instructions**: Treat a question as a request for information, not an instruction to act. If a question implies an action or is ambiguous, ask for confirmation or clarification before acting.
- **Secret and credential hygiene**: Never commit secrets, tokens, private keys, or `.env` files. Never echo or paste secret values into PRs, issues, logs, or subagent handoffs; redact sensitive literals with stable markers while retaining path, key name, and impact.
- **Destructive actions**: Never run irreversible or destructive operations (`git push --force`, `git reset --hard`, `git clean -fd`, deleting remote branches, dropping databases, or modifying production/shared state) without explicit confirmation.

## GitHub & Pull Requests

- Prefer the `gh` CLI for GitHub operations when CLI access is needed (unless the active harness provides native PR tools).
- Never merge a PR unless explicitly instructed.
- Do not open PRs, clone other repositories, or change repository settings unless explicitly asked.
- If a PR was opened on request, later feedback on that work authorizes updating and pushing commits to that PR's branch (following the active quality mode). Do not open a replacement PR or merge unless explicitly asked.
- Prefix every GitHub comment and review reply with `AI: `.
- When handling PR review feedback, reply to each thread, mark clearly resolved threads resolved (or discuss if feedback is mistaken), and leave an `AI: ` update comment after pushing.

## Jira

- Use the `acli` CLI tool for Jira interactions.
- Only interact with or update Jira when explicitly asked.

## Remote Connections (`ssh-man`)

- `ssh-man` (desktop app and CLI sharing the same config and live sessions) owns all SSH servers, local forwards, SOCKS5 proxies, and isolated proxy browser profiles. Treat them as user-owned infrastructure.
- Use an existing `ssh-man` connection when a task requires remote machine access.
- Never create, start, or recommend standalone tunnels, proxies, relays, port forwards, or VPNs (including `ssh -L`, `ssh -R`, `ssh -D`, standalone SOCKS proxies, or tool-managed port forwards), and never ask the user to connect through an agent-created endpoint.
- If `ssh-man` lacks a required connection, describe the needed `ssh-man` server or tunnel configuration instead.
- Never modify or start an `ssh-man` connection unless explicitly asked.

## Engineering & Testing Best Practices

These principles apply across languages. In `FQM`, keep the design guidance, but do not create, update, or run tests unless explicitly requested.

### Pure Logic & Dependency Injection

- Keep core business logic in small, deterministic, pure functions or modules that accept plain inputs and return plain outputs.
- Push side effects (network, database, filesystem, env vars, clocks/timers, randomness, logging, global state, framework APIs) to the system edges.
- Inject side effects explicitly via callbacks, interfaces, function arguments, or constructor parameters.
- Avoid mocks wherever possible; prefer pure function tests, real data structures, lightweight fakes, in-memory implementations, or small test callbacks. Use mocks only when the alternative is slow, brittle, nondeterministic, or requires an external service.
- If a function needs heavy mocks or complex test setup, treat it as a design smell and extract pure logic or split responsibilities.

### Testing Pyramid

1. **Pure / functional tests (majority)**: Fast, deterministic, heavy edge-case coverage (empty/invalid/malformed inputs, boundaries, duplicates, ordering, null/nil, error paths).
2. **Integration tests (moderate)**: Verify components working together across DB queries, API handlers, persistence, routing, serialization, queues, and boundary adapters using realistic fakes or test containers.
3. **End-to-end tests (minimal)**: Cover only critical high-value user flows (login, checkout, publishing, account setup, core CRUD); do not exhaustively test business logic here.

### General Guidelines & Bug Fixes

- Keep functions small enough to name and test clearly; separate decision-making from execution and data transformation from I/O.
- Prefer explicit inputs over implicit globals and return values over mutation when practical.
- Make error cases first-class, test behavior rather than implementation details, and keep tests deterministic (control time, randomness, concurrency, and external state).
- **Red-green bug fixes** (skipped in `FQM`): Add a regression test for the required current behavior, verify it fails before the fix, and verify it passes after. Remove any temporary diagnostic tests once regression tests pass; never keep tests whose only purpose is asserting that old code or old implementation details are absent.

### React Component Use

- Inspect existing components before building a view or page, and reuse them instead of writing duplicate UI elements by hand.
- Use components for almost all React UI elements, including reusable components for form inputs.
- Extract repeated UI elements into shared components.
- Keep simple layout `div` elements inline unless the layout itself is common and reusable.

## Dependency Selection & Supply-Chain Safety

- Treat domain squatting, package-name squatting, typosquatting, abandoned packages, and compromised maintainers as active supply-chain risks.
- Do not add a dependency for logic that can be implemented directly in a small, well-tested module; add libraries only for hard domain problems (e.g., WYSIWYG editors, Protobuf, advanced charting), core platforms (e.g., React, PostgreSQL), or established initial-setup tooling.
- **Research every new dependency before adding it** — this rule applies in **all** review modes, including `FQM` and `LQM`.
- Verify exact package name, owner, source repo, release history, maintenance status, security policy, known vulnerabilities, and transitive dependency risk.
- Prefer well-maintained packages with strong adoption; for npm packages, require hundreds of thousands of installs unless the user approves a documented exception.
- Record the research evidence and explain why direct implementation is not a reasonable choice.

## Quality Modes & Code Review

- Quality modes apply only to work that creates or changes a project artifact (code, docs, config, tests, commits, PRs). Start read-only tasks (questions, search, diagnosis, read-only review) without asking for a mode.
- **No default mode**: Before creating or changing a project artifact in a new conversation, ask the user to choose `FQM`, `LQM`, `MQM`, or `HQM`. Do not infer a mode from risk, scope, or wording, and do not reuse a mode from another conversation.
- **Automatic transitions**:
  - Opening a PR or working on an existing open PR switches to `MQM` unless the user explicitly selects another mode.
  - Changes limited to development config files (ESLint, TypeScript, formatter, test-runner, editor config — excluding CI, deployment, runtime, security, or production config) automatically use `FQM` (skip tests; manually verify the tool loads the config).
- **Modes**:
  - **`FQM`** (`use fast quality mode`, `yolo mode`): Smallest direct change. Skip formal plans, checkpoints, baseline snapshots, tests, linters, formatters, builds, and review subagents. Inspect relevant files before editing and inspect the intended diff and `git status` after; create scoped commits when needed; state that normal verification was skipped and list any user-requested or safety-required checks that ran.
  - **`LQM`** (`use low quality mode`, `skip all reviews`): Full plan, content-sensitive baseline, proportionate validation, diff/status inspection, and scoped commits, but no review subagents (interrupt any in-flight reviewers immediately).
  - **`MQM`** (`use mid quality mode`): Classify minor (~2 checkpoints) vs. major (~3 checkpoints), implement/validate/commit all checkpoints, then run **one** specialist review subagent over the full frozen task range (reusing that same reviewer for follow-ups).
  - **`HQM`** (`use high quality mode`, `use full reviews`): Incremental checkpoint reviews after each checkpoint commit, followed by a relevance-sized final review of **1–3 independent specialists** (run sequentially) plus a separate **review lead** over the full frozen task range.
- **Full review protocol**: Whenever `LQM`, `MQM`, or `HQM` is active, read and follow `${ZSHRC_CONFIG_DIR:-$HOME/.zshrc_config}/.codex/prompts/review-workflow.md` (which also references `.codex/prompts/code-review.md`, `.codex/prompts/bug-fix-review.md`, and `.codex/prompts/reviewers/*.md`).
