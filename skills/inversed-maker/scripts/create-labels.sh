#!/usr/bin/env bash
# Create Maker's labels on a repository, or bring their descriptions and colors up to date.
# Usage: create-labels.sh <owner>/<repo>
# Needs the gh CLI, signed in with write access to the repository. Safe to run again.
set -euo pipefail
repo="${1:?usage: create-labels.sh <owner>/<repo>}"

while IFS='|' read -r name color desc; do
  gh label create "$name" -R "$repo" --color "$color" --description "$desc" --force >/dev/null
  echo "label $name"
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
agent:no-fix|d4c5f9|Set by people: no review starts a fix run on this pull request
agent:approved|0e8a16|A person approved this for merge; never set by the factory
engine:codex|bfd4f2|Reserved: run this issue with Codex (ignored for now)
engine:claude|bfd4f2|Reserved: run this issue with Claude Code (ignored for now)
dependencies|d4c5f9|The branch changes dependency files; needs a second approval
triage:fix|c2e0c6|Triage found this spin-loop finding real and worth fixing; agent:build added
triage:minor|f9d0c4|Triage found this spin-loop finding real but minor; closed as not planned
triage:skip|ededed|Triage found this spin-loop finding not worth fixing; closed as not planned
triage:unsure|fef2c0|Triage could not settle this spin-loop finding; a person decides
LABELS
