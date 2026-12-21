# Inversed skills

Agent skills for installing and using Inversed's products. A skill is a folder with a
`SKILL.md` (and sometimes `references/`) that coding agents such as Claude Code load when a task
calls for it.

| Skill | For |
|---|---|
| [inversed-maker](skills/inversed-maker/SKILL.md) | Handing GitHub issues to Maker, Inversed's code factory, which turns an issue into a reviewed pull request; and [setting Maker up](skills/inversed-maker/references/setup.md) on a repository |

## Install

### Claude Code: the plugin

This repository is a Claude Code plugin marketplace. In a session:

```
/plugin install inversed --marketplace Inversed-Tech/skills
```

Or in two steps (any version of Claude Code), or from a shell with `claude plugin ...`:

```
/plugin marketplace add Inversed-Tech/skills
/plugin install inversed@inversed
```

The skill is then `/inversed:inversed-maker`. Updates come with `/plugin marketplace update inversed`.
For a whole team, commit this to the repository's `.claude/settings.json`, and each person
accepts the plugin when they trust the folder:

```json
{
  "extraKnownMarketplaces": {
    "inversed": { "source": { "source": "github", "repo": "Inversed-Tech/skills" } }
  },
  "enabledPlugins": { "inversed@inversed": true }
}
```

### Claude Code, Codex, Cursor and others: the `skills` CLI

The [`skills` CLI](https://github.com/vercel-labs/skills) (Node 22 or later) puts the skill where
each agent looks for it: `.claude/skills/` for Claude Code, `.agents/skills/` for Codex, Cursor
and others.

```bash
npx skills add Inversed-Tech/skills --skill inversed-maker                # this repository, choose the agents
npx skills add Inversed-Tech/skills --skill inversed-maker -a claude-code -a codex -y --copy
npx skills add Inversed-Tech/skills --skill inversed-maker -g             # for yourself, every repository
```

Commit what it wrote to share the skill with the repository (`--copy` writes files rather than
links). `npx skills update` brings it up to date.

### Codex, by hand

Codex loads skills from `.agents/skills/` in the repository and `~/.agents/skills/` for you.
Inside Codex, the built-in `$skill-installer` can also install it: ask it for the
`skills/inversed-maker` skill from https://github.com/Inversed-Tech/skills.

### Any agent, by hand: copy the folder

From the repository's root (use `.agents/skills` for Codex, or `~/.claude/skills` for yourself):

```bash
tmp=$(mktemp -d)
git clone --depth 1 https://github.com/Inversed-Tech/skills "$tmp"
mkdir -p .claude/skills
rm -rf .claude/skills/inversed-maker
cp -R "$tmp/skills/inversed-maker" .claude/skills/
rm -rf "$tmp"
git add .claude/skills/inversed-maker
```

Run the same again to update it. The skill's `version`, in its front matter, shows how far
behind a copy is.

## Changes

The skills are written and versioned with the products they describe, and copied here on each
release; a pull request here is welcome but may be overwritten. Report problems in this
repository's issues.
