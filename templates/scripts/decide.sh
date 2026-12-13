#!/usr/bin/env bash
set -euo pipefail

find_pull_request() {
  if [ "$RUN_EVENT" = workflow_run ]; then
    if [ ! -f target.json ]; then echo "The review did not run for a pull request."; exit 0; fi
    PR=$(jq -r .pr target.json); SHA=$(jq -r .sha target.json)
  else
    PR=${PR_FROM_EVENT:-$(gh api "repos/$GH_REPO/commits/$SHA/pulls" --jq '.[0].number // empty')}
  fi
  if [ -z "$PR" ]; then echo "No pull request for $SHA."; exit 0; fi
  pr_json=$(gh api "repos/$GH_REPO/pulls/$PR")
  if [ "$(jq -r .state <<<"$pr_json")" != open ] || [ "$(jq -r .head.sha <<<"$pr_json")" != "$SHA" ]; then
    echo "Pull request #$PR is closed or has newer commits; their own review decides."
    exit 0
  fi
  if gh api "repos/$GH_REPO/issues/$PR/comments" --paginate \
       --jq '.[] | select(.user.login == "github-actions[bot]") | .body | split("\n")[0]' \
       | grep -qxF -- "<!-- claude-review: fix sha=$SHA -->"; then
    echo "This commit was already sent back to the coder."
    exit 0
  fi
  AUTHOR=$(jq -r .user.login <<<"$pr_json")
  BRANCH=$(jq -r .head.ref <<<"$pr_json")
  BASE=$(jq -r .base.ref <<<"$pr_json")
  CHANGED_LINES=$(jq '.additions + .deletions' <<<"$pr_json")
}

read_rules() {
  config=$(gh api "repos/$GH_REPO/contents/.claude/pipeline.yml?ref=$BASE" --jq .content 2>/dev/null | base64 -d 2>/dev/null | yq -o=json '.' 2>/dev/null || true)
  [ -n "$config" ] || config='{}'
  MODE=$(jq -r '.auto_merge | if . == true then "on" elif . == null or . == false then "off" else . end' <<<"$config")
  MAX_LINES=$(jq -r '.max_lines // 300' <<<"$config")
  mapfile -t PROTECTED < <(jq -r '(.protected_paths // [])[]' <<<"$config")
}

read_review() {
  RESULT='{}'
  if [ -f review.json ] && [ "$(jq -r .sha review.json)" = "$SHA" ]; then
    RESULT=$(jq -c .result review.json)
  elif [ "$CONCLUSION" != failure ] && [ "$CONCLUSION" != timed_out ]; then
    echo "The review did not run (conclusion: $CONCLUSION)."
    exit 0
  fi
  VERDICT=$(jq -r '.verdict // empty' <<<"$RESULT")
  jq -r '.findings // "No findings."' <<<"$RESULT" > findings.md
  jq -r '.goal // empty' <<<"$RESULT" > goal.md

  ISSUES=$(gh pr view "$PR" --json closingIssuesReferences \
    | jq -c --arg prefix "$GITHUB_SERVER_URL/$GH_REPO/issues/" \
      '[.closingIssuesReferences[] | select(.url | ascii_downcase | startswith($prefix | ascii_downcase)) | .number] | sort')
  REVIEWED_ISSUES=$(jq -c '.issues // null' review.json 2>/dev/null || echo null)
  goal_missed=false
  if [ "$VERDICT" != tests_failed ] && [ "$ISSUES" != "[]" ] && [ "$(jq -r '.goal_met // false' <<<"$RESULT")" != true ]; then goal_missed=true; fi
}

look_for_weakened_tests() {
  tampered=false
  [ "$(jq -r '.tests_weakened // false' <<<"$RESULT")" = true ] && tampered=true
  tamper_re='\.(skip|only)\(|\b(xit|xdescribe|xtest|fit|fdescribe)\(|@(Disabled|Ignore)\b|pytest\.mark\.(skip|xfail)|unittest\.skip|t\.Skip\(|eslint-disable|@ts-(ignore|nocheck|expect-error)|#[[:space:]]*(noqa|type:[[:space:]]*ignore|pragma: no cover)|#\[ignore\]|passWithNoTests'
  DIFF=$(gh pr diff "$PR")
  ADDED=$(grep -E '^\+' <<<"$DIFF" | grep -v '^+++' || true)
  if grep -Eq "$tamper_re" <<<"$ADDED"; then tampered=true; fi
  FILES=$(gh api "repos/$GH_REPO/pulls/$PR/files" --paginate --jq '.[] | .filename, (.previous_filename // empty)')
  REMOVED=$(gh api "repos/$GH_REPO/pulls/$PR/files" --paginate --jq '.[] | select(.status == "removed") | .filename')
  if grep -Eiq '(^|/)(tests?|__tests__|specs?)/|[._-](test|spec)s?\.' <<<"$REMOVED"; then tampered=true; fi
}

send_back_to_coder_if_needed() {
  if [ -z "$state" ] && { [ "$VERDICT" = fix ] || [ "$VERDICT" = tests_failed ] || [ "$tampered" = true ] || [ "$goal_missed" = true ]; }; then
    if [ "$tampered" = true ]; then
      [ "$(cat findings.md)" != "No findings." ] || : > findings.md
      printf '\n- Tests or checks were skipped, disabled, deleted or loosened. Make them pass for real instead. (security)\n' >> findings.md
    fi
    if [ "$goal_missed" = true ]; then
      [ "$(cat findings.md)" != "No findings." ] || : > findings.md
      printf '\n- It does not yet do everything its issue asks, or it does more than that: see Goal below. Do what is missing and take out what the issue does not ask for. (bug)\n' >> findings.md
    fi
    rounds=$(gh api "repos/$GH_REPO/issues/$PR/comments" --paginate \
      --jq '.[] | select(.user.login == "github-actions[bot]") | select(.body | startswith("<!-- claude-review: fix")) | .id' | wc -l)
    if [ "$rounds" -lt 3 ]; then
      state=fix
      title="Needs fix (round $((rounds + 1)) of 3)"
      [ "$VERDICT" != tests_failed ] || title="Tests failed, so it was not reviewed (round $((rounds + 1)) of 3)"
    else
      state=human
      reasons+=("It still has problems after 3 fix rounds.")
    fi
  fi
}

check_merge_rules() {
    for n in $(jq -r '.[]' <<<"$ISSUES"); do
      if gh issue view "$n" --json labels --jq '.labels[].name' | grep -qx 'risk:high'; then
        reasons+=("Its issue #$n is marked risk:high, so it always needs you.")
      fi
    done
    if [ "$ISSUES" = "[]" ]; then
      reasons+=("It closes no issue, so there is no goal to check it against.")
    elif [ "$REVIEWED_ISSUES" != "$ISSUES" ]; then
      reasons+=("The issues it closes changed after the review, so the review checked a different goal.")
    fi
    if [[ "$BRANCH" =~ ^task/([0-9]+)$ ]] && ! jq -e --argjson n "${BASH_REMATCH[1]}" 'index($n) != null' <<<"$ISSUES" >/dev/null; then
      reasons+=("Its branch is $BRANCH, but it does not close #${BASH_REMATCH[1]}.")
    fi
    [ "$(jq -r '.evidence_ok // false' <<<"$RESULT")" = true ] || reasons+=("The description does not show the verification evidence.")
    [ "$(jq -r '.sensitive | if . == null then true else . end' <<<"$RESULT")" = false ] || reasons+=("The review says it touches sensitive logic (auth, payments, data or infrastructure).")
    [ "$CHANGED_LINES" -le "$MAX_LINES" ] || reasons+=("It changes $CHANGED_LINES lines; the limit is $MAX_LINES.")
    hits=()
    while IFS= read -r file; do
      [ -n "$file" ] || continue
      for pattern in "${PROTECTED[@]}"; do
        if [[ "$file" == $pattern ]]; then hits+=("$file"); break; fi
      done
    done <<<"$FILES"
    [ "${#hits[@]}" -eq 0 ] || reasons+=("It changes protected paths: $(printf '%s, ' "${hits[@]:0:5}" | sed 's/, $//').")
}

wait_for_ci() {
    for _ in $(seq 1 60); do
      runs=$(gh api "repos/$GH_REPO/commits/$SHA/check-runs?per_page=100" --jq '[.check_runs[] | select(.name != "Claude review")]')
      [ "$(jq '[.[] | select(.status != "completed")] | length' <<<"$runs")" -eq 0 ] && break
      sleep 30
    done
    if [ "$(jq length <<<"$runs")" -eq 0 ]; then
      reasons+=("No CI checks ran on it, so its tests are not proven.")
    elif [ "$(jq '[.[] | select(.status != "completed" or (.conclusion | IN("success", "skipped", "neutral") | not))] | length' <<<"$runs")" -gt 0 ]; then
      reasons+=("Not all of its CI checks passed.")
    fi
}

choose_outcome() {
    if [ "${#reasons[@]}" -gt 0 ]; then state=human
    elif [ "$MODE" = on ]; then state=merge
    elif [ "$MODE" = shadow ]; then state=shadow
    else state=human; reasons+=("It passed every rule, but automatic merge is off in .claude/pipeline.yml.")
    fi
}

write_comment() {
  case "$state" in
    human)  label=needs-human; title="Needs you" ;;
    shadow) label=would-auto-merge; title="Would merge on its own (shadow mode)"
            reasons+=("It passed every rule. To let pull requests like this merge on their own, set auto_merge: on in .claude/pipeline.yml.") ;;
    merge)  label=""; title="Merged on its own: it passed every rule" ;;
    fix)    label=needs-fix ;;
  esac

  {
    echo "<!-- claude-review: $state sha=$SHA -->"
    echo "## Claude review: $title"
    echo
    for reason in "${reasons[@]}"; do echo "- $reason"; done
    [ "${#reasons[@]}" -eq 0 ] || echo
    if [ -s goal.md ]; then
      echo "### Goal"
      echo
      cat goal.md
      echo
    fi
    echo "### Findings"
    echo
    cat findings.md
  } > comment.md
}

apply_outcome() {
  for old in needs-fix needs-human would-auto-merge; do
    gh pr edit "$PR" --remove-label "$old" >/dev/null 2>&1 || true
  done
  if [ "$state" = merge ]; then
    if err=$(gh pr merge "$PR" --squash --match-head-commit "$SHA" 2>&1); then
      gh pr comment "$PR" --body-file comment.md
      exit 0
    fi
    state=human; label=needs-human
    sed -i "1s/.*/<!-- claude-review: human sha=$SHA -->/; 2s/.*/## Claude review: Needs you/" comment.md
    printf '\nIt passed every rule, but GitHub refused the merge:\n\n```\n%s\n```\n' "$err" >> comment.md
  fi
  gh pr comment "$PR" --body-file comment.md
  gh pr edit "$PR" --add-label "$label"
  if [ "$state" != fix ]; then gh pr edit "$PR" --add-assignee "$AUTHOR"; fi
}

find_pull_request
read_rules
read_review
reasons=()
state=""
if [ -z "$VERDICT" ]; then
  state=human
  reasons+=("The review did not finish, so nothing was checked.")
fi
look_for_weakened_tests
send_back_to_coder_if_needed
if [ -z "$state" ]; then
  check_merge_rules
  wait_for_ci
  choose_outcome
fi
write_comment
apply_outcome
