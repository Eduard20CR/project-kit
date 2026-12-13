#!/usr/bin/env bash
set -euo pipefail

tests=$(gh api "repos/$GH_REPO/contents/.github/workflows/claude-review.yml?ref=$REF" --jq .content \
  | base64 -d | grep -m1 'workflows:' | grep -o '"[^"]*"' | tr -d '"' || true)
in_repo=$(gh workflow list --json name --jq '.[].name')
result=passed
: > tests-failed.md

while IFS= read -r name; do
  [ -n "$name" ] && grep -qxF -- "$name" <<<"$in_repo" || continue

  if [ "$EVENT" = pull_request ]; then
    echo "The review starts when \"$name\" finishes."; result=waiting; break
  fi

  run=$(gh run list --workflow "$name" --commit "$SHA" --event pull_request --limit 1 \
    --json status,conclusion,databaseId,url --jq '.[0] // empty')
  [ -n "$run" ] || continue

  if [ "$(jq -r .status <<<"$run")" != completed ]; then
    echo "\"$name\" is still running."; result=waiting; break
  fi

  case "$(jq -r .conclusion <<<"$run")" in
    success|skipped|neutral) ;;
    cancelled) echo "\"$name\" was cancelled."; result=waiting; break ;;
    *) result=failed
       id=$(jq -r .databaseId <<<"$run")
       echo "- The \"$name\" tests failed: $(jq -r .url <<<"$run"). Read the log with \`gh run view $id --log-failed\`, fix the cause, and never skip or weaken a test. (bug)" >> tests-failed.md ;;
  esac
done <<<"$tests"

if [ "$result" = failed ]; then
  jq -n --argjson pr "$PR" --arg sha "$SHA" --rawfile findings tests-failed.md \
    '{pr: $pr, sha: $sha, issues: null, result: {verdict: "tests_failed", findings: $findings}}' > review.json
fi
echo "result=$result" >> "$GITHUB_OUTPUT"
