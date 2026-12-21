# Setting up Maker on a repository

Maker (inversed-maker) is Inversed's code factory. You mark a GitHub issue, and Maker has an
agent (Claude Code) write the change in an isolated sandbox, has a model from another vendor
(OpenAI's Codex) review it, and opens a pull request. A person reviews and merges; Maker never
merges.

This guide is for the owner of a repository who wants to use Maker. It is in beta: write to
Inversed before you start, since your account must be enabled first (step 1).

## Is Maker installed?

Run these, with `OWNER/REPO` your repository:

```bash
gh api repos/OWNER/REPO/contents/.maker/run.json -q .path   # prints .maker/run.json
gh label list -R OWNER/REPO --search agent:build             # lists agent:build (and agent:building, agent:built)
```

If both answer, Maker is set up on the repository; the last check is a run (step 8). If either
fails, follow the steps below. Steps 1 and 2 are once per account (an organization or a user);
the rest are once per repository.

## What you need

- A GitHub repository, in an organization or a personal account, where you are an admin.
- A Claude credential for the agent: a Claude subscription token or an Anthropic API key.
- An OpenAI API key for the reviewer, which is always the other vendor's model. Without it,
  runs still work but their review fails.
- The `gh` CLI, signed in, for the commands below.

## Steps

### 1. Have Inversed enable your account

Maker runs for the accounts Inversed has configured, each with its own model credentials, and
ignores every other account: no comment, no run, no cost, even if the App is installed. Give
Inversed, through the channel they agree with you and never in an issue, a pull request or a
commit:

| Credential | How to get it | Used for |
|---|---|---|
| `CLAUDE_CODE_OAUTH_TOKEN` | `claude setup-token` on your machine (a Claude Pro or Max subscription) | the agent; used before an API key when you give both |
| or `ANTHROPIC_API_KEY` | https://console.anthropic.com, API keys | the agent |
| `OPENAI_API_KEY` | https://platform.openai.com, API keys | the reviewer |

The usage is billed to these credentials: your subscription's limits, or your API accounts.
Inversed stores them as secrets and never prints them. To rotate or revoke one, revoke it at the
vendor and send the new one.

### 2. Install the GitHub App

Install the `inversed-maker` App on the account and choose the repositories it may work on:
https://github.com/apps/inversed-maker. It reads and writes contents, issues and pull requests.
Every run mints short-lived tokens from it, limited per step to what that step needs; no
personal token is used.

### 3. Create the labels

Maker is driven by labels. Create them once (running it again updates the descriptions and
colors):

```bash
repo=OWNER/REPO   # your repository
while IFS='|' read -r name color desc; do
  gh label create "$name" -R "$repo" --color "$color" --description "$desc" --force
done <<'LABELS'
agent:build|0052cc|Requested: the factory may pick this up
agent:queued|c5def5|Requested: waits for its blockers or a free slot; the factory starts it
agent:review|1d76db|Requested: the factory reviews this pull request
agent:building|5319e7|Running: a factory run is working on this item
agent:reviewing|8a63d2|Running: the factory's reviewer is reviewing this pull request
agent:built|fbca04|Outcome: the run ended; its work awaits a person
agent:blocked|b60205|Outcome: the factory could not finish; a person decides
agent:changes-requested|e99695|Outcome: the factory's reviewer asked for changes
agent:no-blockers|c2e0c6|Outcome: the factory's reviewer found nothing blocking
agent:approved|0e8a16|A person approved this for merge; never set by the factory
engine:codex|bfd4f2|Run this issue with Codex
engine:claude|bfd4f2|Run this issue with Claude Code
dependencies|d4c5f9|The branch changes dependency files; needs a second approval
triage:fix|c2e0c6|Triage found this spin-loop finding real and worth fixing; agent:build added
triage:minor|f9d0c4|Triage found this spin-loop finding real but minor; closed as not planned
triage:skip|ededed|Triage found this spin-loop finding not worth fixing; closed as not planned
triage:unsure|fef2c0|Triage could not settle this spin-loop finding; a person decides
LABELS
```

### 4. Add `.maker/run.json`

This file opts the repository in and says how to prepare and check a change. Add it to the
default branch by pull request:

```json
{
  "runner": true,
  "setup": "npm ci",
  "check": "npm run check",
  "registries": ["registry.npmjs.org"]
}
```

| Key | Meaning |
|---|---|
| `runner` | `true`: the opt-in. Without the file, or without this, Maker does nothing here. |
| `setup` | Installs what the work needs, before the agent starts. 9 minutes at most. It may reach GitHub, npm and the hosts in `registries`. |
| `check` | The acceptance test the agent runs as evidence: the cheapest command that is still meaningful (lint, types, unit tests). Your CI on the pull request stays the trusted check. |
| `registries` | Extra hosts `setup` may download from, such as `pypi.org` and `files.pythonhosted.org`. At most 20 host names. |

Optional keys:

| Key | Default | Meaning |
|---|---|---|
| `budgetUsd`, `maxTurns` | $5 and 100 turns a run | the agent's limits per run (at most $10 and 200) |
| `review.enabled` | `true` | `false` opens pull requests without a review; `agent:review` still works |
| `review.rounds` | 2 | automatic follow-up runs when the reviewer asks for changes (0 to 5) |
| `review.budgetUsd`, `review.maxTurns` | $2 and 40 turns a review | the reviewer's limits |
| `maxRunning` | 5 | runs in progress at once (at most 10); the rest wait as `agent:queued` |
| `memoryMb`, `cpus` | 2048, 1 | the sandbox's machine, for a heavier check |
| `allowedTools` | every tool | narrows what the agent may run; the sandbox is the boundary, so this is rarely needed |
| `trustedApps` | none | bot logins (`name[bot]`) whose `@inversed-maker` comments may start runs |

Fit `setup` and `check` to the sandbox:

- It is a Debian image with Node 24, git and curl, run as an unprivileged user with no sudo, so
  nothing can be installed with apt. There is no Python, no compiler toolchain, no browser and
  no database service.
- A tool the image lacks is installed per user inside `setup`, from the registries: pnpm with
  `npx -y pnpm@<version> install --frozen-lockfile`; a Python or other runtime with uv or mise,
  with their download hosts in `registries`.
- During the agent's session (30 minutes) only the model's API is reachable, so `check` cannot
  download anything. Keep browser and database tests in your CI.

### 5. Add `AGENTS.md`

A file at the root, about 50 to 100 lines, that the agent reads first: how to run the check, the
layout, the conventions, and what not to touch. Keep it in agreement with `check`. Link to
deeper docs rather than repeating them.

### 6. Protect the default branch

Add a ruleset on the default branch that requires a pull request and blocks force pushes. Maker
pushes only to its own `maker/*` branches and never merges; to make that a hard boundary,
require one approving review, which the App cannot give itself.

### 7. Add the skill (optional)

So that the coding agents your team uses (Claude Code, and others that read `.claude/skills`)
know how to hand work to Maker, copy `skills/inversed-maker/` from
https://github.com/Inversed-Tech/skills into the repository as `.claude/skills/inversed-maker/`
and commit it. Copy it again to update it; its `version` shows how far behind a copy is.

### 8. Try it

Write a small issue with a clear "done" (a bug with its repro and the expected behaviour, and
the test to add), then label it:

```bash
gh issue edit N -R OWNER/REPO --add-label agent:build
```

Within a minute Maker labels it `agent:building` and comments with a link to the run's record.
A few minutes later the issue is `agent:built` with a pull request, reviewed, or Maker replied
with a question; `agent:blocked` comes with the reason. Nothing at all within a few minutes
means step 1 or 2 is missing.

## Using it

The skill's `SKILL.md`, beside this file, covers writing an issue Maker can do, starting runs
(`agent:build`, `@inversed-maker` comments, `agent:review`), batches in dependency order,
following a run and reviewing its pull request.

| Label | Phase | Meaning |
|---|---|---|
| `agent:build` | requested | Maker may pick this up (on a pull request: make it mergeable) |
| `agent:queued` | requested | Waits for its blockers or a free slot; Maker starts it |
| `agent:review` | requested | Review this pull request with the other vendor's model |
| `agent:building` | running | A run is working on this item |
| `agent:reviewing` | running | The reviewer is reviewing this pull request |
| `agent:built` | outcome | The run ended; its work awaits a person |
| `agent:blocked` | outcome | Maker could not finish; a person decides |
| `agent:changes-requested` | outcome | The reviewer asked for changes |
| `agent:no-blockers` | outcome | The reviewer found nothing blocking |
| `agent:approved` | | A person's; Maker never sets it |

## What Maker never does

- Merge, approve, or push to the default branch.
- Change `.github/`, `AGENTS.md`, `CLAUDE.md`, `WORKFLOW.md`, `CONVENTIONS.md`,
  `.maker/run.json` or `.maker/spin-loop.json`: a change to them is reverted before the commit.
- Act on comments from people outside the repository: only owners, members and collaborators
  (and the Apps in `trustedApps`) start runs, and their comments outrank the issue's text.
  Other comments are read as data.
- Work on a branch from a fork.

## Security and data

- The agent and the reviewer run in an isolated microVM per run. During a session, the model
  credential of the account is in that sandbox, and code the repository runs there (its
  dependencies, its tests) could read it. Use credentials you can rotate, and repositories
  whose dependencies you trust.
- Your code, issues and comments are sent to Anthropic and OpenAI under the terms of the
  credentials you gave.
- Commits are by `inversed-maker[bot]`, with a `Co-Authored-By` line naming the agent. Each run
  leaves a record (the check's status, the agent's turns and cost, its summary) on the
  repository's `maker-state` branch, linked from its comment.
- A change to the manifests and lockfiles is flagged in the pull request, and labelled
  `dependencies` when the repository has that label.

## Costs

The model usage is billed to your credentials. A small issue takes a few minutes and, on API
keys, typically $0.20 to $2 for the agent and less for the review; the limits per run and per
review are in `.maker/run.json`. With a Claude subscription token, the agent's usage counts
against your plan's limits instead.

## Removing it

Uninstall the App (or remove the repository from it), and delete `.maker/` and the `agent:*`
labels. Ask Inversed to remove your account's credentials.
