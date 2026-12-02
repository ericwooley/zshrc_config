# Review Workflow Protocol (LQM / MQM / HQM)

This document defines the full planning, checkpoint, snapshot, MQM single-reviewer, and HQM specialist-group review protocol referenced by `AGENTS.md`.

## Mode Transitions & General Rules

- Mode switches do not retroactively review work already completed and delivered under another mode.
- Do not infer a mode switch merely from requests to be quick, cheap, or concise.
- An explicit `FQM`, `LQM`, `MQM`, or `HQM` selection remains active until the user explicitly selects another mode, the open-PR `MQM` transition applies, or the conversation ends.
- Record the active mode in each required plan and final response.
- Review mode does not relax safety rules or authorize merges, pushes, or external changes that the user did not request.

### Mode-Specific Behavior

- **`LQM` (`use low quality mode`, `skip all reviews`)**:
  - Create the working plan and content-sensitive baseline, preserve unrelated work, implement the change, run proportionate validation, inspect the complete diff and status, and create scoped commits.
  - Do not launch an MQM reviewer, checkpoint-review subagent, final specialist, or review lead.
  - Stop treating any in-flight review as a gate immediately. When control is available, interrupt in-flight reviewers and the lead; allow only bounded cleanup required by review safety rules without waiting for a verdict. Ignore any review report that arrives after LQM becomes active.
- **`MQM` (`use mid quality mode`, `use medium quality mode`)**:
  - Classify the planned work as minor or major using scope, blast radius, cross-component reach, uncertainty, and validation burden. Record the classification and rationale.
  - Plan and record approximately two coherent checkpoints for a minor change and three for a major change (targets, not quotas; do not split coherent work to reach them). Add or remove checkpoints only when natural boundaries, changed scope, or review findings require it, recording the reason before continuing.
  - Uses exactly one review subagent for the complete task after all planned checkpoints are implemented, validated, inspected, and committed. Do not launch checkpoint reviewers, a specialist group, or a review lead.
  - Reuse the same reviewer for correction or evidence follow-ups. Do not launch a fresh reviewer during the same MQM task.
- **`HQM` (`use high quality mode`, `use full reviews`, `resume all reviews`)**:
  - Requires both incremental checkpoint reviews and the relevance-sized final specialist group + review lead.

### Exemptions (Outside FQM)

- **Localized static copy or documentation corrections**: May skip the MQM reviewer, checkpoint reviewers, final specialist group, and review lead when they do not change runtime behavior, dependencies, security policy, public contracts, deployment, or accessibility. (Does not cover behavioral workflow or policy changes expressed in docs.) Still create the plan and content-sensitive baseline, validate affected artifacts, inspect the diff/status, create one scoped commit, and record the concrete exemption reason and validation evidence. When uncertain, do not use the exemption.
- **Trivial / minor HQM final-only exemption**: Clearly trivial or minor HQM requests may skip the final specialist group and review lead only when their concrete low-risk reason and validation evidence are recorded in the plan and final response. Changes involving authentication, authorization, security/privacy boundaries, persistent data or migrations, dependencies, public APIs, deployment/CI, concurrency, runtime behavior, workflow policy, state, or UI interactions are presumptively nontrivial and may not use this exemption.

## Working Plan, Baseline Snapshot, and Checkpoints

- Before editing tracked files (outside FQM), create a working plan breaking the work into outcome-oriented checkpoints that can be implemented, tested, committed, and reviewed as coherent units. Keep the plan current. Do not invent artificial checkpoints or split implementation from its tests and required docs.
- Before making changes, record the task-start commit and a content-sensitive snapshot of the index and worktree, including untracked files (detecting content and file-type changes, e.g., hashing staged/unstaged binary diffs plus untracked path, type, and content evidence). Use this baseline to distinguish and preserve unrelated pre-existing changes.
- Do not include unrelated or pre-existing worktree changes in a checkpoint commit. If the requested work cannot be isolated safely, stop and explain the overlap instead of committing someone else's changes.
- Use the task-start commit as the review base for the first HQM checkpoint. After an HQM checkpoint receives a `ready` verdict, advance the review base to that checkpoint's reviewed `HEAD`.

At each checkpoint:
1. Finish the checkpoint's implementation, tests, and required documentation.
2. Run relevant validation and inspect the complete diff and repository status.
3. Stage only the intended files and create a scoped checkpoint commit.
4. In HQM (when the localized static-copy/documentation exemption does not apply), launch a dedicated review subagent to adversarially review only the exact previous-checkpoint-to-current-checkpoint commit range.
5. Wait for a `ready` verdict before beginning the next checkpoint.

## Subagent Handoff, Read-Only Boundary, and Sanitization

- Use your current harness's native read-only subagent mechanism for code review; do not shell out to another agent CLI.
- Resolve all prompt paths from `${ZSHRC_CONFIG_DIR:-$HOME/.zshrc_config}` and pass their absolute paths to each subagent (do not assume the target repo contains `.codex/prompts`):
  - Common prompt: `.codex/prompts/code-review.md` (or `.codex/prompts/bug-fix-review.md` for bug fixes).
  - Checkpoint reviewer role prompt: `.codex/prompts/reviewers/senior-engineer.md`.
- Before handing context to any review subagent, check the original request and supporting evidence for credentials, tokens, private keys, customer data, or other sensitive literals:
  - If the original request contains any, stop and ask the user for a redacted request; do not replicate sensitive requests to subagents.
  - Sanitize all supporting evidence (validation evidence, run instructions, unresolved concerns, bug-fix test commands and failing/passing output) by replacing sensitive values with stable redaction markers while retaining path, key name, detector, and impact.
  - Otherwise, include the exact instructions under `Original user request (verbatim)` without paraphrasing.
- Give reviewers a task that is read-only with respect to repository source and tracked files, commits, pushes, and production or shared external state. Reviewers may inspect the repo, run relevant tests, start disposable local services, operate a browser against a dev environment, write temp files outside the repo, and create/clean up a review VM only under the common prompt's safety rules.
- Reviewers should use available runtime tools rather than limiting themselves to a diff when practical; report any tool or environment limitation as an explicit verification gap.
- Write all user-facing copy in customer/consumer-centric language that does not leak business logic or technical requirements and does not describe what the product does not do.

### HQM Checkpoint Review Loop

- Give the checkpoint reviewer: verbatim request, current plan and checkpoint, previous `ready` checkpoint commit (or task-start commit for the first checkpoint), `Review mode: checkpoint delta`, exact previous-checkpoint-to-`HEAD` range, sanitized validation evidence, sanitized unresolved concerns, and (for bug fixes) sanitized exact test command with failing and passing output. Do not pass the cumulative task range.
- A checkpoint reviewer may inspect surrounding code, tests, contracts, and consumers for context, but must not re-review earlier checkpoint diffs or cumulative history.
- Resolve every actionable finding yourself, rerun relevant tests, create a new scoped fix commit, and launch a fresh review subagent against the same previous-checkpoint base through the new `HEAD`. Repeat until `ready`. Never ask the reviewer to implement its own findings.

## MQM Single-Agent Review

- After all planned checkpoints are implemented, validated, inspected, and committed, freeze the full task range and repository snapshot.
- Select the single most relevant specialist role from the candidate list below and record why it covers the task's material risks.
- Launch one review subagent reading the applicable common prompt and selected role prompt. Pass: verbatim request, plan, task-start commit, `Review mode: MQM final single-agent`, frozen full task range and `HEAD`, sanitized validation evidence, sanitized run instructions, and sanitized unresolved concerns.
- MQM passes only when the reviewer reports `Coverage validity: valid` and `ready` with no unresolved actionable findings.
- If the reviewer finds an actionable issue, resolve it yourself, rerun relevant validation, create a scoped correction commit, and send a follow-up to the **same** reviewer with only the correction range and unresolved findings/evidence requests. Repeat until coverage-valid `ready`.

## HQM Specialist Group Review

- Once all checkpoints have `ready` verdicts and every intended task change is committed (no uncommitted task changes or untracked task artifacts), record the exact full `HEAD` and a new content-sensitive repository snapshot.
- Freeze the full task/session range from the task-start commit through that final `HEAD` (never from the most recent checkpoint). A clean-start task must be clean; pre-existing dirty content may remain only if its content-sensitive state still matches the task-start baseline and is isolated.
- Select the **1 to 3 most relevant specialist roles** (only as many as needed; do not pad to 3), using one fresh subagent per role, run sequentially in order of risk relevance (most relevant first), followed by a separate review-lead subagent last (the lead does not count toward the 1–3 limit). Record why each role was selected, why the count is sufficient, and why omitted roles are unnecessary or covered.

Candidate specialist roles (resolve from `${ZSHRC_CONFIG_DIR:-$HOME/.zshrc_config}`):
- Senior engineer: `.codex/prompts/reviewers/senior-engineer.md`
- Product/project reviewer: `.codex/prompts/reviewers/product-project.md`
- Test/reliability engineer: `.codex/prompts/reviewers/test-reliability.md`
- Maintainability/integration engineer: `.codex/prompts/reviewers/maintainability-integration.md`
- Security specialist: `.codex/prompts/reviewers/security.md`
- Designer/UX reviewer: `.codex/prompts/reviewers/designer-ux.md`
- Review lead (always last): `.codex/prompts/reviewers/review-lead.md`

Examples of relevance ordering:
- Auth/authz: security first.
- UI/interaction: designer/UX first.
- Test infra or flaky behavior: test/reliability first.
- Dependencies, APIs, migrations, or cross-component work: maintainability/integration first.

### Specialist & Review-Lead Handoffs

- Keep specialists independent: do not share earlier specialists' reports with later specialists, and do not modify code or `HEAD` between specialists. Tell each specialist its numbered position and total selected specialist count.
- Initial full pass: `Review mode: final full task`, `Review focus: complete assigned range`, frozen full task/session range and `HEAD`, verbatim request, plan, task-start commit, sanitized validation evidence, run instructions, and unresolved concerns.
- Sanitize every specialist report before handing it verbatim to the review lead along with the selection/count/ordering/omission rationale and frozen task context.
- The review lead reports `Coverage validity: valid | invalid` and `ready | not ready` (no majority vote).
  - **Procedurally invalid pass**: does not establish or advance the final-review baseline. Repair the handoff/evidence and rerun the same mode from the same baseline.
  - **Coverage-valid `ready`**: terminates the review loop; proceed directly to post-review snapshot verification.
  - **Coverage-valid `not ready` with repository corrections**: record the reviewed `HEAD` as the next final-review baseline (provenance: coverage-valid correction pass). Fix the findings yourself, rerun validation, create a scoped fix commit, freeze the new `HEAD`, reselect 1–3 roles, and run `Review mode: final follow-up`, `Review focus: complete assigned range`, `Follow-up purpose: requested corrections` over only the baseline-to-correction range, including every unresolved accepted item and evidence/handoff request.
  - **Coverage-valid `not ready` needing only missing evidence or a corrected handoff**: do not advance the baseline or create an empty delta. Obtain the evidence or fix the handoff, reselect 1–3 roles, and rerun the same mode, range, frozen `HEAD`, and purpose with `Review focus: outstanding evidence only`, stating that the prior review is reviewed context and must not be repeated.
- Never re-review the full task/session range for follow-up corrections after the initial full pass is coverage-valid.

## Post-Review Frozen Snapshot Verification & Open-PR Updates

- Immediately after the required `ready` verdict (and before declaring completion or pushing), verify that current `HEAD` still equals the frozen reviewed `HEAD` and that a new content-sensitive index/worktree snapshot exactly matches the frozen snapshot. Push only commits covered by that reviewed revision.
- If repository state drifted while `HEAD` stayed frozen, classify ownership before acting. Never overwrite, delete, clean, or reset unknown, unrelated, or overlapping content. Remove only proven task-owned disposable artifacts (using a recoverable operation when practical) and re-verify. Preserve and report unrelated/unknown drift; if isolated, verify in an isolated clean worktree, otherwise stop and report the overlap.
- If intentional task changes after `ready` require a new commit, record the ready pass's `HEAD` as the baseline (`ready intentional-drift` provenance), freeze the new revision/snapshot, and run `Review mode: final follow-up` with `Follow-up purpose: intentional drift changes` over that delta with sanitized description and acceptance criteria.
- Follow-up changes from user or PR reviewer feedback on an open PR use `MQM` (unless another mode is explicitly selected): wait for the required `ready` review or documented skip, verify the frozen snapshot, and push the scoped commits to the existing PR branch without opening a replacement PR or merging.
