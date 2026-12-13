# Project Kit

A kit you add to any repo so Claude Code builds it with you, in sprints.

- You plan. Claude builds, reviews and fixes.
- The backlog lives in GitHub issues, not in files.
- Every change is a pull request. Claude reviews it before pushing it. Safe ones merge on their own, and you merge the rest.

It uses [Matt Pocock's skills](https://github.com/mattpocock/skills) to plan and build, three reviewer agents to check the work and an approver agent to decide who merges it, all in your own Claude Code session.

## The big picture

1. **You write the backlog.** Epics, stories and technical items, as GitHub issues.
2. **You plan a sprint.** Refine the stories into tasks, then `/plan-sprint` makes a milestone.
3. **The master builds it.** Give it the milestone link. A coder agent builds each task and makes its tests and lint pass.
4. **Three reviewers check each task.** Security, design and code. Problems go back to the coder, up to 3 times. Only then is it pushed as a pull request.
5. **The approver decides who merges.** Safe ones merge on their own. The rest wait for you.
6. **You close the sprint.** `/clean-branches` and `/check-docs` tidy up.

## Set up a repo (once)

### 1. Run the setup script

You need [Claude Code](https://claude.com/claude-code) and the [GitHub CLI](https://cli.github.com), signed in with `gh auth login`. From the root of your repo:

```bash
path/to/project-kit/setup.sh
```

It copies the kit's files into the repo, installs Matt's skills, and creates the labels. It skips what is already there and asks before it replaces a file of yours. It never touches secrets or the repo's settings, and it does not commit. You can run it again at any time, for example after updating the kit.

#### Without the script

The same steps by hand, if the script fails or you want to see what it does. From the root of your repo, skip any file you already have, and merge `claude-md.md` into your `CLAUDE.md` if you have one:

```bash
KIT=path/to/project-kit
T="$KIT/templates"

claude plugin install mattpocock-skills@claude-plugins-official --scope project

mkdir -p .claude/agents .claude/skills .github/ISSUE_TEMPLATE docs
cp "$T/claude-md.md" .claude/CLAUDE.md
cp "$T"/agents/*.md .claude/agents/
cp -r "$T"/skills/* .claude/skills/
cp "$T"/issue-templates/* .github/ISSUE_TEMPLATE/
cp "$T/architecture.md" "$T/data-model.md" docs/
[ -e README.md ] || cp "$T/readme.md" README.md

gh label create needs-fix --color D93F0B --description "The review found something to fix"
gh label create needs-human --color B60205 --description "The review found nothing to fix: the user reviews and merges"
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

1. **Protect main.** Settings > Rules > Rulesets > New branch ruleset, on the default branch. Turn on "Require a pull request before merging" and "Block force pushes". Leave "Required approvals" at 0, because GitHub does not let you approve your own pull request.
2. **In Claude Code:** type `/setup-matt-pocock-skills` and choose GitHub. If it offers triage labels (`needs-triage`, `ready-for-agent` and others), the kit does not use them. Then ask Claude to fill in the "This project" part of `.claude/skills/verify/SKILL.md`: how to run the checks, start the app and try a feature.
3. **Commit** the new files on a branch and open a pull request.

If the repo already had a `CLAUDE.md`, the script keeps it and asks you to merge the kit's template into it. If it has the old review workflow or the old master agent, the script asks you to delete them.

To be asked less while the master works, start Claude Code with `claude --permission-mode auto`.

### 3. Write the backlog

- Type `/grill-with-docs`. Claude asks you about the project and writes `GLOSSARY.md` and the decisions in `docs/adr/`.
- Type `/to-tickets`. Claude proposes epics and stories, each with a size and a priority. You approve, and it creates the issues.

Stories stay short until they enter a sprint.

## Each sprint

1. **Refine.** For each story you want, say "refine #12". Claude asks questions, writes the acceptance criteria and creates the tasks, each with the seams to test.
2. **Plan.** Type `/plan-sprint`. It shows the tasks in order, with what blocks what. You confirm, and it creates the milestone.
3. **Build.** Type `/master` with the milestone link. To build one hard task with Claude yourself, type `/implement #n` instead.
4. **Merge.** Pull requests labeled `needs-human` passed the review and wait for you. Ones labeled `needs-fix` are drafts that still failed after 3 rounds.
5. **Close.** Type `/clean-branches` to delete merged branches, then `/check-docs` to fix docs that no longer match the code. Fill in a Retro issue if you want one.

## The master

The master is the one place to start building. In any Claude Code session, on your computer or in the cloud, type `/master` and then one of these:

- **A sprint:** `/master https://github.com/you/repo/milestone/3`. It follows the order, and a task waits until what blocks it is merged.
- **An issue:** `/master #42`. If it has sub-issues, it does those in order.
- **A pull request:** `/master fix PR 15`. A coder fixes your comments, and the reviewers check it again.
- **Words:** `/master add a dark mode toggle`. It writes the task issues, shows them to you, and builds only after you say yes.

It runs two coders at a time, each in its own folder (a git worktree next to your repo). It merges only what the approver says is safe.

Before a task starts, the master gives it a risk label: `risk:low` (text, styles, docs), `risk:medium` (normal changes) or `risk:high` (login, payments, personal data, migrations, infrastructure). High risk gets a closer security review. You can change the label yourself before it starts.

The coder, the three reviewers and the approver use the same model (`model: opus` in each agent file). A weaker reviewer rejects good code and causes extra fix rounds. To change the model, change all five.

## How the work is reviewed

Everything runs in your Claude Code session, on your computer or in the cloud, with your Claude subscription. Nothing runs in GitHub.

1. The coder does not finish until the tests and the lint pass.
2. The master sends the three reviewers at the same time. They only read the code:
   - `security-reviewer`: secrets, exposed data, input used without checking.
   - `design-reviewer`: does what the issue asks, follows the architecture and the ADRs.
   - `code-reviewer`: bugs, tests that prove the work, clear names.
3. If any of them finds a problem, the master sends it back to the coder, up to 3 times.
4. When all three say ok, the master asks the `approver` and opens the pull request. After 3 rounds it opens a draft labeled `needs-fix`.
5. The approver answers `merge` or `human`. On `merge`, the master merges it. On `human`, it labels it `needs-human` for you, with the reason.

These always go to you, whatever the approver thinks:

- **High risk:** the issue is labeled `risk:high`.
- **Sensitive parts:** login, permissions, payments or users' personal data.
- **Big change:** more than 300 changed lines. To change the limit, change the number in `approver.md`.

Pull requests you asked the master to fix ("fix PR 15") always come back to you.

To add a reviewer, add its agent file to `.claude/agents/` and its name to step 4 of `skills/master/SKILL.md`.

## What is in the kit

| Template | What it is |
|---|---|
| `setup.sh` (at the kit's root) | Adds the kit to a repo. |
| `claude-md.md` | The repo's rules for Claude. |
| `agents/coder.md` | Builds one task, or fixes one pull request. |
| `agents/security-reviewer.md` | Checks a finished task for security problems. |
| `agents/design-reviewer.md` | Checks a finished task against its issue and the architecture. |
| `agents/code-reviewer.md` | Checks a finished task for bugs and weak tests. |
| `agents/approver.md` | Decides if a reviewed task merges on its own or waits for you. |
| `skills/master` | `/master`: takes your request and sends coders. |
| `skills/plan-sprint` | Creates a sprint milestone. |
| `skills/verify` | Proves a change works, with real output. |
| `skills/clean-branches` | Deletes merged branches and saves leftover work. |
| `skills/check-docs` | Fixes docs that no longer match the code. |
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
