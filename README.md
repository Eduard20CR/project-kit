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

### 1. Add the kit

From the root of your repo, install Matt's skills as a plugin:

```bash
claude plugin install mattpocock-skills@claude-plugins-official --scope project
```

If the repo already has copies of Matt's skills in `.claude/skills/`, delete them. Otherwise every skill loads twice.

Then copy the kit in:

```bash
KIT=path/to/project-kit
mkdir -p .claude/agents .claude/skills .github/workflows
cp "$KIT/templates/claude-md.md" .claude/CLAUDE.md
cp "$KIT"/templates/agents/*.md .claude/agents/
cp -r "$KIT"/templates/skills/* .claude/skills/
cp -r "$KIT/templates/issue-templates" .github/ISSUE_TEMPLATE
cp "$KIT/templates/pipeline.yml" .claude/pipeline.yml
cp "$KIT"/templates/workflows/claude-*.yml .github/workflows/
```

If the repo already has a `CLAUDE.md`, merge the template into it instead.

Then, in Claude Code:

- Type `/setup-matt-pocock-skills` and choose GitHub for the issues.
- Ask Claude to fill in the "This project" part of `.claude/skills/verify/SKILL.md`: how to run the checks, start the app and try a feature.

### 2. Set up GitHub

1. **Claude secret.** The review runs on your Claude subscription, not on paid API credits. Run `claude setup-token`, copy the token it prints, and save it as a repository secret:

   ```bash
   gh secret set CLAUDE_CODE_OAUTH_TOKEN
   ```

   `gh` asks for the value; paste the token. The token lasts one year: run both commands again when reviews start failing to sign in.
2. **Labels.** Run:

   ```bash
   gh label create needs-fix --color D93F0B --description "The review found something to fix" --force
   gh label create needs-human --color B60205 --description "Needs the user: the comment says why" --force
   gh label create would-auto-merge --color 0E8A16 --description "Passed every rule (shadow mode): the user merges" --force
   gh label create blocked --color FBCA04 --description "Needs a decision from the user" --force
   for t in epic story technical task bug spike retro; do gh label create "type:$t" --color 1D76DB --force; done
   for s in S M L; do gh label create "size:$s" --color C5DEF5 --force; done
   for p in high medium low; do gh label create "priority:$p" --color F9D0C4 --force; done
   ```

   The issue forms only add a label that already exists, so create them all now. If `/setup-matt-pocock-skills` offers triage labels (`needs-triage`, `ready-for-agent` and others), the kit does not use them.

3. **Protect main.** Settings > Rules > Rulesets > New branch ruleset, on the default branch. Turn on "Require a pull request before merging" and "Block force pushes". Leave "Required approvals" at 0, or GitHub blocks every merge the workflow makes.
4. **CI.** The repo needs a workflow that runs its tests on every pull request. Without one, nothing merges on its own. If it has none, ask Claude to write it. Merges made by the workflow do not start other workflows, so a deploy on push to `main` must also run by hand or on a schedule.
5. **Fewer prompts.** Coders run `git`, `gh` and the tests. To be asked less, start the master with `claude --agent master --permission-mode auto`.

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

## How a pull request merges

Each pull request is reviewed by the `reviewer` agent: `/code-review`, `/security-review`, and a check against the issue it closes. The workflow takes the agent from `main`, so a pull request cannot change its own review rules. The issue is read from GitHub, so a pull request cannot change its own goal.

If the review finds a problem, or a criterion is not met, the pull request gets `needs-fix` and goes back to a coder. After 3 rounds it comes to you.

It merges on its own only when all of this is true:

- It closes an issue and meets every acceptance criterion.
- The CI checks ran and passed.
- It shows the `verify` evidence.
- No test or check was skipped, disabled or deleted.
- The review found no problem and nothing sensitive (auth, payments, data, infrastructure).
- It changes no protected path and stays under the line limit.

If not, it gets `needs-human`, is assigned to you, and the comment says why.

These rules live in `.claude/pipeline.yml`. It starts in `shadow` mode: a pull request that would merge gets `would-auto-merge`, and you merge it. When you trust the results, set `auto_merge: on` there, in its own pull request.

## What is in the kit

| Template | What it is |
|---|---|
| `claude-md.md` | The repo's rules for Claude. |
| `agents/master.md` | Takes your request and sends coders. |
| `agents/coder.md` | Builds one task, or fixes one pull request. |
| `agents/reviewer.md` | Reviews one pull request. The review workflow runs it; you can too, with `claude --agent reviewer`. |
| `skills/plan-sprint` | Creates a sprint milestone. |
| `skills/verify` | Proves a change works, with real output. |
| `skills/clean-branches` | Deletes merged branches and saves leftover work. |
| `skills/check-docs` | Fixes docs that no longer match the code. |
| `workflows/claude-review.yml` | Runs the reviewer on each pull request. Read-only. |
| `workflows/claude-decide.yml` | Labels each pull request and merges the safe ones. |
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
