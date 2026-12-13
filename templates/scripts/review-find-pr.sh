#!/usr/bin/env bash
set -euo pipefail
out() { echo "$1" >> "$GITHUB_OUTPUT"; }

PR=${PR:-$(gh api "repos/$GH_REPO/commits/$SHA/pulls" --jq '.[0].number // empty')}
if [ -z "$PR" ]; then
  echo "No pull request for $SHA."; out go=no; exit 0
fi

pr=$(gh api "repos/$GH_REPO/pulls/$PR")
if [ "$(jq -r '.state == "open" and .draft == false and .head.sha == env.SHA' <<<"$pr")" != true ]; then
  echo "Pull request #$PR is closed, a draft, or has a newer commit."; out go=no; exit 0
fi

jq -n --argjson pr "$PR" --arg sha "$SHA" '{pr: $pr, sha: $sha}' > target.json
out go=yes; out "pr=$PR"; out "sha=$SHA"; out "base=$(jq -r .base.ref <<<"$pr")"
