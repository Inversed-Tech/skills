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
gh api repos/OWNER/REPO/contents/.maker/run.json -q .path   # prints .maker/run.json, or fails (404)
gh api repos/OWNER/REPO/labels/agent:build -q .name          # prints agent:build, or fails (404)
```

If both print, Maker is set up on the repository. Whether the account is enabled (step 1) and
the App installed (step 2) cannot be seen from outside: a run tells (step 8). If either fails,
follow the steps below. Steps 1 and 2 are once per account (an organization or a user);
the rest are once per repository.

## What you need

- A GitHub repository, in an organization or a personal account, where you are an admin.
- A Claude credential for the agent: a Claude subscription token or an Anthropic API key.
- An OpenAI API key for the reviewer, which is always the other vendor's model. Without it,
  set `"review": {"enabled": false}` in step 4, or every run reports a failed review.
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
https://github.com/apps/inversed-maker, Install. Until step 1 is done, Maker ignores the
account's events. It reads and writes contents, issues and
pull requests, and reads checks, commit statuses and organization members.
Every run mints short-lived tokens from it, limited per step to what that step needs; no
personal token is used.

### 3. Create the labels

Maker is driven by labels. Create them with the skill's script,
[scripts/create-labels.sh](../scripts/create-labels.sh); running it again updates their
descriptions and colors:

```bash
curl -fsSLO https://raw.githubusercontent.com/Inversed-Tech/skills/main/skills/inversed-maker/scripts/create-labels.sh
less create-labels.sh            # read it first: it only runs `gh label create`
bash create-labels.sh OWNER/REPO
```

Or, from an installed copy of the skill (step 7): `.claude/skills/inversed-maker/scripts/create-labels.sh OWNER/REPO`.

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
| `review.auto` | `false` | `true` asks for a review (`agent:review`) of each pull request a person opens as ready, or marks ready; not on later pushes, nor for forks. Add the key, even as `false`, only once Inversed confirms that the deployed Maker has it: an older version refuses the file and blocks the repository's runs |
| `review.autoFix` | `false` | `true`: when a review asked for with `agent:review` (by a person or by `review.auto`) asks for changes, Maker starts a run that makes them, up to `review.rounds`. **Maker then pushes commits to the pull request's branch, a person's included.** The label `agent:no-fix` opts a pull request out; forks are never touched. Add the key, even as `false`, only once Inversed confirms that the deployed Maker has it, as for `review.auto` |
| `review.rounds` | 2 | automatic follow-up runs on a pull request when the reviewer asks for changes (0 to 5); none with the label `agent:no-fix` |
| `review.budgetUsd`, `review.maxTurns` | $2 and 40 turns a review | the reviewer's limits (at most $3 and 200) |
| `maxRunning` | 5 | runs in progress at once (at most 10); the rest wait as `agent:queued` |
| `memoryMb`, `cpus` | 2048, 1 | the sandbox's machine, for a heavier check: memory a multiple of 256 up to 8192, CPUs 1, 2 or 4 |
| `allowedTools` | file tools and every shell command | narrows what the agent may run; the sandbox is the boundary, so this is rarely needed |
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

Add a ruleset that targets only the default branch, requires a pull request and blocks force
pushes. Maker creates and pushes `maker/*` branches and a `maker-state` branch for its records,
so do not restrict branch creation elsewhere. Maker
pushes only to its own `maker/*` branches, and to a pull request's own branch when a run is asked
for there (by a person, or by `review.autoFix`), and never merges; to make that a hard boundary,
require one approving review, which the App cannot give itself.

### 7. Add the skill (optional)

So that the coding agents your team uses (Claude Code, and others that read `.claude/skills`)
know how to hand work to Maker, install this skill in the repository and commit it, for example
for Claude Code and Codex:

```bash
npx skills add Inversed-Tech/skills --skill inversed-maker -a claude-code -a codex -y --copy
```

The Claude Code plugin (`/plugin install inversed --marketplace Inversed-Tech/skills`) and the
other ways are in https://github.com/Inversed-Tech/skills#install. Its `version` shows how far
behind a copy is.

### 8. Try it

Write a small issue with a clear "done" (a bug with its repro and the expected behaviour, and
the test to add), then label it:

```bash
gh issue edit N -R OWNER/REPO --add-label agent:build
```

Within a minute Maker labels it `agent:building` and comments with a link to the run's record.
A few minutes later the issue is `agent:built` with a pull request, reviewed, or Maker replied
with a question; `agent:blocked` comes with the reason, for example a `.maker/run.json` that does
not parse (an unknown key, a wrong type), quoted in the comment. Nothing at all within a few
minutes means step 1 or 2 is missing, or `.maker/run.json` (with `"runner": true`) is not on the
default branch yet.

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
| `agent:no-fix` | | A person's: no review starts a run on this pull request (`review.autoFix`, follow-up rounds) |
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
review are in `.maker/run.json`. When the reviewer asks for changes, up to `review.rounds` (2)
follow-up runs start, each reviewed again: on the defaults, one issue costs at most about
3 × ($5 + $2). With a Claude subscription token, the agent's usage counts
against your plan's limits instead.

## Removing it

Uninstall the App (or remove the repository from it), delete `.maker/`, the `agent:*` labels,
and the `maker-state` and `maker/*` branches. Ask Inversed to remove your account's credentials.
