#!/usr/bin/env bash
set -euo pipefail

if [ ! -f .claude/agents/reviewer.md ]; then
  echo "::error::.claude/agents/reviewer.md is missing. Copy it from the kit's templates/agents/."; exit 1
fi
model() { sed -n '/^---$/,/^---$/{s/^model:[[:space:]]*//p}' "$1" 2>/dev/null | head -1; }
reviewer=$(model .claude/agents/reviewer.md)
coder=$(model .claude/agents/coder.md)
if [ -z "$reviewer" ] || [ "$reviewer" != "$coder" ]; then
  echo "::error::reviewer.md uses model '${reviewer:-none}' and coder.md uses '${coder:-none}'. Set the same model in both."; exit 1
fi
if ! [[ "$reviewer" =~ ^[A-Za-z0-9._-]+$ ]]; then
  echo "::error::The model name '$reviewer' in reviewer.md is not valid."; exit 1
fi
echo "model=$reviewer" >> "$GITHUB_OUTPUT"

numbers=$(gh pr view "$PR" --repo "$GH_REPO" --json closingIssuesReferences \
  | jq -c --arg prefix "$GITHUB_SERVER_URL/$GH_REPO/issues/" \
    '[.closingIssuesReferences[] | select(.url | ascii_downcase | startswith($prefix | ascii_downcase)) | .number] | sort')
echo "issues=$numbers" >> "$GITHUB_OUTPUT"
rm -f .review-issues.md
if [ "$numbers" = "[]" ]; then
  echo "This pull request closes no issue of this repository." > .review-issues.md
fi
for n in $(jq -r '.[]' <<<"$numbers"); do
  gh issue view "$n" --repo "$GH_REPO" --json number,title,body,labels \
    --jq '"# Issue #\(.number): \(.title)\n\nLabels: \([.labels[].name] | join(", "))\n\n\(.body)\n"' >> .review-issues.md
done
