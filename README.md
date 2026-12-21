# Inversed skills

Agent skills for installing and using Inversed's products. A skill is a folder with a
`SKILL.md` (and sometimes `references/`) that coding agents such as Claude Code load when a task
calls for it.

| Skill | For |
|---|---|
| [inversed-maker](skills/inversed-maker/SKILL.md) | Handing GitHub issues to Maker, Inversed's code factory, which turns an issue into a reviewed pull request; and [setting Maker up](skills/inversed-maker/references/setup.md) on a repository |

## Install a skill in a repository

From the repository's root, so that everyone who opens it gets the skill:

```bash
tmp=$(mktemp -d)
git clone --depth 1 https://github.com/Inversed-Tech/skills "$tmp"
mkdir -p .claude/skills
rm -rf .claude/skills/inversed-maker
cp -R "$tmp/skills/inversed-maker" .claude/skills/
rm -rf "$tmp"
git add .claude/skills/inversed-maker
```

Then commit it in a pull request. Run the same again to update it; the skill's `version`, in
its front matter, shows how far behind a copy is. For yourself only, copy it to
`~/.claude/skills/` instead.

## Changes

The skills are written and versioned with the products they describe, and copied here on each
release; a pull request here is welcome but may be overwritten. Report problems in this
repository's issues.
