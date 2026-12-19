---
name: project-conventions
description: Apply Labee project operating conventions — commit messages that record what changed and how it was verified, numbered docs/ namespaces, decision records (ADR) and the research files they cite, keeping progress tracking out of docs, task tracker integration, backlog granularity (Story-sized tickets and landing verification), new repository setup and Renovate configuration, and resuming interrupted work. Use when writing a commit message body, structuring or reviewing docs/, filing or superseding an ADR, wiring up a task tracker, filing or auditing a backlog, setting up a new repository or its dependency automation, or resuming work after an interruption, in any Labee project.
when_to_use: Triggers on "commit body", "コミット本文", "docs構造", "docs structure", "運用規約", "進捗管理", "task tracker", "再開", "resume", "resumption", "backlog", "バックログ", "起票", "粒度", "granularity", "Story", "Epic", "milestone", "マイルストーン", "ロードマップ", "roadmap", "ADR", "決定記録", "設計決定", "decision record", "調査", "リサーチ", "research", "superseded", "撤回", "withdrawn", "リポジトリ作成", "repository setup", "新規リポジトリ", "new repository", "Renovate", "renovate.json5", "依存更新", "automerge", "自動マージ".
---

# Project Conventions

Labee's operating conventions for any project — Swift apps, web sites, tooling: commit messages, `docs/` structure, decision records, task-tracker integration, backlog granularity, and resuming interrupted work. This skill is about *process*, not code — pair it with the domain skill (`/swift-core`, `/documentation`, ...) when the task also touches source or prose.

Work found in the scope of a change is finished before the commit, so the message describes finished work: what changed, and how it was verified.

## Phase Tracking

**At workflow start (commit message, docs structuring, ADR, tracker setup, backlog, or resumption path), create tasks for each phase:**

```
TaskCreate: "Phase 1: Load reference     | matching the path (commit-messages/docs-structure/adr-conventions/task-tracker-integration/backlog-granularity/resumption-workflow)"
TaskCreate: "Phase 2: Draft/review output | follow Core Rules"
TaskCreate: "Phase 3: Pre-Commit Check    | MUST pass every item before presenting a commit message"
```

Update status as you progress: `in_progress` when starting, `completed` when done. A convention question skips Phase Tracking. Phase 3 applies only to the commit-message path — the other paths end at Phase 2.

The task tools are opt-in on current models (`CLAUDE_CODE_ENABLE_TODO_TOOLS=1`). When they are not present, keep the same three phases as a checklist in your response and tick them there — the phases are the contract, the tool is one way to hold it.

**Execution checklist (verify at end):**

| Phase | Must Execute | Condition |
|-------|-------------|-----------|
| 1 | Read the reference named by the workflow path | Always |
| 3 | Pre-Commit Check on the drafted message | Drafting or reviewing a commit message |

## Core Rules (always apply)

Apply these to every commit, docs edit, ADR, or tracker interaction. Detailed rationale and examples live in references/ — these are the contract.

### Commit Message Shape

```
<type>: <subject>

<what changed and why, in prose — one paragraph per logical change>

<how it was verified: what was run, and what it reported>

Co-Authored-By: <trailer required by the harness>
```

| Part | Rule |
|------|------|
| Subject line | Conventional Commits `<type>: <subject>`, one verb + one object, 50 characters or fewer, type by the first matching rule |
| Granularity | One logical change that builds and passes its tests on its own; a subject that needs "and" is two commits |
| Body | One paragraph per logical change; state the *why* whenever the choice was not the obvious one |
| Verification | Name what was run and what it reported. A run that did not finish is void, not a pass |
| Finished work | Everything the change needs is done before the commit. A limit from outside the change (an OS or framework limit, information the program cannot obtain) is stated with its evidence in the paragraph it limits |
| Trailer | Whatever the harness requires; nothing else |

The subject line can be drafted from the staged diff and the recent log alone. The body — change paragraphs and Verification — cannot: it comes from the session that did the work. A commit is a resumption point: someone (including a future agent) must be able to read the message alone and know what changed and what it rests on. What remains of a larger piece of work lives in the task tracker.

### docs/ Namespace

| Namespace | Contents |
|-----------|----------|
| `00_overview/` | Project overview, terminology, product identity |
| `01_architecture/` | System architecture — the current shape |
| `02_business/` | Business documentation |
| `03_development/` | Process docs: development guides, testing strategy |
| `04_designs/` | UI/UX designs and mockups |
| `06_decisions/` | ADRs — the decision records |
| `07_research/` | What was investigated, and what was found |
| `99_ideas/` | Unimplemented, speculative design — isolated from authoritative docs |

`99_ideas/` is a quarantine bucket: anything not yet decided or not yet built goes here, never mixed into the numbered namespaces that describe what exists. `07_research/` is not that bucket — a finding is a result, not a proposal, and its files are numbered chronologically from `00-` in both `research/` and `references/`. `references/docs-structure.md` owns the full layout — the numbering convention, what each namespace holds, which are optional — and the rules about what may live where. How a document is *written* (type, template, structure, wording) belongs to `/documentation`.

### Decision Records (ADR)

A design decision that is **made, narrowed, reversed or withdrawn** gets an ADR in `06_decisions/`, and so does answering an earlier ADR's open question. The accident this prevents is an alternative being re-proposed and re-argued because nobody recorded why it was not taken. An ADR answers four questions — what was decided, which alternatives were rejected and why, what the chosen option costs, and what is left unresolved — and carries nothing else: the investigation behind it is a numbered file under `07_research/`, cited by link.

Three rules break most often and are worth stating here rather than only in the reference:

- **Append-only.** A filed ADR stands as written. A change is a *new* ADR; the old one accepts exactly two edits, its Status line and one link line beneath it
- **Consent, not authorship.** A decision belongs in an ADR *once the user has agreed to it*. Having shown it to them is not agreement. Recording an unagreed decision as the user's is the worst failure the namespace has, because it destroys the ledger's ability to say who is accountable
- **Progress and tracker item ids live in the tracker.** Built / in progress / assigned belongs where it can be updated, and so does the id of the item holding it — an ADR is permanent and an item id is not. The tracker links to the ADR, one way

The three permitted `Decided:` header forms, the required sections and the pre-filing search procedure live in `references/adr-conventions.md`. A project's `06_decisions/README.md` points at that file rather than restating it.

### Progress Goes to the Tracker

Implementation-status tables, percentage-complete and "TODO/done" checklists go to the task tracker the project designates. `docs/` keeps the reference material that stays true regardless of what is implemented yet, which is what keeps it from going stale.

### Task Tracker Integration

The project's `CLAUDE.md` names the tracker list/board explicitly; cross-commit progress lives in tracker comments, while docs and commit bodies stay scoped to what they own. **Use the tracker that project names, and that one alone** — every other tracker, tool or ad-hoc list is a second place to look, and the two drift apart. When no tracker is named, ask: the choice is the user's, and a guess leaves the next session guessing differently. For Labee projects the tracker is normally Vigilare; the comment shape and commit-vs-tracker routing live in `references/task-tracker-integration.md`.

### Backlog Granularity

The unit filed in the tracker is a **Story**: one ADR if it is a decision, one usable feature if it is implementation, 3–7 solo days either way, cut vertically so it ends at something a second person can evaluate. Sub-Story detail is a commit, not a ticket. A backlog must also answer "if every item closes, what exists?" with a shippable result. The layer model, the splitting rules, and the product-completeness categories live in `references/backlog-granularity.md`.

### Resumption Workflow

Before resuming interrupted work (session stall, API disconnect, new session): read the last completed commit's message and the latest comment on the task in the tracker first. Together they say what is done and what is next — a full re-scan spends the session's opening minutes re-deriving what is already written down. The full procedure lives in `references/resumption-workflow.md`.

## Workflow

Identify the task type and follow the matching path.

### Writing a commit message

1. Load `references/commit-messages.md`
2. Draft the subject line from the staged diff and the recent log; write the body from what this session changed and ran. Everything in the scope of the change is finished before committing, so the message describes finished work
3. Run the Pre-Commit Check below before presenting

### Structuring or reviewing docs/

1. Load `references/docs-structure.md`
2. Place new docs by namespace; flag any progress/status content for removal to the tracker
3. Flag speculative/unimplemented content found outside `99_ideas/`

### Filing or reviewing an ADR

1. Load `references/adr-conventions.md`
2. Confirm the decision has the user's agreement, and pick the matching `Decided:` header form
3. Full-text search the code, the docs and the tracker on every name the subject goes by, and file what it turns up as tracker items citing the ADR
4. Run that reference's `## Checklist` against the draft before presenting

### Setting up or reviewing task tracker integration

1. Load `references/task-tracker-integration.md`
2. Verify `CLAUDE.md` names the tracker list/board
3. Verify milestone comments follow the what+hash+next-point shape

### Authoring or reviewing a backlog

1. Load `references/backlog-granularity.md`
2. Check each item against the Story definition; fold Tasks into commits and split buckets
3. Answer the landing question and sweep the product-completeness categories

### Setting up a new repository or its dependency automation

1. Load `references/repository-setup.md`
2. Create the baseline files, apply the GitHub settings, and write `.github/renovate.json5` extending the shared config
3. Run that reference's `## Checklist`; pushing the initial commit is the user's call, not this skill's

### Resuming interrupted work

1. Load `references/resumption-workflow.md`
2. Find the last completed commit (`git log -1`) and read its message
3. Read the tracker's latest comment on the task before starting new work

### A convention question

1. Load the reference matching the question domain
2. Explain with concrete before/after examples

## Pre-Commit Check (before presenting a commit message)

Verify the drafted message against each item, and present it once every item passes. A failing check is fixed first.

- [ ] Subject line is `<type>: <subject>`, one verb + one object, 50 characters or fewer, type by the first matching rule
- [ ] Body paragraphs are logical units with their why, not a diff narration
- [ ] Verification names what was run and what it reported
- [ ] Everything the change needed was done before the commit, and the body describes finished work
- [ ] No implementation-status or progress content leaked into a docs/ change bundled in the same commit
- [ ] Trailer present and nothing else after it
- [ ] `references/commit-messages.md` was actually Read this session — SKILL.md is only the index; the phrasing rules and worked examples live there, so drafting from the Shape alone means drafting against an incomplete standard
- [ ] The `## Checklist` at the end of the loaded reference was run item-by-item against the draft

Non-commit paths have the same gate at Phase 2: the reference named by the chosen path must have been Read this session, and its end `## Checklist` run against the output — each reference is the only place its domain's definition of done exists.

## Reference Files

SKILL.md carries the contract; each file below is the only place its listed detail exists.

| File | Load When |
|------|-----------|
| references/commit-messages.md | Drafting or reviewing a commit message. Only source for: the subject line rules and the type decision table, commit granularity, the subject-vs-body split, body phrasing, worked verification examples, finishing the change before the message and how a limit from outside the change is stated, when the body may be skipped |
| references/docs-structure.md | Placing a new doc or auditing docs/. Only source for: the full `docs/` layout and what each namespace holds, the two-digit numbering convention and its reserved ranges, the exists-vs-found-vs-still-deciding placement heuristic, the `07_research/` split into `research/` and `references/` and their chronological file numbering, `99_ideas/` graduation/retirement rule, why a plan or roadmap is routed to the tracker instead of a namespace, how to handle progress content found during review, the CLAUDE.md/AGENTS.md structure snippet |
| references/adr-conventions.md | Filing, reviewing or superseding an ADR, or setting up `06_decisions/`. Only source for: file naming and numbering, append-only and the exactly-two-permitted-edits rule, the Superseded/Withdrawn vocabulary and why answering an open question is neither, the three `Decided:` header forms and the consent-vs-having-been-shown distinction, the required sections and template, why Consequences is separate from Alternatives rejected, the no-tracker-item-ids rule, the pre-filing search procedure, dated-numbers-in-ADR vs no-numbers-in-current-shape-docs |
| references/task-tracker-integration.md | Wiring a project's CLAUDE.md to its tracker or writing milestone comments. Only source for: the CLAUDE.md tracker-naming phrasing, commit-vs-tracker content routing table, three-part milestone comment shape, the project-designated-tracker-only rule |
| references/backlog-granularity.md | Filing, splitting, or auditing tracker items, or planning a milestone/roadmap. Only source for: the Milestone/Epic/Story/Task layer model and where filing stops, the one-ADR-or-one-feature Story definition, the vertical-slice and kind-of-data splitting rules, when an ADR is split out vs. folded in, the parallel-band and cost-deferred ordering rules, the landing question and the product-completeness category sweep |
| references/repository-setup.md | Setting up a new repository or configuring Renovate. Only source for: the three baseline files, the two required GitHub settings and their verification command, the `.github/renovate.json5` placement and shared-config extend, what the shared config already provides, the automerge table and the tests-gate rule, `minimumReleaseAge`, the override-with-a-comment rule |
| references/resumption-workflow.md | Resuming after a stall, API disconnect, or new session. Only source for: the entry-point procedure (last commit message, then the tracker's latest comment), resumption anti-patterns |

## Related Skills

| Skill | Purpose |
|-------|---------|
| /documentation | Owns how a document is written — type, template, structure, wording, markdown; this skill owns where it goes |
