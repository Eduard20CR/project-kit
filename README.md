# Project Kit

A kit you add to any repo so Claude Code builds it with you, in sprints.

- You decide what to build. Claude builds it, checks it and fixes it.
- The list of work lives in GitHub issues.
- Every change is a pull request. Small, safe ones merge on their own. You merge the rest.

It uses [Matt Pocock's skills](https://github.com/mattpocock/skills) to plan and build. Everything runs in your own Claude Code session, with your Claude subscription. Nothing runs in GitHub.

## The big picture

1. **You write the work** as GitHub issues.
2. **You pick the work for a sprint** with `/plan-sprint`.
3. **You type `/master`.** Claude builds each task, checks it with three reviewers and opens a pull request.
4. **You merge** the pull requests that wait for you.
5. **You close the sprint** with `/clean-branches` and `/check-docs`.

## Set up a repo (once)

You need [Claude Code](https://claude.com/claude-code) and the [GitHub CLI](https://cli.github.com), signed in with `gh auth login`.

### 1. Run the script

From the root of your repo:

```bash
path/to/project-kit/setup.sh
```

It copies the kit's files into your repo, installs Matt's skills and creates the labels. It asks before it replaces a file of yours, and it never commits. You can run it again at any time.

At the end it prints a short list of what is left. That list is the next step.

### 2. Do the steps the script cannot

**a. Protect main**, so nobody pushes to it by mistake. On GitHub, open your repo:

1. Go to Settings > Rules > Rulesets > New ruleset > New branch ruleset.
2. Name it `main`. Set Enforcement status to **Active**.
3. Under Target branches, click Add target > **Include default branch**.
4. Tick **Require a pull request before merging**. Leave Required approvals at 0, because GitHub does not let you approve your own pull request.
5. Check that **Block force pushes** is ticked. Click Create.

If your repo is private and your GitHub plan is free, GitHub does not apply rulesets. Skip this step: the kit never pushes to main anyway.

**b. Connect Matt's skills to GitHub.** In Claude Code, type `/setup-matt-pocock-skills`. It asks you a few questions. Answer like this:

- Where do issues live? **GitHub**
- Triage labels? **Don't create triage labels, the kit doesn't use them.**
- Which CLAUDE.md to use? **`.claude/CLAUDE.md`**

**c. Tell Claude how to test your project.** In Claude Code, type:

```
Fill in the "This project" part of .claude/skills/verify/SKILL.md from the README and the code.
```

If the project has no code yet, do this after the first sprint.

**d. Save it.** Commit the new files on a branch and open a pull request. Merge it yourself.

The list may also ask you to merge your old `CLAUDE.md` with the kit's, or to delete old kit files. Ask Claude to do it.

### 3. Write the work

1. Type `/grill-with-docs` with your idea. Claude asks you questions until everything is decided. From your answers it writes `GLOSSARY.md` and the decisions in `docs/adr/`.
2. Then type `/kickoff`. It uses what you decided to fill the base docs in one pull request, shows you the whole backlog (epics with their stories), and creates it in GitHub after you say yes. You are ready for `/plan-sprint`.

You can use `/grill-with-docs` at any time to talk through an idea or a decision.

## Each sprint

1. **Plan.** Type `/plan-sprint`. It shows the stories in order. You say yes, and it creates the milestone.
2. **Refine.** For each story in the sprint, type "refine #12". Claude asks you questions, writes what "done" means and splits it into tasks.
3. **Build.** Type `/master` with the milestone link. To build one task together with Claude, type `/implement #n` instead.
4. **Merge.** Pull requests labeled `needs-human` passed the review and wait for you. Pull requests labeled `needs-fix` are drafts that still have problems after 3 tries.
5. **Close.** Type `/clean-branches` to delete old branches, then `/check-docs` to fix the docs.

To be asked less while the master works, start Claude Code with `claude --permission-mode auto`.

## The master

`/master` is the one place to start building. Give it one of these:

- **A sprint:** `/master https://github.com/you/repo/milestone/3`
- **An issue:** `/master #42`
- **A pull request to fix:** `/master fix PR 15`

It builds two tasks at a time, each in its own folder next to your repo.

Before a task starts, it gives it a risk label:

- `risk:low`: text, styles or docs.
- `risk:medium`: normal changes.
- `risk:high`: login, payments, personal data, database changes or infrastructure.

You can change the label yourself before the task starts.

## How the work is reviewed

1. A coder agent builds the task. It does not stop until the tests and the lint pass.
2. Three reviewer agents read it at the same time: `security-reviewer`, `design-reviewer` and `code-reviewer`.
3. If one finds a problem, the coder fixes it. This happens up to 3 times.
4. When all three say ok, the master opens the pull request and asks the `approver` agent.
5. The approver says `merge` or `human`. On `merge`, the master merges it. On `human`, it waits for you.

These always wait for you:

- Issues labeled `risk:high`.
- Changes to login, permissions, payments or personal data.
- Changes with more than 300 lines. The number is in `approver.md`.
- Pull requests you asked the master to fix.

All five agents use the same model (`model: opus`). To change it, change all five files.

## The docs of a project

You never have to update the docs by hand. The script adds empty ones, and Claude fills them and keeps them right.

| File | What it says | Who writes it | When |
|---|---|---|---|
| `.claude/CLAUDE.md` | The rules Claude follows | The script | At setup |
| `README.md` | What the project is and how to run it | You, with Claude | At the start |
| `GLOSSARY.md` | The project's words | `/grill-with-docs` | At the start |
| `docs/adr/` | Why each big decision was made | `/grill-with-docs` | When you decide something big |
| `docs/architecture.md` | How the code is organized | The coder | When a task changes it |
| `docs/data-model.md` | The database tables | The coder | When a task changes it |
| `docs/agents/` | Where the issues live | `/setup-matt-pocock-skills` | At setup |

At the end of each sprint, type `/check-docs`. Claude compares the docs with the code, shows you what is wrong, and opens one pull request to fix it after you say yes.

## What is in the kit

| File | What it does |
|---|---|
| `setup.sh` | Adds the kit to a repo. |
| `templates/claude-md.md` | The rules Claude follows. |
| `templates/agents/coder.md` | Builds or fixes one task. |
| `templates/agents/security-reviewer.md` | Looks for security problems. |
| `templates/agents/design-reviewer.md` | Checks the task does what the issue asks. |
| `templates/agents/code-reviewer.md` | Looks for bugs and weak tests. |
| `templates/agents/approver.md` | Decides if a task merges on its own. |
| `templates/skills/master` | `/master`: builds the work. |
| `templates/skills/plan-sprint` | `/plan-sprint`: creates a sprint. |
| `templates/skills/verify` | Proves a change works. |
| `templates/skills/clean-branches` | `/clean-branches`: deletes old branches. |
| `templates/skills/check-docs` | `/check-docs`: fixes the docs. |
| `templates/skills/kickoff` | `/kickoff`: starts a new project: docs and the full backlog. |
| `templates/issue-templates/` | Forms for new issues. |
| `templates/readme.md`, `architecture.md`, `data-model.md` | Empty docs for a new project. |
