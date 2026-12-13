# Project Kit

A kit you add to any repo so Claude Code builds it with you, in sprints.

- You plan. Claude builds, reviews and fixes.
- The backlog lives in GitHub issues, not in files.
- Every change is a pull request. Small, safe ones can merge on their own. The rest come to you.

It uses [Matt Pocock's skills](https://github.com/mattpocock/skills) to plan and build, and Claude Code's `/code-review` and `/security-review` to review.

## The big picture

1. **You write the backlog.** Epics, stories and technical items, as GitHub issues.
2. **You plan a sprint.** Refine the stories into tasks, then `/plan-sprint` makes a milestone.
3. **The master builds it.** Give it the milestone link. Coder agents build each task as a pull request.
4. **The review checks each pull request.** Bugs, security, and whether it does what its issue asks. Problems go back to a coder, up to 3 times.
5. **It merges or comes to you.** Small, safe pull requests merge on their own. The rest wait for you.
6. **You close the sprint.** `/clean-branches` and `/check-docs` tidy up.

## Set up a repo (once)

### 1. Run the setup script

You need [Claude Code](https://claude.com/claude-code) and the [GitHub CLI](https://cli.github.com), signed in with `gh auth login`. From the root of your repo:

```bash
path/to/project-kit/setup.sh
```

It copies the kit's files into the repo, installs Matt's skills, and creates the labels. It skips what is already there and asks before it replaces a file of yours. It never touches secrets or the repo's settings, and it does not commit. You can run it again at any time, for example after updating the kit.

#### Without the script

The same steps by hand, if the script fails or you want to see what it does. From the root of your repo:

```bash
KIT=path/to/project-kit
T="$KIT/templates"

# Matt's skills
claude plugin install mattpocock-skills@claude-plugins-official --scope project

# The kit's files (skip any you already have; merge CLAUDE.md into yours if you have one)
mkdir -p .claude/agents .claude/skills .github/ISSUE_TEMPLATE .github/workflows .github/scripts docs
cp "$T/claude-md.md" .claude/CLAUDE.md
cp "$T"/agents/*.md .claude/agents/
cp -r "$T"/skills/* .claude/skills/
cp "$T"/issue-templates/* .github/ISSUE_TEMPLATE/
cp "$T"/workflows/claude-*.yml .github/workflows/
cp "$T"/scripts/*.sh .github/scripts/
cp "$T/pipeline.yml" .claude/pipeline.yml
cp "$T/architecture.md" "$T/data-model.md" docs/
[ -e README.md ] || cp "$T/readme.md" README.md

# The labels
gh label create needs-fix --color D93F0B --description "The review found something to fix"
gh label create needs-human --color B60205 --description "Needs the user: the comment says why"
gh label create would-auto-merge --color 0E8A16 --description "Passed every rule (shadow mode): the user merges"
gh label create blocked --color FBCA04 --description "Needs a decision from the user"
for t in epic story technical task bug spike retro; do gh label create "type:$t" --color 1D76DB; done
for s in S M L; do gh label create "size:$s" --color C5DEF5; done
for p in high medium low; do gh label create "priority:$p" --color F9D0C4; done
gh label create risk:low --color C2E0C6
gh label create risk:medium --color FEF2C0
gh label create risk:high --color B60205
```

If the plugin install says the marketplace is missing, run `claude plugin marketplace add anthropics/claude-plugins-official` first. If the repo already has copies of Matt's skills in `.claude/skills/`, delete them.

### 2. Do what the script cannot

At the end, the script lists these steps:

1. **Claude secret.** Run `claude setup-token`, then `gh secret set CLAUDE_CODE_OAUTH_TOKEN` and paste the token. Reviews then run on your Claude subscription, not on paid API credits. The token lasts one year.
2. **Protect main.** Settings > Rules > Rulesets > New branch ruleset, on the default branch. Turn on "Require a pull request before merging" and "Block force pushes". Leave "Required approvals" at 0, or GitHub blocks every merge the workflow makes.
3. **CI.** The repo needs workflows that run its tests on every pull request. Without them, nothing merges on its own. If it has none, ask Claude to write one. Then put their names (the `name:` at the top of each file), in double quotes, on the `workflows:` line of `.github/workflows/claude-review.yml`, for example `workflows: ["Unit tests", "E2E tests"]`. Merges made by the workflow do not start other workflows, so a deploy on push to `main` must also run by hand or on a schedule.
4. **In Claude Code:** type `/setup-matt-pocock-skills` and choose GitHub. If it offers triage labels (`needs-triage`, `ready-for-agent` and others), the kit does not use them. Then ask Claude to fill in the "This project" part of `.claude/skills/verify/SKILL.md`: how to run the checks, start the app and try a feature.
5. **Commit** the new files on a branch and open a pull request.

If the repo already had a `CLAUDE.md`, the script keeps it and asks you to merge the kit's template into it.

To be asked less while the master works, start it with `claude --agent master --permission-mode auto`.

### 3. Write the backlog

- Type `/grill-with-docs`. Claude asks you about the project and writes `GLOSSARY.md` and the decisions in `docs/adr/`.
- Type `/to-tickets`. Claude proposes epics and stories, each with a size and a priority. You approve, and it creates the issues.

Stories stay short until they enter a sprint.

## Each sprint

1. **Refine.** For each story you want, say "refine #12". Claude asks questions, writes the acceptance criteria and creates the tasks, each with the seams to test.
2. **Plan.** Type `/plan-sprint`. It shows the tasks in order, with what blocks what. You confirm, and it creates the milestone.
3. **Build.** Run `claude --agent master` and give it the milestone link. To build one hard task with Claude yourself, type `/implement #n` instead.
4. **Review what comes to you.** Pull requests labeled `needs-human` or `would-auto-merge`. The comment on each says why.
5. **Close.** Type `/clean-branches` to delete merged branches, then `/check-docs` to fix docs that no longer match the code. Fill in a Retro issue if you want one.

## The master

The master is the one place to start building. Give it any of these:

- **A sprint:** "run https://github.com/you/repo/milestone/3". It follows the order, and a task waits until what blocks it is merged.
- **An issue:** "do #42". If it has sub-issues, it does those in order.
- **A pull request:** "fix PR 15". A coder fixes the review findings and your comments.
- **Words:** "add a dark mode toggle". It writes the task issues, shows them to you, and builds only after you say yes.

It runs two coders at a time, each in its own worktree. It never merges.

Before a task starts, the master gives it a risk label: `risk:low` (text, styles, docs), `risk:medium` (normal changes) or `risk:high` (login, payments, personal data, migrations, infrastructure). High risk always comes to you, and its review checks security more closely. You can change the label yourself before it starts.

The coder and the reviewer use the same model (`model: opus` in both agent files). A weaker reviewer rejects good code and causes extra fix rounds, so the review stops with an error if the two differ. To change it, change both.

## How a pull request merges

First your tests run, each workflow on its own, as always. The review waits until all of them finish on the pull request's latest commit:

- **All passed:** Claude reviews it, once.
- **One failed:** no review, so it uses none of your Claude plan. It goes back to a coder with the link to the failed tests.
- **No test workflow listed in `claude-review.yml` exists:** Claude reviews it right away, and it never merges on its own.

The test names live in `claude-review.yml` and not in `pipeline.yml`, because GitHub reads them before it opens any file.

Each pull request is reviewed by the `reviewer` agent: `/code-review`, `/security-review`, and a check against the issue it closes. The workflow takes the agent from `main`, so a pull request cannot change its own review rules. The issue is read from GitHub, so a pull request cannot change its own goal.

If the review finds a problem, or a criterion is not met, the pull request gets `needs-fix` and goes back to a coder. After 3 rounds it comes to you.

It merges on its own only when all of this is true:

- It closes an issue and meets every acceptance criterion.
- The CI checks ran and passed.
- It shows the `verify` evidence.
- No test or check was skipped, disabled or deleted.
- The review found no problem and nothing sensitive (auth, payments, data, infrastructure).
- It changes no protected path and stays under the line limit.
- Its issue is not `risk:high`.

If not, it gets `needs-human`, is assigned to you, and the comment says why.

These rules live in `.claude/pipeline.yml`:

| Setting | What it does |
|---|---|
| `auto_merge` | `off`: nothing merges on its own. `shadow`: a pull request that would merge gets `would-auto-merge`, and you merge it. `on`: it merges on its own. |
| `max_lines` | The most changed lines a pull request may have to merge on its own. |
| `max_waiting_prs` | The master stops starting tasks while this many pull requests wait for you. |
| `protected_paths` | A pull request that changes a matching file always goes to you. `*` matches anything, `/` included. |

It starts in `shadow`. When you trust the results, set `auto_merge: on`, in its own pull request. The workflow reads this file from `main`, so a pull request cannot loosen its own rules.

## What is in the kit

| Template | What it is |
|---|---|
| `setup.sh` (at the kit's root) | Adds the kit to a repo. |
| `claude-md.md` | The repo's rules for Claude. |
| `agents/master.md` | Takes your request and sends coders. |
| `agents/coder.md` | Builds one task, or fixes one pull request. |
| `agents/reviewer.md` | Reviews one pull request. The review workflow runs it; you can too, with `claude --agent reviewer`. |
| `skills/plan-sprint` | Creates a sprint milestone. |
| `skills/verify` | Proves a change works, with real output. |
| `skills/clean-branches` | Deletes merged branches and saves leftover work. |
| `skills/check-docs` | Fixes docs that no longer match the code. |
| `workflows/claude-review.yml` | Runs the reviewer on each pull request, after its tests pass. Read-only. |
| `workflows/claude-decide.yml` | Labels each pull request and merges the safe ones. |
| `scripts/*.sh` | The steps the two workflows run. They always come from the base branch, not from the pull request. |
| `pipeline.yml` | The merge rules. |
| `issue-templates/` | Forms for epic, story, technical item, task, bug, spike and retro. |
| `readme.md`, `architecture.md`, `data-model.md` | Doc templates for the project. |

From Matt's plugin, the kit uses `setup-matt-pocock-skills`, `grill-with-docs`, `to-tickets`, `implement`, `tdd` and `diagnosing-bugs`. The coder uses `tdd` (or `diagnosing-bugs` for a bug), because only a person can start `implement`.

## The docs of a project

All in English. The backlog lives in GitHub issues, not in docs.

| File | What it holds | Who writes it |
|---|---|---|
| `.claude/CLAUDE.md` | How to work on the project and its golden rules. Claude always reads it. | From `claude-md.md` |
| `README.md` | What the project is, and how to run, test and deploy it. | From `readme.md` |
| `GLOSSARY.md` | The project's words. | `/grill-with-docs` |
| `docs/architecture.md` | How the code is organized and how its parts connect. | From `architecture.md` |
| `docs/data-model.md` | The database tables, if there is a database. | From `data-model.md` |
| `docs/adr/` | Why each big decision was made, one file each. | `/grill-with-docs` |
| `docs/agents/` | Where the issues live. | `/setup-matt-pocock-skills` |
