# Resumption Workflow

## The problem this solves

Sessions get interrupted: API disconnects, agent stalls, context resets, or simply a new session picking up where a previous one left off. Without a deliberate entry point, resuming means re-scanning the codebase and re-deriving state from scratch — expensive, and error-prone (easy to redo already-finished work, or to miss what the task still needs).

## The entry point: the last commit and the tracker

Before doing anything else, read the last completed commit and the latest comment on the task in the tracker:

```
git log -1
git show <hash>   # what changed, and how it was verified
```

The commit says what is done and what that rests on: the change it describes was finished before it was committed (see references/commit-messages.md). The tracker comment (see references/task-tracker-integration.md) says what the larger task still needs and what is next across commits. Together they are the starting instruction.

## Why this is cheap

This works because commit messages and tracker comments are written *as* resumption points from the start — the cost of this workflow is proportional to how disciplined those artifacts were kept, not to the size of the codebase. Two lookups replace a re-investigation.

## Where resumptions go wrong

Each line states the move that works, and what it replaces:

- The last commit and the tracker's latest comment are read first, and they usually answer the question on their own. A full re-scan or re-audit ahead of that spends the session's opening minutes re-deriving something already written down
- A problem found while resuming is fixed in the work being resumed, and the next commit describes it as finished
- An older commit message that lists unfinished items is checked against the code, and what the code still needs is finished

## Checklist

Run before starting any post-interruption work:

- [ ] `git log -1` / `git show` run and the last completed commit read *before* any codebase scanning or auditing
- [ ] The tracker's latest comment on the task read before starting new work
- [ ] Work resumes from what the commit and the tracker comment show as next
- [ ] Any problem found while resuming is fixed in the work
