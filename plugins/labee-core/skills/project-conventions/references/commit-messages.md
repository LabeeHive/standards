# Commit Messages

A commit message is not a changelog entry — it is a resumption point. Anyone (including a future agent, possibly you after a stall) must be able to read one commit message and know what changed and how it was verified.

## Shape

```
<type>: <subject>

<what changed and why — one paragraph per logical change>

<verification: what was run, and what it reported>

Co-Authored-By: ...
```

Merge commits and one-line fixes (typo, trivial config change) can skip the body — the subject line alone is enough when there is genuinely nothing to record.

## Subject line

The subject line follows Conventional Commits, `<type>: <subject>`: imperative mood ("add", not "added"), English, lowercase start, no trailing period, 50 characters or fewer.

Omit the scope. Write `<type>(<scope>): <subject>` only when the repository's written rules require a scope.

Give it exactly one verb and one object naming the thing changed, then stop. Enumerations ("X and Y") and purpose or method tails ("for X", "to improve Y", "with Z") belong in the body, and they are also what breaks the character limit. The subject names the change, not the file it landed in.

Read `git diff --cached` and `git log --oneline -15` before drafting. The diff decides the type; the recent log shows the conventions this repository already follows, and those win wherever they do not conflict with the rules here.

### Type

Classify by effect, not by file extension, and take the first rule that matches.

| # | Condition | Type |
|---|-----------|------|
| 1 | Only human-facing explanation changed (README, guides, documentation comments on a public API) | `docs` |
| 2 | Only test files changed | `test` |
| 3 | Only CI config changed | `ci` |
| 4 | Behavior changes: new capability added | `feat` |
| 5 | Behavior changes: defect corrected | `fix` |
| 6 | Behavior-defining content changed, behavior equivalent | `refactor` |
| 7 | None of the above (dependencies, tooling, build config, repo maintenance) | `chore` |

Markdown is not automatically `docs`. Files that define behavior — `SKILL.md`, agent definitions, prompt templates — are source code, so they take rules 4 through 6. `docs` is only for content whose sole job is informing humans. Removing other code comments is `refactor`: the code is the same, and a comment is not documentation. Reach `chore` only after every rule above has been checked and none matched, and classify a mixed changeset by its dominant intent.

## Granularity

A commit is one logical change that builds and passes its tests on its own, so any commit in the history can be checked out, reverted or bisected alone.

- The subject is the test: when it needs "and", a second verb, or a list, the commit holds more than one change and is split
- Each type of change gets its own commit. A refactor that makes room for a feature is its own `refactor:` commit before the `feat:`
- A formatting-only or rename-only change is its own commit, so the behaviour change next to it reads without noise
- A fix found while working on something else is its own commit

## Who writes what

The subject can be drafted from the staged diff and the recent log alone. The body cannot: why a change was made and what was run live in the session that did the work, so the session that wrote the code writes the change paragraphs and Verification.

## Body

One paragraph per logical change, not per file. Each paragraph should be understandable without opening the diff. Note the *why* whenever a choice is not the obvious one — a paragraph that only restates the diff ("edited X.swift") is not useful; one that says what the edit accomplishes and why it was necessary is.

Prose is the house form: the repository's own history is written that way, and a paragraph can carry a constraint or a rejected alternative that a bullet flattens. Bullets are fine when the changes are genuinely a list.

Example paragraph that carries a decision, not just a mechanical description:

> The standard required snake_case and forbade hyphens outright. Every one of the 30 .md files under skills/ is hyphenated and none is snake_case, and that includes the two files stating the rule. The standard now says kebab-case, so following it produces files that match the 30 already here instead of contradicting them. Renaming the repo to match the old rule was the alternative and would have been churn for nothing.

This states the change *and* the alternative that was rejected, so a reader who was not there still knows why the rule went this way.

## Verification

Name what was run and its verdict, so the next reader knows which claims rest on a run and which rest on reading. The verdict is the part that keeps: it stays true, while a count like "84 passed" is a fact about one moment that the next commit invalidates.

- `swift test: passed. xcodebuild -scheme App build: succeeded` — the commands and their verdicts
- `The repo passes its own linter: no findings, fences balanced in every file` — what was checked and the verdict
- `Tests: a new case pins the give-up branch` — what was added, by what it pins rather than by how many
- `Not run: no code changed` — when that is the truth, which is a useful thing to say plainly

If a run did not complete, say so. A run that did not finish is void, not a pass.

## Finish the change before writing the message

Everything the change needs is done before the commit: a missing test is written, a false positive is removed, a case the change was meant to cover is covered. The message then describes finished work. Work that belongs to a different change goes to the task tracker, where it can be picked up and closed.

A limit that comes from outside the change — an OS or framework limit, information the program cannot obtain, an upstream API that does not exist — is stated as a fact in the paragraph of the change it limits, with its evidence:

- `The SDK interface does not say which thread calls the delegate, so the norm reports only methods marked @MainActor; checked against the 26.2 SDK headers`

## Where messages go wrong

Each line below states what the message should say instead, and what the failure costs when it says something else:

- The subject names the change, not the file it landed in. A subject that only names a file leaves the log unreadable at a glance, which is the one thing the log is for
- Progress and TODO tracking beyond this commit's own scope goes to the task tracker (see references/task-tracker-integration.md). Git history is immutable, so a status written into it is wrong from the next commit onward
- A Verification line describes a run the session actually performed. A line written from reading instead of running makes every other line in the section doubtful

## Checklist

SKILL.md's Pre-Commit Check gates section *presence*; this checklist gates the phrasing quality only this file defines. Run it on the drafted message:

- [ ] Subject line follows the Subject line section (no scope unless the repository requires one, type by first matching rule, one verb + one object, ≤ 50 characters)
- [ ] The commit is one logical change by the Granularity section; a subject that needs "and" was split
- [ ] Every paragraph whose choice is not obvious carries its *why* (the constraint or the rejected alternative), not a diff narration
- [ ] Verification names the runs and their verdicts in the tool's words, and says plainly when a run did not complete or was not run
- [ ] Everything the change needed was done before the commit, and the body describes finished work
- [ ] A limit stated in the body comes from outside the change (OS, framework, unavailable information) and carries its evidence
- [ ] If the body was skipped (merge/one-liner), confirmed there is genuinely nothing to record — not just a short diff
- [ ] Nothing in the body tracks work beyond this commit's own scope
