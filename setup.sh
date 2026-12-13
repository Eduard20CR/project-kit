#!/usr/bin/env bash
# Adds the project kit to a repo. Run it from the root of that repo:
#
#   path/to/project-kit/setup.sh
#
# Safe to run again: it skips what is already there, and asks before it
# replaces a file of yours. It never touches secrets, .env files or the
# repo's settings, and it does not commit. At the end it lists what is
# still yours to do.

set -euo pipefail

KIT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
T="$KIT/templates"
TODO=()

say()  { printf '%s\n' "$*"; }
todo() { TODO+=("$*"); }

# --- Where are we? ---
root=$(git rev-parse --show-toplevel 2>/dev/null) || { say "Run this from the root of a git repo."; exit 1; }
[ "$root" = "$(pwd -P)" ] || { say "Run this from the root of the repo: $root"; exit 1; }
[ "$root" != "$KIT" ] || { say "Run this inside the repo you want to set up, not inside the kit."; exit 1; }

# --- Copy one file, never replacing a different one without asking ---
place() {
  local src=$1 dst=$2
  if [ ! -e "$dst" ]; then
    mkdir -p "$(dirname "$dst")"
    cp "$src" "$dst"
    say "  added    $dst"
  elif cmp -s "$src" "$dst"; then
    say "  same     $dst"
  else
    local ans=n
    if (: < /dev/tty) 2>/dev/null; then
      printf '  %s is different from the kit. Replace it? [y/N] ' "$dst" > /dev/tty
      read -r ans < /dev/tty || ans=n
    fi
    case "$ans" in
      y|Y|yes) cp "$src" "$dst"; say "  replaced $dst" ;;
      *)       say "  kept     $dst (yours)" ;;
    esac
  fi
}

# Copies only if missing: for files the project fills in itself.
place_new() {
  if [ -e "$2" ]; then say "  kept     $2 (yours)"; else place "$1" "$2"; fi
}

say "Copying the kit..."
if [ -e CLAUDE.md ] || [ -e .claude/CLAUDE.md ]; then
  say "  kept     your CLAUDE.md"
  todo "Merge $T/claude-md.md into your CLAUDE.md (ask Claude to do it)."
else
  place "$T/claude-md.md" .claude/CLAUDE.md
fi
for f in "$T"/agents/*.md;           do place "$f" ".claude/agents/$(basename "$f")"; done
for f in "$T"/issue-templates/*;     do place "$f" ".github/ISSUE_TEMPLATE/$(basename "$f")"; done
for f in "$T"/workflows/claude-*.yml; do place "$f" ".github/workflows/$(basename "$f")"; done
(cd "$T/skills" && find . -type f) | while read -r f; do place "$T/skills/${f#./}" ".claude/skills/${f#./}"; done
place     "$T/pipeline.yml"    .claude/pipeline.yml
place_new "$T/readme.md"       README.md
place_new "$T/architecture.md" docs/architecture.md
place_new "$T/data-model.md"   docs/data-model.md

# --- Matt's skills ---
say "Installing Matt Pocock's skills..."
if grep -qs 'mattpocock-skills' .claude/settings.json; then
  say "  already installed"
elif command -v claude >/dev/null; then
  if claude plugin install mattpocock-skills@claude-plugins-official --scope project ||
     { claude plugin marketplace add anthropics/claude-plugins-official &&
       claude plugin install mattpocock-skills@claude-plugins-official --scope project; }; then
    say "  installed"
  else
    todo "Install Matt's skills: claude plugin install mattpocock-skills@claude-plugins-official --scope project"
  fi
else
  todo "Install Claude Code, then: claude plugin install mattpocock-skills@claude-plugins-official --scope project"
fi
for s in tdd implement grill-with-docs to-tickets grilling; do
  if [ -e ".claude/skills/$s" ]; then
    todo "Delete the old copies of Matt's skills in .claude/skills/ (for example $s): the plugin has them."
    break
  fi
done

# --- Labels ---
say "Creating labels..."
if command -v gh >/dev/null && have=$(gh label list --limit 500 --json name --jq '.[].name' 2>/dev/null); then
  label() {
    if grep -qxF -- "$1" <<<"$have"; then say "  exists   $1"
    elif gh label create "$1" --color "$2" --description "$3" >/dev/null; then say "  created  $1"
    else todo "Create the label $1 (gh label create failed)."
    fi
  }
  label needs-fix        D93F0B "The review found something to fix"
  label needs-human      B60205 "Needs the user: the comment says why"
  label would-auto-merge 0E8A16 "Passed every rule (shadow mode): the user merges"
  label blocked          FBCA04 "Needs a decision from the user"
  for t in epic story technical task bug spike retro; do label "type:$t" 1D76DB "Issue type"; done
  for s in S M L;          do label "size:$s"     C5DEF5 "Size"; done
  for p in high medium low; do label "priority:$p" F9D0C4 "Priority"; done
  label risk:low    C2E0C6 "Low risk: the usual merge rules"
  label risk:medium FEF2C0 "Normal risk: the usual merge rules"
  label risk:high   B60205 "High risk: never merges on its own"
else
  todo "Install the GitHub CLI and run 'gh auth login', then run this script again to create the labels."
fi

# --- What is left ---
ci=""
for f in $(find .github/workflows -maxdepth 1 -name '*.y*ml' ! -name 'claude-*' 2>/dev/null | sort); do
  name=$(sed -n 's/^name:[[:space:]]*//p' "$f" | head -1 | sed 's/^["'"'"']//; s/["'"'"'][[:space:]]*$//')
  ci+="${ci:+, }\"${name:-$(basename "$f")}\""
done

say ""
say "Done. Still yours to do:"
n=0
step() { n=$((n + 1)); say "$n. $*"; }
step "Claude secret: run 'claude setup-token', then 'gh secret set CLAUDE_CODE_OAUTH_TOKEN' and paste the token. Reviews then use your Claude subscription."
step "Protect main: Settings > Rules > Rulesets > New branch ruleset, on the default branch. Turn on 'Require a pull request before merging' and 'Block force pushes'. Leave 'Required approvals' at 0."
if [ -n "$ci" ]; then
  step "CI: the review waits for your tests. Put the names of the workflows that run them on the 'workflows:' line of .github/workflows/claude-review.yml. Found: $ci. Each must run on every pull request."
else
  step "CI: the repo has no test workflow. Ask Claude to write one that runs the tests on every pull request. Without it, nothing merges on its own."
fi
step "In Claude Code: type /setup-matt-pocock-skills and choose GitHub. Then ask Claude to fill in the 'This project' part of .claude/skills/verify/SKILL.md."
for t in ${TODO[@]+"${TODO[@]}"}; do step "$t"; done
step "Commit these files on a branch and open a pull request."
