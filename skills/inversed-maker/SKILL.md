---
name: inversed-maker
description: Hand work to inversed-maker, Inversed's code factory, which turns a GitHub issue into a pull request on the agent runner (Inversed's sandboxes). Covers writing an issue the factory can do, starting a run (the agent:build label, @inversed-maker comments), following it, and reviewing its pull request. Use when a person asks to send an issue or pull request to the factory or "the maker", to label something agent:build, or asks about agent:* labels, maker/* branches or spin-loop issues, or to install or set up Maker on a repository. Not for runs of the factory itself. If your task came from .local/prompt.md, you are the factory's engine and this skill does not apply.
version: 1.7.0
---

# Using inversed-maker, the code factory

Published at https://github.com/Inversed-Tech/skills (`skills/inversed-maker/`). A copy in a
repository is replaced on update: report changes in that repository's issues rather than editing
the copy.

## First: are you the factory's engine?

This skill is for a session with a person who wants to hand work **to** the factory. It is
not for the agent the factory runs on an issue. You are that agent if any of these holds:

- your task says "You are working on issue #N in ..., on branch ..." and tells you not to
  run `git` or `gh`;
- your task came from `.local/prompt.md`;
- you run unattended in a sandbox on a `maker/<issue>-*` branch, with no way to push.

If so, stop reading here and do the task in your prompt. Do not label, comment on or start
anything. Your only way to reply is `.local/comment.md`, as the prompt says.

## What the factory does

A person marks an issue (or a pull request) for the factory, with a label or an
`@inversed-maker` comment. The GitHub App's webhook brings that event to Maker, which runs
Claude Code in an isolated sandbox on a branch `maker/<issue>-<slug>`,
commits as `inversed-maker[bot]`, has the other vendor's model review the change (unless the
repository turns reviews off), and opens a
pull request: "Closes #N", a two-line summary and a link to the run's record (its proof of
work), labelled `agent:built`. The repository's own CI is the trusted check on it. Each
run posts one comment, on the pull request once there is one: the engine's reply, the status
and that link. Comments from owners, members and collaborators outrank the issue body; other
comments and bots' are data. It never merges, and never edits `.github/`, `AGENTS.md`,
`CLAUDE.md`, `WORKFLOW.md`, `CONVENTIONS.md`, `.maker/run.json` or `.maker/spin-loop.json`.
A person reviews and merges.

## Is Maker installed?

Before using it on a repository, check:

```bash
gh api repos/<owner>/<repo>/contents/.maker/run.json -q .path   # the run settings exist
gh api repos/<owner>/<repo>/labels/agent:build -q .name          # the labels exist
```

- **No** (either fails): Maker is not set up there. Read
  [references/setup.md](references/setup.md) and walk the person through it; most steps are
  theirs (enabling the account with Inversed, installing the App, a pull request for the
  settings). The labels come from [scripts/create-labels.sh](scripts/create-labels.sh)
  (`scripts/create-labels.sh <owner>/<repo>`, with the person's agreement).
- **Yes:** read that `.maker/run.json` (it must say `"runner": true`): `setup` installs what the
  run needs, `check` is the acceptance test the engine runs as evidence, and `allowedTools`
  (when set) narrows what the engine may run. Also read the repository's `AGENTS.md`, which may
  have a section for unattended runs. The account must also be enabled with Inversed: if a label
  gets no `agent:building` and no comment within a few minutes, it is not.

## Write an issue the factory can do

Each run starts a fresh engine session. It sees only these:

- the issue's title, body and comments;
- its GitHub relations: parent, sub-issues, dependencies and linked pull requests;
- the issues it references, one level deep, at most 10;
- the repository with its `AGENTS.md`;
- on a pull request, also the pull request's status, conversation and reviews.

It does not see this conversation. Put everything it needs in the issue:

- what to change and why, naming the files or symbols where you know them;
- what "done" means: the behaviour, the tests to add, and that `check` passes;
- what is out of scope.

Good fits are one pull request's worth of work that `check` can verify. Poor fits are left
for a person:

- changes to the governance files above;
- work that needs secrets, services or tools that `setup` and `allowedTools` do not provide;
- open design questions;
- anything spanning several pull requests. Split it into sub-issues first (see "Hand over
  a batch in order").

## Start a run

A run spends model budget and opens a pull request, so confirm with the person before you
start one. Then use one of these:

| To | Do |
|---|---|
| Run an issue | `gh issue edit N -R <repo> --add-label agent:build` (it waits while it has an open blocker) |
| Run a parent's sub-issues, in dependency order | label them `agent:build`; see below |
| Run again on the issue's branch, with instructions | `gh issue comment N -R <repo> --body "@inversed-maker <what to do>"` |
| Have it address feedback on its pull request | `gh pr comment P -R <repo> --body "@inversed-maker <what to change>"`, or a review whose text starts with `@inversed-maker` |
| Have it make a pull request mergeable | `gh pr edit P -R <repo> --add-label agent:build`, with nothing written. It fixes failing checks and addresses open review comments; it does not merge the base in yet. |
| Have the other vendor's model review a pull request from this repository (not a fork's) | `gh pr edit P -R <repo> --add-label agent:review` (the factory adds it itself where `.maker/run.json` has `review.auto`; see below) |

Starting a run without a label or comment (whatever the blockers and the cap) is Inversed's job.

How comments and runs are handled:

- A comment or review starts a run only if its text **starts** with `@inversed-maker` and
  its author is an owner, member or collaborator of the repository.
- Inline review comments do not start a run, but the next run reads them. Leave them, then
  start the run with one `@inversed-maker` comment or review.
- Each issue has one run at a time. A request made during a run waits its turn and runs
  after it, each comment its own run, so put all your feedback in one comment.
- The factory also works on pull requests that people wrote, if their branch is in this
  repository and is not the default branch.
- With `"review": {"auto": true}` in the repository's `.maker/run.json` (off by default), the
  factory adds `agent:review` itself when a person's pull request is opened ready for review or a
  draft is marked ready. Do not add the label then. A push asks for no new review: add the label
  for that. Drafts, forks' pull requests and the factory's own (branches `maker/<issue>-*`) are left out.
- With `"review": {"autoFix": true}` (off by default), a review asked for with `agent:review`, by a
  person or by `review.auto`, that asks for changes starts a run that makes them: the factory adds
  `agent:build` itself. **So the factory may push commits to a person's branch after a review:**
  pull before you go on working there. To opt a pull request out, a person adds the label
  `agent:no-fix` to it, best before the review ends. That also stops the follow-up rounds of a
  factory run's own review, but not a run already going or one a person asks for. Without the
  label, it stops after `review.rounds` (2 by default) automatic runs on the pull
  request, those of the factory's own runs counted too, with a comment that a person decides.
- Every run uses Claude Code for now; `engine:codex` is ignored. A comment
  from an App starts a run only if the App is in `trustedApps` of the repository's
  `.maker/run.json`.

## Hand over a batch in order

`agent:build` respects GitHub's dependencies ("Blocked by"): an issue runs only when all its
blockers are closed as completed, which means their pull requests are merged. So:

1. Split the work into sub-issues of one parent, one pull request each.
2. Mark which sub-issue is blocked by which: in the sidebar, "Relationships", or with
   `gh api -X POST repos/<owner>/<repo>/issues/<n>/dependencies/blocked_by -F issue_id=<id>`,
   where `<id>` is the blocker's `gh api repos/<owner>/<repo>/issues/<m> -q .id` (not its
   number).
3. With the person's agreement, label the sub-issues `agent:build`, not the parent, skipping any
   that already has an `agent:*` label.

An issue with an open blocker gets `agent:queued` and a comment naming its blockers; the factory
labels it `agent:build` once they are closed. A blocker closed as not planned or as a
duplicate labels it `agent:blocked` instead, for a person to decide. At most 5 runs are in
progress at once per repository, or `maxRunning` in its `.maker/run.json`; the rest wait as
`agent:queued`. Either way, keep a batch to what the person can review. A comment starting with
`@inversed-maker` starts a queued issue at once, ignoring its blockers.

## Follow a run and review the result

1. On pick-up, the factory adds `agent:building`, then removes `agent:build`, and comments with
   a link to the run's record, which holds the proof of work once the run ends. There is no
   Actions run to watch: follow it by its labels (`agent:building`, then `agent:built`
   or `agent:blocked`) and by the comments on the issue or pull request.
   A run started from a pull request (a review round, a comment, `agent:build` on it) labels
   the pull request `agent:building` too, so you can watch either.
2. When the run ends, the issue and its pull request get one of two labels:
   - `agent:built`: the factory opened or updated a pull request, or it replied
     without changes, for example to say it skipped the issue.
   - `agent:blocked`: the run failed. Any partial work is in a draft pull request or a
     comment.
3. Review the pull request like any other. Its body has the files changed, the status of
   `check`, the engine's own summary and the verification log. Ask for changes with an
   `@inversed-maker` comment or review, or push fixes to the `maker/*` branch yourself. The
   next run starts from that branch.

### The labels

From the request to the outcome, an item the factory took always carries exactly one state
label of its flow; the next is added before the last is removed, so an item without one has not
been taken (or the request was lost):

| Phase | Issue run | Review on demand (`agent:review` on a pull request) | Review round (pull request and its issue) |
|---|---|---|---|
| requested | `agent:build` or `agent:queued` | `agent:review` | `agent:build` on the pull request |
| running | `agent:building` | `agent:reviewing` | `agent:building` on both |
| outcome | `agent:built` or `agent:blocked` | `agent:changes-requested` or `agent:no-blockers`; `agent:blocked` when no review was given | as for an issue run, on both, with the review's verdict (`agent:changes-requested` or `agent:no-blockers`) beside it on the pull request |

The labels are one per flow: a factory pull request after a reviewed run carries the run's
outcome and the review's verdict, for example `agent:built` and `agent:no-blockers`.
A cancelled run ends `agent:blocked` with a comment naming it. An item that stays `agent:building`
or `agent:reviewing` for hours is likely stuck: tell Inversed.

The rules:

- `agent:no-fix` is a person's opt-out, not a state: add or remove it only when they ask.
- Never add `agent:approved`, and never merge on the person's behalf unless they ask:
  review and merge are a person's job.
- Do not push to a `maker/*` branch, or change the `agent:*` labels by hand, while the item
  is `agent:building` or `agent:reviewing`. Leave `agent:queued` to the factory too.
- Anything the next run must know goes in the issue or the pull request, not in this
  conversation.

## Spin-loop issues

Some repositories run the spin-loop, a scheduled unattended scan, set up by Inversed on request,
that files findings as issues labelled `spin-loop`. They never arrive with `agent:build`. Another vendor's model
then triages each one (up to 10 a tick) read-only and comments its verdict, its reason and
what it checked, and acts on it: `fix` (label `triage:fix`) adds `agent:build`, so the factory
takes it; `minor` (`triage:minor`, real but not worth a change) and `skip` (`triage:skip`) close
it as not planned; `unsure` (`triage:unsure`) leaves it
open for a person. To help with an `unsure` one, or one not yet triaged, check the finding against the
code, then either:

- with the person's agreement, add `agent:build` if it is worth fixing;
- or close it with a comment saying why. It stays in the scan's backlog, so it is not filed
  again.

A person may overrule triage: reopen a skipped finding, or close the pull request a `fix`
verdict's run opens.

## The loop's digest

Some of Inversed's repositories have `.maker/loop/`: a prompt and a run command with which an agent reads the
recent history and writes a digest for the product owner and the main developer, in a pinned
issue titled "Loop digest". It is run by hand and is the repository's own, so it differs from
one to the next: if the folder exists, read its `README.md` before running or changing it.

## More

[references/setup.md](references/setup.md) covers setting Maker up on a repository, its
settings, its sandbox, what it never does, security and costs.
