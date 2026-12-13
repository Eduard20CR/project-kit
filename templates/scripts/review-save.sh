#!/usr/bin/env bash
set -euo pipefail

for secret in "$S1" "$S2"; do
  if [ -n "$secret" ] && grep -qF -- "$secret" <<<"$RESULT"; then
    echo "The result contains a secret, so it is not saved." >&2; exit 1
  fi
done

jq -e . <<<"$RESULT" >/dev/null
jq -n --argjson pr "$PR" --arg sha "$SHA" --argjson issues "$ISSUES" --argjson result "$RESULT" \
  '{pr: $pr, sha: $sha, issues: $issues, result: $result}' > review.json
